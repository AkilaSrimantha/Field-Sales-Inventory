import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/app_providers.dart';
import '../../widgets/offline_banner.dart';
import '../outlets/outlet_list_screen.dart';
import '../sync/sync_queue_screen.dart';

class RepHomeScreen extends ConsumerWidget {
  const RepHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    final pendingAsync = ref.watch(pendingOrdersProvider);
    final outletsAsync = ref.watch(outletsProvider);
    final productsAsync = ref.watch(productsProvider);
    final currency = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Field Rep Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Sync Now',
            icon: const Icon(Icons.sync),
            onPressed: () async {
              final summary = await ref.read(syncEngineProvider).syncNow();
              ref.invalidate(ordersProvider);
              ref.invalidate(pendingOrdersProvider);
              ref.invalidate(productsProvider);
              ref.invalidate(outletsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      summary == null
                          ? 'Offline: queued items will sync automatically.'
                          : 'Synced ${summary.pushedOrders} orders, ${summary.pulledProducts} SKUs.',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        title: 'Local Orders',
                        value: ordersAsync.maybeWhen(data: (l) => '${l.length}', orElse: () => '-'),
                        color: const Color(0xFF0F766E),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        title: 'Pending Sync',
                        value: pendingAsync.maybeWhen(data: (l) => '${l.length}', orElse: () => '-'),
                        color: const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        title: 'Outlets Cached',
                        value: outletsAsync.maybeWhen(data: (l) => '${l.length}', orElse: () => '-'),
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        title: 'SKUs in SQLite',
                        value: productsAsync.maybeWhen(data: (l) => '${l.length}', orElse: () => '-'),
                        color: const Color(0xFF4338CA),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OutletListScreen()),
                    );
                  },
                  icon: const Icon(Icons.storefront),
                  label: const Text('Select Outlet & Take Order'),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SyncQueueScreen()),
                    );
                  },
                  icon: const Icon(Icons.queue),
                  label: const Text('View Offline Sync Queue & Conflicts'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
                const SizedBox(height: 24),
                Text('Recent Orders', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ordersAsync.when(
                  data: (orders) {
                    if (orders.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No offline or synced orders yet.'),
                        ),
                      );
                    }
                    return Column(
                      children: orders.take(5).map((order) {
                        return Card(
                          child: ListTile(
                            title: Text(order.orderNumber ?? 'Offline #${order.clientUuid.substring(0, 8)}'),
                            subtitle: Text('${order.items.length} items • ${order.syncStatus.value.toUpperCase()}'),
                            trailing: Text('LKR ${currency.format(order.totalAmount)}'),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.color});

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 24)),
        ],
      ),
    );
  }
}
