// =============================================================================
// TASK: CHECKOUT SCREEN.
//
// Requirements covered here:
//   - Enter customer information (Name, Phone, Address)
//   - Place order  -> writes a document into /orders in Firestore
//   - Hand off to the payment gateway
//   - Show confirmation
//
// ORDER OF OPERATIONS - this sequence is deliberate:
//     1. Validate the form
//     2. CREATE the order in Firestore with payment.status = "pending"
//     3. Open the payment screen with that orderId
//     4. Attach the returned PaymentResult to the order
//     5. Clear the cart and show the invoice
//
// The order is written BEFORE the payment because the alternative - charging
// first, then writing - loses the order entirely if the app dies in between,
// leaving a customer who has paid for nothing. A pending order with no payment
// is recoverable; a payment with no order is a support ticket.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'delivery.dart';
import 'payment.dart';
import 'cart_provider.dart';
import 'order_service.dart';
import 'app_theme.dart';
import 'order_confirmation_screen.dart';
import 'payment_method_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // TASK: A key that lets us trigger validation on the whole form at once.
  final _formKey = GlobalKey<FormState>();

  // TASK: Controllers hold whatever the user types into the three fields.
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  // TASK: The service that writes to /orders.
  final OrderService _orderService = OrderService();

  // TASK: True while the order is being saved. Drives the button spinner.
  bool _isPlacingOrder = false;

  // TASK: Which delivery zone the customer picked. Inside Dhaka is the common
  // case so it starts selected, but the customer must be able to change it -
  // the charge is never guessed from the address text.
  DeliveryZone _zone = DeliveryZone.insideDhaka;

  // ---------------------------------------------------------------------------
  // TASK: The three money figures, all derived from one source each so they
  // cannot drift apart.
  //   subtotal = the items          (CartProvider works this out)
  //   delivery = the zone charge    (delivery.dart works this out)
  //   grand    = what gets charged  (and what is written to the order)
  // ---------------------------------------------------------------------------
  double _subtotal(CartProvider cart) => cart.totalAmount;
  double get _delivery => _zone.charge;
  double _grandTotal(CartProvider cart) => _subtotal(cart) + _delivery;

  @override
  void dispose() {
    // TASK: Free the controllers when the screen closes to avoid memory leaks.
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // TASK: PLACE ORDER, then take payment.
  // ---------------------------------------------------------------------------
  Future<void> _placeOrder() async {
    // TASK: Run every field validator. Stop here if anything is invalid.
    if (!_formKey.currentState!.validate()) return;

    final cart = context.read<CartProvider>();

    // TASK: Safety check - never send an empty order to the database.
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty')),
      );
      return;
    }

    // TASK: Lock the button and show the spinner.
    setState(() => _isPlacingOrder = true);

    // TASK: Capture the values now, before the cart is cleared.
    final placedSubtotal = _subtotal(cart);
    final placedDelivery = _delivery;
    final placedTotal = _grandTotal(cart);
    final placedItemCount = cart.totalQuantity;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    String? orderId;

    try {
      // TASK: STEP 2 - write the order with payment.status "pending".
      orderId = await _orderService.placeOrder(
        customerName: name,
        customerPhone: phone,
        customerAddress: address,
        cartItems: cart.itemList,
        // TASK: All three figures are stored, not just the total. An invoice
        // that shows only a grand total cannot be checked by the customer, and
        // if the delivery rate changes later there is no way to reconstruct
        // what an old order was actually charged for postage.
        subtotal: placedSubtotal,
        deliveryCharge: placedDelivery,
        deliveryZone: _zone.code,
        total: placedTotal,
      );

      if (!mounted) return;

      // TASK: STEP 3 - open the payment method screen and wait for its result.
      // Navigator.push returns whatever the payment screen pops with.
      final result = await Navigator.push<PaymentResult?>(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentMethodScreen(
            orderId: orderId!,
            amount: placedTotal,
            customerName: name,
            customerPhone: phone,
            customerAddress: address,
          ),
        ),
      );

      if (!mounted) return;

      // TASK: The customer backed all the way out without choosing a method.
      // The order stays pending and the cart is left untouched so they can
      // try again.
      if (result == null) {
        setState(() => _isPlacingOrder = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #${Formatters.shortId(orderId)} saved but not paid. '
              'Pay for it from your order history.',
            ),
          ),
        );
        return;
      }

      // TASK: STEP 4 - record the gateway result on the order document.
      await _orderService.attachPayment(orderId: orderId, result: result);

      if (!mounted) return;

      // TASK: The payment failed or was cancelled. Keep the cart intact so the
      // customer can retry without rebuilding it.
      if (!result.success) {
        setState(() => _isPlacingOrder = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(result.failureReason ?? 'The payment did not go through.'),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      // TASK: STEP 5 - paid. Empty the cart and show the confirmation, which
      // links straight to the invoice.
      cart.clearCart();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(
            orderId: orderId!,
            total: placedTotal,
            itemCount: placedItemCount,
            customerName: name,
            paymentResult: result,
          ),
        ),
      );
    } catch (error) {
      // TASK: Something failed before or during the write. The cart and form
      // stay as they were so the customer can retry.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not place order: $error'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      // TASK: Unlock the button whether the flow succeeded or failed.
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // TASK: Watch the cart so the order summary total stays accurate.
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            // -----------------------------------------------------------------
            // TASK: ORDER SUMMARY - a compact recap of what is being bought.
            // -----------------------------------------------------------------
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.mintSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  // TASK: Items subtotal.
                  _summaryLine('${cart.totalQuantity} item(s)',
                      Formatters.money(_subtotal(cart))),
                  const SizedBox(height: 7),

                  // TASK: Delivery charge, named with the zone so it is obvious
                  // which rate is being applied and why.
                  _summaryLine(
                      'Delivery (${_zone.label})', Formatters.money(_delivery)),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 11),
                    child: Divider(color: AppColors.mint, height: 1),
                  ),

                  // TASK: GRAND TOTAL - this is the figure that gets charged
                  // and written to the order document.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink)),
                      Text(
                        Formatters.money(_grandTotal(cart)),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),

            // TASK: Section heading for the customer information form.
            const Text(
              'Delivery details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'We use this only to deliver your order.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: CUSTOMER NAME field -> saved as customerName.
            // -----------------------------------------------------------------
            _fieldLabel('Full name'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              // TASK: No hint text. The label above the box already says what
              // goes here, and a sample name sitting in the field is easy to
              // mistake for something already typed.
              decoration: const InputDecoration(),
              // TASK: Reject empty or single-character names.
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your name';
                }
                if (value.trim().length < 2) {
                  return 'Name is too short';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: PHONE field -> saved as customerPhone.
            // -----------------------------------------------------------------
            _fieldLabel('Phone number'),
            TextFormField(
              controller: _phoneController,
              // TASK: Show the numeric keypad on the phone.
              keyboardType: TextInputType.phone,
              // TASK: Digits only, and never more than 11 of them.
              //
              // A Bangladeshi mobile number is exactly 11 digits - 01 followed
              // by nine more. Blocking the 12th keystroke at the keyboard is
              // better than accepting it and complaining afterwards: the
              // customer cannot make the mistake in the first place.
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your phone number';
                }
                final digits = value.trim();
                // TASK: Exactly 11, not "at least 8" as before.
                if (digits.length != 11) {
                  return 'Phone number must be 11 digits';
                }
                // TASK: Every Bangladeshi mobile number starts 01.
                if (!digits.startsWith('01')) {
                  return 'Number must start with 01';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: ADDRESS field -> saved as customerAddress.
            // -----------------------------------------------------------------
            _fieldLabel('Delivery address'),
            TextFormField(
              controller: _addressController,
              // TASK: Multi-line box, since addresses need room.
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              // TASK: No hint text - the label above already says what to type.
              decoration: const InputDecoration(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your delivery address';
                }
                if (value.trim().length < 10) {
                  return 'Please give a fuller address';
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            // -----------------------------------------------------------------
            // TASK: DELIVERY ZONE - decides the delivery charge.
            //
            // The customer picks this rather than the app inferring it from the
            // address, because address text cannot be parsed reliably and
            // guessing wrong means either overcharging them or the shop losing
            // money on every mis-read order.
            // -----------------------------------------------------------------
            _fieldLabel('Delivery area'),
            Row(
              children: [
                Expanded(child: _zoneOption(DeliveryZone.insideDhaka)),
                const SizedBox(width: 10),
                Expanded(child: _zoneOption(DeliveryZone.outsideDhaka)),
              ],
            ),

            const SizedBox(height: 30),

            // -----------------------------------------------------------------
            // TASK: PLACE ORDER button.
            // Disabled while saving, and shows a spinner instead of its label.
            // -----------------------------------------------------------------
            ElevatedButton(
              onPressed: _isPlacingOrder ? null : _placeOrder,
              child: _isPlacingOrder
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text('Continue to payment • '
                      '${Formatters.money(_grandTotal(cart))}'),
            ),

            const SizedBox(height: 12),

            // TASK: Tell the customer what happens on the next screen, and who
            // handles the money.
            const Center(
              child: Text(
                'bKash • Nagad • Card • Bank transfer • Cash on delivery',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                'Payments processed securely by SSLCommerz',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: One label-value line inside the order summary box.
  // ---------------------------------------------------------------------------
  Widget _summaryLine(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.ink)),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: One selectable delivery-zone card, showing the charge up front so the
  // customer sees the cost of the choice before making it.
  // ---------------------------------------------------------------------------
  Widget _zoneOption(DeliveryZone zone) {
    final selected = _zone == zone;

    return InkWell(
      // TASK: Changing the zone rebuilds the whole screen, so the summary box
      // and the button label pick up the new total immediately.
      onTap: () => setState(() => _zone = zone),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.mintSoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.mint : AppColors.line,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 17,
                  color: selected ? AppColors.mint : AppColors.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    zone.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.mint : AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // TASK: The charge, stated plainly.
            Text(
              Formatters.money(zone.charge),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              zone.hint,
              style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  // TASK: Small bold label drawn above each text field.
  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
