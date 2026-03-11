resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "v1.17.0"
  namespace        = "cert-manager"
  create_namespace = true

  values = [
    file("${path.module}/values/cert-manager.yaml")
  ]
}

resource "helm_release" "external_dns" {
  name             = "external-dns"
  repository       = "https://kubernetes-sigs.github.io/external-dns/"
  chart            = "external-dns"
  version          = "1.15.2"
  namespace        = "external-dns"
  create_namespace = true

  values = [
    templatefile("${path.module}/values/external-dns.yaml", {
      ovh_application_key    = var.ovh_application_key
      ovh_application_secret = var.ovh_application_secret
      ovh_consumer_key       = var.ovh_consumer_key
      domain                 = var.domain
    })
  ]
}

resource "helm_release" "traefik" {
  name             = "traefik"
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  version          = "34.4.0"
  namespace        = "traefik"
  create_namespace = true

  values = [
    templatefile("${path.module}/values/traefik.yaml", {
      neg_web       = "${var.cluster_name}-traefik-web-neg"
      neg_websecure = "${var.cluster_name}-traefik-websecure-neg"
    })
  ]
}
