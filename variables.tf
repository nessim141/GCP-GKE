variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "cluster_name" {
  description = "GKE cluster name."
  type        = string
}

variable "region" {
  description = "GKE region or zone."
  type        = string
}

variable "network" {
  description = "VPC network name."
  type        = string
}

variable "subnetwork" {
  description = "VPC subnetwork name."
  type        = string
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

# ── Traefik NodePorts ─────────────────────────

variable "traefik_web_nodeport" {
  description = "NodePort for Traefik HTTP (80)."
  type        = number
  default     = 30080
}

variable "traefik_websecure_nodeport" {
  description = "NodePort for Traefik HTTPS (443)."
  type        = number
  default     = 30443
}

variable "traefik_ping_nodeport" {
  description = "NodePort for Traefik health check ping (9000)."
  type        = number
  default     = 30900
}

# ── Load Balancer ─────────────────────────────

variable "lb_timeout_sec" {
  description = "Backend service timeout in seconds."
  type        = number
  default     = 30
}

variable "lb_max_utilization" {
  description = "Max utilization per instance (0.0–1.0) before traffic is sent elsewhere."
  type        = number
  default     = 0.8
}

variable "lb_max_rate_per_instance" {
  description = "Max requests per second per instance."
  type        = number
  default     = 500
}

variable "lb_capacity_scaler" {
  description = "Fraction of backend capacity to use (0.0–1.0)."
  type        = number
  default     = 1.0
}

variable "lb_health_check_interval" {
  description = "Health check interval in seconds."
  type        = number
  default     = 10
}
