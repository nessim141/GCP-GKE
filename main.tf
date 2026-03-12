module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version = "44.0.0"

  project_id         = var.project_id
  name               = var.cluster_name
  region             = var.region
  network            = module.gcp-network.network_name
  subnetwork         = module.gcp-network.subnets_names[0]
  kubernetes_version = var.kubernetes_version

  ip_range_pods     = var.ip_range_pods_name
  ip_range_services = var.ip_range_services_name

  deletion_protection = var.deletion_protection

  # Private cluster settings
  enable_private_endpoint = var.enable_private_endpoint
  enable_private_nodes    = var.enable_private_nodes
  master_ipv4_cidr_block  = var.master_ipv4_cidr_block

  # Node pool control
  node_pools = [
    {
      name         = "custom-dns-nessim-youssef-node-pool"
      description  = "Node pool for custom DNS GKE cluster"
      machine_type = var.node_pool_machine_type
      node_count   = var.node_pool_node_count
      min_count    = var.node_pool_min_count
      max_count    = var.node_pool_max_count
      disk_size_gb = var.node_pool_disk_size_gb
      image_type   = var.node_pool_image_type
      auto_repair  = true
      auto_upgrade = true

    }
  ]

  node_pools_tags = {
    all                                 = ["owner-nessim-youssef", "env-development"]
    custom-dns-nessim-youssef-node-pool = ["dns"]
  }

  node_pools_labels = {
    all = { env = "dev" }
    custom-dns-nessim-youssef-node-pool = {
      app = "dns"
    }
  }

  node_pools_taints = {
    all = []
  }
}


