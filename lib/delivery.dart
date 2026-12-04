// =============================================================================
// TASK: DELIVERY CHARGE.
//
// The shop charges by zone:
//     Inside Dhaka   Tk 80
//     Outside Dhaka  Tk 120
//
// The rates live here and nowhere else. If the shop raises the outside-Dhaka
// charge next month, this file is the only edit - the cart, the checkout, the
// order document, the invoice PDF and the on-screen invoice all read from here.
//
// WHY THE ZONE IS PART OF THE ORDER:
//   The charge is not derived from the address text. Nobody can reliably parse
//   "House 12, Road 5, Dhanmondi" and decide which zone it is in, and guessing
//   wrong means either overcharging the customer or eating the difference. So
//   the customer picks the zone explicitly at checkout, and the choice is
//   stored on the order as a permanent record of why they were charged what
//   they were charged.
// =============================================================================

// -----------------------------------------------------------------------------
// TASK: The two delivery zones.
// -----------------------------------------------------------------------------
enum DeliveryZone {
  insideDhaka,
  outsideDhaka,
}

extension DeliveryZoneInfo on DeliveryZone {
  // ---------------------------------------------------------------------------
  // TASK: THE RATES. Change these two numbers to change the shop's pricing.
  // ---------------------------------------------------------------------------
  double get charge {
    switch (this) {
      case DeliveryZone.insideDhaka:
        return 80.0;
      case DeliveryZone.outsideDhaka:
        return 120.0;
    }
  }

  // TASK: The value written to /orders.deliveryZone.
  // Stored as a string, not the enum index, so that reordering the enum later
  // cannot silently reinterpret every historical order.
  String get code {
    switch (this) {
      case DeliveryZone.insideDhaka:
        return 'inside_dhaka';
      case DeliveryZone.outsideDhaka:
        return 'outside_dhaka';
    }
  }

  // TASK: The label on the checkout selector.
  String get label {
    switch (this) {
      case DeliveryZone.insideDhaka:
        return 'Inside Dhaka';
      case DeliveryZone.outsideDhaka:
        return 'Outside Dhaka';
    }
  }

  // TASK: One line of helper text under each option.
  String get hint {
    switch (this) {
      case DeliveryZone.insideDhaka:
        return 'Delivered in 1-2 days';
      case DeliveryZone.outsideDhaka:
        return 'Delivered in 3-5 days';
    }
  }

  // ---------------------------------------------------------------------------
  // TASK: Read a zone back from a stored order.
  // Falls back to inside-Dhaka for orders written before this feature existed,
  // so old documents still open instead of throwing.
  // ---------------------------------------------------------------------------
  static DeliveryZone fromCode(String? code) {
    switch (code) {
      case 'outside_dhaka':
        return DeliveryZone.outsideDhaka;
      case 'inside_dhaka':
      default:
        return DeliveryZone.insideDhaka;
    }
  }

  // TASK: Turn a stored code straight into its display label, for the order
  // details screen and the invoice.
  static String labelFromCode(String? code) {
    if (code == null) return 'Not recorded';
    return fromCode(code).label;
  }
}
