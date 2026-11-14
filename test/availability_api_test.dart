import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/product_availability.dart';

Map<String, dynamic> availabilityJson() => {
      'product_id': 3,
      'start_date': '2026-11-18',
      'end_date': '2026-11-20',
      'minimum_available': 2,
      'days': [
        {'date': '2026-11-18', 'available': 3},
        {'date': '2026-11-19', 'available': 2},
        {'date': '2026-11-20', 'available': 3}
      ],
    };

void main() {
  test(
      'Availability uses the existing API prefix and validates every daily count',
      () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/tenant/api/v1/products/3/availability');
      expect(request.url.queryParameters,
          {'start_date': '2026-11-18', 'end_date': '2026-11-20'});
      expect(request.headers['Accept'], 'application/json');
      return http.Response(jsonEncode({'data': availabilityJson()}), 200);
    });
    final result = await ProductApiService(
            baseUri: Uri.parse('https://example.test/tenant/api/v1'),
            client: client)
        .fetchAvailability(3, DateTime(2026, 11, 18), DateTime(2026, 11, 20));
    expect(result.minimum, 2);
    expect(result.days[DateTime(2026, 11, 19)], 2);
    client.close();
  });

  test(
      'Monthly full dates cover every month within the supported rental horizon',
      () async {
    final months = <String>[];
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/products/3/unavailable-dates');
      final month = request.url.queryParameters['month']!;
      months.add(month);
      return http.Response(
          jsonEncode({
            'data': {
              'product_id': 3,
              'month': month,
              'unavailable_dates': ['$month-19']
            }
          }),
          200);
    });
    final result = await ProductApiService(
            baseUri: Uri.parse('https://example.test/api/v1/'), client: client)
        .fetchUnavailableDates(
            3, DateTime(2026, 11, 13), DateTime(2027, 11, 13));
    expect(months, hasLength(13));
    expect(months, containsAll(['2026-11', '2027-01', '2027-11']));
    expect(result, contains(DateTime(2027, 1, 19)));
    client.close();
  });

  test('Available catalog sends both dates on every pagination request',
      () async {
    final pages = <String>[];
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/products');
      expect(request.url.queryParameters['start_date'], '2026-11-18');
      expect(request.url.queryParameters['end_date'], '2026-11-20');
      pages.add(request.url.queryParameters['page']!);
      return http.Response(
          jsonEncode({
            'data': [
              {
                'id': int.parse(pages.last),
                'name': 'Tenda pengujian',
                'price_per_day': 75000,
                'stock': 3
              }
            ],
            'meta': {'last_page': 2}
          }),
          200);
    });
    final result = await ProductApiService(
            baseUri: Uri.parse('https://example.test/api/v1/'), client: client)
        .fetchAvailableProducts(DateTime(2026, 11, 18), DateTime(2026, 11, 20));
    expect(pages, ['1', '2']);
    expect(result, hasLength(2));
    client.close();
  });

  test('Missing days and inconsistent minimums cannot enable booking', () {
    final missing = availabilityJson();
    missing['days'] = (missing['days'] as List).take(2).toList();
    expect(() => ProductAvailability.fromJson(missing), throwsFormatException);
    expect(
        () => ProductAvailability.fromJson(
            {...availabilityJson(), 'minimum_available': 9}),
        throwsFormatException);
    expect(
        () => ProductAvailability.fromJson(
            {...availabilityJson(), 'minimum_available': -1}),
        throwsFormatException);
  });

  test(
      'Server failure produces an Indonesian recovery message without raw diagnostics',
      () async {
    final client =
        MockClient((_) async => http.Response('SQL private detail', 500));
    await expectLater(
        ProductApiService(
                baseUri: Uri.parse('https://example.test/api/v1/'),
                client: client)
            .fetchAvailability(
                3, DateTime(2026, 11, 18), DateTime(2026, 11, 20)),
        throwsA(isA<AuthFailure>().having((error) => error.message, 'message',
            'Ketersediaan belum dapat dimuat. Silakan coba lagi.')));
    client.close();
  });
}
