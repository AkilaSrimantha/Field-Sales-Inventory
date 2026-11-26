import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../domain/entities/order_entity.dart';
import '../../../domain/entities/outlet_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/app_providers.dart';
import '../../widgets/offline_banner.dart';
import 'invoice_preview_screen.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key, required this.outlet});

  final OutletEntity outlet;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final Map<int, int> _quantities = {};
  final _notesController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder(List<ProductEntity> products) async {
    final items = <OrderItemEntity>[];
    for (final product in products) {
      final qty = _quantities[product.id] ?? 0;
      if (qty > 0) {
        items.add(
          OrderItemEntity(
            clientUuid: UuidGenerator.v4(),
            productId: product.id,
            productName: product.name,
            quantity: qty,
            unitPrice: product.unitPrice,
            lineTotal: qty * product.unitPrice,
          ),
        );
      }
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one item to place an order.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final order = await ref.read(orderRepositoryProvider).createOfflineOrder(
            outletId: widget.outlet.id,
            items: items,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
      ref.invalidate(ordersProvider);
      ref.invalidate(pendingOrdersProvider);
      ref.invalidate(productsProvider);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoicePreviewScreen(order: order, outlet: widget.outlet),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final currency = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(title: Text('New Order • ${widget.outlet.name}')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: productsAsync.when(
              data: (products) {
                final total = products.fold<double>(
                  0,
                  (sum, p) => sum + ((_quantities[p.id] ?? 0) * p.unitPrice),
                );

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          final qty = _quantities[product.id] ?? 0;
                          return Card(
                            child: ListTile(
                              title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${product.sku} • LKR ${currency.format(product.unitPrice)} • Stock: ${product.totalStock}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: qty > 0
                                        ? () => setState(() => _quantities[product.id] = qty - 1)
                                        : null,
                                  ),
                                  Text('$qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => setState(() => _quantities[product.id] = qty + 1),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Delivery Notes (Optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Order Total', style: TextStyle(color: Colors.grey)),
                                Text(
                                  'LKR ${currency.format(total)}',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: _saving ? null : () => _submitOrder(products),
                            icon: const Icon(Icons.save),
                            label: Text(_saving ? 'Saving...' : 'Save Order'),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error loading products: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
