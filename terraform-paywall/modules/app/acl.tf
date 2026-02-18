locals {
  googlebot_ips = [for p in jsondecode(data.http.googlebot.response_body).prefixes : try(p.ipv6Prefix, p.ipv4Prefix)]
  bingbot_ips = [for p in jsondecode(data.http.bingbot.response_body).prefixes : try(p.ipv6Prefix, p.ipv4Prefix)]

  crawler_ips = concat(local.googlebot_ips, local.bingbot_ips)
}

data "http" "googlebot" {
  url = "https://developers.google.com/static/search/apis/ipranges/googlebot.json"

  request_headers = {
    Accept = "application/json"
  }
}

data "http" "bingbot" {
  url = "https://www.bing.com/toolbox/bingbot.json"

  request_headers = {
    Accept = "application/json"
  }
}


resource "fastly_service_acl_entries" "entries" {
  for_each = {
    for d in fastly_service_vcl.app.acl : d.name => d if d.name == var.crawler_acl_name
  }
  service_id = fastly_service_vcl.app.id
  acl_id = each.value.acl_id
  manage_entries = true

  dynamic "entry" {
    for_each = [for entry in local.crawler_ips : {
      ip = split("/", entry)[0]
      subnet = split("/", entry)[1]
    }]

    content {
      ip = entry.value.ip
      subnet = entry.value.subnet
      negated = false
    }
  }
}

