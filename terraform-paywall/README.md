https://github.com/mastodon/terraform-fastly-joinmastodon

```sh
export FASTLY_API_KEY="<key>"
terraform plan
terraform apply
```

Visit Security > Subscriptions to retrieve the DNS records needed and apply them.

## Installation (macOS)

```sh
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

## Paywall

Since most web hosts use some kind of page caching and we cannot serve the regular cached contents to search engine bots, site would either need to run hosting infra _without_ page caching _or_, like in this case, provide a proxy cache compatible solution.

On Fastly we _inject_ a cookie to all requests coming from search engines and have asked Kinsta that requests with this cookie should not be cached.  In WordPress these requests are granted access by `wp-paywall` plugin. This _could_ be enough but to improve performance we want to support caching content both for search engines _and_ for authenticated subscribers.

To support caching we use `Vary` HTTP header to cache responses in two buckets, one unauthenticated version and one authenticated one. We then sign a JWT payload cookie so that Fastly can trust its value without having it spoofed.

- Fastly sees user has a cookie indicating they are logged
- Fastly validates the cookie and returns cached page if it exists
- If a cached page does not exist, the request gets forwarded to the backend that does the standard WordPress authentication check to verify if user has access to see content or not, and then sets a HTTP indicating if the version is for authenticated content or not
- The response from Kinsta is cached in two buckets on Fastly and re-used for next visitor.

Thus:

- JWT cookie is used so that we can validate sessions on the edge withou asking the backend
- JWT cookie could be replaced by a authentication check from Kayak instead
- Vary HTTP headers is only needed for page caching and could basically be removed if we ran our own infra without caching.

Further walkthrough of the actual codepaths follows:

### Assumptions

- GitHub actions runs terraform apply to see if there are updated
Googlebot/Bingbot IPs to add to the Fastly "crawler" ACL.
- When Wordpress authenticates a user, it also adds a `wp_paywall_auth` cookie
with a JWT payload signed using a private key hosted in the server.
- The corresponding public key is contained in this repo and included in the `vcl`.
- The content which is paywalled includes a `Vary: X-Paywall-Access` header and likewise returns `X-Paywall-Access: 0|1` if the content displayed is paywalled or not.
- Backends are not using shielding since it causes issues.


### Request comes in to Fastly

1. Remove any incoming `X-Paywall-Access` header or `is_crawler` cookie from the request.
2. If the IP belongs to the crawler ACL
    1. Add a `X-Paywall-Access: 1` HTTP header to the request.
    2. Add a `is_crawler=1` cookie to bypass Kinsta cache (requested through support).
3. Else if there's a `wp_paywall_auth` cookie available
    1. Decode the payload and validate that it was signed by the private key.
    2. Verify that the token hasn't expired (defaults to the lifetime of WordPress logged in cookeis)
    3. If everything passes validation add a `X-Paywall-Access: 1` HTTP header to the request.
    4. If the cookie isnt valid, for now an error screen is shown. TODO
4. Lookup response in cache (separate buckets due to `Vary` header).
5. Pass response on to Kinsta if no result was found.

## Edge Authentication and access

To support the paywall we add a `wp_paywall_auth` payload cookie when signing
into WordPress, this cookie also indicates if the user has access to the admin
backend. Having this access unblocks access to various backend files as well as
disables caching.
