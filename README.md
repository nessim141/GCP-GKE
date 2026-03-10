# GCP-GKE

GKE Standard cluster with Traefik ingress, cert-manager, and ExternalDNS (OVH), fronted by a Global External TCP Proxy Load Balancer using Network Endpoint Groups (NEGs).

## Architecture

```
Client
  │
  ▼
GCP Global TCP Proxy LB (static IP)
  │
  ▼ (NEG — direct pod routing)
Traefik pods (ports 80/443)
  │
  ▼
Kubernetes Services / Ingress routes
```

The load balancer bypasses kube-proxy entirely — traffic goes straight from the GCP backend service to pod IPs via zonal NEGs created automatically by the GKE NEG controller.

## Components

| Component | Version | Purpose |
|-----------|---------|---------|
| [terraform-google-modules/kubernetes-engine](https://registry.terraform.io/modules/terraform-google-modules/kubernetes-engine/google/) | 44.0.0 | GKE Standard cluster |
| [Traefik](https://traefik.io/) (Helm) | Chart 34.4.0 | Ingress controller (ClusterIP + NEG) |
| [cert-manager](https://cert-manager.io/) (Helm) | v1.17.0 | TLS certificate automation |
| [ExternalDNS](https://github.com/kubernetes-sigs/external-dns) (Helm) | 1.15.2 | DNS record management (OVH) |

## Prerequisites

- Terraform >= 1.3
- GCP project with the following APIs enabled:
  - Kubernetes Engine API
  - Compute Engine API
- A VPC network and subnetwork with secondary IP ranges for pods and services
- OVH API credentials ([create them here](https://api.ovh.com/createToken/))

## Usage

1. **Clone and configure**

   ```bash
   cp terraform.tfvars.example terraform.tfvars   # if starting fresh
   ```

   Edit `terraform.tfvars` with your values:

   ```hcl
   project_id = "my-gcp-project"
   region     = "europe-west1"

   cluster_name = "my-cluster"

   network           = "my-vpc"
   subnetwork        = "my-subnet"
   ip_range_pods     = "pods"
   ip_range_services = "services"

   domain                 = "example.com"
   ovh_application_key    = "..."
   ovh_application_secret = "..."
   ovh_consumer_key       = "..."
   ```

2. **Deploy**

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

3. **Connect to the cluster**

   A kubeconfig file is generated automatically. You can also run:

   ```bash
   gcloud container clusters get-credentials $(terraform output -raw cluster_name) \
     --region $(terraform output -raw location) \
     --project <your-project-id>
   ```

4. **Point your domain**

   Create a DNS `A` record for your domain pointing to the load balancer IP:

   ```bash
   terraform output load_balancer_ip
   ```

   ExternalDNS will manage records automatically for annotated Ingress/Service resources.

## Variables

### Required

| Name | Description |
|------|-------------|
| `project_id` | GCP project ID |
| `cluster_name` | GKE cluster name |
| `region` | GCP region |
| `network` | VPC network name |
| `subnetwork` | VPC subnetwork name |
| `ip_range_pods` | Secondary range name for pods |
| `ip_range_services` | Secondary range name for services |
| `domain` | Domain name managed by ExternalDNS |
| `ovh_application_key` | OVH API application key (sensitive) |
| `ovh_application_secret` | OVH API application secret (sensitive) |
| `ovh_consumer_key` | OVH API consumer key (sensitive) |

### Optional

| Name | Default | Description |
|------|---------|-------------|
| `enable_private_endpoint` | `false` | Private API server endpoint only |
| `enable_private_nodes` | `false` | Nodes with internal IPs only |
| `master_ipv4_cidr_block` | `172.16.0.0/28` | Master network CIDR |
| `node_pool_name` | `default-pool` | Node pool name |
| `node_pool_machine_type` | `e2-standard-4` | Node machine type |
| `node_pool_image_type` | `COS_CONTAINERD` | Node image type |
| `node_pool_node_count` | `1` | Initial node count |
| `node_pool_min_count` | `1` | Autoscaling min |
| `node_pool_max_count` | `3` | Autoscaling max |
| `node_pool_disk_size_gb` | `100` | Boot disk size (GB) |
| `deletion_protection` | `false` | Cluster deletion protection |
| `lb_timeout_sec` | `30` | Backend service timeout (seconds) |
| `lb_max_connections_per_endpoint` | `100` | Max connections per NEG endpoint |
| `lb_health_check_interval` | `10` | Health check interval (seconds) |

## Outputs

| Name | Description |
|------|-------------|
| `cluster_name` | GKE cluster name |
| `endpoint` | Kubernetes API server endpoint |
| `ca_certificate` | Cluster CA certificate (sensitive) |
| `location` | Cluster location |
| `kubeconfig_path` | Path to generated kubeconfig file |
| `load_balancer_ip` | Traefik load balancer static IP |

## File Structure

```
├── main.tf              # GKE cluster module
├── providers.tf         # Provider configs (google, kubernetes, helm)
├── components.tf        # Helm releases (cert-manager, external-dns, traefik)
├── load_balancer.tf     # Global TCP Proxy LB with NEG backends
├── variables.tf         # Input variables
├── outputs.tf           # Output values
├── terraform.tfvars     # Variable values (do not commit secrets)
└── values/
    ├── cert-manager.yaml    # cert-manager Helm values
    ├── external-dns.yaml    # ExternalDNS Helm values (OVH provider)
    └── traefik.yaml         # Traefik Helm values (ClusterIP + NEG annotations)
``` 
