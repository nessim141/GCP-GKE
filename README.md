# GCP GKE Platform (Traefik + cert-manager + ExternalDNS)

Terraform stack that provisions:

- A private-capable GKE Standard cluster
- A VPC/subnet with secondary pod/service ranges
- Traefik ingress (ClusterIP) exposed through GCP NEGs
- A global external managed TCP load balancer (ports 80/443)
- cert-manager with a preconfigured Let's Encrypt ClusterIssuer
- ExternalDNS with OVH provider

## Architecture

```text
Client
  -> Global Forwarding Rule (80/443)
  -> Target TCP Proxy
  -> Backend Service (EXTERNAL_MANAGED)
  -> Zonal NEGs (Traefik pods)
  -> Traefik
  -> Kubernetes Ingress / Services
```

Health checks target Traefik `/ping` on port `9000`.

## Versions

| Component | Version |
|---|---|
| Terraform | >= 1.3 |
| google provider | >= 7.17.0, < 8 |
| kubernetes provider | >= 2.10, < 4 |
| helm provider | ~> 3.0 |
| terraform-google-modules/kubernetes-engine | 44.0.0 |
| cert-manager chart | v1.17.0 |
| external-dns chart | 1.15.2 |
| traefik chart | 34.4.0 |

## Prerequisites

- `terraform` installed
- `gcloud` CLI authenticated to the target project
- GCP project with APIs enabled:
  - Kubernetes Engine API
  - Compute Engine API
- OVH credentials for ExternalDNS:
  - `ovh_application_key`
  - `ovh_application_secret`
  - `ovh_consumer_key`

## Configure

Update `terraform.tfvars`:

```hcl
project_id = "my-gcp-project-id"
region     = "us-central1"

cluster_name = "my-gke-cluster"

network                = "my-vpc"
subnetwork             = "my-subnet"
ip_range_pods_name     = "pods-range"
ip_range_services_name = "services-range"

domain                 = "example.com"
ovh_application_key    = "..."
ovh_application_secret = "..."
ovh_consumer_key       = "..."
```

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

The deployment:

- Creates VPC/subnet and secondary ranges
- Creates GKE cluster and node pool
- Installs Helm releases (`cert-manager`, `external-dns`, `traefik`)
- Waits for NEGs to appear
- Creates global TCP load balancer and static IP
- Writes kubeconfig to `~/.kube/config`

## Verify

Get key outputs:

```bash
terraform output cluster_name
terraform output location
terraform output load_balancer_ip
terraform output kubeconfig_path
```

Check cluster access:

```bash
kubectl get nodes
kubectl get pods -A
```

## DNS

Create/verify an `A` record for your domain to the value from:

```bash
terraform output -raw load_balancer_ip
```

ExternalDNS will reconcile records for supported Ingress/Service resources under the configured `domainFilters`.

## Variables

### Required

| Name | Description |
|---|---|
| `project_id` | GCP project ID |
| `domain` | Root domain managed by ExternalDNS |
| `ovh_application_key` | OVH API key |
| `ovh_application_secret` | OVH API secret |
| `ovh_consumer_key` | OVH consumer key |

### Optional (selected)

| Name | Default |
|---|---|
| `cluster_name` | `nessim-youssef-custom-dns-gke-cluster` |
| `region` | `us-central1` |
| `network` | `nessim-youssef-custom-dns-gke-vpc` |
| `subnetwork` | `gke-subnet` |
| `ip_range_pods_name` | `ip-range-pods` |
| `ip_range_services_name` | `ip-range-svc` |
| `kubernetes_version` | `latest` |
| `enable_private_endpoint` | `false` |
| `enable_private_nodes` | `false` |
| `master_ipv4_cidr_block` | `172.16.0.0/28` |
| `node_pool_machine_type` | `e2-standard-4` |
| `node_pool_node_count` | `1` |
| `node_pool_min_count` | `1` |
| `node_pool_max_count` | `3` |
| `deletion_protection` | `false` |
| `lb_timeout_sec` | `30` |
| `lb_max_connections_per_endpoint` | `100` |
| `lb_health_check_interval` | `10` |

## Outputs

| Output | Description |
|---|---|
| `cluster_name` | GKE cluster name |
| `endpoint` | Kubernetes API endpoint |
| `ca_certificate` | Cluster CA certificate (sensitive) |
| `location` | Cluster region/location |
| `kubeconfig_path` | Kubeconfig path written by Terraform |
| `load_balancer_ip` | Global static IP for Traefik LB |

## Notes

- `values/cert-manager.yaml` currently contains a hardcoded ACME email. Update it before production use.
- `local_file.kubeconfig` writes to `~/.kube/config` and can overwrite local kubeconfig content.
- NEGs are discovered after Traefik deployment; a short wait (`time_sleep`) is expected during apply.

## Files

```text
main.tf            # GKE cluster module
networking.tf      # VPC and subnet
providers.tf       # Providers and auth data sources
components.tf      # Helm releases
load_balancer.tf   # Global TCP proxy LB + NEG backends
kubeconfig.tf      # Kubeconfig generation
variables.tf       # Inputs
outputs.tf         # Outputs
values/*.yaml      # Helm values templates
```
