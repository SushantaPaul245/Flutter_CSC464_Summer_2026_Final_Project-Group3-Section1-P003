// =============================================================================
// TASK: Fill an empty Firestore database with demo products so the catalog is
// not blank the first time the app runs.
//
// Triggered by the cloud-upload icon in the catalog screen's app bar.
// All images are hosted URLs (Unsplash), exactly as the project brief requires.
// Prices are in Bangladeshi Taka, matching the SSLCommerz payment flow.
//
// DEV TOOL ONLY - delete this file and its button before shipping to users.
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class SeedData {
  // ---------------------------------------------------------------------------
  // TASK: The demo catalog. Each map matches the /products document shape:
  //       name, price, category, imageUrl, description
  // ---------------------------------------------------------------------------
  static final List<Map<String, dynamic>> products = [
    {
      'name': 'Aurora Wireless Headphones',
      'price': 18900.00,
      'category': 'Audio',
      'imageUrl':
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=800&q=80',
      'description':
          'Over-ear headphones with active noise cancelling and 34 hours of '
              'battery life. Memory-foam earcups stay comfortable on long '
              'flights, and the folding hinge makes them easy to pack.',
    },
    {
      'name': 'Pulse Bluetooth Speaker',
      'price': 7950.00,
      'category': 'Audio',
      'imageUrl':
          'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=800&q=80',
      'description':
          'Pocket-sized speaker with surprising low end. IPX7 waterproofing '
              'means it survives the beach, the shower and the kitchen sink.',
    },
    {
      'name': 'Meridian Analog Watch',
      'price': 24900.00,
      'category': 'Accessories',
      'imageUrl':
          'https://images.unsplash.com/photo-1524592094714-0f0654e20314?w=800&q=80',
      'description':
          'Brushed steel case, sapphire crystal and a genuine leather strap. '
              'Water resistant to 50 metres, so it handles rain and washing up '
              'without complaint.',
    },
    {
      'name': 'Canvas Everyday Backpack',
      'price': 6400.00,
      'category': 'Accessories',
      'imageUrl':
          'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=800&q=80',
      'description':
          'Water-resistant waxed canvas with a padded 15-inch laptop sleeve, '
              'a hidden back pocket and side bottle holders.',
    },
    {
      'name': 'Nimbus Running Shoes',
      'price': 11900.00,
      'category': 'Footwear',
      'imageUrl':
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800&q=80',
      'description':
          'Lightweight foam midsole with a breathable knit upper. Built for '
              'daily road running and long enough on cushioning for race day.',
    },
    {
      'name': 'Terra Leather Sneakers',
      'price': 9800.00,
      'category': 'Footwear',
      'imageUrl':
          'https://images.unsplash.com/photo-1560769629-975ec94e6a86?w=800&q=80',
      'description':
          'Full-grain leather uppers on a cupsole base. Minimal branding, '
              'so they work with jeans on Saturday and chinos on Monday.',
    },
    {
      'name': 'Studio Mechanical Keyboard',
      'price': 14500.00,
      'category': 'Computing',
      'imageUrl':
          'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=800&q=80',
      'description':
          'Hot-swappable 75% layout with tactile brown switches, PBT keycaps '
              'and per-key backlighting. Connects by USB-C or Bluetooth.',
    },
    {
      'name': 'Orbit Wireless Mouse',
      'price': 5500.00,
      'category': 'Computing',
      'imageUrl':
          'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?w=800&q=80',
      'description':
          'Silent-click ergonomic mouse with a magnetic scroll wheel and a '
              'three-month charge. Pairs with three devices at once.',
    },
    {
      'name': 'Lumen Desk Lamp',
      'price': 7200.00,
      'category': 'Home',
      'imageUrl':
          'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=800&q=80',
      'description':
          'Adjustable arm, five brightness levels and three colour '
              'temperatures. The base doubles as a USB charging pad.',
    },
    {
      'name': 'Ceramic Pour-Over Set',
      'price': 4200.00,
      'category': 'Home',
      'imageUrl':
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800&q=80',
      'description':
          'Hand-glazed ceramic dripper with a matching 600ml carafe. Fits '
              'standard size-02 paper filters.',
    },
    {
      'name': 'Frame Instant Camera',
      'price': 13200.00,
      'category': 'Photography',
      'imageUrl':
          'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=800&q=80',
      'description':
          'Point, shoot and hold the print thirty seconds later. Built-in '
              'flash, selfie mirror and a close-up lens for detail shots.',
    },
    {
      'name': 'Voyager Camera Strap',
      'price': 3800.00,
      'category': 'Photography',
      'imageUrl':
          'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=800&q=80',
      'description':
          'Padded cotton-webbing strap with quick-adjust sliders and a safety '
              'tether. Comfortable enough for a full day of shooting.',
    },
  ];

  // ---------------------------------------------------------------------------
  // TASK: Upload every demo product to the /products collection.
  //
  // Uses a WriteBatch: all twelve documents are sent in ONE network round trip
  // and either all succeed or all fail. Much faster than twelve separate
  // .add() calls, and it cannot leave the catalog half-filled.
  // ---------------------------------------------------------------------------
  static Future<void> uploadDemoProducts() async {
    final firestore = FirebaseFirestore.instance;
    final productsRef = firestore.collection('products');

    // TASK: Do nothing if products already exist, so pressing the button twice
    // does not create duplicates.
    final existing = await productsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    // TASK: Open a batch and queue one create per demo product.
    final batch = firestore.batch();
    for (final product in products) {
      // TASK: .doc() with no argument generates a fresh productId.
      batch.set(productsRef.doc(), product);
    }

    // TASK: Send the whole batch to Firestore in one go.
    await batch.commit();
  }
}
