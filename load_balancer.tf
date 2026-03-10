# Global External TCP Proxy Load Balancer for Traefik
# Traffic flow: Client → GCP TCP Proxy LB → Node private IP:NodePort → Traefik pods

locals {
  instance_group_urls = flatten([
    for np in data.google_container_cluster.gke.node_pool :
    [for ig in np.instance_group_urls : ig]
  ])

  traefik_ports = {
    web       = { port = "80",  nodeport = var.traefik_web_nodeport }
    websecure = { port = "443", nodeport = var.traefik_websecure_nodeport }
  }
}

# ──────────────────────────────────────────────
# Instance group data + named ports
# ──────────────────────────────────────────────
data "google_compute_instance_group" "node_pool" {
  count     = length(local.instance_group_urls)
  self_link = local.instance_group_urls[count.index]
}

resource "google_compute_instance_group_named_port" "traefik" {
  for_each = {
    for pair in setproduct(keys(local.traefik_ports), range(length(local.instance_group_urls))) :
    "${pair[0]}-${pair[1]}" => {
      key   = pair[0]
      group = local.instance_group_urls[pair[1]]
      port  = local.traefik_ports[pair[0]].nodeport
    }
  }

  group = each.value.group
  name  = "traefik-${each.value.key}"
  port  = each.value.port
}

# ──────────────────────────────────────────────
# Static IP
# ──────────────────────────────────────────────
resource "google_compute_global_address" "traefik" {
  name    = "${var.cluster_name}-traefik-lb"
  project = var.project_id
}

# ──────────────────────────────────────────────
# Health check (Traefik /ping via NodePort)
# ──────────────────────────────────────────────
resource "google_compute_health_check" "traefik" {
  name    = "${var.cluster_name}-traefik-hc"
  project = var.project_id

  http_health_check {
    port         = var.traefik_ping_nodeport
    request_path = "/ping"
  }

  check_interval_sec  = var.lb_health_check_interval
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3
}

# Allow GCP health-check probes to reach nodes
resource "google_compute_firewall" "traefik_health_check" {
  name    = "${var.cluster_name}-traefik-allow-hc"
  project = var.project_id
  network = var.network

  allow {
    protocol = "tcp"
    ports    = [tostring(var.traefik_web_nodeport), tostring(var.traefik_websecure_nodeport), tostring(var.traefik_ping_nodeport)]
  }

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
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
  port_name             = "traefik-${each.key}"
  timeout_sec           = var.lb_timeout_sec
  locality_lb_policy    = "ROUND_ROBIN"

  dynamic "backend" {
    for_each = data.google_compute_instance_group.node_pool
    content {
      group                 = backend.value.id
      balancing_mode        = "UTILIZATION"
      max_utilization       = var.lb_max_utilization
      max_rate_per_instance = var.lb_max_rate_per_instance
      capacity_scaler       = var.lb_capacity_scaler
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
  port_range            = each.value.port
  load_balancing_scheme = "EXTERNAL_MANAGED"
}

