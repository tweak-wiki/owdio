# owdio sync server

Dart Frog API for team dose-summary sync. Stores validated level/dose/event
payloads in Postgres. Never accepts audio in any form (see
`lib/src/sync_validation.dart`).

## Run

```sh
dart pub get
createdb owdio                       # once
psql owdio -f migrations/001_sync.sql # once
DATABASE_URL=postgres://owdio:owdio@localhost:5432/owdio dart_frog dev
```

`GET /` is the health check; `POST /v1/sync` takes an `owdio.sync/v1`
payload. Needs the `dart_frog` CLI (`dart pub global activate dart_frog`).

## Test

```sh
dart test            # validation + handler (fakes, no Postgres needed)
dart analyze         # zero warnings
```

Live-Postgres verification happens on the #21/#50 path (operator deploy).
