import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/order_entity.dart';

class ThermalPrinterService {
  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;

  Future<List<BluetoothDevice>> getPairedDevices() async {
    if (kIsWeb) return [];
    return await _printer.getBondedDevices();
  }

  Future<bool> connect(BluetoothDevice device) async {
    if (kIsWeb) return false;
    final isConnected = await _printer.isConnected ?? false;
    if (isConnected) return true;
    await _printer.connect(device);
    return (await _printer.isConnected) ?? false;
  }

  Future<void> printInvoice({
    required OrderEntity order,
    required String outletName,
    required String repName,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('Bluetooth thermal printing is only supported on Android/iOS.');
    }
    final connected = await _printer.isConnected ?? false;
    if (!connected) {
      throw StateError('No Bluetooth thermal printer connected.');
    }

    final currency = NumberFormat('#,##0.00');
    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(order.orderDate);

    _printer.printNewLine();
    _printer.printCustom('LANKA FIELD DISTRIBUTION (PVT) LTD', 2, 1);
    _printer.printCustom('Offline Sales Tax Invoice', 1, 1);
    _printer.printCustom('--------------------------------', 1, 1);
    _printer.printLeftRight('Order:', order.orderNumber ?? order.clientUuid.substring(0, 8), 1);
    _printer.printLeftRight('Date:', dateStr, 1);
    _printer.printLeftRight('Outlet:', outletName, 1);
    _printer.printLeftRight('Rep:', repName, 1);
    _printer.printCustom('--------------------------------', 1, 1);

    for (final item in order.items) {
      _printer.printCustom(item.productName, 1, 0);
      _printer.printLeftRight(
        '${item.quantity} x ${currency.format(item.unitPrice)}',
        currency.format(item.lineTotal),
        1,
      );
    }

    _printer.printCustom('--------------------------------', 1, 1);
    _printer.printLeftRight('Subtotal:', 'LKR ${currency.format(order.subtotal)}', 1);
    if (order.discountAmount > 0) {
      _printer.printLeftRight('Discount:', '-LKR ${currency.format(order.discountAmount)}', 1);
    }
    _printer.printLeftRight('TOTAL:', 'LKR ${currency.format(order.totalAmount)}', 2);
    _printer.printNewLine();
    _printer.printCustom('Sync Status: ${order.syncStatus.value.toUpperCase()}', 0, 1);
    _printer.printCustom('Thank you for your business!', 1, 1);
    _printer.printNewLine();
    _printer.paperCut();
  }
}
