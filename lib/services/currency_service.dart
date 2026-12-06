import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/exchange_rates.dart';

/// A readable reason for a failed rates request.
class CurrencyFailure implements Exception {
  const CurrencyFailure(this.message, {this.retryable = true});
  final String message;
  final bool retryable;
  @override
  String toString() => message;
}

/// REST client for live exchange rates (GET, JSON, timeout, retry, cache).
class CurrencyService {
  CurrencyService({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    this.retryDelay = const Duration(seconds: 1),
    this.maxAttempts = 3,
  }) : _client = client ?? http.Client();

  static final instance = CurrencyService();
  static const endpoint = 'https://open.er-api.com/v6/latest';
  static const cacheFor = Duration(hours: 1);

  final http.Client _client;
  final Duration timeout, retryDelay;
  final int maxAttempts;
  ExchangeRates? _cached;
  DateTime? _cachedAt;
  Future<ExchangeRates>? _inFlight;

  /// Latest rates for [base]; cached for an hour, shared between callers.
  Future<ExchangeRates> latest({String base = 'PKR', bool refresh = false}) {
    final cached = _cached;
    final at = _cachedAt;
    if (!refresh &&
        cached != null &&
        cached.base == base &&
        at != null &&
        DateTime.now().difference(at) < cacheFor) {
      return Future.value(cached);
    }
    return _inFlight ??= _fetchWithRetry(base).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<ExchangeRates> _fetchWithRetry(String base) async {
    for (var attempt = 1; ; attempt++) {
      try {
        final rates = await _fetch(base);
        _cached = rates;
        _cachedAt = DateTime.now();
        return rates;
      } on CurrencyFailure catch (failure) {
        if (!failure.retryable || attempt >= maxAttempts) rethrow;
        // Back off a little more each time: 1s, 2s, ...
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }

  Future<ExchangeRates> _fetch(String base) async {
    final uri = Uri.parse('$endpoint/${Uri.encodeComponent(base)}');
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'ANDAZ-Store/1.0',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const CurrencyFailure('The rates service took too long to respond.');
    } on http.ClientException {
      throw const CurrencyFailure('No internet connection. Check your network.');
    }
    switch (response.statusCode) {
      case 200:
        break;
      case 404:
        throw const CurrencyFailure(
          'Exchange rates were not found (404).',
          retryable: false,
        );
      case 429:
        throw const CurrencyFailure(
          'Too many requests. Please try again in a minute.',
          retryable: false,
        );
      case >= 500:
        throw CurrencyFailure(
          'The rates service is having problems (${response.statusCode}).',
        );
      default:
        throw CurrencyFailure(
          'Exchange rates could not be loaded (${response.statusCode}).',
          retryable: false,
        );
    }
    try {
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object');
      }
      return ExchangeRates.fromJson(body);
    } on FormatException {
      throw const CurrencyFailure(
        'The rates service sent unexpected data.',
        retryable: false,
      );
    }
  }
}
