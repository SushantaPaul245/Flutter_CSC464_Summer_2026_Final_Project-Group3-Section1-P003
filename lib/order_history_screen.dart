// =============================================================================
// TASK: ORDER HISTORY SCREEN (Order Management).
//
// Requirements covered here:
//   - View order history   (streams the /orders collection)
//   - Filter by status     (All / placed / processing / shipped / delivered /
//                           cancelled)
//   - Tap an order to open its details
//
// WHY THE FILTER IS DONE IN DART, NOT IN FIRESTORE:
//   The obvious query is .where('status', ...).orderBy('createdAt'). Firestore
//   refuses that combination without a COMPOSITE INDEX - filtering on one field
//   while sorting by another needs an index built in advance, and each filter
//   value needs the same one. That is the "failed-precondition: The query
//   requires an index" error, and it means every status chip is broken until
//   someone visits the console.
//
//   So this screen opens ONE stream sorted by date - which needs only the
//   automatic single-field index - and filters the list in Dart. Every chip
//   works immediately, switching between them is instant because no new query
//   is issued, and there is nothing to configure.
//
//   The trade-off: every order is downloaded, not just the matching ones. For a
//   shop with hundreds of orders that is the right call. At tens of thousands
//   you would go back to the server-side query and create the index.
// =============================================================================

import 'package:flutter/material.dart';

import 'order_model.dart';
import 'order_service.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'order_details_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final OrderService _orderService = OrderService();

  // TASK: The status currently selected in the filter row.
  // "All" is a UI-only value; it means "do not filter".
  String _selectedStatus = 'All';

  static const List<String> _statuses = [
    'All',
    'placed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My orders'),

        // TASK: FILTER BY STATUS - horizontal chip row under the title.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              itemCount: _statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = _statuses[index];
                final isSelected = status == _selectedStatus;

                return ChoiceChip(
                  label: Text(status == 'All'
                      ? 'All'
                      : status[0].toUpperCase() + status.substring(1)),
                  selected: isSelected,
                  // TASK: Changing the chip only changes which orders are shown
                  // from the list already in memory - no new Firestore query.
                  onSelected: (_) => setState(() => _selectedStatus = status),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.line),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                );
              },
            ),
          ),
        ),
      ),

      // -----------------------------------------------------------------------
      // TASK: VIEW ORDER HISTORY - one live stream, sorted newest first.
      // -----------------------------------------------------------------------
      body: StreamBuilder<List<OrderModel>>(
        // TASK: Always the same query, whatever chip is selected. Sorting by a
        // single field uses the index Firestore maintains automatically.
        stream: _orderService.streamOrders(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Could not load orders',
              message: 'Check your Firestore rules and connection.'
                  '\n\n${snapshot.error}',
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allOrders = snapshot.data ?? [];

          // TASK: THE FILTER. Done here in Dart rather than in the query.
          final orders = _selectedStatus == 'All'
              ? allOrders
              : allOrders.where((o) => o.status == _selectedStatus).toList();

          // TASK: Nothing matches the chip.
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: _selectedStatus == 'All'
                  ? 'No orders yet'
                  : 'No $_selectedStatus orders',
              message: _selectedStatus == 'All'
                  ? 'Once you place an order it will appear here.'
                  : 'Try a different status filter.',
            );
          }

          // TASK: Draw the list of order cards.
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final order = orders[index];

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetailsScreen(orderId: order.id),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // TASK: Order number, then the payment badge, then the
                      // fulfilment status.
                      Row(
                        children: [
                          Text(
                            '#${Formatters.shortId(order.id)}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: AppColors.ink,
                            ),
                          ),
                          const Spacer(),

                          // TASK: A small PAID / UNPAID marker, so the shop can
                          // see at a glance which orders still owe money.
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: order.isPaid
                                  ? AppColors.mintSoft
                                  : AppColors.amber.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              order.isPaid ? 'PAID' : 'UNPAID',
                              style: TextStyle(
                                fontSize: 9.5,
                                letterSpacing: 0.5,
                                fontWeight: FontWeight.w800,
                                color: order.isPaid
                                    ? AppColors.mint
                                    : const Color(0xFF854F0B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusPill(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Text(
                        Formatters.dateTime(order.createdAt),
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),

                      // TASK: One-line preview of what was ordered.
                      Text(
                        order.items.map((i) => i.name).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.line, height: 1),
                      ),

                      Row(
                        children: [
                          Text(
                            '${order.totalUnits} item(s)',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.muted),
                          ),
                          const Spacer(),
                          Text(
                            Formatters.money(order.total),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.mint,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
