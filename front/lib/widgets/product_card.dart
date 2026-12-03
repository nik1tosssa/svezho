import 'package:flutter/material.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final String zoneName;
  final VoidCallback onTap;
  const ProductCard({
    super.key,
    required this.product,
    required this.zoneName,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (product.status) {
      'expired' => (const Color(0xFFFFDEDA), const Color(0xFFBB3430)),
      'expiring' => (const Color(0xFFFFE3B7), const Color(0xFF80521A)),
      _ => (Palette.mint, Palette.primary),
    };
    return Semantics(
      button: true,
      label: product.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: WhiteCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 60,
                decoration: BoxDecoration(
                  color: Palette.blue,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.kitchen_outlined,
                  color: Palette.navy,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${T.amount(product.quantity)} ${T.units[product.unit]}',
                          style: const TextStyle(color: Palette.muted),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Palette.mint,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            zoneName,
                            style: const TextStyle(
                              color: Palette.primary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          T.until(product.expiresAt),
                          style: const TextStyle(
                            color: Palette.muted,
                            fontSize: 12,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: background,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '● ${T.statuses[product.status]}',
                            style: TextStyle(
                              color: foreground,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: Palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}
