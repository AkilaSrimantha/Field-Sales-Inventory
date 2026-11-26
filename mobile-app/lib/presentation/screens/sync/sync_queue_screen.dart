import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/sync/sync_status.dart';
import '../../providers/app_providers.dart';
import '../../widgets/offline_banner.dart';

class SyncQueueScreen extends ConsumerWidget {
  const SyncQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    final currency = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Sync Queue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () async {
              await ref.read(syncEngineProvider).syncNow();
              ref.invalidate(ordersProvider);
              ref.invalidate(pendingOrdersProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: ordersAsync.when(
              data: (orders) {
                if (orders.isEmpty) {
                  return const Center(child: Text('No local orders recorded yet.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final badgeColor = switch (order.syncStatus) {
                      SyncStatus.synced => Colors.green,
                      SyncStatus.conflict => Colors.red,
                      SyncStatus.pending => Colors.orange,
                    };

                    return Card(
                      child: ListTile(
                        title: Text(order.orderNumber ?? 'UUID: ${order.clientUuid.substring(0, 12)}...'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total: LKR ${currency.format(order.totalAmount)} • ${order.items.length} items'),
                            if (order.conflictReason != null)
                              Text(
                                'Conflict: ${order.conflictReason}',
                                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
                              ),
                          ],
                        ),
                        trailing: Chip(
                          label: Text(
                            order.syncStatus.value.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                          backgroundColor: badgeColor,
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
