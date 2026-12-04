// =============================================================================
// TASK: Represent ONE document from the Firestore collection  /orders
//
// Firestore shape this file mirrors:
//   /orders/{orderId}
//       customerName    : string
//       customerPhone   : string
//       customerAddress : string
//       items           : [ { productId, name, quantity, price } ]
//       total           : number
//       status          : "placed"
//       createdAt       : timestamp
//
//       -- added by the payment feature --
//       payment         : {
//                           method         : "bkash" | "nagad" | "card" |
//                                            "bank_transfer" | "cod"
//                           transactionId  : string
//                           amount         : number
//                           currency       : "BDT"
//                           status         : "pending" | "paid" | "failed"
//                           maskedAccount  : "**** 1111"   (masked, never full)
//                           cardBrand      : "visa" | "mastercard"
//                           cardType       : "debit" | "credit"
//                           bankName       : string
//                         }
//       paidAt          : timestamp
//
// NOTE: the class is called OrderModel (not Order) because Flutter's material
// library already exports a widget-related name clash risk with `Order`.
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

import 'delivery.dart';

// -----------------------------------------------------------------------------
// TASK: Represent ONE entry inside the order's `items` array.
// -----------------------------------------------------------------------------
class OrderItem {
  final String productId; // which product was bought
  final String name;      // product name captured at purchase time
  final int quantity;     // how many units
  final double price;     // unit price captured at purchase time

  const OrderItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  // TASK: Build an OrderItem from one map inside the Firestore `items` array.
  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: (map['productId'] ?? '') as String,
      name: (map['name'] ?? 'Unknown item') as String,
      // TASK: quantity may arrive as num, so normalise it to int.
      quantity: ((map['quantity'] ?? 0) as num).toInt(),
      // TASK: price may arrive as int or double, so normalise it to double.
      price: ((map['price'] ?? 0) as num).toDouble(),
    );
  }

  // TASK: Subtotal for this single line of the order.
  double get lineTotal => price * quantity;
}

// -----------------------------------------------------------------------------
// TASK: Represent the whole order document.
// -----------------------------------------------------------------------------
class OrderModel {
  final String id;              // the Firestore orderId
  final String customerName;    // entered on the Checkout screen
  final String customerPhone;   // entered on the Checkout screen
  final String customerAddress; // entered on the Checkout screen
  final List<OrderItem> items;  // everything that was in the cart
  final double subtotal;        // the items only
  final double deliveryCharge;  // the zone rate charged
  final String? deliveryZone;   // "inside_dhaka" / "outside_dhaka"
  final double total;           // subtotal + deliveryCharge
  final String status;          // "placed" by default
  final DateTime? createdAt;    // server timestamp, used for sorting

  // TASK: The payment sub-map. Null until the customer reaches the payment
  // screen, which is why every getter below defends against that.
  final Map<String, dynamic>? payment;
  final DateTime? paidAt;

  const OrderModel({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.items,
    required this.subtotal,
    required this.deliveryCharge,
    required this.deliveryZone,
    required this.total,
    required this.status,
    required this.createdAt,
    this.payment,
    this.paidAt,
  });

  // ---------------------------------------------------------------------------
  // TASK: FIRESTORE -> DART
  // Convert an /orders snapshot into a usable OrderModel object.
  // ---------------------------------------------------------------------------
  factory OrderModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    // TASK: The `items` field is a Firestore array. Read it as a List and map
    // each element through OrderItem.fromMap.
    final rawItems = (data['items'] ?? []) as List<dynamic>;
    final parsedItems = rawItems
        .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    return OrderModel(
      id: doc.id,
      customerName: (data['customerName'] ?? '') as String,
      customerPhone: (data['customerPhone'] ?? '') as String,
      customerAddress: (data['customerAddress'] ?? '') as String,
      items: parsedItems,

      // TASK: Delivery fields. Orders written before this feature existed have
      // none of them, so subtotal falls back to the total and the charge to
      // zero - old orders still open and still add up.
      subtotal: ((data['subtotal'] ?? data['total'] ?? 0) as num).toDouble(),
      deliveryCharge: ((data['deliveryCharge'] ?? 0) as num).toDouble(),
      deliveryZone: data['deliveryZone'] as String?,

      total: ((data['total'] ?? 0) as num).toDouble(),
      status: (data['status'] ?? 'placed') as String,

      // TASK: createdAt arrives as a Firestore Timestamp object.
      // Convert it to a normal Dart DateTime so intl can format it.
      // It can briefly be null while the server timestamp is still resolving.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),

      // TASK: Read the payment sub-map, if the order has reached payment yet.
      payment: data['payment'] == null
          ? null
          : Map<String, dynamic>.from(data['payment'] as Map),

      // TASK: When the payment cleared.
      paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
    );
  }

  // TASK: Convenience getter - total number of units in the order,
  // shown as "3 items" on the order history card.
  int get totalUnits =>
      items.fold<int>(0, (running, item) => running + item.quantity);

  // TASK: The delivery zone as a display label, for the order details screen
  // and the invoice.
  String get deliveryZoneLabel =>
      DeliveryZoneInfo.labelFromCode(deliveryZone);

  // TASK: True when this order actually carried a delivery charge. Used to hide
  // the delivery line on legacy orders that never had one.
  bool get hasDeliveryCharge => deliveryCharge > 0;

  // ---------------------------------------------------------------------------
  // TASK: PAYMENT GETTERS.
  // Each one digs into the payment map safely, so a pre-payment order (or a
  // half-written one) reads as "pending" instead of throwing.
  // ---------------------------------------------------------------------------

  // TASK: "pending" until a gateway result is attached.
  String get paymentStatus =>
      (payment?['status'] ?? 'pending') as String;

  // TASK: True only when the payment was verified.
  bool get isPaid => paymentStatus == 'paid';

  // TASK: Which channel was used: bkash, nagad, card, bank_transfer, cod.
  String? get paymentMethod => payment?['method'] as String?;

  // TASK: The gateway's reference, printed on the invoice.
  String? get transactionId => payment?['transactionId'] as String?;

  // TASK: The masked account or card tail. This is the ONLY account identifier
  // that exists anywhere in the database.
  String? get maskedAccount => payment?['maskedAccount'] as String?;

  String? get cardBrand => payment?['cardBrand'] as String?;
  String? get cardType => payment?['cardType'] as String?;
  String? get bankName => payment?['bankName'] as String?;
  String? get failureReason => payment?['failureReason'] as String?;

  // TASK: Human-readable method name for the invoice and the details screen.
  String get paymentMethodLabel {
    switch (paymentMethod) {
      case 'bkash':
        return 'bKash';
      case 'nagad':
        return 'Nagad';
      case 'card':
        return 'Debit / credit card';
      case 'bank_transfer':
        return 'Bank transfer';
      case 'cod':
        return 'Cash on delivery';
      default:
        return 'Not paid yet';
    }
  }
}
