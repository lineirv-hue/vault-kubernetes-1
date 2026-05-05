variable "gcp_project" {
  description = "GCP project ID used to provision the KMS key ring, crypto key, and service account."
  type        = string
}

variable "gcp_region" {
  description = "GCP region for the provider."
  type        = string
  default     = "us-central1"
}

variable "gcp_credentials_file" {
  description = "Optional local path to a GCP service account JSON file used by Terraform. If empty, the provider will use the standard environment variables."
  type        = string
  default     = ""
}

variable "kms_location" {
  description = "GCP location for the KMS key ring and crypto key."
  type        = string
  default     = "us-central1"
}

variable "kms_key_ring" {
  description = "Name of the KMS key ring used by Vault auto-unseal."
  type        = string
  default     = "vault-unseal-ring"
}

variable "kms_crypto_key" {
  description = "Name of the KMS crypto key used by Vault auto-unseal."
  type        = string
  default     = "vault-unseal-key"
}

variable "vault_helm_chart_version" {
  description = "Vault Helm chart version to install."
  type        = string
  default     = "0.28.0"
}

variable "kubeconfig" {
  description = "Path to the kubeconfig file for Minikube."
  type        = string
  default     = "~/.kube/config"
}
