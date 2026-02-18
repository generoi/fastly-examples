// Increase first byte timeout for uncached requests
if (bereq.http.Cookie ~ "(wordpress_logged_in_|wordpress_sec_|wp-postpass_|wp-resetpass)") {
  set bereq.first_byte_timeout = 180s;
}
