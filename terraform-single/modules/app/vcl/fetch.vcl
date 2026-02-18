set beresp.do_stream = true;

# Acorn adds this cookie which we remove, but just in case ensure it doesnt get
# through to varnish.
declare local var.ignored BOOL;
set var.ignored = setcookie.delete_by_name(beresp, "laravel_session");
# Cloudflare adds this cookie for bot management
set var.ignored = setcookie.delete_by_name(beresp, "__cf_bm");

# Cloudflare image optimizing is processing, wait until the optimized version
# has been delivered
if (beresp.http.ki-cf-cache-status == "OPTIMIZING") {
  set beresp.cacheable = false;
  return (pass);
}

// Force cache static assets
if (bereq.url.ext ~ "(?i)(bz2|css|eot|gif|gz|html?|ico|jpe?g|js|mp3|ogg|otf|pdf|png|rar|svg|swf|tbz|tgz|ttf|woff2?|zip|webp|webm|mp4|wasm)") {
  if (bereq.url.path !~ "^/gtm.js") {
    unset beresp.http.Set-Cookie;

    # Site needs up to date PDFs so they do not want to cache them longer than 24h
    if (bereq.url.ext ~ "(?i)(pdf)") {
      set beresp.http.Cache-Control = "public, max-age=86400, s-maxage=86400";
      set beresp.ttl = 86400s;
    } else {
      # Varnish wont read Cache-Control header in vcl_fetch, only beresp.ttl
      set beresp.http.Cache-Control = "public, max-age=31536000, s-maxage=31536000";
      set beresp.ttl = 31536000s;
    }
  }
}

// Kinsta monitoring makes requests that require whitelisted IPs that do not match Fastly.
// If a 404 response is returned from a kinsta-bot request, never cache it.
if (beresp.status == 404 && bereq.http.User-Agent ~ "kinsta-bot") {
  set beresp.cacheable = false;
  return (pass);
}
// Do not cache 404s on front page, at all, ever.
else if (bereq.url.path == "/" && beresp.status == 404) {
  set beresp.cacheable = false;
  return (pass);
}
// If it's a 404, cache it for 1 minutes
else if (beresp.status == 404) {
  set beresp.http.Cache-Control = "public, max-age=60, s-maxage=60";
  set beresp.ttl = 60s;
}

// Some cases WP might die but still return 200 without surrogate-keys
// causing them to not to be soft purged
if (
  beresp.http.Content-Type ~ "text/html" &&
  beresp.http.Cache-Control ~ "s-maxage" &&
  ! beresp.http.Surrogate-Key
) {
  set beresp.http.Surrogate-Key = "site:1 site:error";
}
