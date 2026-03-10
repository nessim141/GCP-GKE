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
		file("${path.module}/values/external-dns.yaml")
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
			web_nodeport       = var.traefik_web_nodeport
			websecure_nodeport = var.traefik_websecure_nodeport
			ping_nodeport      = var.traefik_ping_nodeport
		})
	]
}
