// =============================================================================
// TASK: SANDBOX CARD / BANK TRANSFER SCREEN - simulation only.
//
// Two modes in one screen:
//
//   CARD MODE (PaymentMethod.card)
//     Card number (with live brand detection and Luhn checking)
//     Cardholder name
//     Expiry month / year
//     CVV
//     Debit or credit toggle
//     Issuing bank
//
//   BANK TRANSFER MODE (PaymentMethod.bankTransfer)
//     Bank name
//     Account holder name
//     Account number
//     Branch / routing number
//     Account type
//
// ---------------------------------------------------------------------------
// WHAT HAPPENS TO THE DATA
// ---------------------------------------------------------------------------
// The full card number and CVV exist only inside this widget's State. When the
// screen pops, they are gone. What gets returned to the checkout - and is the
// only thing written to Firestore - is:
//
//     maskedAccount : "**** 1111"
//     cardBrand     : "visa"
//     cardType      : "debit"
//     bankName      : "Dutch-Bangla Bank"
//
// Storing a full PAN or a CVV requires PCI-DSS certification. A CVV may not be
// stored after authorisation under ANY circumstances, certified or not. If you
// extend this file, do not add the card number to PaymentResult, do not print
// it, and do not pass it to another screen.
//
// In the live SSLCommerz flow this screen does not exist at all - the customer
// types their card details on SSLCommerz's PCI-compliant hosted page inside the
// WebView, and your app never touches them.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'payment.dart';
import 'app_theme.dart';
import 'payment_widgets.dart';

class MockCardScreen extends StatefulWidget {
  final PaymentMethod method; // card or bankTransfer
  final String orderId;
  final double amount;
  final String customerName;

  const MockCardScreen({
    super.key,
    required this.method,
    required this.orderId,
    required this.amount,
    required this.customerName,
  });

  @override
  State<MockCardScreen> createState() => _MockCardScreenState();
}

class _MockCardScreenState extends State<MockCardScreen> {
  final _formKey = GlobalKey<FormState>();

  // TASK: Card fields. These controllers hold sensitive values and are cleared
  // in dispose().
  final _numberController = TextEditingController();
  final _holderController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  // TASK: Bank fields.
  final _bankController = TextEditingController();
  final _accountController = TextEditingController();
  final _branchController = TextEditingController();

  // TASK: Debit or credit. Required by the brief and by the gateway, because
  // some issuers route the two differently.
  String _cardType = 'debit';

  // TASK: The scheme detected from the leading digits: visa, mastercard, amex.
  String _brand = 'unknown';

  bool _busy = false;
  bool _done = false;
  String _transactionId = '';

  // TASK: Common Bangladeshi banks, offered as a dropdown so the customer does
  // not have to type and misspell the name.
  static const List<String> _banks = [
    'BRAC Bank',
    'Dutch-Bangla Bank',
    'City Bank',
    'Eastern Bank (EBL)',
    'Islami Bank Bangladesh',
    'Standard Chartered Bangladesh',
    'Prime Bank',
    'Sonali Bank',
    'Janata Bank',
    'Other',
  ];
  String _selectedBank = 'BRAC Bank';

  bool get _isCard => widget.method == PaymentMethod.card;

  @override
  void initState() {
    super.initState();
    // TASK: Pre-fill the holder name from the delivery details, since it is
    // usually the same person.
    _holderController.text = widget.customerName.toUpperCase();
  }

  @override
  void dispose() {
    // TASK: Overwrite the sensitive buffers before releasing them.
    _numberController.text = '';
    _cvvController.text = '';
    _accountController.text = '';

    _numberController.dispose();
    _holderController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _bankController.dispose();
    _accountController.dispose();
    _branchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // TASK: Run the "authorisation".
  // ---------------------------------------------------------------------------
  Future<void> _pay() async {
    // TASK: Validate every field first.
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    // TASK: Stand in for the round trip to the acquiring bank.
    await Future.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;

    // TASK: A fresh random reference for this purchase.
    _transactionId = TransactionId.generate(widget.method.code);

    setState(() {
      _busy = false;
      _done = true;
    });
  }

  // ---------------------------------------------------------------------------
  // TASK: Return the safe summary to the checkout screen.
  //
  // Note the masking happens HERE, before the value leaves the widget. The
  // caller never has the option of seeing the full number.
  // ---------------------------------------------------------------------------
  void _finish() {
    // TASK: Build the transient details object, take what is safe from it, and
    // let it fall out of scope immediately.
    final details = CardDetails(
      cardNumber: _numberController.text,
      holderName: _holderController.text,
      expiryMonth: _expiryController.text.split('/').first.trim(),
      expiryYear: _expiryController.text.contains('/')
          ? _expiryController.text.split('/').last.trim()
          : '',
      cvv: _cvvController.text,
      cardType: _cardType,
      bankName: _selectedBank,
      accountNumber: _accountController.text,
    );

    Navigator.pop(
      context,
      PaymentResult(
        success: true,
        transactionId: _transactionId,
        method: widget.method.code,
        amount: widget.amount,
        // TASK: Masked, never full.
        maskedAccount:
            _isCard ? details.maskedNumber : details.maskedAccount,
        cardBrand: _isCard ? details.brand : null,
        cardType: _isCard ? _cardType : 'bank_account',
        bankName: _selectedBank,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_isCard ? 'Card payment' : 'Bank transfer'),
      ),
      body: Column(
        children: [
          const SandboxBanner(),
          Expanded(
            child: _done ? _successView() : _formView(),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: The details form.
  // ---------------------------------------------------------------------------
  Widget _formView() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          AmountHeader(
            amount: widget.amount,
            orderId: widget.orderId,
            accent: _isCard ? BrandColors.visa : BrandColors.bank,
          ),
          const SizedBox(height: 24),

          // TASK: Branch between the two field sets.
          if (_isCard) ..._cardFields() else ..._bankFields(),

          const SizedBox(height: 20),

          // TASK: Explain the masking policy in the UI, not just in comments.
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline,
                    size: 16, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isCard
                        ? 'Only the last 4 digits are kept with your order. The '
                            'full number and CVV are discarded when you leave '
                            'this screen.'
                        : 'Only the last 4 digits of your account number are '
                            'kept with your order.',
                    style: const TextStyle(
                        fontSize: 11.5, height: 1.45, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _isCard ? BrandColors.visa : BrandColors.bank,
            ),
            onPressed: _busy ? null : _pay,
            child: _busy
                ? const SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white),
                  )
                : Text('Pay ${Formatters.money(widget.amount)}'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: CARD FIELDS.
  // ---------------------------------------------------------------------------
  List<Widget> _cardFields() => [
        _label('Card number'),
        TextFormField(
          controller: _numberController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(19),
            // TASK: Insert a space every four digits as the user types.
            _CardNumberFormatter(),
          ],
          // TASK: Update the detected brand on every keystroke.
          onChanged: (value) => setState(
              () => _brand = CardDetails.detectBrand(value)),
          decoration: InputDecoration(
            hintText: '4111 1111 1111 1111',
            // TASK: Show the scheme mark once it is recognisable.
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: 1,
                child: Text(
                  _brand == 'unknown' ? '' : _brand.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: _brand == 'visa'
                        ? BrandColors.visa
                        : _brand == 'mastercard'
                            ? BrandColors.mastercard
                            : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Enter your card number';
            }
            // TASK: Luhn check catches mistyped digits before submission.
            if (!CardDetails.isValidCardNumber(value)) {
              return 'That card number is not valid';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        _label('Cardholder name'),
        TextFormField(
          controller: _holderController,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'As printed on the card'),
          validator: (value) => (value == null || value.trim().length < 3)
              ? 'Enter the name on the card'
              : null,
        ),
        const SizedBox(height: 16),

        // TASK: Expiry and CVV sit side by side, as on a physical card.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Expiry (MM/YY)'),
                  TextFormField(
                    controller: _expiryController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                      // TASK: Auto-insert the slash after the month.
                      _ExpiryFormatter(),
                    ],
                    decoration: const InputDecoration(hintText: '09/28'),
                    validator: _validateExpiry,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('CVV'),
                  TextFormField(
                    controller: _cvvController,
                    keyboardType: TextInputType.number,
                    // TASK: Hide the CVV while typing.
                    obscureText: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      // TASK: Amex uses 4 digits, everyone else 3.
                      LengthLimitingTextInputFormatter(
                          _brand == 'amex' ? 4 : 3),
                    ],
                    decoration: const InputDecoration(hintText: '•••'),
                    validator: (value) {
                      final need = _brand == 'amex' ? 4 : 3;
                      if (value == null || value.length != need) {
                        return '$need digits';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // TASK: DEBIT OR CREDIT - required by the brief.
        _label('Card type'),
        Row(
          children: [
            Expanded(child: _typeChip('debit', 'Debit card', Icons.credit_card)),
            const SizedBox(width: 10),
            Expanded(
                child: _typeChip('credit', 'Credit card', Icons.credit_score)),
          ],
        ),
        const SizedBox(height: 18),

        _label('Issuing bank'),
        _bankDropdown(),
      ];

  // ---------------------------------------------------------------------------
  // TASK: BANK TRANSFER FIELDS.
  // ---------------------------------------------------------------------------
  List<Widget> _bankFields() => [
        _label('Bank'),
        _bankDropdown(),
        const SizedBox(height: 16),

        _label('Account holder name'),
        TextFormField(
          controller: _holderController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Name on the account'),
          validator: (value) => (value == null || value.trim().length < 3)
              ? 'Enter the account holder name'
              : null,
        ),
        const SizedBox(height: 16),

        _label('Account number'),
        TextFormField(
          controller: _accountController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(20),
          ],
          decoration: const InputDecoration(hintText: '1234567890123'),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Enter your account number';
            }
            // TASK: Bangladeshi account numbers run roughly 13-17 digits.
            if (value.trim().length < 10) {
              return 'That account number looks too short';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        _label('Branch or routing number'),
        TextFormField(
          controller: _branchController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          decoration: const InputDecoration(hintText: '090261726'),
          validator: (value) => (value == null || value.trim().length < 6)
              ? 'Enter the branch or routing number'
              : null,
        ),
        const SizedBox(height: 18),

        // TASK: Account type, the bank-transfer equivalent of debit/credit.
        _label('Account type'),
        Row(
          children: [
            Expanded(
                child: _typeChip('debit', 'Savings', Icons.savings_outlined)),
            const SizedBox(width: 10),
            Expanded(
                child: _typeChip(
                    'credit', 'Current', Icons.account_balance_outlined)),
          ],
        ),
      ];

  // ---------------------------------------------------------------------------
  // TASK: Success view shown after the fake authorisation clears.
  // ---------------------------------------------------------------------------
  Widget _successView() {
    final accent = _isCard ? BrandColors.visa : BrandColors.bank;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
      children: [
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 46, color: accent),
          ),
        ),
        const SizedBox(height: 20),
        const Center(
          child: Text('Payment authorised',
              style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink)),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '${Formatters.money(widget.amount)} charged to your '
            '${_isCard ? '$_cardType card' : 'account'}',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, height: 1.5, color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              _row('Transaction ID', _transactionId),
              const SizedBox(height: 10),
              // TASK: The masked value, which is all that will be stored.
              _row(
                _isCard ? 'Card' : 'Account',
                _isCard
                    ? '${_brand.toUpperCase()} •••• '
                        '${_last4(_numberController.text)}'
                    : '•••• ${_last4(_accountController.text)}',
              ),
              const SizedBox(height: 10),
              _row('Bank', _selectedBank),
              const SizedBox(height: 10),
              _row('Type', _cardType == 'debit' ? 'Debit' : 'Credit'),
            ],
          ),
        ),

        const SizedBox(height: 28),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: accent),
          onPressed: _finish,
          child: const Text('View invoice'),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: Shared small pieces.
  // ---------------------------------------------------------------------------
  String _last4(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 4 ? digits.substring(digits.length - 4) : '****';
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink)),
      );

  // TASK: The debit / credit selector chip.
  Widget _typeChip(String value, String label, IconData icon) {
    final selected = _cardType == value;
    return InkWell(
      onTap: () => setState(() => _cardType = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.mintSoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.mint : AppColors.line,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 20, color: selected ? AppColors.mint : AppColors.muted),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.mint : AppColors.ink)),
          ],
        ),
      ),
    );
  }

  // TASK: The bank picker, shared by both modes.
  Widget _bankDropdown() {
    return DropdownButtonFormField<String>(
      // TASK: initialValue, not value. Flutter 3.33 renamed this to make it
      // clear the dropdown owns its own state after the first build.
      initialValue: _selectedBank,
      isExpanded: true,
      decoration: const InputDecoration(),
      items: _banks
          .map((b) => DropdownMenuItem(
                value: b,
                child: Text(b, style: const TextStyle(fontSize: 14)),
              ))
          .toList(),
      onChanged: (value) => setState(() => _selectedBank = value!),
    );
  }

  Widget _row(String label, String value) => Row(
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
  // TASK: Reject an expiry date that is missing or already past.
  // ---------------------------------------------------------------------------
  String? _validateExpiry(String? value) {
    if (value == null || !value.contains('/')) return 'MM/YY';

    final parts = value.split('/');
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);

    if (month == null || year == null) return 'MM/YY';
    if (month < 1 || month > 12) return 'Bad month';

    // TASK: Compare against the last day of the expiry month.
    final now = DateTime.now();
    final expiry = DateTime(2000 + year, month + 1, 0);
    if (expiry.isBefore(now)) return 'Expired';

    return null;
  }
}

// -----------------------------------------------------------------------------
// TASK: Format a card number as the user types: 4111111111111111 becomes
// 4111 1111 1111 1111.
// -----------------------------------------------------------------------------
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final buffer = StringBuffer();

    // TASK: Add a space after every fourth digit.
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }

    final text = buffer.toString();
    // TASK: Keep the caret at the end of the text.
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: Format the expiry as MM/YY while typing.
// -----------------------------------------------------------------------------
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // TASK: Insert the slash once the month is complete.
    final text = digits.length >= 3
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : digits;

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
