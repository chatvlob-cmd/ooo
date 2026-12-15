import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/shift_model.dart';

class ReportScreen extends StatelessWidget {
  final Shift shift;
  const ReportScreen({super.key, required this.shift});

  String buildText() {
    final f = DateFormat('dd.MM.yyyy HH:mm');
    final done = shift.orders.where((o) => o.status == 'done').toList();
    final buf = StringBuffer();
    buf.writeln('ОТЧЁТ ПО СМЕНЕ — SborDesk');
    buf.writeln('Начало: ${f.format(shift.startTime)}');
    if (shift.endTime != null) buf.writeln('Конец: ${f.format(shift.endTime!)}');
    buf.writeln('');
    buf.writeln('Всего заказов: ${shift.orders.length}');
    buf.writeln('Собрано: ${done.length}');
    buf.writeln('Мест для погрузки: ${done.fold<int>(0, (s, o) => s + o.places)}');
    buf.writeln('');
    buf.writeln('ДЕТАЛИЗАЦИЯ:');
    for (final o in shift.orders) {
      final st = o.status == 'done' ? 'СОБРАН' : 'В РАБОТЕ';
      buf.writeln('№${o.number}'
          '${o.customerName != null ? ' (${o.customerName})' : ''} — $st, мест: ${o.places}');
      if (o.nuances != null && o.nuances!.isNotEmpty) {
        buf.writeln('   Нюансы: ${o.nuances}');
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final done = shift.orders.where((o) => o.status == 'done').toList();
    final totalPlaces = done.fold<int>(0, (s, o) => s + o.places);
    return Scaffold(
      appBar: AppBar(title: const Text('Отчёт по смене')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _row('Начало смены', DateFormat('dd.MM.yyyy HH:mm').format(shift.startTime)),
                  if (shift.endTime != null)
                    _row('Конец смены', DateFormat('dd.MM.yyyy HH:mm').format(shift.endTime!)),
                  _row('Заказов всего', '${shift.orders.length}'),
                  _row('Собрано', '${done.length}'),
                  _row('Общее количество мест', '$totalPlaces'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Детализация', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...shift.orders.map((o) => Card(
                child: ListTile(
                  leading: Icon(
                    o.status == 'done' ? Icons.check_circle : Icons.hourglass_top,
                    color: o.status == 'done' ? Colors.green : Colors.orange,
                  ),
                  title: Text('№${o.number}${o.customerName != null ? '\n${o.customerName}' : ''}'),
                  subtitle: Text(
                    '${o.status == 'done' ? 'Собран' : 'В работе'} • Мест: ${o.places}'
                    '${(o.nuances != null && o.nuances!.isNotEmpty) ? '\nНюансы: ${o.nuances}' : ''}',
                  ),
                  isThreeLine: o.nuances != null && o.nuances!.isNotEmpty,
                ),
              )),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Share.share(buildText(), subject: 'Отчёт по смене SborDesk'),
            icon: const Icon(Icons.send),
            label: const Text('Передать отчёт'),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(fontSize: 16)),
            Text(v,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
