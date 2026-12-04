// =============================================================================
// TASK: Represent ONE document from the Firestore collection  /products
//
// Firestore shape this class mirrors:
//   /products/{productId}
//       name        : string
//       price       : number
//       category    : string
//       imageUrl    : string
//       description : string
//
// A Firestore document arrives in Dart as an untyped Map<String, dynamic>.
// Reading raw maps all over the UI is error-prone, so this class converts the
// map into a strongly typed object exactly once, right here.
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  // TASK: Store the Firestore document ID. It is NOT a field inside the
  // document - Firestore keeps it separately - so we capture it manually.
  final String id;

  // TASK: The five product fields required by the project brief.
  final String name;
  final double price;
  final String category;
  final String imageUrl;
  final String description;

  // TASK: Constructor. Every field is required so a Product can never be
  // half-built and crash the UI later.
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.imageUrl,
    required this.description,
  });

  // ---------------------------------------------------------------------------
  // TASK: FIRESTORE -> DART
  // Convert a raw Firestore snapshot into a Product object.
  // Every field is defensively defaulted, so one bad document in the database
  // cannot crash the whole product catalog screen.
  // ---------------------------------------------------------------------------
  factory Product.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    // TASK: Pull the field map out of the snapshot (empty map if the doc is null).
    final data = doc.data() ?? <String, dynamic>{};

    return Product(
      // TASK: doc.id is the Firestore-generated productId.
      id: doc.id,

      // TASK: Read 'name'; fall back to a placeholder if it is missing.
      name: (data['name'] ?? 'Unnamed product') as String,

      // TASK: Firestore numbers can come back as int OR double.
      // num.toDouble() safely handles both cases.
      price: ((data['price'] ?? 0) as num).toDouble(),

      // TASK: Category is used by the filter chips on the catalog screen.
      category: (data['category'] ?? 'Uncategorised') as String,

      // TASK: The remote image URL (e.g. an Unsplash link).
      imageUrl: (data['imageUrl'] ?? '') as String,

      // TASK: Long description shown on the Product Details screen.
      description: (data['description'] ?? 'No description available.') as String,
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: DART -> FIRESTORE
  // Used by the seeder (seed_data.dart) when uploading demo products.
  // ---------------------------------------------------------------------------
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'imageUrl': imageUrl,
      'description': description,
    };
  }
}
