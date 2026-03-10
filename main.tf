module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google"
  version = "44.0.0"

  project_id = var.project_id
  name       = var.cluster_name
  region     = var.region
  network    = var.network
  subnetwork = var.subnetwork

  ip_range_pods     = var.ip_range_pods
  ip_range_services = var.ip_range_services

  deletion_protection = var.deletion_protection

  # API server access control
  enable_private_endpoint = var.enable_private_endpoint
  enable_private_nodes    = var.enable_private_nodes
  master_ipv4_cidr_block  = var.master_ipv4_cidr_block

  # Node pool control
  node_pools = [
    {
      name         = var.node_pool_name
      machine_type = var.node_pool_machine_type
      node_count   = var.node_pool_node_count
      min_count    = var.node_pool_min_count
      max_count    = var.node_pool_max_count
      disk_size_gb = var.node_pool_disk_size_gb
      image_type   = var.node_pool_image_type
    }
  ]
}


