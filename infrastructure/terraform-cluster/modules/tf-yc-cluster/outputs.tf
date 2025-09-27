output "cert_manager_status" {
  value = helm_release.cert_manager.status
  description = "Status of cert-manager installation"
}

output "ingress_nginx_status" {
  description = "Status of ingress-nginx installation"
  value       = helm_release.ingress_nginx.status
}

output "load_balancer_ip" {
  description = "External IP Load Balancer for ingress-nginx"
  value       = try(data.kubernetes_service.ingress_nginx_controller.status[0].load_balancer[0].ingress[0].ip, "Еще не назначен")
}

output "kubeconfig_base64" {
  description = "Kubeconfig for GitLab"
  value = base64encode(<<EOT
apiVersion: v1
kind: Config
clusters:
- name: ${data.yandex_kubernetes_cluster.cluster_data.name}
  cluster:
    server: ${data.yandex_kubernetes_cluster.cluster_data.master[0].external_v4_endpoint}
    certificate-authority-data: ${base64encode(data.yandex_kubernetes_cluster.cluster_data.master[0].cluster_ca_certificate)}
users:
- name: gitlab-ci-user
  user:
    token: ${nonsensitive(data.kubernetes_secret_v1.gitlab_ci_token_data.data.token)}
contexts:
- name: momo-store-context
  context:
    cluster: ${data.yandex_kubernetes_cluster.cluster_data.name}
    user: gitlab-ci-user
    namespace: ${kubernetes_namespace.momo_store.metadata[0].name}
current-context: momo-store-context
EOT
  )
  sensitive = true
}

output "kubeconfig" {
  description = "Kubeconfig for Localhost"
  value = <<-EOT
    apiVersion: v1
    kind: Config
    clusters:
    - name: ${data.yandex_kubernetes_cluster.cluster_data.name}
      cluster:
        server: ${data.yandex_kubernetes_cluster.cluster_data.master[0].external_v4_endpoint}
        certificate-authority-data: ${base64encode(data.yandex_kubernetes_cluster.cluster_data.master[0].cluster_ca_certificate)}
    users:
    - name: gitlab-ci-user
      user:
        token: ${nonsensitive(data.kubernetes_secret_v1.gitlab_ci_token_data.data.token)}
    contexts:
    - name: momo-store-context
      context:
        cluster: ${data.yandex_kubernetes_cluster.cluster_data.name}
        user: gitlab-ci-user
        namespace: ${kubernetes_namespace.momo_store.metadata[0].name}
    current-context: momo-store-context
  EOT
  sensitive = true
}
