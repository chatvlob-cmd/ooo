import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/order_model.dart';
import '../models/shift_model.dart';

class OrderDetailScreen extends StatefulWidget {
  final Shift shift;
  final int index;
  const OrderDetailScreen({super.key, required this.shift, required this.index});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _picker = ImagePicker();

  OrderItem get order => widget.shift.orders[widget.index];

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (picked != null) {
      setState(() => order.invoicePhotoPath = picked.path);
    }
  }

  Future<void> _setPlaces() async {
    final controller = TextEditingController(text: order.places > 0 ? '${order.places}' : '');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Количество мест для погрузки'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Коробки, места и т.д.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(controller.text) ?? 0),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (v != null) setState(() => order.places = v);
  }

  Future<void> _closeOrder() async {
    final nuancesController = TextEditingController(text: order.nuances);
    final placesController = TextEditingController(
        text: order.places > 0 ? '${order.places}' : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Закрытие заказа №${order.number}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nuancesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Нюансы сборки (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: placesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Количество мест (коробки и т.д.)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Закрыть заказ')),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        order.status = 'done';
        order.nuances = nuancesController.text.trim();
        order.places = int.tryParse(placesController.text) ?? 0;
        order.completedAt = DateTime.now();
      });
      await widget.shift.save();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = order.status == 'done';
    return Scaffold(
      appBar: AppBar(title: Text('Заказ №${order.number}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: done ? Colors.green.shade50 : Colors.orange.shade50,
            child: ListTile(
              leading: Icon(done ? Icons.check_circle : Icons.hourglass_top,
                  color: done ? Colors.green : Colors.orange, size: 32),
              title: Text(done ? 'Заказ собран' : 'Заказ в работе',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              subtitle: order.completedAt != null
                  ? Text('Закрыт: ${order.completedAt}')
                  : null,
            ),
          ),
          if (order.customerName != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: const Text('Заказчик'),
                subtitle: Text(order.customerName!,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          const SizedBox(height: 16),
          const Text('Фото накладной', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickPhoto,
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: order.invoicePhotoPath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(order.invoicePhotoPath!), fit: BoxFit.cover,
                          width: double.infinity),
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo, size: 48, color: Colors.grey),
                        Text('Нажмите, чтобы сфотографировать'),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          if (order.nuances != null && order.nuances!.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.notes),
                title: const Text('Нюансы сборки'),
                subtitle: Text(order.nuances!),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.inventory),
              title: const Text('Мест для погрузки'),
              subtitle: Text(order.places > 0 ? '${order.places} мест' : 'Не указано'),
              trailing: TextButton(onPressed: _setPlaces, child: const Text('Изменить')),
            ),
          ),
          const SizedBox(height: 24),
          if (!done)
            FilledButton.icon(
              onPressed: _closeOrder,
              icon: const Icon(Icons.done_all),
              label: const Text('Закрыть сборку заказа'),
            )
          else
            FilledButton.tonalIcon(
              onPressed: () async {
                setState(() => order.status = 'in_progress');
                await widget.shift.save();
              },
              icon: const Icon(Icons.undo),
              label: const Text('Вернуть в работу'),
            ),
        ],
      ),
    );
  }
}
