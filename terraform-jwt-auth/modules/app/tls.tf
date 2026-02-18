resource "fastly_tls_subscription" "app" {
  domains = local.primary_domains
  certificate_authority = "lets-encrypt"
  force_update = true
}

resource "fastly_tls_subscription" "example_dev" {
  domains = local.dev_domains
  certificate_authority = "lets-encrypt"
  force_update = true
}
