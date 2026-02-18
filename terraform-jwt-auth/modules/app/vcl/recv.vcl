# The built-in vcl_recv subroutine is executed when a client request is received by Fastly
# @see https://developer.fastly.com/reference/vcl/subroutines/recv/

# @see https://github.com/NITEMAN/varnish-bites/blob/master/varnish4/drupal-base.vcl
# @see https://github.com/fastly/WordPress-Plugin/blob/master/vcl_snippets/recv.vcl
# @see https://github.com/wodby/varnish/blob/master/templates/presets/wordpress.vcl.tmpl

# Pick backend
# ------------
# Fastly adds the req.backend below any custom snippets thus we cannot use
# return (pass) without declaring the backend ourselves. The map is defined in
# `init.vcl`.
set req.backend = table.lookup_backend(backend_map, req.http.host, req.backend);

# Fastly stuff
# ------------
if (fastly.ff.visits_this_service > 0) {
  # Needed for proper handling of stale while revalidated when shielding is involved
  set req.max_stale_while_revalidate = 0s;
}

# Cleanup and normalize requst URL
# --------------------------------
# Remove Google Analytics added parameters, useless for our backends.
set req.url = querystring.filter(req.url,
    "utm_source" + querystring.filtersep() +
    "utm_id" + querystring.filtersep() +
    "utm_term" + querystring.filtersep() +
    "utm_medium" + querystring.filtersep() +
    "utm_campaign" + querystring.filtersep() +
    "utm_content" + querystring.filtersep() +
    "campaign_id" + querystring.filtersep() +
    "tduid" + querystring.filtersep() +
    "gad_source" + querystring.filtersep() +
    "gad_campaignid" + querystring.filtersep() +
    "wbraid" + querystring.filtersep() +
    "ad" + querystring.filtersep() +
    "_gl" + querystring.filtersep() +
    "dclid" + querystring.filtersep() +
    "fbclid" + querystring.filtersep() +
    "gclid");

# Strip anchors, server doesn't need it.
if (req.url ~ "\#") {
  set req.url = regsub(req.url, "\#.*$", "");
}
# Strip a trailing ? if it exists
if (req.url ~ "\?$") {
  set req.url = regsub(req.url, "\?$", "");
}
# Normalize the querystring arguments
set req.url = querystring.sort(req.url);

# Force caching
# -------------
# Always cache the following static file types for all users.
if (req.url.ext ~ "(?i)(dwg|bz2|css|eot|gif|gz|html?|ico|jpe?g|js|mp3|ogg|otf|pdf|png|rar|svg|swf|tbz|tgz|ttf|woff2?|zip|webp|webm|mp4|pptx|mov|psd)") {
  unset req.http.Cookie;
}

# Disable caching
# ---------------
# Urls that should never be cached.
if (req.url ~ "^/wp/.*\.php$" || req.url ~ "^/genero-status\.php$") {
  return (pass);
}

# Query strings that should not be cached
if (std.strlen(querystring.get(req.url, "add-to-cart")) > 0 || std.strlen(querystring.get(req.url, "show-reset-form")) > 0) {
  return (pass);
}


# Do not cache for admin users
if (req.http.X-Auth-Can-Edit-Posts == "1") {
  return (pass);
}

# Do not cache if we need to re-check the authentication
if (req.http.X-Auth-Reauth == "1") {
  return (pass);
}

# Large files will send 503 on fastly
if (req.url.ext ~ "(?i)(pdf|zip|webm|mp4|pptx|mov|psd|tif|mp3|xlsx|dwg)") {
  return (pass);
}

# Skip caching if user has cookie for password-protected pages
# @todo allow caching but fix vary bug
if (req.http.Cookie ~ "wp-postpass_[a-z0-9]+") {
  return (pass);
}

# Strip cookies from being sent to backend
if (req.http.Cookie) {
  # 1. Append a semi-colon to the front of the cookie string.
  # 2. Remove all spaces that appear after semi-colons.
  # 3. Match the cookies we want to keep, adding the space we removed
  #    previously back. (\1) is first matching group in the regsuball.
  # 4. Remove all other cookies, identifying them by the fact that they have
  #    no space after the preceding semi-colon.
  # 5. Remove all spaces and semi-colons from the beginning and end of the
  #    cookie string.
  set req.http.Cookie = ";" + req.http.Cookie;
  set req.http.Cookie = regsuball(req.http.Cookie, "; +", ";");
  set req.http.Cookie = regsuball(req.http.Cookie, ";(PHPSESSID|wp-postpass_[a-z0-9]+|wp-resetpass_[a-z0-9]+|wordpress_[_a-z0-9]+|wp_jwt_auth|telia_user_jwt|telia_state|telia_redirect|utm_campaign|utm_source|utm_medium|__utmzz|woocommerce_cart_hash|woocommerce_items_in_cart|wp_woocommerce_session_[a-z0-9]+)=", "; \1=");
  set req.http.Cookie = regsuball(req.http.Cookie, ";[^ ][^;]*", "");
  set req.http.Cookie = regsuball(req.http.Cookie, "^[; ]+|[; ]+$", "");

  # If there are no remaining cookies, remove the cookie header.
  if (req.http.Cookie == "") {
    unset req.http.Cookie;
  }
}
