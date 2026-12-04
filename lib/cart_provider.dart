// =============================================================================
// TASK: CART - hold the shopping cart in memory and rebuild the UI when it
// changes.
//
// CartProvider extends ChangeNotifier. Every method that modifies the cart ends
// with notifyListeners(), which tells Flutter "the cart changed, redraw any
// widget that is watching me". That is how the cart badge, the line totals and
// the grand total all stay in sync automatically.
//
// The cart deliberately lives ONLY on the device. It is never written to
// Firestore until the user presses "Place order" on the checkout screen.
// =============================================================================

import 'package:flutter/foundation.dart';
import 'cart_item.dart';
import 'product.dart';

class CartProvider extends ChangeNotifier {
  // TASK: The cart itself. Keyed by productId so looking up an existing line is
  // instant and a product can never be added twice as two separate rows.
  final Map<String, CartItem> _items = {};

  // TASK: Expose a read-only view of the cart to the UI.
  // UnmodifiableMapView prevents a screen from editing the cart directly and
  // bypassing notifyListeners().
  Map<String, CartItem> get items => Map.unmodifiable(_items);

  // TASK: The cart as a plain list, which is what ListView.builder wants.
  List<CartItem> get itemList => _items.values.toList();

  // TASK: How many distinct products are in the cart (number of rows).
  int get itemCount => _items.length;

  // TASK: How many total units are in the cart. This is the number shown on the
  // little red badge over the cart icon.
  int get totalQuantity =>
      _items.values.fold<int>(0, (sum, item) => sum + item.quantity);

  // ---------------------------------------------------------------------------
  // TASK: AUTO TOTAL CALCULATION.
  // Because this is a getter (recomputed on every read) and the UI rebuilds on
  // every notifyListeners(), the total updates by itself the moment a quantity
  // changes. No "recalculate" button is ever needed.
  // ---------------------------------------------------------------------------
  double get totalAmount =>
      _items.values.fold<double>(0.0, (sum, item) => sum + item.lineTotal);

  // TASK: Convenience flag used to show the "Your cart is empty" screen.
  bool get isEmpty => _items.isEmpty;

  // ---------------------------------------------------------------------------
  // TASK: ADD TO CART - called by the button on the Product Details screen.
  // If the product is already in the cart, increase its quantity instead of
  // creating a duplicate row.
  // ---------------------------------------------------------------------------
  void addToCart(Product product, {int quantity = 1}) {
    if (_items.containsKey(product.id)) {
      // TASK: Product already in cart -> bump the quantity.
      _items[product.id]!.quantity += quantity;
    } else {
      // TASK: New product -> create a fresh cart line.
      _items[product.id] = CartItem(product: product, quantity: quantity);
    }
    // TASK: Tell every listening widget to rebuild (badge, totals, cart list).
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // TASK: INCREASE QUANTITY - the "+" button on the cart screen.
  // ---------------------------------------------------------------------------
  void increaseQuantity(String productId) {
    final item = _items[productId];
    if (item == null) return; // safety: nothing to increase

    item.quantity += 1;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // TASK: DECREASE QUANTITY - the "-" button on the cart screen.
  // If the quantity would drop to 0, remove the whole line instead of leaving
  // a "0 x Product" row sitting in the cart.
  // ---------------------------------------------------------------------------
  void decreaseQuantity(String productId) {
    final item = _items[productId];
    if (item == null) return;

    if (item.quantity > 1) {
      // TASK: Still more than one unit -> just step down.
      item.quantity -= 1;
    } else {
      // TASK: Last unit -> drop the line entirely.
      _items.remove(productId);
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // TASK: REMOVE ITEM - the delete/swipe action on the cart screen.
  // Removes the line no matter how many units it holds.
  // ---------------------------------------------------------------------------
  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // TASK: Check whether a product is already in the cart.
  // The Product Details screen uses this to swap its button between
  // "Add to cart" and "In cart - view cart".
  // ---------------------------------------------------------------------------
  bool contains(String productId) => _items.containsKey(productId);

  // TASK: Read the current quantity of one product (0 if not in the cart).
  int quantityOf(String productId) => _items[productId]?.quantity ?? 0;

  // ---------------------------------------------------------------------------
  // TASK: CLEAR CART - called after an order is successfully placed, so the
  // user does not accidentally order the same items twice.
  // ---------------------------------------------------------------------------
  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
