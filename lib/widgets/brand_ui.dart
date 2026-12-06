import 'package:flutter/material.dart';

abstract final class AndazColors {
  static const cream = Color(0xFFF8F6F2);
  static const ink = Color(0xFF202020);
  static const gold = Color(0xFFD4B06A);
  static const bronze = Color(0xFF8A713E);
  static const muted = Color(0xFF756F66);
  static const line = Color(0xFFE6E0D6);
}

ThemeData andazTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AndazColors.line),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: AndazColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AndazColors.bronze,
      primary: AndazColors.ink,
      secondary: AndazColors.gold,
      surface: AndazColors.cream,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AndazColors.cream,
      foregroundColor: AndazColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AndazColors.bronze, width: 1.5),
      ),
      hintStyle: const TextStyle(color: AndazColors.muted, fontSize: 13),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AndazColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 56),
        textStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 34 : 42,
          height: compact ? 34 : 42,
          decoration: BoxDecoration(
            border: Border.all(color: AndazColors.gold),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.spa_outlined,
            color: AndazColors.bronze,
            size: 22,
          ),
        ),
        const SizedBox(width: 11),
        Text(
          'ANDAZ',
          style: TextStyle(
            fontFamily: 'Cormorant',
            fontSize: compact ? 28 : 32,
            fontWeight: FontWeight.w600,
            letterSpacing: 4,
          ),
        ),
      ],
    ),
  );
}

class EditorialHeading extends StatelessWidget {
  const EditorialHeading(
    this.text, {
    super.key,
    this.size = 34,
    this.color = AndazColors.ink,
  });
  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'Cormorant',
      fontSize: size,
      height: 1.08,
      fontWeight: FontWeight.w600,
      color: color,
    ),
  );
}

class FashionImage extends StatelessWidget {
  const FashionImage(
    this.asset, {
    super.key,
    this.alignment = Alignment.center,
  });
  final String asset;
  final Alignment alignment;

  Widget _fallback() => Container(
    color: const Color(0xFFEAE5DE),
    alignment: Alignment.center,
    child: const Icon(
      Icons.checkroom_outlined,
      size: 48,
      color: AndazColors.bronze,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(asset);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      return Image.network(
        asset,
        fit: BoxFit.cover,
        alignment: alignment,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
        errorBuilder: (_, error, stack) => _fallback(),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      alignment: alignment,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, error, stack) => _fallback(),
    );
  }
}
