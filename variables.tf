variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "cluster_name" {
  description = "GKE cluster name."
  type        = string
  default     = "nessim-youssef-custom-dns-gke-cluster"
}

variable "region" {
  description = "The region to host the cluster in"
  default     = "us-central1"
}

variable "network" {
  description = "The VPC network created to host the cluster in"
  default     = "nessim-youssef-custom-dns-gke-vpc"
}

variable "subnetwork" {
  description = "The subnetwork created to host the cluster in"
  default     = "gke-subnet"
}

variable "ip_range_pods_name" {
  description = "The secondary ip range to use for pods"
  default     = "ip-range-pods"
}

variable "ip_range_services_name" {
  description = "The secondary ip range to use for services"
  default     = "ip-range-svc"
}

variable "kubernetes_version" {
  description = "The Kubernetes version of the masters. If set to 'latest' it will pull latest available version in the selected region."
  type        = string
  default     = "latest"
}

variable "enable_private_endpoint" {
  description = "Whether the GKE API server has a private endpoint only."
  type        = bool
  default     = false
}

variable "enable_private_nodes" {
  description = "Whether nodes have internal IPs only."
  type        = bool
  default     = false
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for the master network (required for private clusters)."
  type        = string
  default     = "172.16.0.0/28"
}

variable "node_pool_name" {
  description = "Node pool name."
  type        = string
  default     = "default-pool"
}

variable "node_pool_machine_type" {
  description = "Machine type for the node pool."
  type        = string
  default     = "e2-standard-4"
}

variable "node_pool_image_type" {
  description = "Node image type (e.g., COS_CONTAINERD, UBUNTU_CONTAINERD)."
  type        = string
  default     = "COS_CONTAINERD"
}

variable "node_pool_node_count" {
  description = "Initial node count for the node pool."
  type        = number
  default     = 1
}

variable "node_pool_min_count" {
  description = "Autoscaling minimum node count."
  type        = number
  default     = 1
}

variable "node_pool_max_count" {
  description = "Autoscaling maximum node count."
  type        = number
  default     = 3
}

variable "node_pool_disk_size_gb" {
  description = "Boot disk size in GB."
  type        = number
  default     = 100
}

variable "ip_range_pods" {
  description = "Secondary range name for GKE Pods."
  type        = string
  default     = "gke-pods-range"
}

variable "ip_range_services" {
  description = "Secondary range name for GKE Services."
  type        = string
}

variable "deletion_protection" {
  description = "Whether to enable deletion protection on the cluster."
  type        = bool
  default     = false
}

# ── DNS (OVH) ─────────────────────────────────

variable "domain" {
  description = "Domain name managed by external-dns."
  type        = string
}

variable "ovh_application_key" {
  description = "OVH API application key."
  type        = string
  sensitive   = true
}

variable "ovh_application_secret" {
  description = "OVH API application secret."
  type        = string
  sensitive   = true
}

variable "ovh_consumer_key" {
  description = "OVH API consumer key."
  type        = string
  sensitive   = true
}

# ── Load Balancer ─────────────────────────────

variable "lb_timeout_sec" {
  description = "Backend service timeout in seconds."
  type        = number
  default     = 30
}

variable "lb_max_connections_per_endpoint" {
  description = "Max connections per NEG endpoint before traffic is sent elsewhere."
  type        = number
  default     = 100
}

variable "lb_health_check_interval" {
  description = "Health check interval in seconds."
  type        = number
  default     = 10
}
