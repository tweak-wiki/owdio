# owdio console

Flutter web admin console for team dose oversight: setup/login, team list,
per-team dashboard (members, 24 h events, sessions, invites).

## Run

Against a local server:

```sh
DATABASE_URL=postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable \
  dart_frog dev --port 8080   # from server/
flutter run -d chrome --dart-define CONSOLE_API=http://localhost:8080
```

Deployed, the console is same-origin with the server, so no define needed.

## Test

```sh
flutter analyze --no-fatal-infos
flutter test
```
