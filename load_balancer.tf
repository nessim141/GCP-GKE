# Global External TCP Proxy Load Balancer for Traefik (NEG-based)
# Traffic flow: Client → GCP TCP Proxy LB → Pod IP:Port (via NEG)

locals {
  traefik_neg_names = {
    web       = "${var.cluster_name}-traefik-web-neg"
    websecure = "${var.cluster_name}-traefik-websecure-neg"
  }

  traefik_ports = {
    web       = "80"
    websecure = "443"
  }

  node_zones = toset(data.google_container_cluster.gke.node_locations)
}

# ──────────────────────────────────────────────
# Wait for the GKE NEG controller to create NEGs
# ──────────────────────────────────────────────
resource "time_sleep" "wait_for_neg" {
  create_duration = "90s"
  depends_on      = [helm_release.traefik]
}

# ──────────────────────────────────────────────
# NEG data sources (created by GKE NEG controller)
# ──────────────────────────────────────────────
data "google_compute_network_endpoint_group" "traefik" {
  for_each = {
    for pair in setproduct(keys(local.traefik_neg_names), tolist(local.node_zones)) :
    "${pair[0]}-${pair[1]}" => {
      key  = pair[0]
      zone = pair[1]
    }
  }

  name    = local.traefik_neg_names[each.value.key]
  zone    = each.value.zone
  project = var.project_id

  depends_on = [time_sleep.wait_for_neg]
}

# ──────────────────────────────────────────────
# Static IP
# ──────────────────────────────────────────────
resource "google_compute_global_address" "traefik" {
  name    = "${var.cluster_name}-traefik-lb"
  project = var.project_id
}

# ──────────────────────────────────────────────
# Health check (Traefik /ping on pod port 9000)
# ──────────────────────────────────────────────
resource "google_compute_health_check" "traefik" {
  name    = "${var.cluster_name}-traefik-hc"
  project = var.project_id

  http_health_check {
    port         = 9000
    request_path = "/ping"
  }

  check_interval_sec  = var.lb_health_check_interval
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3
}

# Allow GCP health-check probes to reach pods
resource "google_compute_firewall" "traefik_health_check" {
  name    = "${var.cluster_name}-traefik-allow-hc"
  project = var.project_id
  network = module.gcp-network.network_name

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "9000"]
  }

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["owner-nessim-youssef"]
}

# ──────────────────────────────────────────────
# Backend services
# ──────────────────────────────────────────────
resource "google_compute_backend_service" "traefik" {
  for_each = local.traefik_ports

  name    = "${var.cluster_name}-traefik-${each.key}"
  project = var.project_id

  load_balancing_scheme = "EXTERNAL_MANAGED"
  protocol              = "TCP"
  timeout_sec           = var.lb_timeout_sec

  dynamic "backend" {
    for_each = local.node_zones
    content {
      group                        = data.google_compute_network_endpoint_group.traefik["${each.key}-${backend.value}"].id
      balancing_mode               = "CONNECTION"
      max_connections_per_endpoint = var.lb_max_connections_per_endpoint
    }
  }

  health_checks = [google_compute_health_check.traefik.id]
}

# ──────────────────────────────────────────────
# TCP proxies
# ──────────────────────────────────────────────
resource "google_compute_target_tcp_proxy" "traefik" {
  for_each = local.traefik_ports

  name            = "${var.cluster_name}-traefik-${each.key}-proxy"
  project         = var.project_id
  backend_service = google_compute_backend_service.traefik[each.key].id
}

# ──────────────────────────────────────────────
# Forwarding rules (share the same static IP)
# ──────────────────────────────────────────────
resource "google_compute_global_forwarding_rule" "traefik" {
  for_each = local.traefik_ports

  name                  = "${var.cluster_name}-traefik-${each.key}-fr"
  project               = var.project_id
  target                = google_compute_target_tcp_proxy.traefik[each.key].id
  ip_address            = google_compute_global_address.traefik.address
  port_range            = each.value
  load_balancing_scheme = "EXTERNAL_MANAGED"
}

