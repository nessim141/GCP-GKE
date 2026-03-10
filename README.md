# GCP-GKE

A production-ready **GKE Standard Cluster** (managed nodes) on Google Cloud Platform, pre-configured with:

- [ExternalDNS](https://github.com/kubernetes-sigs/external-dns) – automatic DNS record management
- [cert-manager](https://cert-manager.io/) – automated TLS certificate provisioning
- [Traefik](https://traefik.io/) – modern reverse proxy and ingress controller

---

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Prerequisites](#prerequisites)
4. [Components](#components)
   - [ExternalDNS](#externaldns)
   - [cert-manager](#cert-manager)
   - [Traefik](#traefik)
5. [Getting Started](#getting-started)
   - [1. Provision the GKE Cluster](#1-provision-the-gke-cluster)
   - [2. Configure kubectl](#2-configure-kubectl)
   - [3. Install ExternalDNS](#3-install-externaldns)
   - [4. Install cert-manager](#4-install-cert-manager)
   - [5. Install Traefik](#5-install-traefik)
6. [Configuration](#configuration)
   - [ExternalDNS Configuration](#externaldns-configuration)
   - [cert-manager Configuration](#cert-manager-configuration)
   - [Traefik Configuration](#traefik-configuration)
7. [Usage](#usage)
   - [Deploying an Application with TLS](#deploying-an-application-with-tls)
8. [Troubleshooting](#troubleshooting)
9. [Contributing](#contributing)

---

## Overview

This repository provides the configuration and manifests for a **GKE Standard Cluster** that automates the full lifecycle of ingress traffic management:

| Concern              | Tool          |
|----------------------|---------------|
| Ingress / Routing    | Traefik       |
| TLS Certificates     | cert-manager  |
| DNS Record Creation  | ExternalDNS   |

When a new `Ingress` or `IngressRoute` resource is created, the three components work together to:

1. **Traefik** receives and routes HTTPS traffic to the correct backend service.
2. **cert-manager** automatically requests and renews a TLS certificate from Let's Encrypt (or another ACME issuer).
3. **ExternalDNS** creates (or updates) the corresponding DNS record in your cloud DNS provider.

---

## Architecture

```
Internet
   │
   ▼
Cloud Load Balancer (GCP)
   │
   ▼
Traefik Ingress Controller  ──▶  Backend Services (Pods)
   │
   ├── cert-manager  ──▶  Let's Encrypt / ACME (TLS)
   │
   └── ExternalDNS   ──▶  Cloud DNS / Route53 (DNS records)
```

The GKE Standard Cluster uses **managed node pools**, meaning Google manages the underlying virtual machines (patching, upgrades, autoscaling).

---

## Prerequisites

Before you begin, ensure you have the following installed and configured:

| Tool                | Version  | Purpose                          |
|---------------------|----------|----------------------------------|
| `gcloud` CLI        | ≥ 450.0  | Interact with GCP                |
| `kubectl`           | ≥ 1.28   | Manage Kubernetes resources      |
| `helm`              | ≥ 3.12   | Install Kubernetes packages      |
| Terraform (optional)| ≥ 1.6    | Infrastructure-as-Code provisioning |

You also need:

- A **GCP project** with billing enabled.
- **Owner** or **Editor** IAM permissions on the GCP project.
- A **domain name** managed by a DNS provider supported by ExternalDNS (e.g., Cloud DNS, Route 53, Cloudflare).

---

## Components

### ExternalDNS

[ExternalDNS](https://github.com/kubernetes-sigs/external-dns) watches Kubernetes `Ingress` and `Service` resources and automatically creates, updates, and deletes DNS records in your configured DNS provider.

**Key features used in this project:**
- Integration with **Google Cloud DNS**
- Annotation-based DNS record control (`external-dns.alpha.kubernetes.io/hostname`)
- Automatic cleanup of stale DNS records

### cert-manager

[cert-manager](https://cert-manager.io/) is a Kubernetes add-on that automates the management and issuance of TLS certificates from various sources, including:

- **Let's Encrypt** (ACME HTTP-01 and DNS-01 challenges)
- Self-signed certificates
- Custom CA certificates

**Key features used in this project:**
- `ClusterIssuer` configured for Let's Encrypt staging and production
- Automatic certificate renewal (30 days before expiry)
- Integration with Traefik via `IngressRoute` TLS configuration

### Traefik

[Traefik](https://traefik.io/) is a modern HTTP reverse proxy and load balancer that integrates natively with Kubernetes.

**Key features used in this project:**
- Kubernetes `IngressRoute` CRDs for advanced routing
- Automatic TLS termination using cert-manager certificates
- Middleware support (rate limiting, authentication, redirects)
- Dashboard for observability

---

## Getting Started

### 1. Provision the GKE Cluster

```bash
gcloud container clusters create my-gke-cluster \
  --project=YOUR_PROJECT_ID \
  --region=us-central1 \
  --num-nodes=3 \
  --machine-type=e2-standard-2 \
  --release-channel=regular \
  --workload-pool=YOUR_PROJECT_ID.svc.id.goog
```

> **Note:** Workload Identity (`--workload-pool`) is required for ExternalDNS to authenticate with Cloud DNS without static service account keys.

### 2. Configure kubectl

```bash
gcloud container clusters get-credentials my-gke-cluster \
  --region=us-central1 \
  --project=YOUR_PROJECT_ID
```

Verify the connection:

```bash
kubectl get nodes
```

### 3. Install ExternalDNS

#### Create a GCP Service Account with Cloud DNS permissions

```bash
# Create the GCP service account
gcloud iam service-accounts create external-dns \
  --project=YOUR_PROJECT_ID \
  --display-name="ExternalDNS Service Account"

# Grant DNS Admin role
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:external-dns@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/dns.admin"

# Bind the GCP service account to the Kubernetes service account (Workload Identity)
gcloud iam service-accounts add-iam-policy-binding \
  external-dns@YOUR_PROJECT_ID.iam.gserviceaccount.com \
  --role="roles/iam.workloadIdentityUser" \
  --member="serviceAccount:YOUR_PROJECT_ID.svc.id.goog[external-dns/external-dns]"
```

#### Deploy ExternalDNS via Helm

```bash
helm repo add external-dns https://kubernetes-sigs.github.io/external-dns/
helm repo update

helm upgrade --install external-dns external-dns/external-dns \
  --namespace external-dns \
  --create-namespace \
  --set provider=google \
  --set google.project=YOUR_PROJECT_ID \
  --set serviceAccount.annotations."iam\.gke\.io/gcp-service-account"=external-dns@YOUR_PROJECT_ID.iam.gserviceaccount.com
```

### 4. Install cert-manager

```bash
helm repo add jetstack https://charts.jetstack.io
helm repo update

helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --set installCRDs=true
```

#### Create a ClusterIssuer for Let's Encrypt

```yaml
# cluster-issuer.yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
      - http01:
          ingress:
            class: traefik
```

```bash
kubectl apply -f cluster-issuer.yaml
```

### 5. Install Traefik

```bash
helm repo add traefik https://traefik.github.io/charts
helm repo update

helm upgrade --install traefik traefik/traefik \
  --namespace traefik \
  --create-namespace \
  --set service.type=LoadBalancer
```

Verify the Traefik LoadBalancer has an external IP:

```bash
kubectl get svc -n traefik
```

---

## Configuration

### ExternalDNS Configuration

ExternalDNS can be controlled with annotations on `Ingress` or `Service` resources:

| Annotation                                      | Description                        | Example                     |
|-------------------------------------------------|------------------------------------|-----------------------------|
| `external-dns.alpha.kubernetes.io/hostname`     | DNS hostname to register           | `app.example.com`           |
| `external-dns.alpha.kubernetes.io/ttl`          | TTL for the DNS record (seconds)   | `300`                       |

### cert-manager Configuration

Certificates are requested by adding annotations to `Ingress` resources or by creating `Certificate` objects directly:

```yaml
# Using Ingress annotation
annotations:
  cert-manager.io/cluster-issuer: "letsencrypt-prod"
```

Or create a `Certificate` resource explicitly:

```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: my-app-tls
  namespace: default
spec:
  secretName: my-app-tls-secret
  issuerRef:
    name: letsencrypt-prod
    kind: ClusterIssuer
  dnsNames:
    - app.example.com
```

### Traefik Configuration

Traefik supports standard Kubernetes `Ingress` as well as its own `IngressRoute` CRD.

**Standard Ingress example:**

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-app
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    external-dns.alpha.kubernetes.io/hostname: "app.example.com"
spec:
  ingressClassName: traefik
  tls:
    - hosts:
        - app.example.com
      secretName: my-app-tls
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-app-service
                port:
                  number: 80
```

**Traefik IngressRoute example (advanced routing):**

```yaml
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: my-app
spec:
  entryPoints:
    - websecure
  routes:
    - match: Host(`app.example.com`)
      kind: Rule
      services:
        - name: my-app-service
          port: 80
  tls:
    secretName: my-app-tls
```

---

## Usage

### Deploying an Application with TLS

The following example deploys a simple web application with automatic DNS registration and TLS:

```bash
# 1. Deploy your application
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
        - name: my-app
          image: nginx:stable
          ports:
            - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: my-app-service
spec:
  selector:
    app: my-app
  ports:
    - port: 80
      targetPort: 80
EOF

# 2. Create an Ingress to trigger ExternalDNS and cert-manager
kubectl apply -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-app
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    external-dns.alpha.kubernetes.io/hostname: "app.example.com"
spec:
  ingressClassName: traefik
  tls:
    - hosts:
        - app.example.com
      secretName: my-app-tls
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-app-service
                port:
                  number: 80
EOF
```

After a few minutes:
- ExternalDNS will create an `A` record for `app.example.com` pointing to the Traefik LoadBalancer IP.
- cert-manager will obtain a Let's Encrypt TLS certificate and store it in the `my-app-tls` secret.
- Traefik will serve HTTPS traffic for `app.example.com`.

---

## Troubleshooting

### ExternalDNS is not creating DNS records

```bash
# Check ExternalDNS logs
kubectl logs -n external-dns -l app.kubernetes.io/name=external-dns

# Verify the DNS provider configuration
kubectl describe deployment -n external-dns external-dns
```

Common causes:
- Incorrect GCP project ID in Helm values.
- Missing Workload Identity annotation on the Kubernetes service account.
- The domain zone is not managed in Cloud DNS.

---

### cert-manager is not issuing certificates

```bash
# Check Certificate status
kubectl describe certificate my-app-tls

# Check CertificateRequest and Order objects
kubectl get certificaterequest,order,challenge

# Check cert-manager logs
kubectl logs -n cert-manager -l app=cert-manager
```

Common causes:
- ACME challenge not reachable (firewall rules blocking HTTP-01 challenge on port 80).
- Incorrect `ClusterIssuer` name in the annotation.
- Rate limiting from Let's Encrypt (use the staging issuer for testing).

**Let's Encrypt staging issuer** (for testing, avoids rate limits):

```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-staging
spec:
  acme:
    server: https://acme-staging-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-staging
    solvers:
      - http01:
          ingress:
            class: traefik
```

---

### Traefik is not routing traffic

```bash
# Check Traefik pod status
kubectl get pods -n traefik

# Check Traefik logs
kubectl logs -n traefik -l app.kubernetes.io/name=traefik

# Verify the LoadBalancer external IP is assigned
kubectl get svc -n traefik
```

Common causes:
- The GKE cluster does not have sufficient quota for a new external IP address.
- The `ingressClassName` in the `Ingress` manifest does not match Traefik's class (`traefik`).
- Firewall rules on GCP blocking traffic on ports 80/443.

---

## Contributing

1. Fork the repository.
2. Create a feature branch: `git checkout -b feature/my-change`
3. Commit your changes: `git commit -m "feat: add my change"`
4. Push the branch: `git push origin feature/my-change`
5. Open a Pull Request against `main`.

Please follow the [Conventional Commits](https://www.conventionalcommits.org/) specification for commit messages.
