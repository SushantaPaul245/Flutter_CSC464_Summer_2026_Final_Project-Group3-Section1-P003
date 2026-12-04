// =============================================================================
// TASK: PRODUCT DETAILS SCREEN.
//
// Requirements covered here:
//   - Large image
//   - Name
//   - Price
//   - Description
//   - Add to cart
//
// A local quantity selector is included so the user can add several units at
// once instead of tapping "Add to cart" repeatedly.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'product.dart';
import 'cart_provider.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'main.dart';

class ProductDetailsScreen extends StatefulWidget {
  // TASK: The product to display. Passed in from the catalog grid, so no
  // second Firestore read is needed.
  final Product product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  // TASK: How many units the user wants to add. Local to this screen only -
  // it is not part of the cart until "Add to cart" is pressed.
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    // TASK: Read the cart so the button can say "Add more" if the product is
    // already in there.
    final cart = context.watch<CartProvider>();
    final alreadyInCart = cart.contains(product.id);

    return Scaffold(
      backgroundColor: Colors.white,

      body: CustomScrollView(
        slivers: [
          // -------------------------------------------------------------------
          // TASK: LARGE IMAGE - a collapsing header showing the product photo
          // loaded from imageUrl.
          // -------------------------------------------------------------------
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
            flexibleSpace: FlexibleSpaceBar(
              background: ProductImage(
                imageUrl: product.imageUrl,
                fit: BoxFit.cover,
              ),
            ),
          ),

          // -------------------------------------------------------------------
          // TASK: The text details block.
          // -------------------------------------------------------------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TASK: CATEGORY chip above the title.
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      product.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.mint,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // TASK: PRODUCT NAME.
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 24,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // TASK: PRICE, formatted as currency.
                  Text(
                    Formatters.money(product.price),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mint,
                    ),
                  ),

                  const SizedBox(height: 22),
                  const Divider(color: AppColors.line),
                  const SizedBox(height: 18),

                  // TASK: DESCRIPTION heading + body text.
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.description,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: AppColors.muted,
                    ),
                  ),

                  const SizedBox(height: 26),

                  // TASK: Local quantity selector (how many to add).
                  Row(
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      QuantityStepper(
                        quantity: _quantity,
                        // TASK: Increase the pending quantity.
                        onIncrease: () => setState(() => _quantity++),
                        // TASK: Decrease, but never below 1.
                        onDecrease: () => setState(() {
                          if (_quantity > 1) _quantity--;
                        }),
                      ),
                    ],
                  ),

                  // TASK: If the product is already in the cart, tell the user
                  // how many are in there so they do not double-order.
                  if (alreadyInCart) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(Icons.check_circle,
                            size: 16, color: AppColors.mint),
                        const SizedBox(width: 6),
                        Text(
                          '${cart.quantityOf(product.id)} already in your cart',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.mint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),

      // -------------------------------------------------------------------
      // TASK: ADD TO CART - the sticky bottom action bar.
      // -------------------------------------------------------------------
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              // TASK: Running subtotal for the quantity currently selected.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Subtotal',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  Text(
                    Formatters.money(product.price * _quantity),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // TASK: The actual "Add to cart" button.
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add_shopping_cart, size: 19),
                  label: const Text('Add to cart'),
                  onPressed: () {
                    // TASK: Capture the navigator NOW, while this screen is
                    // definitely still alive. NavigatorState survives its
                    // routes being popped, so this handle stays usable even
                    // after the customer leaves the details screen - unlike a
                    // BuildContext, which does not.
                    final navigator = Navigator.of(context);

                    // TASK: Push the product + chosen quantity into CartProvider.
                    // context.read is used (not watch) because this is an event
                    // handler, not a build method.
                    context.read<CartProvider>().addToCart(
                          product,
                          quantity: _quantity,
                        );

                    // TASK: Confirm the action with a snackbar that offers a
                    // shortcut straight to the cart.
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$_quantity x ${product.name} added'),
                        duration: const Duration(seconds: 2),
                        action: SnackBarAction(
                          label: 'VIEW CART',
                          onPressed: () {
                            // TASK: Close any details screens the customer has
                            // opened, then switch the bottom bar to the Cart
                            // tab. This works no matter which product's
                            // snackbar is showing, because neither call needs
                            // a live BuildContext from this screen.
                            navigator.popUntil((route) => route.isFirst);
                            MainShell.tabIndex.value = 1;
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
