# Docker deployment origins

`APP_ORIGIN` must be the exact public origin used by the browser, including
`https://` in staging and production. `http://localhost:3000` is only for local
development. Do not include a path or query string.

`TRUSTED_ORIGINS` is optional and adds more exact origins to the allowlist. Put
multiple origins on one line separated by commas; wildcards are not supported.
Only include origins you control and intend to trust.

The Compose files pass both values to the frontend. Staging and production
require `APP_ORIGIN`; `TRUSTED_ORIGINS` can list additional browser-facing
origins. After changing either value, recreate the frontend container so the
running process receives the updated environment.
