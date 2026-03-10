resource "local_file" "kubeconfig" {
  filename = "${path.module}/kubeconfig"
  content = templatefile("${path.module}/kubeconfig.tpl", {
    cluster_name    = module.gke.name
    endpoint        = module.gke.endpoint
    ca_certificate  = module.gke.ca_certificate
    project_id      = var.project_id
    location        = module.gke.location
  })
}