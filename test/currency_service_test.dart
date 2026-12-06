import 'dart:async';
import 'dart:convert';

import 'package:andaz_store/models/exchange_rates.dart';
import 'package:andaz_store/services/currency_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _ok = {
  'result': 'success',
  'base_code': 'PKR',
  'time_last_update_unix': 1765065601,
  'rates': {'PKR': 1, 'USD': 0.0035, 'GBP': 0.0027},
};

CurrencyService _service(MockClientHandler handler) => CurrencyService(
  client: MockClient(handler),
  retryDelay: Duration.zero,
  timeout: const Duration(milliseconds: 50),
);

void main() {
  test('Parses rates and converts PKR amounts', () async {
    Uri? requested;
    final service = _service((request) async {
      requested = request.url;
      expect(request.headers['Accept'], 'application/json');
      return http.Response(jsonEncode(_ok), 200);
    });
    final rates = await service.latest();
    expect(requested.toString(), 'https://open.er-api.com/v6/latest/PKR');
    expect(rates.base, 'PKR');
    expect(rates.convert(10000, 'USD'), closeTo(35, 0.001));
    expect(rates.convert(10000, 'XYZ'), isNull);
    expect(formatForeign(35, 'USD'), r'$35.00');
  });

  test('Caches a successful response', () async {
    var calls = 0;
    final service = _service((_) async {
      calls++;
      return http.Response(jsonEncode(_ok), 200);
    });
    await service.latest();
    await service.latest();
    expect(calls, 1);
  });

  test('404 is reported without retrying', () async {
    var calls = 0;
    final service = _service((_) async {
      calls++;
      return http.Response('Not found', 404);
    });
    await expectLater(
      service.latest(),
      throwsA(isA<CurrencyFailure>().having((f) => f.message, 'message', contains('404'))),
    );
    expect(calls, 1);
  });

  test('Server errors are retried, then succeed', () async {
    var calls = 0;
    final service = _service((_) async {
      calls++;
      return calls < 3
          ? http.Response('Down', 500)
          : http.Response(jsonEncode(_ok), 200);
    });
    final rates = await service.latest();
    expect(rates.rates['GBP'], 0.0027);
    expect(calls, 3);
  });

  test('Timeouts and lost connections give friendly messages', () async {
    final slow = _service((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return http.Response(jsonEncode(_ok), 200);
    });
    await expectLater(
      slow.latest(),
      throwsA(isA<CurrencyFailure>().having((f) => f.message, 'message', contains('too long'))),
    );
    final offline = _service((_) async => throw http.ClientException('offline'));
    await expectLater(
      offline.latest(),
      throwsA(isA<CurrencyFailure>().having((f) => f.message, 'message', contains('internet'))),
    );
  });

  test('Malformed JSON never crashes the app', () async {
    final service = _service((_) async => http.Response('<html>', 200));
    await expectLater(service.latest(), throwsA(isA<CurrencyFailure>()));
    expect(
      () => ExchangeRates.fromJson({'result': 'error', 'error-type': 'unsupported-code'}),
      throwsFormatException,
    );
  });
}
