import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import '../../widgets/offline_banner.dart';
import '../orders/create_order_screen.dart';

class OutletListScreen extends ConsumerStatefulWidget {
  const OutletListScreen({super.key});

  @override
  ConsumerState<OutletListScreen> createState() => _OutletListScreenState();
}

class _OutletListScreenState extends ConsumerState<OutletListScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final outletsAsync = ref.watch(outletsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Select Shop / Outlet')),
      body: Column(
        children: [
          const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search outlet by name, route, or city...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: outletsAsync.when(
              data: (outlets) {
                final filtered = outlets.where((o) {
                  return o.name.toLowerCase().contains(_search) ||
                      (o.city ?? '').toLowerCase().contains(_search) ||
                      (o.routeName ?? '').toLowerCase().contains(_search);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No cached outlets found. Sync when online.'));
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final outlet = filtered[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.store)),
                        title: Text(outlet.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${outlet.address}\nRoute: ${outlet.routeName ?? 'General'}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          ref
                              .read(locationServiceProvider)
                              .recordOutletCheckIn(outletId: outlet.id)
                              .catchError((_) {});
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => CreateOrderScreen(outlet: outlet)),
                          );
                        },
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Failed to load outlets: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
