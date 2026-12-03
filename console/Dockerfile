# cirruslabs publishes no 3.50.x tag; stable satisfies the ^3.11 SDK floor.
FROM ghcr.io/cirruslabs/flutter:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN flutter pub get
COPY . .
RUN flutter build web --release

FROM caddy:alpine
COPY --from=build /app/build/web /srv/console
COPY Caddyfile /etc/caddy/Caddyfile
EXPOSE 80
