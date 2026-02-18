unset req.http.X-Telia-Tunnus;

// If user carries the authenticated cookie, mark the request so it can be used with Vary
// Note that actual authentication is done on the backend
if (req.http.Cookie ~ "telia_user_jwt") {
  set req.http.X-Telia-Tunnus = "authenticated";
} else {
  set req.http.X-Telia-Tunnus = "false";
}
