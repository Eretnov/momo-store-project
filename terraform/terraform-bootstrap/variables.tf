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

variable "bucket_max_size" {
  type        = number
  default     = 1073741824 # 1GB
}

variable "bucket_storage_class" {
  type        = string
  default     = "STANDARD"
}
