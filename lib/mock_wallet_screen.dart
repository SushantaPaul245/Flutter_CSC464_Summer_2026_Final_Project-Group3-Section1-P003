// =============================================================================
// TASK: SANDBOX WALLET FLOW (bKash / Nagad) - simulation only.
//
// Four steps on one screen, driven by a step counter:
//     1. PHONE   - customer types their wallet number
//     2. OTP     - a six-digit code, generated on the device and shown on screen
//     3. PIN     - wallet PIN, checked against a fixed demo value
//     4. CHARGED - success animation, then the invoice
//
// ---------------------------------------------------------------------------
// READ THIS BEFORE COPYING THIS SCREEN INTO A REAL APP
// ---------------------------------------------------------------------------
// This is a MOCK. It exists so the project can demonstrate the flow in a demo
// or a viva without a live merchant account.
//
// In a real bKash or Nagad integration your app NEVER shows a PIN field.
// The customer is redirected to bKash's own page (see gateway_webview_screen)
// and types the PIN there. Reasons:
//
//   1. bKash's merchant agreement forbids third parties from collecting PINs.
//      Doing it gets your merchant account terminated.
//   2. An app with a bKash-branded PIN field is functionally identical to a
//      phishing app. If yours exists, you have taught your customers that
//      typing their PIN into a random app is normal, which is what makes the
//      real scams work.
//   3. You would be liable for every compromised wallet.
//
// The safeguards in this file, which you should keep if you extend it:
//   - the PIN lives in a local String and is overwritten before the screen pops
//   - the PIN and OTP are never put in the PaymentResult
//   - nothing here is written to Firestore, logged, or sent over the network
//   - the phone number is masked before it is stored on the order
//   - a sandbox banner sits on every step
// =============================================================================

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'payment.dart';
import 'app_theme.dart';
import 'payment_widgets.dart';

class MockWalletScreen extends StatefulWidget {
  final PaymentMethod method; // bkash or nagad
  final String orderId;
  final double amount;

  const MockWalletScreen({
    super.key,
    required this.method,
    required this.orderId,
    required this.amount,
  });

  @override
  State<MockWalletScreen> createState() => _MockWalletScreenState();
}

class _MockWalletScreenState extends State<MockWalletScreen> {
  // TASK: Which step of the flow is showing. 0 phone, 1 OTP, 2 PIN, 3 done.
  int _step = 0;

  // TASK: Field controllers.
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _pinController = TextEditingController();

  // TASK: The OTP this "gateway" generated. In the simulation it is displayed
  // on screen because there is no SMS to receive it from.
  String _generatedOtp = '';

  // TASK: The demo PIN. A real wallet PIN is verified by the operator, never by
  // your app, so there is nothing here to compare against in production.
  static const String _demoPin = '12345';

  // TASK: How many PIN attempts are left. Real wallets lock after three.
  int _pinAttemptsLeft = 3;

  // TASK: Inline error text for the current step.
  String? _error;

  // TASK: True while the fake network call is running.
  bool _busy = false;

  // TASK: The transaction ID this payment produced.
  String _transactionId = '';

  @override
  void dispose() {
    // TASK: Wipe the PIN buffer before the controllers are destroyed. This is
    // belt and braces - the string was never sent anywhere - but zeroing
    // sensitive input is the habit worth building.
    _pinController.text = '';
    _phoneController.dispose();
    _otpController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  // TASK: The brand colour for the wallet in use, so the screen looks like the
  // provider the customer chose.
  Color get _accent => widget.method == PaymentMethod.bkash
      ? BrandColors.bkash
      : BrandColors.nagad;

  // ---------------------------------------------------------------------------
  // TASK: STEP 1 -> 2. Validate the phone number and "send" an OTP.
  // ---------------------------------------------------------------------------
  Future<void> _submitPhone() async {
    final digits = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

    // TASK: Bangladeshi mobile numbers are 11 digits starting 01.
    if (digits.length != 11 || !digits.startsWith('01')) {
      setState(() => _error = 'Enter an 11-digit number starting with 01');
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    // TASK: Pretend to contact the gateway.
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    // TASK: Generate the six-digit code. Random() is fine for a simulation and
    // would be completely wrong for anything real - security codes need
    // Random.secure() and must be generated server-side.
    _generatedOtp = (Random().nextInt(900000) + 100000).toString();

    setState(() {
      _busy = false;
      _step = 1;
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: STEP 2 -> 3. Check the OTP.
  // ---------------------------------------------------------------------------
  Future<void> _submitOtp() async {
    if (_otpController.text.length != 6) {
      setState(() => _error = 'Enter the 6-digit code');
      return;
    }
    if (_otpController.text != _generatedOtp) {
      setState(() => _error = 'That code is not correct');
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    setState(() {
      _busy = false;
      _step = 2;
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: STEP 3 -> 4. Check the PIN and "charge" the wallet.
  // ---------------------------------------------------------------------------
  Future<void> _submitPin() async {
    if (_pinController.text.length < 4) {
      setState(() => _error = 'Enter your $_pinLabel');
      return;
    }

    // TASK: Compare against the demo PIN. Again - in production nothing in your
    // app ever sees this value, so there is nothing to compare.
    if (_pinController.text != _demoPin) {
      setState(() {
        _pinAttemptsLeft--;
        _pinController.clear();
        _error = _pinAttemptsLeft > 0
            ? 'Wrong PIN. $_pinAttemptsLeft attempt(s) left. '
                'The demo PIN is $_demoPin.'
            : 'Too many attempts. This payment has been cancelled.';
      });

      // TASK: Out of attempts - abandon the payment and return a failure.
      if (_pinAttemptsLeft <= 0) {
        await Future.delayed(const Duration(milliseconds: 1200));
        if (!mounted) return;
        Navigator.pop(
          context,
          PaymentResult(
            success: false,
            transactionId: '',
            method: widget.method.code,
            amount: widget.amount,
            failureReason: 'PIN entered incorrectly three times',
          ),
        );
      }
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    // TASK: The "charge". A real charge happens on the operator's servers and
    // your app finds out about it from a validated callback.
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    // TASK: A fresh random reference for this purchase. See TransactionId in
    // payment.dart for why this is not a timestamp.
    _transactionId = TransactionId.generate(widget.method.code);

    // TASK: Clear the PIN from memory now that it has served its purpose.
    _pinController.text = '';

    setState(() {
      _busy = false;
      _step = 3;
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: Hand the successful result back to the checkout screen.
  //
  // Look at what travels: a masked number, an amount, a transaction ID.
  // No PIN, no OTP, no full phone number.
  // ---------------------------------------------------------------------------
  void _finish() {
    final digits = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    // TASK: Mask the wallet number: 01712345678 -> 017*****678.
    final masked = digits.length == 11
        ? '${digits.substring(0, 3)}*****${digits.substring(8)}'
        : '***';

    Navigator.pop(
      context,
      PaymentResult(
        success: true,
        transactionId: _transactionId,
        method: widget.method.code,
        amount: widget.amount,
        maskedAccount: masked,
      ),
    );
  }

  // TASK: bKash says "PIN", Nagad says "PIN" too, but the label is kept
  // separate in case you localise it.
  String get _pinLabel =>
      widget.method == PaymentMethod.bkash ? 'bKash PIN' : 'Nagad PIN';

  @override
  Widget build(BuildContext context) {
    // TASK: PopScope warns before abandoning a payment mid-flow.
    return PopScope(
      canPop: _step == 0 || _step == 3,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Cancel the payment from the X button')),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          title: Text(widget.method.label),
          // TASK: An explicit cancel button, so leaving mid-payment is a
          // deliberate act rather than a stray back swipe.
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _confirmCancel(),
          ),
        ),

        body: Column(
          children: [
            const SandboxBanner(),

            // TASK: A progress bar across the four steps.
            LinearProgressIndicator(
              value: (_step + 1) / 4,
              minHeight: 3,
              backgroundColor: AppColors.line,
              valueColor: AlwaysStoppedAnimation(_accent),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 30),
                children: [
                  // TASK: The amount, repeated on every step.
                  AmountHeader(
                    amount: widget.amount,
                    orderId: widget.orderId,
                    accent: _accent,
                  ),
                  const SizedBox(height: 26),

                  // TASK: Draw whichever step is active.
                  if (_step == 0) ..._phoneStep(),
                  if (_step == 1) ..._otpStep(),
                  if (_step == 2) ..._pinStep(),
                  if (_step == 3) ..._doneStep(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: STEP 1 UI - wallet phone number.
  // ---------------------------------------------------------------------------
  List<Widget> _phoneStep() => [
        _heading('Your ${widget.method.label} number',
            'We will send a one-time code to this number.'),
        const SizedBox(height: 18),

        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          autofocus: true,
          // TASK: Digits only, capped at 11.
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 1.2),
          decoration: InputDecoration(
            hintText: '01XXXXXXXXX',
            prefixIcon: Icon(Icons.phone_android, color: _accent),
          ),
        ),

        if (_error != null) _errorText(),
        const SizedBox(height: 22),

        _primaryButton('Send code', _submitPhone),
      ];

  // ---------------------------------------------------------------------------
  // TASK: STEP 2 UI - OTP entry.
  // ---------------------------------------------------------------------------
  List<Widget> _otpStep() => [
        _heading('Enter the code',
            'Sent to ${_phoneController.text}. It expires in 3 minutes.'),
        const SizedBox(height: 18),

        // TASK: The visible six boxes.
        OtpBoxes(value: _otpController.text, accent: _accent),
        const SizedBox(height: 14),

        // TASK: The real input, kept see-through behind the boxes. Typing here
        // updates the boxes above through setState.
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          autofocus: true,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: (_) => setState(() => _error = null),
          decoration: const InputDecoration(
            hintText: 'Tap and type the 6 digits',
            isDense: true,
          ),
        ),

        const SizedBox(height: 14),

        // TASK: Because there is no real SMS, print the generated code. This
        // block is the clearest possible marker that the screen is fake, and it
        // is the first thing to delete if you ever wire up a real gateway.
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.amber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              const Icon(Icons.sms_outlined,
                  size: 16, color: Color(0xFF854F0B)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Simulated SMS: your code is $_generatedOtp',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF854F0B),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_error != null) _errorText(),
        const SizedBox(height: 20),

        _primaryButton('Verify code', _submitOtp),

        // TASK: Resend generates a fresh code.
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _generatedOtp =
                        (Random().nextInt(900000) + 100000).toString();
                    _otpController.clear();
                    _error = null;
                  }),
          child: Text('Resend code',
              style: TextStyle(color: _accent, fontWeight: FontWeight.w600)),
        ),
      ];

  // ---------------------------------------------------------------------------
  // TASK: STEP 3 UI - PIN entry and the charge.
  // ---------------------------------------------------------------------------
  List<Widget> _pinStep() => [
        _heading('Enter your $_pinLabel',
            'Confirming charges ${Formatters.money(widget.amount)} to your '
                'wallet immediately.'),
        const SizedBox(height: 18),

        TextField(
          controller: _pinController,
          keyboardType: TextInputType.number,
          // TASK: obscureText hides the PIN from anyone looking over the
          // customer's shoulder.
          obscureText: true,
          autofocus: true,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          onChanged: (_) => setState(() => _error = null),
          style: const TextStyle(fontSize: 24, letterSpacing: 12),
          decoration: const InputDecoration(hintText: '• • • • •'),
        ),

        if (_error != null) _errorText(),
        const SizedBox(height: 12),

        // TASK: State plainly that the PIN goes nowhere.
        const Row(
          children: [
            Icon(Icons.shield_outlined, size: 15, color: AppColors.muted),
            SizedBox(width: 7),
            Expanded(
              child: Text(
                'This PIN is checked on this device and discarded. It is not '
                'stored, logged, or transmitted.',
                style: TextStyle(
                    fontSize: 11.5, height: 1.4, color: AppColors.muted),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),
        _primaryButton(
            'Pay ${Formatters.money(widget.amount)}', _submitPin),
      ];

  // ---------------------------------------------------------------------------
  // TASK: STEP 4 UI - charge complete.
  // ---------------------------------------------------------------------------
  List<Widget> _doneStep() => [
        const SizedBox(height: 10),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 46, color: _accent),
          ),
        ),
        const SizedBox(height: 20),

        const Center(
          child: Text(
            'Payment successful',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '${Formatters.money(widget.amount)} charged from your '
            '${widget.method.label} wallet',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, height: 1.5, color: AppColors.muted),
          ),
        ),

        const SizedBox(height: 22),

        // TASK: Transaction receipt block.
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              _receiptRow('Transaction ID', _transactionId),
              const SizedBox(height: 10),
              _receiptRow('Wallet', _phoneController.text),
              const SizedBox(height: 10),
              _receiptRow('Paid at',
                  Formatters.dateTime(DateTime.now())),
            ],
          ),
        ),

        const SizedBox(height: 26),
        _primaryButton('View invoice', _finish),
      ];

  // ---------------------------------------------------------------------------
  // TASK: Shared small pieces.
  // ---------------------------------------------------------------------------
  Widget _heading(String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.ink)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 13, height: 1.5, color: AppColors.muted)),
        ],
      );

  Widget _errorText() => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(_error!,
            style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.danger)),
      );

  // TASK: The step's main action button, tinted with the wallet's brand colour.
  Widget _primaryButton(String label, VoidCallback onPressed) =>
      ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: _accent),
        onPressed: _busy ? null : onPressed,
        child: _busy
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                    strokeWidth: 2.2, color: Colors.white),
              )
            : Text(label),
      );

  Widget _receiptRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
          ),
        ],
      );

  // ---------------------------------------------------------------------------
  // TASK: Ask before abandoning a payment in progress.
  // ---------------------------------------------------------------------------
  void _confirmCancel() {
    // TASK: Nothing has been charged yet on steps 0-2, so just leave.
    if (_step >= 3) {
      _finish();
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel payment?'),
        content: const Text(
            'Your order stays saved and unpaid. You can pay for it later from '
            'your order history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Keep paying'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              // TASK: Return a failed result so the order stays pending.
              Navigator.pop(
                context,
                PaymentResult(
                  success: false,
                  transactionId: '',
                  method: widget.method.code,
                  amount: widget.amount,
                  failureReason: 'Cancelled by customer',
                ),
              );
            },
            child: const Text('Cancel payment',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}
