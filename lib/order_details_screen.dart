// =============================================================================
// TASK: ORDER DETAILS SCREEN.
//
// Requirement covered here:
//   - View order details for one order.
//
// It streams a single /orders/{orderId} document so that if the status is
// changed - in the app or in the Firebase console - the screen updates live.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'order_model.dart';
import 'order_service.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'invoice_screen.dart';

class OrderDetailsScreen extends StatelessWidget {
  // TASK: Which order to show. Passed in from the history list or the
  // confirmation screen.
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final orderService = OrderService();

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${Formatters.shortId(orderId)}'),
        actions: [
          // TASK: Copy the full Firestore document ID to the clipboard, handy
          // when looking the order up in the Firebase console.
          IconButton(
            tooltip: 'Copy order ID',
            icon: const Icon(Icons.copy_outlined, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: orderId));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Order ID copied')),
              );
            },
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // TASK: Stream this single order document from Firestore.
      // -----------------------------------------------------------------------
      body: StreamBuilder<OrderModel?>(
        stream: orderService.streamOrderById(orderId),
        builder: (context, snapshot) {
          // TASK: STATE 1 - still loading the document.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // TASK: STATE 2 - the order was deleted or the ID is wrong.
          final order = snapshot.data;
          if (order == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Order not found',
              message: 'This order no longer exists in the database.',
            );
          }

          // TASK: STATE 3 - render the full order.
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            children: [
              // ---------------------------------------------------------------
              // TASK: STATUS + DATE header card.
              // ---------------------------------------------------------------
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Order status',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                        const SizedBox(height: 8),
                        // TASK: Coloured status badge.
                        StatusPill(status: order.status),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Placed on',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                        const SizedBox(height: 8),
                        // TASK: Formatted createdAt timestamp.
                        Text(
                          Formatters.dateTime(order.createdAt),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ---------------------------------------------------------------
              // TASK: CUSTOMER INFORMATION - the three values typed at checkout.
              // ---------------------------------------------------------------
              _sectionTitle('Delivery details'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    _infoRow(Icons.person_outline, 'Name', order.customerName),
                    const SizedBox(height: 14),
                    _infoRow(
                        Icons.phone_outlined, 'Phone', order.customerPhone),
                    const SizedBox(height: 14),
                    _infoRow(Icons.location_on_outlined, 'Address',
                        order.customerAddress),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ---------------------------------------------------------------
              // TASK: PAYMENT - method, masked account and transaction ID.
              // Everything here comes from the order's `payment` sub-map.
              // ---------------------------------------------------------------
              _sectionTitle('Payment'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    // TASK: Paid / pending / failed badge.
                    Row(
                      children: [
                        Text(
                          order.paymentMethodLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: order.isPaid
                                ? AppColors.mintSoft
                                : AppColors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            order.paymentStatus.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w800,
                              color: order.isPaid
                                  ? AppColors.mint
                                  : const Color(0xFF854F0B),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // TASK: The masked account. Note there is no way to show a
                    // full card or wallet number here - it was never stored.
                    if (order.maskedAccount != null &&
                        order.maskedAccount!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _infoRow(
                          Icons.credit_card, 'Account', order.maskedAccount!),
                    ],

                    if (order.cardType != null &&
                        order.cardType != 'bank_account') ...[
                      const SizedBox(height: 14),
                      _infoRow(
                        Icons.style_outlined,
                        'Card type',
                        order.cardType == 'debit' ? 'Debit' : 'Credit',
                      ),
                    ],

                    if (order.bankName != null) ...[
                      const SizedBox(height: 14),
                      _infoRow(Icons.account_balance, 'Bank', order.bankName!),
                    ],

                    if (order.transactionId != null &&
                        order.transactionId!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _infoRow(Icons.tag, 'Transaction', order.transactionId!),
                    ],

                    // TASK: If the payment failed, say why.
                    if (order.failureReason != null) ...[
                      const SizedBox(height: 14),
                      _infoRow(
                          Icons.error_outline, 'Reason', order.failureReason!),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ---------------------------------------------------------------
              // TASK: ORDER ITEMS - every entry from the items[] array.
              // ---------------------------------------------------------------
              _sectionTitle('Items (${order.items.length})'),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    // TASK: Build one row per item in the array.
                    ...order.items.map((item) => Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // TASK: Quantity badge, e.g. "2x".
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.mintSoft,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.mint,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // TASK: Item name and unit price.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${Formatters.money(item.price)} each',
                                      style: const TextStyle(
                                          fontSize: 12, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),

                              // TASK: Line total for this item.
                              Text(
                                Formatters.money(item.lineTotal),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        )),

                    const Divider(color: AppColors.line, height: 1),

                    // TASK: MONEY BREAKDOWN - items, then delivery, then total.
                    // Showing only the grand total gives the customer nothing
                    // to check their charge against.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        children: [
                          _moneyRow(
                              'Subtotal', Formatters.money(order.subtotal)),
                          const SizedBox(height: 7),
                          _moneyRow(
                            order.hasDeliveryCharge
                                ? 'Delivery (${order.deliveryZoneLabel})'
                                : 'Delivery',
                            order.hasDeliveryCharge
                                ? Formatters.money(order.deliveryCharge)
                                : 'Free',
                          ),
                        ],
                      ),
                    ),

                    // TASK: ORDER TOTAL, read straight from the `total` field.
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total paid',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                          Text(
                            Formatters.money(order.total),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.mint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ---------------------------------------------------------------
              // TASK: Open the printable invoice for this order.
              // ---------------------------------------------------------------
              ElevatedButton.icon(
                icon: const Icon(Icons.receipt_long_outlined, size: 19),
                label: const Text('View invoice'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceScreen(orderId: order.id),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // ---------------------------------------------------------------
              // TASK: Admin action - move the order to the next status.
              // Demonstrates updating a Firestore document from the app.
              // ---------------------------------------------------------------
              OutlinedButton.icon(
                icon: const Icon(Icons.update, size: 19),
                label: const Text('Update status'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () =>
                    _showStatusPicker(context, orderService, order),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK: Bottom sheet listing every status the order can be moved to.
  // ---------------------------------------------------------------------------
  void _showStatusPicker(
    BuildContext context,
    OrderService service,
    OrderModel order,
  ) {
    const statuses = [
      'placed',
      'processing',
      'shipped',
      'delivered',
      'cancelled'
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Change order status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),

            // TASK: One tappable row per possible status.
            ...statuses.map((status) => ListTile(
                  leading: StatusPill(status: status),
                  // TASK: Mark the status the order currently has.
                  trailing: status == order.status
                      ? const Icon(Icons.check, color: AppColors.mint, size: 20)
                      : null,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    // TASK: Write the new status to Firestore. The StreamBuilder
                    // above picks the change up and redraws by itself.
                    await service.updateOrderStatus(order.id, status);
                  },
                )),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  // TASK: One muted label-value row in the money breakdown.
  Widget _moneyRow(String label, String value) {
    return Row(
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
    );
  }

  // TASK: Bold heading placed above each section card.
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
    );
  }

  // TASK: One icon + label + value row in the delivery details card.
  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(
                value.isEmpty ? '—' : value,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
