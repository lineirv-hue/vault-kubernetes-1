terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.8"
    }
  }
}

provider "google" {
  project     = var.gcp_project
  region      = var.gcp_region
  credentials = var.gcp_credentials_file != "" ? file(var.gcp_credentials_file) : null
}

provider "kubernetes" {
  config_path = var.kubeconfig
}

provider "helm" {
  kubernetes {
    config_path = var.kubeconfig
  }
}

resource "google_service_account" "vault_kms" {
  account_id   = "vault-kms-sa"
  display_name = "Vault auto-unseal GCP KMS service account"
}

resource "google_service_account_key" "vault_kms_key" {
  service_account_id = google_service_account.vault_kms.name
}

resource "google_project_iam_member" "vault_kms" {
  project = var.gcp_project
  role    = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member  = "serviceAccount:${google_service_account.vault_kms.email}"
}

resource "google_kms_key_ring" "vault_unseal" {
  name     = var.kms_key_ring
  location = var.kms_location
}

resource "google_kms_crypto_key" "vault_unseal" {
  name     = var.kms_crypto_key
  key_ring = google_kms_key_ring.vault_unseal.id

  version_template {
    algorithm = "GOOGLE_SYMMETRIC_ENCRYPTION"
  }
}

resource "kubernetes_namespace" "vault" {
  metadata {
    name = "vault"
  }
}

resource "kubernetes_secret" "gcp_kms_creds" {
  metadata {
    name      = "vault-gcp-kms-creds"
    namespace = kubernetes_namespace.vault.metadata[0].name
  }

  data = {
    "gcp-creds.json" = google_service_account_key.vault_kms_key.private_key_data
  }

  type = "Opaque"
}

data "helm_repository" "hashicorp" {
  name = "hashicorp"
  url  = "https://helm.releases.hashicorp.com"
}

locals {
  vault_server_config = <<-EOT
    listener "tcp" {
      address     = "0.0.0.0:8200"
      tls_disable = 1
    }

    storage "raft" {
      path    = "/vault/data"
      node_id = "vault-0"
    }

    seal "gcpckms" {
      project     = "${var.gcp_project}"
      region      = "${var.kms_location}"
      key_ring    = "${var.kms_key_ring}"
      crypto_key  = "${var.kms_crypto_key}"
      credentials = "/vault/userconfig/gcp-creds.json"
    }
  EOT
}

resource "helm_release" "vault" {
  name       = "vault"
  repository = data.helm_repository.hashicorp.url
  chart      = "vault"
  namespace  = kubernetes_namespace.vault.metadata[0].name
  version    = var.vault_helm_chart_version

  values = [
    yamlencode({
      server = {
        extraVolumes = [
          {
            name = "gcp-creds"
            secret = {
              secretName = kubernetes_secret.gcp_kms_creds.metadata[0].name
            }
          }
        ]
        extraVolumeMounts = [
          {
            name      = "gcp-creds"
            mountPath = "/vault/userconfig"
            readOnly  = true
          }
        ]
        config = local.vault_server_config
      }
    })
  ]

  depends_on = [google_project_iam_member.vault_kms]
}
