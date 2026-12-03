import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/json_body.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/stripe_client.dart';

/// Org roles, weakest last (invite roles must be one of these).
const Set<String> orgRoles = {'admin', 'lead', 'member'};

/// Handles `POST /v1/orgs` (console admins only).
Future<Response> handleCreateOrg(
  Request request,
  OrgStore store, {
  required Future<bool> Function(Request request) isAdmin,
}) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  if (!await isAdmin(request)) {
    return Response(statusCode: 401, body: 'auth required');
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final name = (body is Map<String, Object?>) ? body['name'] : null;
  if (name is! String || name.trim().isEmpty || name.length > 200) {
    return Response(statusCode: 400, body: 'name must be a non-empty string');
  }
  final org = await store.createOrg(name.trim());
  return Response.json(body: {'id': org.id, 'name': org.name});
}

/// Handles `POST /v1/orgs/:orgId/invites` (console admins only).
Future<Response> handleCreateInvite(
  Request request,
  OrgStore store,
  String orgId, {
  required Future<bool> Function(Request request) isAdmin,
}) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  if (!await isAdmin(request)) {
    return Response(statusCode: 401, body: 'auth required');
  }
  if (await store.findOrg(orgId) == null) {
    return Response(statusCode: 404, body: 'unknown org');
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final map = body is Map<String, Object?> ? body : <String, Object?>{};
  final role = map['role'] ?? 'member';
  if (role is! String || !orgRoles.contains(role)) {
    return Response(
      statusCode: 400,
      body: 'role must be admin, lead, or member',
    );
  }
  final maxUses = map['maxUses'] ?? 10;
  if (maxUses is! int || maxUses < 1 || maxUses > 1000) {
    return Response(statusCode: 400, body: 'maxUses must be 1..1000');
  }
  final invite = await store.createInvite(
    orgId: orgId,
    role: role,
    maxUses: maxUses,
  );
  return Response.json(body: {'code': invite.code});
}

/// Handles `POST /v1/invites/redeem`.
Future<Response> handleRedeem(Request request, OrgStore store) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final map = body is Map<String, Object?> ? body : <String, Object?>{};
  final code = map['code'];
  final memberKey = map['memberKey'];
  if (code is! String || code.isEmpty) {
    return Response(statusCode: 400, body: 'code is required');
  }
  if (memberKey is! String || memberKey.isEmpty || memberKey.length > 200) {
    return Response(statusCode: 400, body: 'memberKey is required');
  }
  try {
    final membership = await store.redeem(code: code, memberKey: memberKey);
    final org = await store.findOrg(membership.orgId);
    return Response.json(
      body: {
        'orgId': membership.orgId,
        'orgName': org?.name ?? membership.orgId,
        'role': membership.role,
      },
    );
  } on InviteFailure catch (e) {
    return Response(statusCode: e.status, body: e.message);
  }
}

/// Handles `GET /v1/orgs/:orgId/status?memberKey=…`.
Future<Response> handleStatus(
  Request request,
  OrgStore store,
  String orgId,
) async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  final memberKey = request.uri.queryParameters['memberKey'];
  final role = memberKey == null
      ? null
      : await store.memberRole(orgId: orgId, memberKey: memberKey);
  final subscription = await store.subscriptionOf(orgId);
  return Response.json(
    body: {
      'role': role,
      'subscription': subscription == null
          ? null
          : {
              'status': subscription.status,
              'periodEnd': subscription.periodEnd?.toIso8601String(),
            },
    },
  );
}

/// Handles `POST /v1/orgs/:orgId/checkout`.
Future<Response> handleCheckout(
  Request request,
  OrgStore store,
  StripeClient stripe,
  String orgId, {
  required String? priceId,
}) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  if (priceId == null || priceId.isEmpty) {
    return Response(statusCode: 500, body: 'billing not configured');
  }
  if (await store.findOrg(orgId) == null) {
    return Response(statusCode: 404, body: 'unknown org');
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final map = body is Map<String, Object?> ? body : <String, Object?>{};
  final successUrl = map['successUrl'];
  final cancelUrl = map['cancelUrl'];
  if (successUrl is! String || Uri.tryParse(successUrl) == null) {
    return Response(statusCode: 400, body: 'successUrl is required');
  }
  if (cancelUrl is! String || Uri.tryParse(cancelUrl) == null) {
    return Response(statusCode: 400, body: 'cancelUrl is required');
  }
  try {
    final url = await stripe.createCheckoutSession(
      priceId: priceId,
      orgId: orgId,
      successUrl: successUrl,
      cancelUrl: cancelUrl,
    );
    return Response.json(body: {'url': url});
  } on StripeException catch (e) {
    return Response(statusCode: 502, body: e.message);
  }
}

/// Handles `POST /v1/stripe/webhook`.
Future<Response> handleWebhook(
  Request request,
  OrgStore store, {
  required String secret,
}) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final payload = await request.body();
  if (!StripeClient.verifyWebhookSignature(
    payload: payload,
    header: request.headers['stripe-signature'] ?? '',
    secret: secret,
  )) {
    return Response(statusCode: 400, body: 'bad signature');
  }
  final Object? event;
  try {
    event = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  await applyWebhookEvent(event, store);
  return Response.json(body: {'received': true});
}

/// Applies a verified Stripe [event]; unknown shapes are ignored.
///
/// Exported for unit tests.
Future<void> applyWebhookEvent(Object? event, OrgStore store) async {
  if (event is! Map<String, Object?>) {
    return;
  }
  final data = event['data'];
  if (data is! Map<String, Object?>) {
    return;
  }
  final object = data['object'];
  if (object is! Map<String, Object?>) {
    return;
  }
  switch (event['type']) {
    case 'checkout.session.completed':
      final orgId = object['client_reference_id'];
      if (orgId is! String) {
        return;
      }
      await store.saveSubscription(
        orgId: orgId,
        customerId: object['customer'] as String?,
        subscriptionId: object['subscription'] as String?,
        status: 'active',
      );
    case 'customer.subscription.updated':
      final orgId = await _orgForSubscription(object, store);
      if (orgId == null) {
        return;
      }
      await store.saveSubscription(
        orgId: orgId,
        customerId: object['customer'] as String?,
        subscriptionId: object['id'] as String?,
        status: '${object['status']}',
        periodEnd: _epoch(object['current_period_end']),
      );
    case 'customer.subscription.deleted':
      final orgId = await _orgForSubscription(object, store);
      if (orgId == null) {
        return;
      }
      await store.saveSubscription(
        orgId: orgId,
        customerId: object['customer'] as String?,
        subscriptionId: object['id'] as String?,
        status: 'canceled',
        periodEnd: _epoch(object['current_period_end']),
      );
  }
}

Future<String?> _orgForSubscription(
  Map<String, Object?> object,
  OrgStore store,
) async {
  final customer = object['customer'];
  if (customer is! String) {
    return null;
  }
  return store.findOrgByCustomer(customer);
}

DateTime? _epoch(Object? seconds) => seconds is int
    ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true)
    : null;
