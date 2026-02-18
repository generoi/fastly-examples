# Block access
# ------------
declare local var.block_request BOOL;
declare local var.has_admin_access BOOL;

set var.block_request = false;
set var.has_admin_access = (req.http.X-Auth-Can-Edit-Posts == "1");

// Block access to /node_modules/
if (req.url.path ~ "/node_modules/") {
  set var.block_request = true;
}
// Block access to common but unushed paths
else if (req.url.ext ~ "(?i)^aspx?$") {
  set var.block_request = true;
}
// MAYBE block access to PHP
else if (req.url.ext ~ "(?i)^php$") {
  // By default block access to PHP files
  set var.block_request = true;

  // Admin users are allowed access to /wp/-rooted php files
  if (
    var.has_admin_access &&
    (
      req.url.path ~ "^/wp/[^/]+\.php$" ||
      req.url.path ~ "^/wp/wp-admin/(?!includes/)" ||
      req.url.path ~ "^/genero-status\.php"
    )
  ) {
    set var.block_request = false;
  }

  // All users can access login, ajax and genero-status
  if (
    req.url.path ~ "^/wp/wp-login\.php" ||
    req.url.path ~ "^/wp/wp-comments-post\.php$" ||
    req.url.path ~ "^/wp/wp-activate\.php" ||
    req.url.path ~ "^/wp/wp-admin/admin-ajax.php$" ||
    req.url.path ~ "^/genero-status\.php"
  ) {
    set var.block_request = false;
  }

  if (req.url.path ~ "^/wp/wp-login\.php") {
    declare local var.sub_target STRING;
    set var.sub_target = querystring.get(req.url, "subscription_target");
    # Check if it does NOT match allowed domains
    if (var.sub_target != "" && var.sub_target !~ "^https://(example\.fi|example\.info|example2\.fi)/") {
      error 403 "Forbidden";
    }
  }
}
// Block access to non common static assets in plugins/themes
else if (req.url.path ~ "^/app/(?:themes|plugins)/") {
  // Default to blocking and conditionally allow below
  set var.block_request = true;
  if (req.url.ext ~ "^(?i)(gif|png|jpe?g|svg|ico|css|js|mjs|webp|woff2?|ttf|html|json)$") {
    set var.block_request = false;
  }
}

if (var.block_request) {
  // Redirect admin pages to login
  if (
    req.url.path ~ "^/wp/[^/]+\.php$" ||
    req.url.path ~ "^/wp/wp-admin/(?!includes/)" ||
    req.url.path ~ "^/wp-[^/]+\.php$" ||
    req.url.path ~ "^/wp-admin/"
  ) {
    error 618 "redirect_wp_login";
  }
  error 403 "Forbidden";
}
