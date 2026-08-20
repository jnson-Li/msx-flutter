import 'dart:io';

/// Create a WebSocket connection.
/// 
/// [customClient] should be an [HttpClient] instance for proxy support.
Future<WebSocket> connect(
  String url, {
  Iterable<String>? protocols,
  Map<String, dynamic>? headers,
  Duration? pingInterval,
  String? binaryType,
  dynamic customClient,
}) async {
  final httpClient = customClient is HttpClient ? customClient : null;
  return await WebSocket.connect(
    url,
    headers: headers,
    protocols: protocols,
    customClient: httpClient,
  )..pingInterval = pingInterval;
}
