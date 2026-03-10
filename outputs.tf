output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.name
}

output "endpoint" {
  description = "Kubernetes API server endpoint."
  value       = module.gke.endpoint
}

output "ca_certificate" {
  description = "Cluster CA certificate."
  value       = module.gke.ca_certificate
  sensitive   = true
}

output "location" {
  description = "Cluster location (region or zone)."
  value       = module.gke.location
}

output "kubeconfig_path" {
  description = "Path to the generated kubeconfig file."
  value       = local_file.kubeconfig.filename
}

output "load_balancer_ip" {
  description = "Traefik load balancer IP address."
  value       = google_compute_global_address.traefik.address
}
