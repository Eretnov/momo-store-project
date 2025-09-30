
module "yandex_cloud_cluster" {
  source  = "./modules/tf-yc-cluster"
}

output "kubeconfig" {
  value     = module.yandex_cloud_cluster.kubeconfig
  sensitive = true
}

output "kubeconfig_base64" {
  value     = module.yandex_cloud_cluster.kubeconfig_base64
  sensitive = true
}

output "cert_manager_status" {
  value     = module.yandex_cloud_cluster.cert_manager_status
}

output "ingress_nginx_status" {
  value     = module.yandex_cloud_cluster.ingress_nginx_status
}

output "load_balancer_ip" {
  value     = module.yandex_cloud_cluster.load_balancer_ip
}
