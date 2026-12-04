// =============================================================================
// TASK: PRODUCT CATALOG - the full CRUD for /products.
//
// This is the only file in the app allowed to touch the /products collection.
// Keeping database code out of the UI means the screens stay readable and the
// queries can be changed in one place.
//
// CRUD, in Firestore terms:
//   CREATE  addProduct()      -> collection.add()
//   READ    streamProducts()  -> collection.snapshots()
//   UPDATE  updateProduct()   -> doc.update()
//   DELETE  deleteProduct()   -> doc.delete()
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'product.dart';

class ProductService {
  // TASK: Get a typed handle to the /products collection once and reuse it.
  final CollectionReference<Map<String, dynamic>> _productsRef =
      FirebaseFirestore.instance.collection('products');

  // ---------------------------------------------------------------------------
  // TASK: Stream the whole product catalog, live.
  //
  // .snapshots() opens a real-time listener: if you edit a price in the
  // Firebase console, the phone screen updates instantly without a refresh.
  // ---------------------------------------------------------------------------
  Stream<List<Product>> streamProducts() {
    return _productsRef
        // TASK: Sort products alphabetically so the grid has a stable order.
        .orderBy('name')
        .snapshots()
        // TASK: Convert the raw QuerySnapshot into a clean List<Product>.
        .map((snapshot) =>
            snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList());
  }

  // ---------------------------------------------------------------------------
  // TASK: Stream only the products belonging to one category.
  // Used when the user taps a category chip on the catalog screen.
  // ---------------------------------------------------------------------------
  Stream<List<Product>> streamProductsByCategory(String category) {
    return _productsRef
        // TASK: Firestore server-side filter - only matching docs are downloaded.
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList());
  }

  // ---------------------------------------------------------------------------
  // TASK: Fetch a single product once (not a live stream).
  // Useful when opening Product Details from a deep link or an order item.
  // ---------------------------------------------------------------------------
  Future<Product?> getProductById(String productId) async {
    final doc = await _productsRef.doc(productId).get();
    // TASK: If the document no longer exists, return null instead of crashing.
    if (!doc.exists) return null;
    return Product.fromFirestore(doc);
  }

  // ---------------------------------------------------------------------------
  // TASK: Build the list of category filter chips.
  // Firestore has no "SELECT DISTINCT", so we read the catalog once and collect
  // the unique category values on the client side.
  // ---------------------------------------------------------------------------
  Future<List<String>> getCategories() async {
    final snapshot = await _productsRef.get();

    // TASK: A Set automatically removes duplicates.
    final categories = <String>{};
    for (final doc in snapshot.docs) {
      final category = doc.data()['category'];
      if (category is String && category.isNotEmpty) {
        categories.add(category);
      }
    }

    // TASK: Return a sorted list so the chips do not jump around between builds.
    final result = categories.toList()..sort();
    return result;
  }

  // ---------------------------------------------------------------------------
  // TASK: CREATE - add a new product to the catalog.
  //
  // .add() lets Firestore generate the document ID. The alternative,
  // .doc(myId).set(), is for when you already have an ID you must match -
  // here there is nothing to match, so let Firestore pick.
  //
  // Returns the new productId in case the caller wants to open it.
  // ---------------------------------------------------------------------------
  Future<String> addProduct(Product product) async {
    final docRef = await _productsRef.add(product.toMap());
    return docRef.id;
  }

  // ---------------------------------------------------------------------------
  // TASK: UPDATE - save edits to an existing product.
  //
  // .update() changes only the fields in the map and leaves the rest of the
  // document alone. Note the difference from .set(), which REPLACES the whole
  // document - using .set() here would silently wipe any field the form does
  // not know about.
  // ---------------------------------------------------------------------------
  Future<void> updateProduct(Product product) async {
    await _productsRef.doc(product.id).update(product.toMap());
  }

  // ---------------------------------------------------------------------------
  // TASK: DELETE - remove a product from the catalog.
  //
  // Past ORDERS are unaffected. Each order stores its own copy of the item
  // name and price, so deleting a product never damages the history of what
  // customers actually bought - which is exactly why those fields were copied
  // into the order rather than referenced by ID.
  // ---------------------------------------------------------------------------
  Future<void> deleteProduct(String productId) async {
    await _productsRef.doc(productId).delete();
  }
}
