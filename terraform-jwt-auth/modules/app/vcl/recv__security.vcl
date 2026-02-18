# Block access
# ------------
declare local var.block_request BOOL;
declare local var.has_admin_access BOOL;
declare local var.block_reason STRING;
declare local var.has_user_loggedin BOOL;

set var.block_reason = "";
set var.block_request = false;
set var.has_admin_access = (req.http.X-Auth-Can-Edit-Posts == "1");
set var.has_user_loggedin = (req.http.X-User-Loggedin == "1");

// Block access to common but unushed paths
if (req.url.ext ~ "(?i)^aspx?$") {
  set var.block_request = true;
  set var.block_reason = "aspx";
}
// Block access to dotfiles (files/directories starting with .), except for .well-known
else if (req.url.path ~ "(?:^|/)\.(?!well-known/)") {
  set var.block_request = true;
  set var.block_reason = "dotfiles";
}
// Block access to sensitive directories
else if (req.url.path ~ "(?i)(^|/)(node_modules|backup|database|db|sql|cgi-bin|bin|\.git|\.svn|\.hg|\.env|\.ssh|\.aws|logs|log|temp|tmp)(/|$)") {
  set var.block_request = true;
  set var.block_reason = "sensitive_directories";
}
// Block access to sensitive patterns
else if (req.url.path ~ "(?i)(config\.php|wp-config\.php|\.env|\.htaccess|\.htpasswd|\.sql|\.db|\.sqlite|\.bak|passwd|shadow|authorized_keys|id_rsa|id_dsa)") {
  set var.block_request = true;
  set var.block_reason = "sensitive_patterns";
}
// If the URL has an extension and it's not in our whitelist, block it
else if (req.url.ext != "" && req.url.ext !~ "(?i)^(php|js|css|woff|woff2|ttf|eot|jpg|webp|png|pdf|jpeg|docx|svg|gif|xlsx|dwg|zip|mp4|odt|csv|xml|html|json|pptx|doc|mov|xls|txt)$") {
  set var.block_request = true;
  set var.block_reason = "unwanted_extensions";
}
// Block common attack patterns
else if (req.url.path ~ "(?i)(eval\(|exec\(|system\(|passthru\(|shell_exec\(|phpinfo\(\))") {
  set var.block_request = true;
  set var.block_reason = "attack_patterns";
}
// Block SQL injection attempts
else if (req.url.qs ~ "(?i)(union.*select|select.*from|insert.*into|delete.*from|update.*set|drop.*table)") {
  set var.block_request = true;
  set var.block_reason = "sql_injection";
}
// Block requests with excessive query string length (potential attack)
else if (std.strlen(req.url.qs) > 1000) {
  set var.block_request = true;
  set var.block_reason = "excessive_query_string";
}
// Block XSS attempts
else if (req.url.qs ~ "(?i)(<script|javascript:|onload=|onerror=|onclick=|onmouseover=)") {
  set var.block_request = true;
  set var.block_reason = "xss";
}
// Block requests with suspicious HTTP methods
else if (req.method !~ "^(GET|HEAD|POST|PUT|DELETE|OPTIONS)$") {
  set var.block_request = true;
  set var.block_reason = "suspicious_http_method";
}
// MAYBE block access to PHP
else if (req.url.ext ~ "(?i)^php$") {
  // By default block access to PHP files
  set var.block_request = true;
  set var.block_reason = "php";

  // Admin users are allowed access to /wp/-rooted php files
  if (
    var.has_admin_access &&
    (
      req.url.path ~ "^/wp/[^/]+\.php$" ||
      req.url.path ~ "^/wp/wp-admin/(?!includes/)" ||
      req.url.path ~ "^/genero-status\.php"
    )
  ) {
    set var.block_reason = "";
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
    set var.block_reason = "";
    set var.block_request = false;
  }

  // Gravityforms downloads
  // https://example.org/wp/index.php?gf-download=2025%2F05%2Fnayttokuva-2025-02-26-kello-19.52.50.png&form-id=1&field-id=48&hash=0f48c992fafde2aa939872874053c090919b4c357f735a9bab662b2456589fd5
  if (req.url.path == "/wp/index.php" && std.strlen(querystring.get(req.url, "gf-download")) > 0) {
    // Filter out all extra params
    set req.url = querystring.filter_except(req.url,
        "gf-download" + querystring.filtersep() +
        "form-id" + querystring.filtersep() +
        "field-id" + querystring.filtersep() +
        "hash");
    set var.block_reason = "";
    set var.block_request = false;
  }
}
// Block access to non common static assets in plugins/themes
else if (req.url.path ~ "^/app/(?:themes|plugins)/") {
  // Default to blocking and conditionally allow below
  set var.block_request = true;
  set var.block_reason = "static_assets";

  if (req.url.ext ~ "^(?i)(gif|png|jpe?g|svg|ico|css|js|mjs|webp|woff2?|ttf|html|json)$") {
    set var.block_request = false;
    set var.block_reason = "";
  }
}

if (var.block_request) {
  set req.http.X-Security-Block-Reason = var.block_reason;

  // Redirect logged-out users accessing admin pages to login
  if (
    ! var.has_user_loggedin && (
      req.url.path ~ "^/wp/[^/]+\.php$" ||
      req.url.path ~ "^/wp/wp-admin/(?!includes/)"
    )
  ) {
    error 618 "redirect_wp_login";
  }
  error 403 "Forbidden";
}
