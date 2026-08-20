/// Create a WebSocket connection.
/// 
/// [customClient] is only supported on native platforms (io).
/// On web platforms, this parameter will be ignored.
Future<Stream<dynamic>> connect(
  String url, {
  Iterable<String>? protocols,
  Map<String, dynamic>? headers,
  Duration? pingInterval,
  String? binaryType,
  dynamic customClient,
}) {
  throw UnsupportedError('No implementation of the api provided');
}
