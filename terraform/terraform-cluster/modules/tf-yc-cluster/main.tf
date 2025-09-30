resource "yandex_kubernetes_cluster" "k8s_cluster" {
 name        = var.cluster_name
 description = "K8s Cluster created via Terraform"
 network_id = yandex_vpc_network.k8s-network.id
 master {
   version = var.k8s_version
   zonal {
     zone      = yandex_vpc_subnet.k8s-subnet.zone
     subnet_id = yandex_vpc_subnet.k8s-subnet.id
   }
   public_ip = true
 }
 service_account_id      = yandex_iam_service_account.ae-service-k8s.id
 node_service_account_id = yandex_iam_service_account.ae-service-k8s.id
   depends_on = [
     yandex_resourcemanager_folder_iam_binding.editor,
     yandex_resourcemanager_folder_iam_binding.images-puller
   ]
}

resource "yandex_vpc_network" "k8s-network" { 
  name = "k8s-network" 
}

resource "yandex_vpc_subnet" "k8s-subnet" {
 name = "k8s-subnet"
 v4_cidr_blocks = [var.v4_cidr_blocks]
 zone           = var.zone
 network_id     = yandex_vpc_network.k8s-network.id
}

resource "yandex_iam_service_account" "ae-service-k8s" {
 name        = "ae-service-k8s"
 description = "Service account for manage kubernetes"
}

resource "yandex_resourcemanager_folder_iam_binding" "editor" {
 folder_id = var.folder_id
 role      = "editor"
 members   = [
   "serviceAccount:${yandex_iam_service_account.ae-service-k8s.id}"
 ]
}

resource "yandex_resourcemanager_folder_iam_binding" "images-puller" {
 folder_id = var.folder_id
 role      = "container-registry.images.puller"
 members   = [
   "serviceAccount:${yandex_iam_service_account.ae-service-k8s.id}"
 ]
}

resource "yandex_kubernetes_node_group" "k8s-node-group" {
  cluster_id  = "${yandex_kubernetes_cluster.k8s_cluster.id}"
  name        = "k8s-node-group"
  version     = var.k8s_version

  instance_template {
    platform_id = var.platform_id

    network_interface {
      nat                = true
      subnet_ids         = ["${yandex_vpc_subnet.k8s-subnet.id}"]
    }

    resources {
      memory = var.node_memory
      cores  = var.node_cores
      core_fraction = var.node_core_fraction
    }

    boot_disk {
      type = var.boot_disk_type
      size = var.boot_disk_size
    }
  }

  scale_policy {
    fixed_scale {
      size = var.nodes_count
    }
  }

  allocation_policy {
    location {
      zone = var.zone
    }
  }
}

data "yandex_kubernetes_cluster" "cluster_data" {
  cluster_id = yandex_kubernetes_cluster.k8s_cluster.id

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

provider "kubernetes" {
  host  = data.yandex_kubernetes_cluster.cluster_data.master[0].external_v4_endpoint
  token = data.yandex_client_config.client.iam_token
  
  cluster_ca_certificate = data.yandex_kubernetes_cluster.cluster_data.master[0].cluster_ca_certificate
}

provider "helm" {
  kubernetes {
    host  = data.yandex_kubernetes_cluster.cluster_data.master[0].external_v4_endpoint
    token = data.yandex_client_config.client.iam_token
    cluster_ca_certificate = data.yandex_kubernetes_cluster.cluster_data.master[0].cluster_ca_certificate
  }
}

data "yandex_client_config" "client" {}

resource "kubernetes_namespace" "cert_manager" {
  metadata {
    name = "cert-manager"
    labels = {
      "app.kubernetes.io/name" = "cert-manager"
    }
  }

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

resource "helm_release" "cert_manager" {
  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  version    = "v1.18.2"
  namespace  = kubernetes_namespace.cert_manager.metadata[0].name
  create_namespace = false

  set {
    name  = "installCRDs"
    value = "true"
  }

  set {
    name  = "serviceAccount.create"
    value = "true"
  }

  set {
    name  = "serviceAccount.name"
    value = "cert-manager"
  }

  depends_on = [
    yandex_kubernetes_node_group.k8s-node-group,
    kubernetes_namespace.cert_manager
  ]
}

resource "kubernetes_namespace" "ingress-nginx" {
  metadata {
    name = "ingress-nginx"
    labels = {
      "app.kubernetes.io/name" = "ingress-nginx"
    }
  }

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

resource "helm_release" "ingress_nginx" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  version    = "4.2.5"
  namespace  = "ingress-nginx"
  force_update = true

  set {
    name  = "controller.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "controller.service.externalTrafficPolicy"
    value = "Local"
  }

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

data "kubernetes_service" "ingress_nginx_controller" {
  metadata {
    name      = "ingress-nginx-controller"
    namespace = "ingress-nginx"
  }

  depends_on = [helm_release.ingress_nginx]
}

resource "kubernetes_namespace" "gitlab_ci" {
  metadata {
    name = "gitlab-ci"
    labels = {
      "app.kubernetes.io/name" = "gitlab-ci"
    }
  }

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

resource "kubernetes_namespace" "momo_store" {
  metadata {
    name = "momo-store"
    labels = {
      "app.kubernetes.io/name" = "momo-store"
    }
  }

  depends_on = [yandex_kubernetes_cluster.k8s_cluster]
}

resource "kubernetes_service_account" "gitlab_ci" {
  metadata {
    name      = "gitlab-ci-sa"
    namespace = kubernetes_namespace.gitlab_ci.metadata[0].name
  }

  automount_service_account_token = true

  depends_on = [kubernetes_namespace.gitlab_ci]
}

resource "kubernetes_cluster_role_binding" "gitlab_ci_cluster_admin" {
  metadata {
    name = "gitlab-ci-cluster-admin"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "cluster-admin"
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.gitlab_ci.metadata[0].name
    namespace = kubernetes_namespace.gitlab_ci.metadata[0].name
  }
}

resource "kubernetes_secret_v1" "gitlab_ci_token" {
  metadata {
    name = "gitlab-ci-token"
    namespace = kubernetes_namespace.gitlab_ci.metadata[0].name
    annotations = {
      "kubernetes.io/service-account.name" = kubernetes_service_account.gitlab_ci.metadata[0].name
    }
  }
  type = "kubernetes.io/service-account-token"

  depends_on = [kubernetes_service_account.gitlab_ci]
}

data "kubernetes_secret_v1" "gitlab_ci_token_data" {
  metadata {
    name = kubernetes_secret_v1.gitlab_ci_token.metadata[0].name
    namespace = kubernetes_namespace.gitlab_ci.metadata[0].name
  }

  depends_on = [kubernetes_secret_v1.gitlab_ci_token]
}
