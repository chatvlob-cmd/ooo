import 'package:flutter/material.dart';
import '../models/shift_model.dart';
import 'order_detail_screen.dart';
import 'invoice_scan_screen.dart';
import 'report_screen.dart';

class OrdersScreen extends StatefulWidget {
  final Shift shift;
  final VoidCallback onShiftClosed;
  const OrdersScreen({super.key, required this.shift, required this.onShiftClosed});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Color _statusColor(String s) => switch (s) {
        'done' => Colors.green,
        'in_progress' => Colors.orange,
        _ => Colors.grey,
      };

  String _statusText(String s) => switch (s) {
        'done' => 'Собран',
        'in_progress' => 'В сборке',
        _ => 'Ожидает',
      };

  Future<void> _findByScan() async {
    final scanned = await Navigator.push<ScannedInvoice>(
      context,
      MaterialPageRoute(builder: (_) => const InvoiceScanScreen()),
    );
    if (scanned == null) return;

    // Ищем совпадение по номеру или по имени заказчика
    final num = scanned.orderNumber;
    final name = scanned.customerName?.toLowerCase();
    final idx = widget.shift.orders.indexWhere((o) {
      final numMatch = num != null &&
          (o.number == num || num.contains(o.number) || o.number.contains(num));
      final nameMatch = name != null &&
          (o.customerName != null && o.customerName!.toLowerCase().contains(name));
      return numMatch || nameMatch;
    });

    if (idx >= 0) {
      final order = widget.shift.orders[idx];
      // Подставляем фото/заказчика из накладной, если ещё не заполнено
      if (order.customerName == null && scanned.customerName != null) {
        order.customerName = scanned.customerName;
      }
      if (order.invoicePhotoPath == null && scanned.photoPath != null) {
        order.invoicePhotoPath = scanned.photoPath;
      }
      await widget.shift.save();
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(shift: widget.shift, index: idx)),
      );
      setState(() {});
    } else if (mounted) {
      final msg = num != null ? 'Заказ №$num' : 'Заказчик "${scanned.customerName}"';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$msg не найден в смене')),
      );
    }
  }

  int get doneCount => widget.shift.orders.where((o) => o.status == 'done').length;

  @override
  Widget build(BuildContext context) {
    final orders = widget.shift.orders;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Заказы смены'),
        actions: [
          IconButton(
            tooltip: 'Сканировать накладную',
            icon: const Icon(Icons.document_scanner),
            onPressed: _findByScan,
          ),
          IconButton(
            tooltip: 'Отчёт',
            icon: const Icon(Icons.assignment),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ReportScreen(shift: widget.shift)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Прогресс сборки',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text('$doneCount / ${orders.length}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: orders.isEmpty ? 0 : doneCount / orders.length,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (_, i) {
                final o = orders[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _statusColor(o.status),
                      child: Icon(
                        o.status == 'done' ? Icons.check : Icons.inventory_2,
                        color: Colors.white,
                      ),
                    ),
                    title: Text('Заказ №${o.number}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    subtitle: Text(o.customerName == null
                        ? _statusText(o.status)
                        : '${o.customerName} • ${_statusText(o.status)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(shift: widget.shift, index: i),
                        ),
                      );
                      setState(() {});
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton.tonalIcon(
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Завершить смену?'),
                content: const Text('После завершения смена будет закрыта.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onShiftClosed();
                    },
                    child: const Text('Завершить'),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.stop),
          label: const Text('Завершить смену'),
        ),
      ),
    );
  }
}
