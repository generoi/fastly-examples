if (resp.http.Content-Type ~ "text/html" && (req.http.Fastly-Debug || req.http.Fastly-FF || req.http.Cache-Control == "no-cache")) {
  if (req.http.X-Auth-Can-Edit-Posts) {
    set resp.http.X-Debug-Req-Auth-Can-Edit-Posts = req.http.X-Auth-Can-Edit-Posts;
  }
  if (req.http.X-User-Loggedin) {
    set resp.http.X-Debug-Req-User-Loggedin = req.http.X-User-Loggedin;
  }
  if (req.http.X-Security-Block-Reason) {
    # Enable this to debug security block reasons
    set resp.http.X-Debug-Req-Security-Block-Reason = req.http.X-Security-Block-Reason;
  }
  if (req.http.Surrogate-Key) {
    set resp.http.Surrogate-Key = req.http.Surrogate-Key;
  }
  if (req.http.Surrogate-Control) {
    set resp.http.Surrogate-Control = req.http.Surrogate-Control;
  }
} else {
  unset resp.http.X-Kinsta-Cache;
  unset resp.http.Ki-Edge;
  unset resp.http.Ki-cf-cache-status;
  unset resp.http.Ki-Cache-Type;
  unset resp.http.Cf-Cache-Status;
  unset resp.http.Cf-Ray;
  unset resp.http.X-Cache;
  unset resp.http.X-Cache-Hits;
  unset resp.http.X-Edge-Location-Klb;
  unset resp.http.X-Served-By;
  unset resp.http.Server;
}
