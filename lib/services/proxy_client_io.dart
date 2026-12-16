import 'dart:convert';
import 'dart:io';

import 'http_json_response.dart';

Future<HttpJsonResponse?> postJsonResponse({
  required String url,
  required Map<String, dynamic> payload,
  Map<String, String>? headers,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
    return null;
  }
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.postUrl(uri);
    final bodyBytes = utf8.encode(jsonEncode(payload));
    request.headers.contentType = ContentType.json;
    request.headers.contentLength = bodyBytes.length;
    if (headers != null) {
      headers.forEach((key, value) => request.headers.set(key, value));
    }
    request.add(bodyBytes);
    final response = await request.close().timeout(const Duration(seconds: 25));
    final body = await response.transform(utf8.decoder).join();
    return HttpJsonResponse(statusCode: response.statusCode, body: body);
  } finally {
    client.close(force: true);
  }
}

Future<String?> postProxyJson({
  required String url,
  required Map<String, dynamic> payload,
}) async {
  final res = await postJsonResponse(url: url, payload: payload);
  if (res == null || !res.isOk) return null;
  return res.body;
}
