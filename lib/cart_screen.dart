// =============================================================================
// TASK: CART SCREEN.
//
// Requirements covered here:
//   - Increase / decrease quantity
//   - Remove items
//   - Auto total calculation
//   - Continue to Checkout
//
// This screen renders whatever CartProvider currently holds. It contains no
// calculation logic of its own - the totals come straight from the provider,
// which is why they update instantly.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'cart_provider.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TASK: WATCH the cart. Any add / increase / decrease / remove anywhere in
    // the app rebuilds this screen automatically.
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your cart'),
        actions: [
          // TASK: "Clear all" - only shown when there is something to clear.
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => _confirmClearCart(context),
              child: const Text(
                'Clear all',
                style: TextStyle(
                    color: AppColors.danger, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),

      // TASK: EMPTY CART STATE - shown when the provider holds nothing.
      body: cart.isEmpty
          ? const EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Browse the shop and add a few products to get started.',
            )

          // TASK: Otherwise list every cart line.
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: cart.itemList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = cart.itemList[index];

                // TASK: Dismissible enables swipe-to-remove.
                return Dismissible(
                  key: ValueKey(item.product.id),
                  direction: DismissDirection.endToStart,

                  // TASK: The red background revealed while swiping.
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.delete_outline,
                        color: Colors.white, size: 24),
                  ),

                  // TASK: REMOVE ITEM once the swipe completes.
                  onDismissed: (_) {
                    context.read<CartProvider>().removeItem(item.product.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${item.product.name} removed')),
                    );
                  },

                  // TASK: The visible cart row.
                  //
                  // LAYOUT NOTE - why the x sits inside the text column:
                  //   It used to be a third child of the OUTER Row, alongside
                  //   the thumbnail and the text column. That meant thumbnail +
                  //   gap + x were all fixed widths competing with the text for
                  //   a narrow phone's screen, and the row overflowed to the
                  //   right. Moving the x inside the text column removes it
                  //   from that competition, and every remaining row uses
                  //   Expanded so nothing can demand more width than it has.
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TASK: Product thumbnail.
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child:
                                ProductImage(imageUrl: item.product.imageUrl),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // TASK: Everything else - name, x, unit price, the
                        // quantity control and the line total.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // TASK: Name on the left, remove button hard
                              // right, on the same line.
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.product.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.25,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),

                                  // TASK: REMOVE ITEM (alternative to swiping).
                                  // padding stripped and the tap target capped
                                  // at 30, because IconButton reserves 48x48 by
                                  // default and that is a lot of width to give
                                  // a small x on a narrow phone.
                                  SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: IconButton(
                                      icon: const Icon(Icons.close,
                                          size: 17, color: AppColors.muted),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => context
                                          .read<CartProvider>()
                                          .removeItem(item.product.id),
                                    ),
                                  ),
                                ],
                              ),

                              // TASK: Unit price reminder.
                              Text(
                                '${Formatters.money(item.product.price)} each',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11.5, color: AppColors.muted),
                              ),
                              const SizedBox(height: 8),

                              Row(
                                children: [
                                  // TASK: INCREASE / DECREASE QUANTITY control.
                                  QuantityStepper(
                                    quantity: item.quantity,
                                    onIncrease: () => context
                                        .read<CartProvider>()
                                        .increaseQuantity(item.product.id),
                                    onDecrease: () => context
                                        .read<CartProvider>()
                                        .decreaseQuantity(item.product.id),
                                  ),
                                  const SizedBox(width: 6),

                                  // TASK: LINE TOTAL = price x quantity.
                                  // FittedBox shrinks the text slightly if the
                                  // space is tight, rather than cutting it to
                                  // "Tk 13,2..." - the price is the one thing
                                  // on this row nobody wants abbreviated.
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        Formatters.money(item.lineTotal),
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

      // -----------------------------------------------------------------------
      // TASK: AUTO TOTAL CALCULATION + checkout button, pinned to the bottom.
      // Hidden entirely when the cart is empty.
      // -----------------------------------------------------------------------
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // TASK: Item count line.
                    _summaryRow(
                      'Items',
                      '${cart.totalQuantity}',
                      muted: true,
                    ),
                    const SizedBox(height: 6),

                    // TASK: Subtotal line - read directly from the provider's
                    // auto-calculated total.
                    _summaryRow(
                      'Subtotal',
                      Formatters.money(cart.totalAmount),
                      muted: true,
                    ),
                    const SizedBox(height: 6),

                    // TASK: Delivery is not known yet - the charge depends on
                    // the zone the customer picks at checkout. Saying "Free"
                    // here and then adding Tk 80 on the next screen is the kind
                    // of surprise that makes people abandon a cart.
                    _summaryRow('Delivery', 'From Tk 80', muted: true),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(color: AppColors.line, height: 1),
                    ),

                    // TASK: Items subtotal. The grand total is deliberately NOT
                    // shown here, because delivery has not been chosen yet.
                    _summaryRow(
                      'Subtotal',
                      Formatters.money(cart.totalAmount),
                      muted: false,
                    ),
                    const SizedBox(height: 14),

                    // TASK: CONTINUE TO CHECKOUT.
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CheckoutScreen(),
                          ),
                        );
                      },
                      child: const Text('Proceed to checkout'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: One label-value row in the totals block.
  // ---------------------------------------------------------------------------
  Widget _summaryRow(String label, String value, {required bool muted}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: muted ? 13.5 : 16,
            fontWeight: muted ? FontWeight.w500 : FontWeight.w800,
            color: muted ? AppColors.muted : AppColors.ink,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: muted ? 13.5 : 19,
            fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
            color: muted ? AppColors.ink : AppColors.mint,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: Ask before wiping the whole cart, so a stray tap cannot destroy it.
  // ---------------------------------------------------------------------------
  void _confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text('This removes every item from your cart.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Keep items'),
          ),
          TextButton(
            onPressed: () {
              // TASK: Empty the provider, then close the dialog.
              context.read<CartProvider>().clearCart();
              Navigator.pop(dialogContext);
            },
            child: const Text('Clear cart',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}
