// =============================================================================
// TASK: INVOICE SCREEN.
//
// Shown right after a successful payment, and reachable again any time from
// the order details screen.
//
// This is an ON-SCREEN invoice only. It does not generate a PDF and does not
// open the system print dialog, because both of those need packages that reach
// into Android and iOS code, and this project is plain Flutter with Firestore
// and nothing else.
//
// Everything an invoice needs is still here - shop details, invoice number,
// date, customer, payment method and reference, itemised lines, the delivery
// charge and the total - laid out like a paper invoice so it reads correctly in
// a screenshot.
// =============================================================================

import 'package:flutter/material.dart';

import 'order_model.dart';
import 'order_service.dart';
import 'app_theme.dart';
import 'app_widgets.dart';

class InvoiceScreen extends StatefulWidget {
  final String orderId;

  const InvoiceScreen({super.key, required this.orderId});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final OrderService _orderService = OrderService();

  // TASK: The shop's own details, printed at the top of the invoice.
  static const String shopName = 'Mini Cart';
  static const String shopAddress = 'House 12, Road 5, Dhanmondi, Dhaka 1205';
  static const String shopPhone = '+880 1700 000000';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Invoice')),

      // TASK: Stream the order so the invoice reflects any later status change.
      body: StreamBuilder<OrderModel?>(
        stream: _orderService.streamOrderById(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final order = snapshot.data;
          if (order == null) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Invoice not available',
              message: 'This order could not be found.',
            );
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  // TASK: The invoice sheet, styled like a sheet of paper.
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ---------------------------------------------------
                        // TASK: HEADER - shop name and invoice number.
                        // ---------------------------------------------------
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // TASK: Shop identity. Wrapped in Expanded so a
                            // long address wraps instead of pushing the invoice
                            // number off the right edge.
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(shopName,
                                      style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                          color: AppColors.ink)),
                                  SizedBox(height: 3),
                                  // TASK: The shop's address. An invoice needs
                                  // it - it is the seller's legal identity on
                                  // the document.
                                  Text(shopAddress,
                                      style: TextStyle(
                                          fontSize: 10.5,
                                          height: 1.35,
                                          color: AppColors.muted)),
                                  SizedBox(height: 2),
                                  Text(shopPhone,
                                      style: TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.muted)),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('INVOICE',
                                    style: TextStyle(
                                        fontSize: 13,
                                        letterSpacing: 1.2,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.muted)),
                                const SizedBox(height: 3),
                                Text('#${Formatters.shortId(order.id)}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.ink)),
                                Text(Formatters.dateTime(order.createdAt),
                                    style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.muted)),
                              ],
                            ),
                          ],
                        ),

                        // TASK: PAID / UNPAID stamp.
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: order.isPaid
                                ? AppColors.mintSoft
                                : AppColors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            order.isPaid ? 'PAID' : 'PAYMENT PENDING',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                              color: order.isPaid
                                  ? AppColors.mint
                                  : const Color(0xFF854F0B),
                            ),
                          ),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(color: AppColors.line, height: 1),
                        ),

                        // ---------------------------------------------------
                        // TASK: BILL TO block.
                        // ---------------------------------------------------
                        _label('BILL TO'),
                        const SizedBox(height: 6),
                        Text(order.customerName,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink)),
                        Text(order.customerPhone,
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(order.customerAddress,
                            style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: AppColors.muted)),

                        const SizedBox(height: 18),

                        // ---------------------------------------------------
                        // TASK: PAYMENT block - method and masked reference.
                        // ---------------------------------------------------
                        _label('PAYMENT'),
                        const SizedBox(height: 6),
                        _kv('Method', order.paymentMethodLabel),
                        if (order.maskedAccount != null &&
                            order.maskedAccount!.isNotEmpty)
                          _kv('Account', order.maskedAccount!),
                        if (order.cardType != null)
                          _kv('Card type',
                              order.cardType == 'debit' ? 'Debit' : 'Credit'),
                        if (order.bankName != null)
                          _kv('Bank', order.bankName!),
                        if (order.transactionId != null &&
                            order.transactionId!.isNotEmpty)
                          _kv('Transaction', order.transactionId!),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(color: AppColors.line, height: 1),
                        ),

                        // ---------------------------------------------------
                        // TASK: ITEMS table.
                        // ---------------------------------------------------
                        _label('ITEMS'),
                        const SizedBox(height: 10),
                        ...order.items.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(item.name,
                                            style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.ink)),
                                        Text(
                                          '${item.quantity} × '
                                          '${Formatters.money(item.price)}',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(Formatters.money(item.lineTotal),
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink)),
                                ],
                              ),
                            )),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(color: AppColors.line, height: 1),
                        ),

                        // ---------------------------------------------------
                        // TASK: TOTALS.
                        // ---------------------------------------------------
                        _totalRow('Subtotal', Formatters.money(order.subtotal)),
                        // TASK: Delivery, named with the zone so the customer
                        // can see which rate was applied.
                        _totalRow(
                          order.hasDeliveryCharge
                              ? 'Delivery (${order.deliveryZoneLabel})'
                              : 'Delivery',
                          order.hasDeliveryCharge
                              ? Formatters.money(order.deliveryCharge)
                              : 'Free',
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: const BoxDecoration(
                            border:
                                Border(top: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink)),
                              Text(Formatters.money(order.total),
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.mint)),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),
                        const Text(
                          'This is a computer-generated invoice and does not '
                          'require a signature.',
                          style:
                              TextStyle(fontSize: 10, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // -------------------------------------------------------------
              // TASK: Close the invoice.
              //
              // There is no Print or Share button. Producing a PDF and opening
              // the system print dialog both need plugins that call into
              // Android and iOS directly, which this project does not use.
              // A screenshot of this screen is the invoice.
              // -------------------------------------------------------------
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: ElevatedButton(
                    // TASK: popUntil(isFirst) unwinds back to the main shell,
                    // whether the customer arrived here from checkout or from
                    // their order history.
                    onPressed: () => Navigator.of(context)
                        .popUntil((route) => route.isFirst),
                    child: const Text('Done'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // TASK: Small uppercase section label.
  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 9.5,
          letterSpacing: 0.9,
          fontWeight: FontWeight.w800,
          color: AppColors.muted,
        ),
      );

  // TASK: One key-value line in the payment block.
  Widget _kv(String key, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 84,
              child: Text(key,
                  style:
                      const TextStyle(fontSize: 11.5, color: AppColors.muted)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
            ),
          ],
        ),
      );

  Widget _totalRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            Text(value,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink)),
          ],
        ),
      );
}
