import 'package:flutter/material.dart';

import '../models/exchange_rates.dart';
import '../services/app_settings.dart';
import '../services/currency_service.dart';
import '../utils/app_features.dart';
import 'brand_ui.dart';

/// Shows a PKR [amount] in the currency chosen in Settings, using live
/// rates from [CurrencyService] (REST API), with loading, error and retry.
class ConvertedPrice extends StatefulWidget {
  const ConvertedPrice({super.key, required this.amount, this.fontSize = 12});
  final int amount;
  final double fontSize;
  @override
  State<ConvertedPrice> createState() => _ConvertedPriceState();
}

class _ConvertedPriceState extends State<ConvertedPrice> {
  Future<ExchangeRates>? _rates;

  void _load({bool refresh = false}) {
    _rates = CurrencyService.instance.latest(refresh: refresh);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppSettings.instance,
    builder: (context, _) {
      final currency = AppSettings.instance.secondCurrency;
      if (!AppFeatures.liveServices || currency == null) {
        return const SizedBox.shrink();
      }
      if (_rates == null) _load();
      final style = TextStyle(fontSize: widget.fontSize, color: AndazColors.muted);
      return FutureBuilder<ExchangeRates>(
        future: _rates,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.5),
                ),
                const SizedBox(width: 8),
                Text('Converting to $currency...', style: style),
              ],
            );
          }
          final value = snapshot.data?.convert(widget.amount, currency);
          if (snapshot.hasError || value == null) {
            final reason = snapshot.hasError
                ? snapshot.error.toString()
                : '$currency is not available from the rates service.';
            return Tooltip(
              message: reason,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.cloud_off_outlined, size: widget.fontSize + 2,
                      color: AndazColors.muted),
                  const SizedBox(width: 6),
                  Text('$currency rate unavailable', style: style),
                  TextButton(
                    onPressed: () => setState(() => _load(refresh: true)),
                    child: Text('Retry', style: TextStyle(fontSize: widget.fontSize)),
                  ),
                ],
              ),
            );
          }
          return Text(
            '≈ ${formatForeign(value, currency)} · live rate',
            style: style,
          );
        },
      );
    },
  );
}
