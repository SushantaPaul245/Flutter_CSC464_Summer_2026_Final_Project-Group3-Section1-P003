// =============================================================================
// TASK: ORDER MANAGEMENT - place orders and read order history from Firestore.
//
// Responsibilities:
//   1. placeOrder()          -> CHECKOUT: write a new document to /orders
//   2. streamOrders()        -> ORDER HISTORY: live list of all orders
//   3. streamOrdersByStatus()-> FILTER BY STATUS
//   4. getOrderById()        -> ORDER DETAILS for one order
//   5. updateOrderStatus()   -> lets an admin move an order along
//   6. attachPayment()       -> records the gateway result on the order
//   7. streamUnpaidOrders()  -> orders that were abandoned at payment
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'cart_item.dart';
import 'order_model.dart';
import 'payment.dart';

class OrderService {
  // TASK: Handle to the /orders collection.
  final CollectionReference<Map<String, dynamic>> _ordersRef =
      FirebaseFirestore.instance.collection('orders');

  // ---------------------------------------------------------------------------
  // TASK: CHECKOUT - "Place order".
  //
  // Takes the customer info typed on the checkout form plus the current cart,
  // builds the order document exactly as specified in the project brief, and
  // writes it to Firestore. Returns the new orderId so the confirmation screen
  // can display it.
  // ---------------------------------------------------------------------------
  Future<String> placeOrder({
    required String customerName,
    required String customerPhone,
    required String customerAddress,
    required List<CartItem> cartItems,
    required double subtotal,
    required double deliveryCharge,
    required String deliveryZone,
    required double total,
  }) async {
    // TASK: Convert every cart line into the { productId, name, quantity, price }
    // map required by the /orders document structure.
    final itemMaps = cartItems.map((item) => item.toOrderItemMap()).toList();

    // TASK: Assemble the complete order document.
    final orderData = <String, dynamic>{
      'customerName': customerName.trim(),
      'customerPhone': customerPhone.trim(),
      'customerAddress': customerAddress.trim(),
      'items': itemMaps,

      // TASK: The money breakdown, stored in full.
      //   subtotal       = the items only
      //   deliveryCharge = the zone rate at the time of the order
      //   total          = what the customer actually pays
      //
      // Storing all three matters because the delivery rate can change. If only
      // the total were kept, an old order would be impossible to reconcile once
      // the shop raises its postage - you could not tell whether Tk 19,020 was
      // 18,940 + 80 or 18,900 + 120.
      'subtotal': subtotal,
      'deliveryCharge': deliveryCharge,
      'deliveryZone': deliveryZone,
      'total': total,

      // TASK: Every new order starts life with status "placed",
      // as required by the brief.
      'status': 'placed',

      // TASK: The order is created BEFORE the customer pays, with the payment
      // marked pending. This ordering matters: if the app crashes or the
      // customer closes the gateway halfway through, the order still exists and
      // can be paid later, instead of the money moving with no order attached.
      'payment': {
        'method': null,
        'transactionId': null,
        'amount': total,
        'currency': 'BDT',
        'status': 'pending',
      },

      // TASK: FieldValue.serverTimestamp() asks the Firebase SERVER for the
      // time. This is safer than DateTime.now() because it cannot be faked by
      // a phone with a wrong clock, and it keeps sorting consistent worldwide.
      'createdAt': FieldValue.serverTimestamp(),
    };

    // TASK: .add() creates a new document with an auto-generated orderId.
    final docRef = await _ordersRef.add(orderData);

    // TASK: Hand the new order ID back to the checkout screen.
    return docRef.id;
  }

  // ---------------------------------------------------------------------------
  // TASK: ORDER HISTORY - stream every order, newest first.
  // ---------------------------------------------------------------------------
  Stream<List<OrderModel>> streamOrders() {
    return _ordersRef
        // TASK: Newest orders appear at the top of the history list.
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
  }

  // ---------------------------------------------------------------------------
  // TASK: FILTER BY STATUS - stream only orders matching one status value.
  //
  // NOTE: combining .where() with .orderBy() on a different field makes
  // Firestore ask for a composite index. The first time you run this, the
  // console prints a link - click it once and the index is created.
  // ---------------------------------------------------------------------------
  Stream<List<OrderModel>> streamOrdersByStatus(String status) {
    return _ordersRef
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
  }

  // ---------------------------------------------------------------------------
  // TASK: ORDER DETAILS - stream one single order document, live.
  // Streaming (not a one-off get) means a status change is reflected instantly
  // while the user is looking at the details screen.
  // ---------------------------------------------------------------------------
  Stream<OrderModel?> streamOrderById(String orderId) {
    return _ordersRef.doc(orderId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return OrderModel.fromFirestore(doc);
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: Move an order to a new status (placed -> processing -> shipped ...).
  // Demonstrates the "management" half of Order Management.
  // ---------------------------------------------------------------------------
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    // TASK: .update() changes only the named field and leaves the rest intact.
    await _ordersRef.doc(orderId).update({'status': newStatus});
  }

  // ---------------------------------------------------------------------------
  // TASK: Record the gateway result on the order.
  //
  // Called once the payment screen returns a PaymentResult. Everything the
  // result carries is safe to store: a masked account, a brand, an amount and
  // a transaction ID. There is no PIN, OTP, CVV or full card number anywhere in
  // this write - see payment.dart for why.
  // ---------------------------------------------------------------------------
  Future<void> attachPayment({
    required String orderId,
    required PaymentResult result,
  }) async {
    await _ordersRef.doc(orderId).update({
      // TASK: Replace the whole payment map with the finished result.
      'payment': result.toMap(),

      // TASK: Stamp the moment the payment cleared, server-side.
      if (result.success) 'paidAt': FieldValue.serverTimestamp(),

      // TASK: A paid order moves straight to "processing" so the shop knows to
      // pack it. A failed one stays "placed" and unpaid.
      if (result.success) 'status': 'processing',
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: Orders the customer never finished paying for.
  //
  // Useful for a "complete your payment" list and for the shop to chase
  // abandoned checkouts.
  // ---------------------------------------------------------------------------
  Stream<List<OrderModel>> streamUnpaidOrders() {
    return _ordersRef
        // TASK: Query into the nested map with dot notation.
        .where('payment.status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
  }

  // ---------------------------------------------------------------------------
  // TASK: Delete an order that was abandoned before payment.
  // Only ever called for orders that are still pending - a paid order is a
  // financial record and must never be deleted.
  // ---------------------------------------------------------------------------
  Future<void> cancelUnpaidOrder(String orderId) async {
    final doc = await _ordersRef.doc(orderId).get();
    final data = doc.data();

    // TASK: Refuse if the order has been paid.
    final paymentStatus = (data?['payment'] as Map?)?['status'];
    if (paymentStatus == 'paid') {
      throw StateError('A paid order cannot be cancelled from the app.');
    }

    await _ordersRef.doc(orderId).update({'status': 'cancelled'});
  }
}
