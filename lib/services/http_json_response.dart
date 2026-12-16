class HttpJsonResponse {
  const HttpJsonResponse({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  bool get isOk => statusCode >= 200 && statusCode < 300;
}
