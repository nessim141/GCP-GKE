module "gke_auth" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/auth"
  version = "44.0.0"

  project_id   = var.project_id
  location     = module.gke.location
  cluster_name = module.gke.name
}

resource "local_file" "kubeconfig" {
  content  = module.gke_auth.kubeconfig_raw
  filename = pathexpand("~/.kube/config")
}

output "kubeconfig_path" {
  description = "Path to the kubeconfig file."
  value       = local_file.kubeconfig.filename
}

output "kubeconfig" {
  description = "Kubeconfig content for accessing the GKE cluster."
  value       = module.gke_auth.kubeconfig_raw
  sensitive   = true

}