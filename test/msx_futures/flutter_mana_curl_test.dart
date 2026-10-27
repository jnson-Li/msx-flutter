import 'package:dio/dio.dart';
import 'package:flutter_mana/src/plugins/mana_dio/curl_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the exact URL and every request header in copied cURL', () {
    const url = 'https://api.example.test/v1/items?x=1&redirect=%2Ffoo%20bar';
    final options = RequestOptions(
      method: 'POST',
      path: url,
      headers: {
        'Authorization': 'Bearer test-token',
        'Cookie': 'session=test-cookie',
      },
      data: {'enabled': true},
    );

    final curl = manaCurlRepresentation(options);

    expect(curl, contains("'$url'"));
    expect(curl, contains("-H 'Authorization: Bearer test-token'"));
    expect(curl, contains("-H 'Cookie: session=test-cookie'"));
    expect(curl, contains("--data-raw '{\"enabled\":true}'"));
  });
}
