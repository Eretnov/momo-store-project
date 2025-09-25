resource "yandex_dns_zone" "public_zone" {
  name        = "ae-public-dns"
  description = "Public DNS zone for my domain"
  zone        = "aeretnov.store."
  public      = true
  
  labels = {
    environment = "production"
  }
}

resource "yandex_dns_recordset" "main" {
  zone_id = yandex_dns_zone.public_zone.id
  name    = "momo.aeretnov.store."
  type    = "A"
  ttl     = 600
  data    = [var.public_ip]
}

resource "yandex_dns_recordset" "grafana" {
  zone_id = yandex_dns_zone.public_zone.id
  name    = "grafana.aeretnov.store."
  type    = "A"
  ttl     = 600
  data    = [var.public_ip]
}

resource "yandex_dns_recordset" "prometheus" {
  zone_id = yandex_dns_zone.public_zone.id
  name    = "prometheus.aeretnov.store."
  type    = "A"
  ttl     = 600
  data    = [var.public_ip]
}
