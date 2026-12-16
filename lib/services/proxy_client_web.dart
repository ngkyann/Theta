import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'http_json_response.dart';

@JS('fetch')
external JSPromise<JSObject> _jsFetch(JSString url, JSObject init);

Future<HttpJsonResponse?> postJsonResponse({
  required String url,
  required Map<String, dynamic> payload,
  Map<String, String>? headers,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    return null;
  }

  final jsHeaders = JSObject()
    ..setProperty('Content-Type'.toJS, 'application/json'.toJS);
  if (headers != null) {
    headers.forEach((key, value) {
      jsHeaders.setProperty(key.toJS, value.toJS);
    });
  }

  final init = JSObject()
    ..setProperty('method'.toJS, 'POST'.toJS)
    ..setProperty('headers'.toJS, jsHeaders)
    ..setProperty('body'.toJS, jsonEncode(payload).toJS);

  final response = await _jsFetch(url.toJS, init).toDart;
  final status = (response.getProperty('status'.toJS) as JSNumber?)?.toDartInt ?? 0;
  final textPromise =
      response.callMethod<JSPromise<JSString>>('text'.toJS);
  final body = await textPromise.toDart;
  return HttpJsonResponse(statusCode: status, body: body.toDart);
}

Future<String?> postProxyJson({
  required String url,
  required Map<String, dynamic> payload,
}) async {
  final res = await postJsonResponse(url: url, payload: payload);
  if (res == null || !res.isOk) return null;
  return res.body;
}
