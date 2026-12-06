import 'package:flutter/material.dart';

import 'brand_ui.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.icon,
    this.imageAsset,
    this.tag = 'NEW',
    this.isFavourite = false,
    this.onFavourite,
    this.onTap,
  });
  final String name;
  final String price;
  final IconData icon;
  final String? imageAsset;
  final String tag;
  final bool isFavourite;
  final VoidCallback? onFavourite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AspectRatio(
        aspectRatio: .98,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Material(
                color: const Color(0xFFEAE5DE),
                child: InkWell(
                  onTap: onTap,
                  child: imageAsset == null
                      ? Icon(icon, size: 50, color: AndazColors.bronze)
                      : FashionImage(imageAsset!),
                ),
              ),
              Positioned(
                top: 10,
                left: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AndazColors.cream,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 7,
                      letterSpacing: .7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 3,
                top: 1,
                child: IconButton(
                  tooltip: isFavourite
                      ? 'Remove from favourites'
                      : 'Save to favourites',
                  onPressed: onFavourite,
                  isSelected: isFavourite,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xE6FFFFFF),
                    minimumSize: const Size(40, 40),
                  ),
                  icon: const Icon(Icons.favorite_border_rounded, size: 19),
                  selectedIcon: const Icon(
                    Icons.favorite_rounded,
                    size: 19,
                    color: AndazColors.bronze,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 11),
      Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        price,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AndazColors.bronze,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Ready to wear',
        style: TextStyle(fontSize: 10, color: AndazColors.muted),
      ),
    ],
  );
}
