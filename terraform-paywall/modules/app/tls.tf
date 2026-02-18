resource "fastly_tls_subscription" "app" {
  domains = [for domain in fastly_service_vcl.app.domain : domain.name]
  certificate_authority = "lets-encrypt"
  # force_update = true
}
