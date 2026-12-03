import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_store.dart';

/// Boot hook: ensure the setup token (printed once), then serve.
Future<HttpServer> run(Handler handler, InternetAddress ip, int port) async {
  final store = await PostgresConsoleStore.openFromEnv();
  await store.ensureSetupToken();
  return serve(handler, ip, port);
}
