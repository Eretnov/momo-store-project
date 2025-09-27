variable "cluster_name" {
  type        = string
  default     = "ae-cluster-k8s"
}

variable "cloud_id" {
  type        = string
  default     = "b1gcah18pnerj797gmi2"
}

variable "folder_id" {
  type        = string
  default     = "b1gkd87v6stshknki6ko"
}

variable "zone" {
  type        = string
  default     = "ru-central1-a"
}

variable "v4_cidr_blocks" {
  type        = string
  default     = "192.168.0.0/16"
}

variable "platform_id" {
  type        = string
  default     = "standard-v3"
}

variable "node_memory" {
  type        = number
  default     = 8
}

variable "node_cores" {
  type        = number
  default     = 4
}

variable "node_core_fraction" {
  type        = number
  default     = 20
}

variable "boot_disk_type" {
  type        = string
  default     = "network-hdd"
}

variable "boot_disk_size" {
  type        = number
  default     = 64
}

variable "nodes_count" {
  type        = number
  default     = 2
}

variable "k8s_version" {
  type        = string
  default     = "1.32"
}

variable "cert_manager_version" {
  type        = string
  default     = "v1.18.2"
}

variable "ingress_nginx_version" {
  type        = string
  default     = "4.2.5"
}
