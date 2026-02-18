// Increase first byte timeout for uncached requests
if (req.http.X-Auth-Can-Edit-Posts == "1") {
  set bereq.first_byte_timeout = 180s;
}

// Increase timeout for logged-in WordPress users
if (req.http.Cookie ~ "(wordpress_logged_in_|wordpress_sec_|wp-postpass_|wp-resetpass_)") {
  set bereq.first_byte_timeout = 180s;
}
