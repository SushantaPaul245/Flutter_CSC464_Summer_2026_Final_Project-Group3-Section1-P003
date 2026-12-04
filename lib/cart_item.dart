// =============================================================================
// TASK: Represent ONE line inside the shopping cart.
//
// A cart line is simply "a Product + how many of it the user wants".
// This class also knows how to turn itself into the item map that gets saved
// inside an order document:
//     { productId, name, quantity, price }
// =============================================================================

import 'product.dart';

class CartItem {
  // TASK: The full product, so the cart screen can show image, name and price
  // without needing a second trip to Firestore.
  final Product product;

  // TASK: How many units of this product are in the cart.
  // Not final, because the +/- buttons change it.
  int quantity;

  // TASK: Constructor - a new cart line always starts at quantity 1.
  CartItem({required this.product, this.quantity = 1});

  // TASK: Line total = unit price x quantity.
  // The cart screen shows this per row; the grand total sums all of them.
  double get lineTotal => product.price * quantity;

  // ---------------------------------------------------------------------------
  // TASK: Convert this cart line into the exact item map required by the
  // /orders document structure in the project brief.
  // ---------------------------------------------------------------------------
  Map<String, dynamic> toOrderItemMap() {
    return {
      'productId': product.id,   // link back to the product document
      'name': product.name,      // snapshot of the name at purchase time
      'quantity': quantity,      // how many were bought
      'price': product.price,    // snapshot of the price at purchase time
    };
  }
}
