// =============================================================================
// TASK: ORDER CONFIRMATION SCREEN.
//
// LAYOUT NOTE - why this scrolls now:
//   The body used to be a fixed Column centred in a Padding. Fine when the
//   receipt had three rows, but the payment feature added "Paid with", the
//   masked account, the transaction reference and a second button - and on a
//   short emulator screen the content grew past the viewport, producing the
//   yellow-and-black overflow stripes.
//
//   A Column cannot shrink to fit: when its children need more room than it
//   has, it overflows rather than scrolling. A ListView gives the content as
//   much vertical space as it needs and lets the user scroll to the buttons.
// =============================================================================

import 'package:flutter/material.dart';

import 'payment.dart';
import 'app_theme.dart';
import 'payment_widgets.dart';
import 'invoice_screen.dart';
import 'order_details_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final String orderId;
  final double total;
  final int itemCount;
  final String customerName;

  // TASK: The verified payment result, so the receipt can name the method.
  final PaymentResult? paymentResult;

  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    required this.total,
    required this.itemCount,
    required this.customerName,
    this.paymentResult,
  });

  @override
  Widget build(BuildContext context) {
    // TASK: PopScope blocks the back gesture so the user cannot swipe back
    // into the checkout form of an order that is already placed.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          // TASK: ListView instead of Column - see the layout note above.
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
            children: [
              // TASK: Big green success tick.
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: AppColors.mintSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 48, color: AppColors.mint),
                ),
              ),
              const SizedBox(height: 22),

              // TASK: Confirmation headline.
              const Text(
                'Order placed',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Thanks $customerName. We are preparing your order and will '
                'call you before delivery.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, height: 1.5, color: AppColors.muted),
              ),

              const SizedBox(height: 20),

              // TASK: Brand mark of whatever paid, so the customer recognises
              // the charge on their statement.
              if (_method != null)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandMark(method: _method!, size: 34),
                      const SizedBox(width: 10),
                      Text(
                        'Paid with ${_method!.label}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              // TASK: Receipt card.
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    _row('Order number', '#${Formatters.shortId(orderId)}'),
                    const SizedBox(height: 12),
                    _row('Items', '$itemCount'),
                    const SizedBox(height: 12),
                    _row('Paid with', _methodLabel),

                    if (paymentResult?.maskedAccount != null) ...[
                      const SizedBox(height: 12),
                      _row('Account', paymentResult!.maskedAccount!),
                    ],

                    if (paymentResult != null &&
                        paymentResult!.transactionId.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _row('Transaction', paymentResult!.transactionId),
                    ],

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(color: AppColors.line, height: 1),
                    ),

                    // TASK: Grand total, delivery charge included.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink)),
                        Text(
                          Formatters.money(total),
                          style: const TextStyle(
                            fontSize: 20,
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

              // TASK: The invoice is the primary action after a payment.
              ElevatedButton.icon(
                icon: const Icon(Icons.receipt_long_outlined, size: 19),
                label: const Text('View invoice'),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceScreen(orderId: orderId),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // TASK: Secondary action - the full order record.
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetailsScreen(orderId: orderId),
                    ),
                  );
                },
                child: const Text('View order details'),
              ),
              const SizedBox(height: 6),

              // TASK: Back to the shop. popUntil(isFirst) unwinds every pushed
              // screen and lands on the bottom-navigation shell.
              TextButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text(
                  'Continue shopping',
                  style: TextStyle(
                      color: AppColors.ink, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // TASK: Turn the stored method code back into the enum so BrandMark works.
  PaymentMethod? get _method {
    switch (paymentResult?.method) {
      case 'bkash':
        return PaymentMethod.bkash;
      case 'nagad':
        return PaymentMethod.nagad;
      case 'card':
        return PaymentMethod.card;
      case 'bank_transfer':
        return PaymentMethod.bankTransfer;
      case 'cod':
        return PaymentMethod.cashOnDelivery;
      default:
        return null;
    }
  }

  String get _methodLabel => _method?.label ?? 'Not recorded';

  // TASK: One label-value row inside the receipt card.
  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
        // TASK: Flexible so a long transaction reference wraps instead of
        // overflowing the row sideways.
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
        ),
      ],
    );
  }
}
