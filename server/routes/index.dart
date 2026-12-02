import 'package:dart_frog/dart_frog.dart';

/// Health check for deploy probes.
Response onRequest(RequestContext context) =>
    Response.json(body: {'status': 'ok', 'service': 'owdio-sync'});
