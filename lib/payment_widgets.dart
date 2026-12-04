// =============================================================================
// TASK: Visual pieces used by the payment screens.
//
// Contains:
//   BrandMark        - the bKash / Nagad / Visa / bank logo tile
//   PaymentTile      - one selectable row on the payment method screen
//   AmountHeader     - the "you are paying X" banner
//   OtpBoxes         - the six-box OTP entry row
//   SandboxBanner    - the unmissable "this is a simulation" strip
//
// ABOUT THE LOGOS:
//   bKash, Nagad, Visa and Mastercard logos are registered trademarks. This
//   file draws simple wordmarks in the brands' colours rather than shipping
//   their artwork, so the project has no licensing problem.
//   For production, download the official merchant assets from each provider's
//   brand kit, drop them in assets/payment/, and swap BrandMark's body for an
//   Image.asset. You are allowed to display their logos once you are an
//   approved merchant.
// =============================================================================

import 'package:flutter/material.dart';

import 'payment.dart';
import 'app_theme.dart';

// -----------------------------------------------------------------------------
// TASK: Brand colours, kept in one place.
// -----------------------------------------------------------------------------
class BrandColors {
  static const Color bkash = Color(0xFFE2136E);      // bKash magenta
  static const Color nagad = Color(0xFFEC1C24);      // Nagad red
  static const Color visa = Color(0xFF1A1F71);       // Visa navy
  static const Color mastercard = Color(0xFFEB001B); // Mastercard red
  static const Color bank = Color(0xFF1E3A5F);       // generic bank navy
}

// -----------------------------------------------------------------------------
// TASK: Draw the logo tile for one payment method.
// -----------------------------------------------------------------------------
class BrandMark extends StatelessWidget {
  final PaymentMethod method;
  final double size;

  const BrandMark({super.key, required this.method, this.size = 46});

  @override
  Widget build(BuildContext context) {
    switch (method) {
      // TASK: bKash - magenta tile with the lowercase-b wordmark.
      case PaymentMethod.bkash:
        return _wordmark('bKash', BrandColors.bkash);

      // TASK: Nagad - red tile.
      case PaymentMethod.nagad:
        return _wordmark('Nagad', BrandColors.nagad);

      // TASK: Card - the VISA wordmark, since Visa is the card scheme the user
      // will recognise on the tile. Mastercard and Amex are accepted too and
      // are listed in the tile's hint text.
      case PaymentMethod.card:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: const Text(
            'VISA',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: -0.4,
              color: BrandColors.visa,
            ),
          ),
        );

      // TASK: Bank transfer - a generic bank glyph.
      case PaymentMethod.bankTransfer:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BrandColors.bank.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.account_balance,
              color: BrandColors.bank, size: 22),
        );

      // TASK: Cash on delivery.
      case PaymentMethod.cashOnDelivery:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.mintSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.payments_outlined,
              color: AppColors.mint, size: 22),
        );
    }
  }

  // TASK: Shared coloured tile with a white wordmark on it.
  Widget _wordmark(String text, Color color) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: Colors.white,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: One selectable payment method row.
// -----------------------------------------------------------------------------
class PaymentTile extends StatelessWidget {
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  const PaymentTile({
    super.key,
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          // TASK: A selected tile gets a thicker mint border.
          border: Border.all(
            color: selected ? AppColors.mint : AppColors.line,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            // TASK: The brand logo on the left.
            BrandMark(method: method),
            const SizedBox(width: 14),

            // TASK: Label and hint text.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.label,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    method.hint,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),

            // TASK: Radio indicator on the right.
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.mint : AppColors.line,
                  width: 1.8,
                ),
                color: selected ? AppColors.mint : Colors.transparent,
              ),
              child: selected
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: The "you are paying" banner shown at the top of every payment step,
// so the amount is never hidden from the customer.
// -----------------------------------------------------------------------------
class AmountHeader extends StatelessWidget {
  final double amount;
  final String orderId;
  final Color? accent;

  const AmountHeader({
    super.key,
    required this.amount,
    required this.orderId,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.mint;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Text('Amount to pay',
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 6),
          // TASK: The charge amount, large and unmissable.
          Text(
            Formatters.money(amount),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Order #${Formatters.shortId(orderId)}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: Six-box OTP display. The boxes are decorative - a single hidden
// TextField behind them holds the real value, which is the standard way to
// build this so paste and autofill keep working.
// -----------------------------------------------------------------------------
class OtpBoxes extends StatelessWidget {
  final String value;
  final int length;
  final Color accent;

  const OtpBoxes({
    super.key,
    required this.value,
    this.length = 6,
    this.accent = AppColors.mint,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(length, (index) {
        // TASK: Show the digit if it has been typed, otherwise leave the box empty.
        final filled = index < value.length;
        final isNext = index == value.length;

        return Container(
          width: 44,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              // TASK: Highlight the box the next digit will land in.
              color: isNext ? accent : AppColors.line,
              width: isNext ? 1.8 : 1,
            ),
          ),
          child: Text(
            filled ? value[index] : '',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        );
      }),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: The simulation warning strip.
//
// Every screen in the sandbox payment flow shows this. It has to be impossible
// to miss - a fake payment screen that looks real is a phishing screen, and the
// only thing separating this demo from one is that it says so loudly.
// -----------------------------------------------------------------------------
class SandboxBanner extends StatelessWidget {
  const SandboxBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: AppColors.amber.withValues(alpha: 0.15),
      child: const Row(
        children: [
          Icon(Icons.science_outlined,
              size: 16, color: Color(0xFF854F0B)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sandbox simulation. No real money moves and nothing you type '
              'here is sent anywhere.',
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Color(0xFF854F0B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
