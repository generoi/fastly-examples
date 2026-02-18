# Authenticate
# ------------
declare local var.jwtSecret STRING;
declare local var.jwtHeader STRING;
declare local var.jwtPayload STRING;
declare local var.jwtPayloadDecoded STRING;
declare local var.jwtSig STRING;
declare local var.jwtNotBefore INTEGER;
declare local var.jwtExpires INTEGER;
declare local var.jwtSubscriptions STRING;

set var.jwtSecret = {"${jwt_public_key}"};

unset req.http.X-Auth-Can-Edit-Posts;
unset req.http.X-Paywall-Access;
unset req.http.X-Paywall-Reauth;
unset req.http.Cookie:is_crawler;

# Allow crawlers access
if (req.http.Fastly-Client-IP ~ ${crawler_acl_name}) {
  set req.http.X-Paywall-Access = "1";
  set req.http.Cookie:is_crawler = "1";
}
else if (req.http.Cookie:wp_paywall_auth ~ "^([A-Za-z0-9-_=]+)\.([A-Za-z0-9-_=]+)\.([A-Za-z0-9-_.+/=]*)$") {
  set var.jwtHeader = re.group.1;
  set var.jwtPayload = re.group.2;
  set var.jwtSig = re.group.3;

  # Validate the signature
  if (digest.rsa_verify(sha256, var.jwtSecret, var.jwtHeader "." var.jwtPayload, var.jwtSig, url)) {
    set var.jwtPayloadDecoded = digest.base64_decode(var.jwtPayload);
    set var.jwtNotBefore = std.atoi(if(var.jwtPayloadDecoded ~ {"\{(?:.+,)?\s*"nbf" *: *"?(\d+)[",\}]"}, re.group.1, "0"));
    set var.jwtExpires = std.atoi(if(var.jwtPayloadDecoded ~ {"\{(?:.+,)?\s*"exp" *: *"?(\d+)[",\}]"}, re.group.1, "0"));
    set var.jwtSubscriptions = if(var.jwtPayloadDecoded ~ {"\{(?:.+,)?\s*"subs" *: *"([^\"]+)"}, re.group.1, "");

    # Ensure token hasnt expired
    if (var.jwtExpires == 0) {
      error 618 "jwt:expires-not-present-or-valid";
    } else if (
      (var.jwtNotBefore > 0 && !time.is_after(now, std.integer2time(var.jwtNotBefore)))
      || (var.jwtExpires > 0 && time.is_after(now, std.integer2time(var.jwtExpires)))
    )  {
      set req.http.X-Paywall-Reauth = "1";
      # Expired - Silently ignore cookie
      # error 618 "jwt:time-out-of-bounds";
    } else {
      # Still valid
      set req.http.X-Paywall-Access = "1";
      set req.http.X-Paywall-User-Subscriptions = var.jwtSubscriptions;
      set req.http.X-User-Loggedin = "1";
      set req.http.X-Auth-Can-Edit-Posts = if (var.jwtPayloadDecoded ~ {""edit_posts"\s*:\s*true"}, "1", "0");
    }
  } else {
    # On failure, redirect to login page
    error 618 "jwt:signature-fail";
  }
}
