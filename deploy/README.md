# owdio team-tier deploy

Self-hosts the sync server, Postgres, and web console on one box.

## Up

```sh
DB_PASSWORD=$(openssl rand -base64 24) \
  docker compose -f deploy/compose.yaml up -d --build
```

Migrations run automatically via the `migrate` service. Then:

1. Read the one-time console setup token:
   `docker compose -f deploy/compose.yaml logs server | grep 'setup token'`
2. Open the console (`http://<box>:8081` by default, `CONSOLE_PORT` to change).
3. Paste the token, enrol TOTP in your authenticator app, verify.
4. Create a team (New), copy an invite code, redeem it from the app.

## Env

| Variable | Required | Purpose |
|---|---|---|
| `DB_PASSWORD` | yes | Postgres password (also in `DATABASE_URL`) |
| `CONSOLE_PORT` | no | Host port for the console (default 8081) |
| `STRIPE_SECRET_KEY` | for billing | Checkout sessions + subscription status |
| `STRIPE_WEBHOOK_SECRET` | for billing | Webhook signature verification |
| `STRIPE_PRICE_ID` | for billing | Team plan price |

Without Stripe vars the server runs; checkout returns 501.

## Notes

- The console at `/` proxies `/v1/*` to the server (same origin).
- Data lives in the `pgdata` volume; back it up with `pg_dump`.
- TLS terminates outside compose (Caddy on the host or the #50 tunnel).
