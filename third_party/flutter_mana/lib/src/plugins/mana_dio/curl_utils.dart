import 'dart:convert';

import 'package:dio/dio.dart';

/// Builds a shell-safe cURL command from the exact Dio request options.
///
/// This intentionally keeps every request header and uses the URI string
/// without normalization or filtering.
String manaCurlRepresentation(RequestOptions options) {
  final components = <String>['curl -i'];
  if (options.method.toUpperCase() != 'GET') {
    components.add('-X ${options.method}');
  }

  options.headers.forEach((key, value) {
    components.add("-H '${_shellQuote('$key: $value')}'");
  });

  if (options.data != null) {
    final body = options.data is FormData
        ? Map.fromEntries((options.data as FormData).fields)
        : options.data;
    final encodedBody = body is String ? body : json.encode(body);
    components.add("--data-raw '${_shellQuote(encodedBody)}'");
  }

  components.add("'${_shellQuote(options.uri.toString())}'");
  return components.join(' \\\n');
}

String _shellQuote(String value) => value.replaceAll("'", "'\\''");
