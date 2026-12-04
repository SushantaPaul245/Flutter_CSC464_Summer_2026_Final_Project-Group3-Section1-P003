// =============================================================================
// TASK: PAYMENT METHOD SCREEN.
//
// The customer lands here after filling in their delivery details. It shows the
// SSLCommerz channels:
//     bKash        - mobile wallet, phone number + OTP + PIN
//     Nagad        - mobile wallet, phone number + OTP + PIN
//     Card         - Visa / Mastercard / Amex, debit or credit
//     Bank transfer- account details
//     Cash on delivery
//
// Choosing a method does NOT charge anything. It decides which screen comes
// next, and in live mode which channel SSLCommerz pre-selects.
// =============================================================================

import 'package:flutter/material.dart';

import 'payment.dart';
import 'payment_service.dart';
import 'app_theme.dart';
import 'payment_widgets.dart';
import 'mock_wallet_screen.dart';
import 'mock_card_screen.dart';

class PaymentMethodScreen extends StatefulWidget {
  // TASK: The order this payment belongs to. The order document already exists
  // in Firestore at this point with paymentStatus "pending".
  final String orderId;
  final double amount;
  final String customerName;
  final String customerPhone;
  final String customerAddress;

  const PaymentMethodScreen({
    super.key,
    required this.orderId,
    required this.amount,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
  });

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  // TASK: Which tile is currently selected. bKash is the common default in
  // Bangladesh, so it starts selected.
  PaymentMethod _selected = PaymentMethod.bkash;

  // TASK: The methods offered, in the order they appear on screen.
  static const List<PaymentMethod> _methods = [
    PaymentMethod.bkash,
    PaymentMethod.nagad,
    PaymentMethod.card,
    PaymentMethod.bankTransfer,
    PaymentMethod.cashOnDelivery,
  ];

  // ---------------------------------------------------------------------------
  // TASK: Route the customer to the right next screen, then PASS THE RESULT UP.
  //
  // THE BUG THIS FIXES:
  //   This method used to call Navigator.push() and throw the return value
  //   away. The payment screens do their job and pop with a PaymentResult, but
  //   a discarded push means that result landed HERE and stopped. The customer
  //   paid, got the success tick, tapped "View invoice" - and was dumped back
  //   on this method-picker screen, because popping the wallet screen simply
  //   reveals whatever pushed it.
  //
  //   Checkout was still sitting on its own `await Navigator.push(...)`, which
  //   only completed when the customer eventually pressed back. Back returns
  //   null, checkout read that as "never chose a method", and the order stayed
  //   pending forever. Hence "unpaid" on the invoice and in the order list.
  //
  //   The fix: await the pushed screen, and if it hands back a result, pop
  //   ourselves and carry that result up to checkout.
  // ---------------------------------------------------------------------------
  Future<void> _continue() async {
    // TASK: Cash on delivery takes no payment now, so there is no screen to
    // push - answer immediately.
    if (_selected == PaymentMethod.cashOnDelivery) {
      Navigator.pop(
        context,
        PaymentResult(
          success: true,
          // TASK: A unique reference even for COD, so the rider has something
          // to quote and the order is traceable.
          transactionId: TransactionId.generate('cod'),
          method: PaymentMethod.cashOnDelivery.code,
          amount: widget.amount,
        ),
      );
      return;
    }

    // TASK: Decide which screen handles this method.
    final Widget nextScreen;

    if (_selected.isMobileWallet) {
      // TASK: Wallets share one flow: phone number -> OTP -> PIN -> charged.
      nextScreen = MockWalletScreen(
        method: _selected,
        orderId: widget.orderId,
        amount: widget.amount,
      );
    } else {
      // TASK: Card and bank transfer share the details form, which shows
      // different fields depending on which one was picked.
      nextScreen = MockCardScreen(
        method: _selected,
        orderId: widget.orderId,
        amount: widget.amount,
        customerName: widget.customerName,
      );
    }

    // TASK: AWAIT the screen. This is the line that was missing.
    final result = await Navigator.push<PaymentResult?>(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
    );

    // TASK: The screen may have taken a while; make sure we are still here.
    if (!mounted) return;

    // TASK: null means the customer backed out without finishing. Stay on this
    // screen so they can pick a different method or try again.
    if (result == null) return;

    // TASK: Carry the result up to the checkout screen, which writes it onto
    // the order and then shows the confirmation and invoice.
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment method')),

      body: Column(
        children: [
          // TASK: Show the simulation warning whenever the sandbox is on.
          if (PaymentService.useSandboxSimulator) const SandboxBanner(),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                // TASK: The amount being charged, shown before any method is
                // picked so it is never a surprise.
                AmountHeader(amount: widget.amount, orderId: widget.orderId),

                const SizedBox(height: 24),
                const Text(
                  'Choose how to pay',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),

                // TASK: One tile per method.
                ..._methods.map((method) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PaymentTile(
                        method: method,
                        selected: _selected == method,
                        onTap: () => setState(() => _selected = method),
                      ),
                    )),

                const SizedBox(height: 8),

                // TASK: Explain who actually processes the payment. Customers
                // trust a checkout more when the processor is named.
                // TASK: The whole Row is const. useSandboxSimulator is a
                // `static const bool`, so the compiler can resolve the ternary
                // at build time and bake the finished widget in once.
                const Row(
                  children: [
                    Icon(Icons.lock_outline,
                        size: 15, color: AppColors.muted),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Demo payment. A real shop would send you to the '
                        'gateway\'s own page to enter your PIN, which needs a '
                        'server this project deliberately does not have.',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),

      // TASK: Continue button, pinned to the bottom.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: ElevatedButton(
            onPressed: _continue,
            child: Text(
              _selected == PaymentMethod.cashOnDelivery
                  ? 'Confirm order'
                  : 'Continue with ${_selected.label}',
            ),
          ),
        ),
      ),
    );
  }
}
