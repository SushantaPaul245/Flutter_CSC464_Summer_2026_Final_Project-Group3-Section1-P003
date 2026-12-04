// =============================================================================
// TASK: Central design system - one place for colours, the Material theme, and
// the money/date formatters. Every screen imports from here so the app looks
// consistent and a colour change happens in exactly one file....
// ===================================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// -----------------------------------------------------------------------------
// TASK: Define the app palette.
// -----------------------------------------------------------------------------
class AppColors {
  static const Color ink = Color(0xFF141B34);        // headings, app bar
  static const Color mint = Color(0xFF00A97F);       // primary action colour
  static const Color mintSoft = Color(0xFFE3F6EF);   // chip / badge background
  static const Color surface = Color(0xFFF6F7FB);    // page background
  static const Color card = Color(0xFFFFFFFF);       // card background
  static const Color muted = Color(0xFF7C8598);      // secondary text
  static const Color line = Color(0xFFE6E9F0);       // dividers, borders
  static const Color danger = Color(0xFFE5484D);     // remove / cancel
  static const Color amber = Color(0xFFF5A524);      // "placed" status
  static const Color blue = Color(0xFF3E7BFA);       // "shipped" status
}

// -----------------------------------------------------------------------------
// TASK: Build the global ThemeData handed to MaterialApp in main.dart.
// -----------------------------------------------------------------------------
class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surface,

      // TASK: Generate a full Material 3 colour scheme from the mint accent.
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.mint,
        primary: AppColors.mint,
        surface: AppColors.surface,
      ),

      // TASK: Flat white app bars with dark text (no shadow, no tint).
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),

      // TASK: One rounded, full-width style for every primary button.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mint,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // TASK: Consistent text fields for the checkout form.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.mint, width: 1.6),
        ),
      ),

      // TASK: Cards used by the catalog grid and the order history list.
      //
      // NOTE: this is CardThemeData, not CardTheme.
      // Flutter 3.27 split these apart. CardTheme is a WIDGET you wrap around a
      // subtree; CardThemeData is the plain settings object ThemeData wants.
      // Passing CardTheme here used to work and is now a type error. The same
      // rename happened to DialogTheme, TabBarTheme and a few others, so if you
      // hit this again on a different property, add "Data" to the class name.
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: Shared formatting helpers, so prices and dates look identical on every
// screen.
// -----------------------------------------------------------------------------
class Formatters {
  // TASK: Turn 18900.0 into "Tk 18,900.00".
  //
  // The app prices in Bangladeshi Taka because SSLCommerz settles in BDT and
  // bKash and Nagad are BDT-only wallets. If you switch currency, change it
  // here AND in the gateway request in payment_service.dart - a
  // mismatch between the two is rejected by the gateway.
  static final NumberFormat _money =
      NumberFormat.currency(symbol: 'Tk ', decimalDigits: 2);

  static String money(double value) => _money.format(value);

  // TASK: Turn a DateTime into "13 Aug 2026 - 4:05 PM".
  static String dateTime(DateTime? value) {
    // TASK: createdAt can be null for a split second while the server timestamp
    // is still being written, so show a friendly placeholder.
    if (value == null) return 'Just now';
    return DateFormat('d MMM yyyy • h:mm a').format(value);
  }

  // TASK: Shorten a Firestore document ID for display: "aB3xY9kLm2" -> "AB3XY9KL".
  static String shortId(String id) {
    if (id.length <= 8) return id.toUpperCase();
    return id.substring(0, 8).toUpperCase();
  }
}

// -----------------------------------------------------------------------------
// TASK: Map an order status string to a colour, used by the status pill widget
// on the order history and order details screens.
// -----------------------------------------------------------------------------
Color statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'placed':
      return AppColors.amber;
    case 'processing':
      return AppColors.blue;
    case 'shipped':
      return AppColors.ink;
    case 'delivered':
      return AppColors.mint;
    case 'cancelled':
      return AppColors.danger;
    default:
      return AppColors.muted;
  }
}
