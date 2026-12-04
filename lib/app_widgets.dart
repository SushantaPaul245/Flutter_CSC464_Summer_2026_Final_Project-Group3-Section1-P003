// =============================================================================
// TASK: Small reusable widgets used by more than one screen.
// Keeping them here stops the screen files from becoming enormous.
//
// Contains:
//   ProductImage    - loads an imageUrl with a loader and an error fallback
//   ProductCard     - one tile in the catalog grid
//   QuantityStepper - the  -  1  +  control on the cart screen
//   StatusPill      - the coloured order-status badge
//   EmptyState      - the shared "nothing here yet" screen
// =============================================================================

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'product.dart';
import 'app_theme.dart';

// -----------------------------------------------------------------------------
// TASK: LOAD PRODUCT IMAGES FROM URLs (e.g. Unsplash links stored in Firestore).
// Handles the three states an image can be in: loading, loaded, broken.
// -----------------------------------------------------------------------------
class ProductImage extends StatelessWidget {
  final String imageUrl;
  final double? height;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.imageUrl,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    // TASK: If Firestore has no imageUrl at all, skip the network call.
    if (imageUrl.isEmpty) return _fallback();

    return CachedNetworkImage(
      imageUrl: imageUrl,
      height: height,
      width: double.infinity,
      fit: fit,

      // TASK: While the image downloads, show a soft grey shimmer block so the
      // layout does not jump.
      placeholder: (context, url) => Container(
        height: height,
        color: AppColors.line.withValues(alpha: 0.5),
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),

      // TASK: If the URL is dead or the phone is offline, show a placeholder
      // icon instead of a red error box.
      errorWidget: (context, url, error) => _fallback(),
    );
  }

  // TASK: The shared "no image" block.
  Widget _fallback() => Container(
        height: height,
        width: double.infinity,
        color: AppColors.line.withValues(alpha: 0.5),
        child: const Icon(Icons.image_not_supported_outlined,
            color: AppColors.muted, size: 32),
      );
}

// -----------------------------------------------------------------------------
// TASK: PRODUCT CATALOG - one product tile in the grid.
// Shows image, category, name and price, and calls onTap to open details.
// -----------------------------------------------------------------------------
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  // TASK: Optional. When supplied, long-pressing the tile opens the edit form.
  final VoidCallback? onLongPress;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // TASK: Tapping anywhere on the card opens the Product Details screen.
      onTap: onTap,
      // TASK: Long-pressing opens the edit form, when one was provided.
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        // TASK: Clip so the image corners follow the card's rounded corners.
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TASK: Product thumbnail loaded from imageUrl.
            // TASK: Product thumbnail.
            //
            // Expanded, not AspectRatio. AspectRatio demands a fixed height
            // based on the width, so image height + text height was a fixed
            // total - and if that total exceeded the grid cell, the card
            // overflowed. Expanded flips it round: the text takes the height
            // it needs, and the image absorbs whatever is left over. The card
            // then fits any cell size, on any screen density or font scale.
            Expanded(
              child: ProductImage(imageUrl: product.imageUrl),
            ),

            // TASK: Text block under the image.
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TASK: Category label in small uppercase.
                  Text(
                    product.category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // TASK: Product name, cut off after two lines.
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // TASK: Formatted price, e.g. "$249.00".
                  Text(
                    Formatters.money(product.price),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: CART - the increase / decrease quantity control.
// A pure UI widget: it does not know about the cart, it just reports taps.
// -----------------------------------------------------------------------------
class QuantityStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrease,
    required this.onDecrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // TASK: DECREASE button ("-").
          _stepButton(icon: Icons.remove, onTap: onDecrease),

          // TASK: Current quantity display.
          Container(
            width: 34,
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),

          // TASK: INCREASE button ("+").
          _stepButton(icon: Icons.add, onTap: onIncrease),
        ],
      ),
    );
  }

  // TASK: One square tap target used for both + and -.
  Widget _stepButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(icon, size: 17, color: AppColors.ink),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: ORDER MANAGEMENT - the coloured status badge ("PLACED", "SHIPPED"...).
// -----------------------------------------------------------------------------
class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    // TASK: Look up the colour for this status from the theme helper.
    final color = statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        // TASK: Tinted background = 12% of the status colour.
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: Shared empty-state screen (empty cart, no orders, no products yet).
// -----------------------------------------------------------------------------
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // TASK: Big soft circle holding the icon.
            Container(
              width: 78,
              height: 78,
              decoration: const BoxDecoration(
                color: AppColors.mintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: AppColors.mint),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
            ),
            // TASK: Optional call-to-action button below the message.
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
