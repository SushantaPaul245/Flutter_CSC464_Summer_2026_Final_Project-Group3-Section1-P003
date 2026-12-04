// =============================================================================
// TASK: A smoke test that actually matches this app.
//
// `flutter create` writes a default test referencing a class called MyApp,
// which is the root widget of the counter demo it normally generates. Our root
// widget is EcommerceApp, so the generated test could not compile - that is
// the "The name 'MyApp' isn't a class" error.
//
// NOTE ON WHAT THIS TEST CAN AND CANNOT DO:
//   main() calls Firebase.initializeApp() before runApp(). A widget test runs
//   with no Firebase plugin attached, so pumping the full app would throw.
//   This test therefore checks the pieces that do not need a network: that the
//   theme builds, and that the cart maths in CartProvider is correct.
//
//   Testing the Firestore screens properly needs the fake_cloud_firestore
//   package, which is worth adding if you extend this project.
//
// Run with:  flutter test
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecommerce_mini_cart/app_theme.dart';
import 'package:ecommerce_mini_cart/cart_provider.dart';
import 'package:ecommerce_mini_cart/product.dart';

void main() {
  // ---------------------------------------------------------------------------
  // TASK: A product to use across the cart tests.
  // ---------------------------------------------------------------------------
  const testProduct = Product(
    id: 'test-1',
    name: 'Test Headphones',
    price: 1500.0,
    category: 'Audio',
    imageUrl: '',
    description: 'A product used only by the tests.',
  );

  // ---------------------------------------------------------------------------
  // TASK: Check the theme builds without throwing.
  // This is what catches breaking changes like CardTheme -> CardThemeData.
  // ---------------------------------------------------------------------------
  test('app theme builds', () {
    final theme = AppTheme.light;
    expect(theme, isA<ThemeData>());
    expect(theme.useMaterial3, isTrue);
  });

  // ---------------------------------------------------------------------------
  // TASK: A brand new cart is empty and totals zero.
  // ---------------------------------------------------------------------------
  test('new cart is empty', () {
    final cart = CartProvider();
    expect(cart.isEmpty, isTrue);
    expect(cart.itemCount, 0);
    expect(cart.totalQuantity, 0);
    expect(cart.totalAmount, 0.0);
  });

  // ---------------------------------------------------------------------------
  // TASK: Adding a product puts one line in the cart and sets the total.
  // ---------------------------------------------------------------------------
  test('adding a product updates the total', () {
    final cart = CartProvider();
    cart.addToCart(testProduct, quantity: 2);

    expect(cart.itemCount, 1);        // one line
    expect(cart.totalQuantity, 2);    // two units
    expect(cart.totalAmount, 3000.0); // 1500 x 2
  });

  // ---------------------------------------------------------------------------
  // TASK: Adding the same product twice must NOT create a second line.
  // This is the bug the productId-keyed map exists to prevent.
  // ---------------------------------------------------------------------------
  test('adding the same product twice merges into one line', () {
    final cart = CartProvider();
    cart.addToCart(testProduct);
    cart.addToCart(testProduct);

    expect(cart.itemCount, 1);
    expect(cart.totalQuantity, 2);
    expect(cart.totalAmount, 3000.0);
  });

  // ---------------------------------------------------------------------------
  // TASK: The +/- buttons change the quantity and the total together.
  // ---------------------------------------------------------------------------
  test('increase and decrease adjust the total', () {
    final cart = CartProvider();
    cart.addToCart(testProduct);

    cart.increaseQuantity(testProduct.id);
    expect(cart.totalQuantity, 2);
    expect(cart.totalAmount, 3000.0);

    cart.decreaseQuantity(testProduct.id);
    expect(cart.totalQuantity, 1);
    expect(cart.totalAmount, 1500.0);
  });

  // ---------------------------------------------------------------------------
  // TASK: Decreasing the last unit removes the line entirely, rather than
  // leaving a "0 x Product" row sitting in the cart.
  // ---------------------------------------------------------------------------
  test('decreasing the last unit removes the line', () {
    final cart = CartProvider();
    cart.addToCart(testProduct);

    cart.decreaseQuantity(testProduct.id);

    expect(cart.isEmpty, isTrue);
    expect(cart.contains(testProduct.id), isFalse);
  });

  // ---------------------------------------------------------------------------
  // TASK: Remove and clear both empty the cart.
  // ---------------------------------------------------------------------------
  test('remove and clear empty the cart', () {
    final cart = CartProvider();
    cart.addToCart(testProduct, quantity: 5);

    cart.removeItem(testProduct.id);
    expect(cart.isEmpty, isTrue);

    cart.addToCart(testProduct, quantity: 3);
    cart.clearCart();
    expect(cart.isEmpty, isTrue);
    expect(cart.totalAmount, 0.0);
  });

  // ---------------------------------------------------------------------------
  // TASK: Money formatting produces Taka with two decimals.
  // ---------------------------------------------------------------------------
  test('money formatter uses Taka', () {
    final formatted = Formatters.money(18900);
    expect(formatted.contains('Tk'), isTrue);
    expect(formatted.contains('18,900'), isTrue);
  });
}
