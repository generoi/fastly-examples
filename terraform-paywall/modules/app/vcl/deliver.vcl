# Forward derived request paywall data for debugging
if (resp.http.Content-Type ~ "text/html" && (req.http.Fastly-Debug || req.http.Fastly-FF)) {
  if (req.http.X-Paywall-Access) {
    set resp.http.X-Debug-Req-Paywall-Access = req.http.X-Paywall-Access;
  }
  if (req.http.X-Auth-Can-Edit-Posts) {
    set resp.http.X-Debug-Req-Auth-Can-Edit-Posts = req.http.X-Auth-Can-Edit-Posts;
  }
  if (req.http.X-Paywall-User-Subscriptions) {
    set resp.http.X-Debug-Req-Paywall-User-Subscriptions = req.http.X-Paywall-User-Subscriptions;
  }
  if (req.http.X-User-Loggedin) {
    set resp.http.X-Debug-Req-User-Loggedin = req.http.X-User-Loggedin;
  }
}
