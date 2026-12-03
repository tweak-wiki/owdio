FROM dart:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
RUN dart pub global activate dart_frog_cli && dart_frog build
RUN dart compile exe build/bin/server.dart -o build/bin/server

FROM debian:stable-slim
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*
COPY --from=build /app/build/bin/server /server
EXPOSE 8080
ENTRYPOINT ["/server"]
