# The built-in vcl_hit subroutine is executed when an object has been found in
# the cache and is available to be delivered to the client.
# @see https://developer.fastly.com/reference/vcl/subroutines/hit/

# Do not deliver cookies from cached responses
unset obj.http.Set-Cookie;

# Do not deliver cached html pages less than 30 characters long since it might
# be a broken cache object.
if (
  obj.http.Content-Type ~ "text/html"
  && obj.http.Content-Length
  && std.strtol(obj.http.Content-Length, 10) < 30
) {
  return (pass);
}
