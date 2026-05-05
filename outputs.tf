output "vault_namespace" {
  description = "Kubernetes namespace where Vault is deployed."
  value       = kubernetes_namespace.vault.metadata[0].name
}

output "vault_helm_release_name" {
  description = "Helm release name for Vault."
  value       = helm_release.vault.name
}

output "vault_kms_service_account_email" {
  description = "Email of the GCP service account created for Vault auto-unseal."
  value       = google_service_account.vault_kms.email
}

output "vault_kms_key_ring" {
  description = "The KMS key ring created for Vault auto-unseal."
  value       = google_kms_key_ring.vault_unseal.name
}

output "vault_kms_crypto_key" {
  description = "The KMS crypto key created for Vault auto-unseal."
  value       = google_kms_crypto_key.vault_unseal.name
}
