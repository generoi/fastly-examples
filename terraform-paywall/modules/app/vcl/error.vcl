if (obj.status == 618 && obj.response ~ "^jwt:(.+)$") {
  set obj.status = 307;
  set obj.response = "Temporary redirect";
  set obj.http.Location = "/wp/wp-login.php";
  set obj.http.Fastly-JWT-Error = re.group.1;
  set obj.http.Set-Cookie = "wp_paywall_auth=; path=/; Expires=Thu, 01 Jan 1970 00:00:00 GMT";
  synthetic "";
  return (deliver);
}

if (obj.status == 618 && obj.response == "redirect_wp_login") {
  set obj.status = 307;
  set obj.response = "Temporary redirect";
  set obj.http.Location = "/wp/wp-login.php";
  synthetic "";
  return (deliver);
}
