export 'proxy_client_stub.dart'
    if (dart.library.io) 'proxy_client_io.dart'
    if (dart.library.js_interop) 'proxy_client_web.dart';
