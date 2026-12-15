import '../models/order_model.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/shift_model.dart';
import 'orders_screen.dart';
import 'invoice_scan_screen.dart';

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({super.key});

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final Box<Shift> box = Hive.box<Shift>('shifts');

  Shift? get activeShift {
    for (final s in box.values) {
      if (s.endTime == null) return s;
    }
    return null;
  }

  Future<void> _startShift() async {
    final orders = await _askOrderNumbers();
    if (orders == null || orders.isEmpty) return;
    final shift = Shift(
      startTime: DateTime.now(),
      orders: orders,
    );
    await box.add(shift);
    setState(() {});
  }

  Future<List<OrderItem>?> _askOrderNumbers() async {
    final controller = TextEditingController();
    final result = await showDialog<List<OrderItem>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Начало смены'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Номера заказов списком',
            hintText: 'Каждый номер с новой строки\n101\n102\n103',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.document_scanner),
            label: const Text('Скан. накладную'),
            onPressed: () async {
              final scanned = await Navigator.push<ScannedInvoice>(
                ctx,
                MaterialPageRoute(builder: (_) => const InvoiceScanScreen()),
              );
              if (scanned != null && scanned.orderNumber != null && ctx.mounted) {
                Navigator.pop(ctx, [
                  OrderItem(
                    number: scanned.orderNumber!,
                    customerName: scanned.customerName,
                  ),
                ]);
              }
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final list = controller.text
                  .split('\n')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .map((n) => OrderItem(number: n))
                  .toList();
              Navigator.pop(ctx, list);
            },
            child: const Text('Начать'),
          ),
        ],
      ),
    );
    return result;
  }

  Future<void> _closeShift(Shift shift) async {
    shift.endTime = DateTime.now();
    await shift.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final shift = activeShift;
    return Scaffold(
      appBar: AppBar(title: const Text('SborDesk')),
      body: shift == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.play_circle_fill, size: 96, color: Color(0xFF6C5CE7)),
                    const SizedBox(height: 24),
                    const Text('Нет активной смены',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Нажмите кнопку, чтобы начать смену и ввести номера заказов.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    FilledButton.icon(
                      onPressed: _startShift,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Начать смену'),
                    ),
                  ],
                ),
              ),
            )
          : OrdersScreen(
              shift: shift,
              onShiftClosed: () => _closeShift(shift),
            ),
    );
  }
}
