// =============================================================================
// TASK: Model everything related to a payment.
//
// Contains:
//   PaymentMethod  - which gateway channel the customer picked
//   CardDetails    - card form data (TRANSIENT - never written to Firestore)
//   BankAccount    - bank transfer details
//   PaymentResult  - what comes back from the gateway
//
// SECURITY NOTE, read this before changing anything here:
//   CardDetails holds a full card number and CVV only while the user is on the
//   card form screen. It is destroyed the moment the screen closes. Storing a
//   full card number (PAN) or a CVV anywhere - Firestore, SharedPreferences, a
//   log line - requires PCI-DSS certification and is illegal without it.
//   Only the masked last-4 digits ever leave this file.
// =============================================================================

import 'dart:math';

// -----------------------------------------------------------------------------
// TASK: Generate a unique, random reference for each payment attempt.
//
// WHY RANDOM RATHER THAN A TIMESTAMP:
//   The old code used DateTime.now().millisecondsSinceEpoch. That is unique,
//   but it is also guessable and it leaks information - anyone holding two of
//   your receipts can read off exactly how far apart the purchases were, and
//   can guess neighbouring transaction IDs by counting milliseconds. A
//   reference that appears on a printed invoice should not be enumerable.
//
// FORMAT:  BKASH-7K2MQ-9XF4A
//   prefix = the channel, so support can tell at a glance where to look
//   then 10 random characters in two groups, for readability over the phone
//
// The alphabet deliberately omits I, L, O, 0 and 1, because a customer reading
// a reference aloud - or a shop worker copying it off a printout - confuses
// those constantly.
// -----------------------------------------------------------------------------
class TransactionId {
  // TASK: Random.secure() draws from the OS entropy source. Plain Random() is
  // seeded predictably and is the wrong tool for anything identifier-shaped.
  static final Random _random = Random.secure();

  // TASK: 31 unambiguous characters.
  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String generate(String methodCode) {
    // TASK: Turn "bank_transfer" into "BANKTRANSFER" for the prefix.
    final prefix = methodCode.toUpperCase().replaceAll('_', '');

    // TASK: 10 random characters. With a 31-character alphabet that is about
    // 8.2e14 combinations - collisions are not a practical concern here.
    final body = List.generate(
      10,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();

    // TASK: Split into two 5-character groups so it can be read out loud.
    return '$prefix-${body.substring(0, 5)}-${body.substring(5)}';
  }
}

// -----------------------------------------------------------------------------
// TASK: The payment channels the checkout offers.
// -----------------------------------------------------------------------------
enum PaymentMethod {
  bkash,        // bKash mobile financial service
  nagad,        // Nagad mobile financial service
  card,         // Visa / Mastercard debit or credit
  bankTransfer, // Direct bank account transfer
  cashOnDelivery,
}

// TASK: Helpers that turn the enum into the strings shown in the UI and stored
// in the Firestore order document.
extension PaymentMethodInfo on PaymentMethod {
  // TASK: The value written to /orders.paymentMethod.
  String get code {
    switch (this) {
      case PaymentMethod.bkash:
        return 'bkash';
      case PaymentMethod.nagad:
        return 'nagad';
      case PaymentMethod.card:
        return 'card';
      case PaymentMethod.bankTransfer:
        return 'bank_transfer';
      case PaymentMethod.cashOnDelivery:
        return 'cod';
    }
  }

  // TASK: The label shown on the payment method tiles.
  String get label {
    switch (this) {
      case PaymentMethod.bkash:
        return 'bKash';
      case PaymentMethod.nagad:
        return 'Nagad';
      case PaymentMethod.card:
        return 'Debit or credit card';
      case PaymentMethod.bankTransfer:
        return 'Bank transfer';
      case PaymentMethod.cashOnDelivery:
        return 'Cash on delivery';
    }
  }

  // TASK: One line of helper text under each tile.
  String get hint {
    switch (this) {
      case PaymentMethod.bkash:
        return 'Pay from your bKash wallet';
      case PaymentMethod.nagad:
        return 'Pay from your Nagad wallet';
      case PaymentMethod.card:
        return 'Visa, Mastercard, American Express';
      case PaymentMethod.bankTransfer:
        return 'Transfer from your bank account';
      case PaymentMethod.cashOnDelivery:
        return 'Pay the rider when your order arrives';
    }
  }

  // TASK: True for the wallet channels that use a phone number + OTP + PIN.
  bool get isMobileWallet =>
      this == PaymentMethod.bkash || this == PaymentMethod.nagad;
}

// -----------------------------------------------------------------------------
// TASK: Card / bank form data.
//
// This object lives ONLY in the State of the card screen. It is never put into
// a provider, never serialised, and never sent to Firestore.
// -----------------------------------------------------------------------------
class CardDetails {
  final String cardNumber;   // full PAN - transient only
  final String holderName;
  final String expiryMonth;
  final String expiryYear;
  final String cvv;          // transient only, never stored
  final String cardType;     // "debit" or "credit"
  final String bankName;
  final String accountNumber; // bank account number for transfer

  const CardDetails({
    required this.cardNumber,
    required this.holderName,
    required this.expiryMonth,
    required this.expiryYear,
    required this.cvv,
    required this.cardType,
    required this.bankName,
    this.accountNumber = '',
  });

  // ---------------------------------------------------------------------------
  // TASK: Detect the card scheme from the leading digits, so the form can show
  // the right brand mark while the user types.
  // ---------------------------------------------------------------------------
  static String detectBrand(String number) {
    final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'unknown';
    if (digits.startsWith('4')) return 'visa';
    if (RegExp(r'^5[1-5]').hasMatch(digits)) return 'mastercard';
    if (RegExp(r'^2[2-7]').hasMatch(digits)) return 'mastercard';
    if (RegExp(r'^3[47]').hasMatch(digits)) return 'amex';
    return 'unknown';
  }

  // TASK: The ONLY card information allowed to leave this object.
  // "4111 1111 1111 1111" becomes "**** 1111".
  String get maskedNumber {
    final digits = cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4) return '****';
    return '**** ${digits.substring(digits.length - 4)}';
  }

  // TASK: Mask a bank account number the same way: "**** 4471".
  String get maskedAccount {
    final digits = accountNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4) return '';
    return '**** ${digits.substring(digits.length - 4)}';
  }

  String get brand => detectBrand(cardNumber);

  // ---------------------------------------------------------------------------
  // TASK: Luhn checksum - the standard algorithm every card number satisfies.
  // Catches typos before the form is submitted. It does NOT prove the card is
  // real or funded; only the gateway can tell you that.
  // ---------------------------------------------------------------------------
  static bool isValidCardNumber(String number) {
    final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 13 || digits.length > 19) return false;

    int sum = 0;
    bool doubleIt = false;

    // TASK: Walk the digits right to left, doubling every second one.
    for (int i = digits.length - 1; i >= 0; i--) {
      int digit = int.parse(digits[i]);
      if (doubleIt) {
        digit *= 2;
        // TASK: A doubled digit above 9 has its digits added together.
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      doubleIt = !doubleIt;
    }

    // TASK: A valid number's total is divisible by 10.
    return sum % 10 == 0;
  }
}

// -----------------------------------------------------------------------------
// TASK: What a payment attempt returns, whichever channel was used.
// This IS safe to store - it holds no secrets.
// -----------------------------------------------------------------------------
class PaymentResult {
  final bool success;
  final String transactionId;   // SSLCommerz tran_id / val_id
  final String method;          // "bkash", "nagad", "card", "bank_transfer"
  final double amount;
  final String currency;
  final String? maskedAccount;  // "**** 1111" or "0171****89"
  final String? cardBrand;      // "visa", "mastercard"
  final String? cardType;       // "debit" or "credit"
  final String? bankName;
  final String? failureReason;

  const PaymentResult({
    required this.success,
    required this.transactionId,
    required this.method,
    required this.amount,
    this.currency = 'BDT',
    this.maskedAccount,
    this.cardBrand,
    this.cardType,
    this.bankName,
    this.failureReason,
  });

  // ---------------------------------------------------------------------------
  // TASK: Convert into the `payment` map stored on the order document.
  // Notice what is absent: no PIN, no OTP, no CVV, no full card number.
  // ---------------------------------------------------------------------------
  Map<String, dynamic> toMap() {
    return {
      'method': method,
      'transactionId': transactionId,
      'amount': amount,
      'currency': currency,
      // TASK: Cash on delivery is CONFIRMED but not PAID - no money has moved
      // yet. Stamping it 'paid' would put a PAID mark on the invoice of an
      // order the customer has not handed a taka over for, and would hide it
      // from the shop's list of orders still owing money.
      'status': method == 'cod'
          ? 'pending'
          : (success ? 'paid' : 'failed'),
      // TASK: Only include the optional fields that actually have a value, so
      // the document does not fill up with nulls.
      if (maskedAccount != null) 'maskedAccount': maskedAccount,
      if (cardBrand != null) 'cardBrand': cardBrand,
      if (cardType != null) 'cardType': cardType,
      if (bankName != null) 'bankName': bankName,
      if (failureReason != null) 'failureReason': failureReason,
    };
  }

  // TASK: Rebuild a PaymentResult when reading an order back from Firestore.
  factory PaymentResult.fromMap(Map<String, dynamic> map) {
    return PaymentResult(
      success: (map['status'] ?? '') == 'paid',
      transactionId: (map['transactionId'] ?? '') as String,
      method: (map['method'] ?? '') as String,
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      currency: (map['currency'] ?? 'BDT') as String,
      maskedAccount: map['maskedAccount'] as String?,
      cardBrand: map['cardBrand'] as String?,
      cardType: map['cardType'] as String?,
      bankName: map['bankName'] as String?,
      failureReason: map['failureReason'] as String?,
    );
  }
}
