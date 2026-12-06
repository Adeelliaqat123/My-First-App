import 'package:flutter/material.dart';

import 'brand_ui.dart';

class EditorialCollectionCard extends StatelessWidget {
  const EditorialCollectionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.count,
    required this.onTap,
  });
  final String title, subtitle, image;
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Material(
      color: AndazColors.ink,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 225),
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(
                child: FashionImage(image, alignment: const Alignment(0, -.65)),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [Color(0x66202020), Color(0xED202020)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count SAMPLE STYLES',
                      style: const TextStyle(
                        color: AndazColors.gold,
                        fontSize: 9,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    EditorialHeading(title, size: 33, color: Colors.white),
                    const SizedBox(height: 9),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.7,
                        color: Color(0xFFE4DED4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Icon(
                      Icons.arrow_forward,
                      size: 20,
                      color: AndazColors.gold,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
