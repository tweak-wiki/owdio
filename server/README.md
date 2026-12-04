# owdio sync server

Dart Frog API for team dose-summary sync. Stores validated level/dose/event
payloads in Postgres. Never accepts audio in any form (see
`lib/src/sync_validation.dart`).

## Run

```sh
dart pub get
createdb owdio                              # once
for f in migrations/*.sql; do psql owdio -f "$f"; done  # once, in order
DATABASE_URL=postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable dart_frog dev
```

`GET /` is the health check; `POST /v1/sync` takes an `owdio.sync/v1`
payload. Needs the `dart_frog` CLI (`dart pub global activate dart_frog`).
On boot the server prints the one-time console setup token to stderr.

## Console API

First-run setup plus admin reads for the web console (`../console`):
`GET /v1/console/setup/status`, `POST /v1/console/setup/start`,
`POST /v1/console/setup/verify`, `POST /v1/console/login`,
`GET /v1/console/orgs`, `GET /v1/console/orgs/[orgId]/overview`,
`GET /v1/console/orgs/[orgId]/sessions`,
`GET /v1/console/orgs/[orgId]/invites`.
`POST /v1/orgs` and `POST /v1/orgs/[orgId]/invites` need the admin session.

## Identities API

Optional Google/Apple account linking (no Firebase; ID tokens validated
against provider JWKS): `POST /v1/identities/link`, `POST
/v1/identities/unlink`, `GET /v1/identities/history?linkToken=…`. Needs
`GOOGLE_CLIENT_ID` / `APPLE_CLIENT_ID` env (link returns 501 without them).

## Test

```sh
dart test            # validation + handler (fakes, no Postgres needed)
dart analyze         # zero warnings
```

Live-Postgres verification happens on the #21/#50 path (operator deploy).
