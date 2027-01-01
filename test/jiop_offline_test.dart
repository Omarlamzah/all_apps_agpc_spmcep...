import 'package:congress_app/src/data/event_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final offline = MockClient(
    (_) async => throw http.ClientException('offline'),
  );

  test('JIOP reports a failed connection instead of an empty programme', () {
    expect(
      EventApiClient(client: offline).fetchBrand('JIOP'),
      throwsA(isA<EventApiException>()),
    );
  });

  test('other events keep their built-in brand offline', () async {
    final brand = await EventApiClient(client: offline).fetchBrand('AGPC');
    expect(brand.code.toLowerCase(), 'agpc');
  });
}
