/// Exchange rates returned by the open.er-api.com REST API.
///
/// Example response:
/// ```json
/// {"result": "success", "base_code": "PKR",
///  "time_last_update_unix": 1765065601,
///  "rates": {"PKR": 1, "USD": 0.00355, "GBP": 0.00266}}
/// ```
class ExchangeRates {
  const ExchangeRates({
    required this.base,
    required this.updatedAt,
    required this.rates,
  });

  final String base;
  final DateTime updatedAt;
  final Map<String, double> rates;

  /// Type-safe parsing; throws [FormatException] for unexpected data.
  factory ExchangeRates.fromJson(Map<String, dynamic> json) {
    if (json['result'] != 'success') {
      throw FormatException('Rates API error: ${json['error-type'] ?? 'unknown'}');
    }
    final base = json['base_code'];
    final updated = json['time_last_update_unix'];
    final rates = json['rates'];
    if (base is! String || updated is! int || rates is! Map) {
      throw const FormatException('Unexpected rates response');
    }
    final parsed = <String, double>{};
    rates.forEach((code, value) {
      if (code is String && value is num && value > 0) {
        parsed[code] = value.toDouble();
      }
    });
    if (parsed.isEmpty) throw const FormatException('No exchange rates');
    return ExchangeRates(
      base: base,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated * 1000, isUtc: true),
      rates: Map.unmodifiable(parsed),
    );
  }

  /// Converts a whole-rupee [amount]; null when the currency is not listed.
  double? convert(int amount, String currency) {
    final rate = rates[currency];
    return rate == null ? null : amount * rate;
  }
}

/// Currencies offered in Settings, with their display symbols.
const supportedCurrencies = <String, String>{
  'USD': r'$',
  'GBP': '£',
  'EUR': '€',
  'AED': 'AED ',
  'SAR': 'SAR ',
};

String formatForeign(double value, String currency) =>
    '${supportedCurrencies[currency] ?? '$currency '}${value.toStringAsFixed(2)}';
