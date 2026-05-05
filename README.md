# Vault on Minikube with GCP KMS Auto-Unseal

This workspace provisions a local Kubernetes cluster with Minikube, installs HashiCorp Vault via Helm, and configures Vault to auto-unseal using Google Cloud KMS.

## What is included

- `main.tf` — Terraform resources for:
  - GCP service account for Vault auto-unseal
  - KMS key ring and crypto key
  - Kubernetes `vault` namespace
  - Kubernetes secret containing the Vault KMS service account credentials
  - Helm release for the HashiCorp Vault chart
- `variables.tf` — input variables
- `outputs.tf` — helpful output values
- `terraform.tfvars.example` — example variable values

## Prerequisites

- `minikube` installed
- `kubectl` installed and configured
- `terraform` installed
- `vault` CLI installed for initialization and status checks
- GCP IAM permissions to create KMS keys and service accounts
- GCP credentials available via `GOOGLE_APPLICATION_CREDENTIALS` or by setting `TF_VAR_gcp_credentials_file`

## Step-by-step deployment

1. Start Minikube:

```bash
minikube start --driver=docker --memory=4096 --cpus=2
```

2. Verify cluster is ready:

```bash
kubectl get nodes
```

3. Set Terraform variables:

```bash
export TF_VAR_gcp_project="your-gcp-project-id"
export TF_VAR_gcp_region="us-central1"
export TF_VAR_kms_location="us-central1"
export TF_VAR_kms_key_ring="vault-unseal-ring"
export TF_VAR_kms_crypto_key="vault-unseal-key"
export TF_VAR_vault_helm_chart_version="0.28.0"
export TF_VAR_kubeconfig="$HOME/.kube/config"
```

If you prefer to provide a JSON key file for the GCP admin credentials:

```bash
export TF_VAR_gcp_credentials_file="$HOME/.gcp/admin-credentials.json"
```

4. Initialize Terraform:

```bash
terraform init
```

5. Apply the Terraform plan:

```bash
terraform apply
```

6. Confirm Vault is deployed:

```bash
kubectl -n vault get pods
```

7. Forward Vault service port:

```bash
kubectl -n vault port-forward svc/vault 8200:8200
```

Keep that terminal open, then in another terminal:

```bash
export VAULT_ADDR="http://127.0.0.1:8200"
vault status
```

8. Initialize Vault once:

```bash
vault operator init -key-shares=1 -key-threshold=1 > vault-init.txt
```

The Vault Kubernetes deployment is configured to use GCP KMS for auto-unseal. After initialization, Vault should remain unsealed and automatically re-unseal after pod restarts.

9. Login with the root token from `vault-init.txt`:

```bash
vault login $(grep 'Initial Root Token:' vault-init.txt | awk '{print $4}')
```

## Cleanup

```bash
terraform destroy
minikube stop
```
