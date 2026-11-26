import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../domain/entities/order_entity.dart';
import '../../../domain/entities/outlet_entity.dart';
import '../../providers/app_providers.dart';

class InvoicePreviewScreen extends ConsumerStatefulWidget {
  const InvoicePreviewScreen({
    super.key,
    required this.order,
    required this.outlet,
  });

  final OrderEntity order;
  final OutletEntity outlet;

  @override
  ConsumerState<InvoicePreviewScreen> createState() => _InvoicePreviewScreenState();
}

class _InvoicePreviewScreenState extends ConsumerState<InvoicePreviewScreen> {
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    try {
      final devices = await ref.read(thermalPrinterServiceProvider).getPairedDevices();
      if (mounted) {
        setState(() {
          _devices = devices;
          if (devices.isNotEmpty) _selectedDevice = devices.first;
        });
      }
    } catch (_) {
      // Bluetooth may be unavailable in simulator
    }
  }

  Future<void> _printReceipt() async {
    if (_selectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No paired Bluetooth thermal printer selected.')),
      );
      return;
    }

    setState(() => _printing = true);
    try {
      final printer = ref.read(thermalPrinterServiceProvider);
      await printer.connect(_selectedDevice!);
      final prefs = await SharedPreferences.getInstance();
      final repName = prefs.getString('rep_name') ?? 'Field Rep';

      await printer.printInvoice(
        order: widget.order,
        outletName: widget.outlet.name,
        repName: repName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invoice sent to thermal printer.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(title: const Text('Invoice Preview & Print')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.outlet.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Client UUID: ${widget.order.clientUuid}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const Divider(height: 24),
                    ...widget.order.items.map(
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${i.productName} (${i.quantity}x)')),
                            Text('LKR ${currency.format(i.lineTotal)}'),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(
                          'LKR ${currency.format(widget.order.totalAmount)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<BluetoothDevice>(
              value: _selectedDevice,
              decoration: const InputDecoration(
                labelText: 'Paired Bluetooth Printer (ESC/POS)',
                border: OutlineInputBorder(),
              ),
              items: _devices
                  .map((d) => DropdownMenuItem(value: d, child: Text(d.name ?? d.address ?? 'Printer')))
                  .toList(),
              onChanged: (d) => setState(() => _selectedDevice = d),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _printing ? null : _printReceipt,
              icon: const Icon(Icons.print),
              label: Text(_printing ? 'Printing...' : 'Print Thermal Invoice'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
