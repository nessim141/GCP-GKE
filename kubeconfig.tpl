apiVersion: v1
kind: Config
clusters:
- name: ${cluster_name}
  cluster:
    server: https://${endpoint}
    certificate-authority-data: ${ca_certificate}
contexts:
- name: ${cluster_name}
  context:
    cluster: ${cluster_name}
    user: ${cluster_name}
current-context: ${cluster_name}
users:
- name: ${cluster_name}
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: gcloud
      args:
      - container
      - clusters
      - get-credentials
      - ${cluster_name}
      - --project
      - ${project_id}
      - --region
      - ${location}
      installHint: Install gcloud SDK to authenticate to GKE.
