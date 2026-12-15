import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ScannedInvoice {
  final String? orderNumber;   // например 00-00055493
  final String? customerName;  // например Тарасова Светлана Анатольевна
  final String? photoPath;
  const ScannedInvoice({this.orderNumber, this.customerName, this.photoPath});
}

/// Экран распознавания накладной: фото -> OCR -> извлечение
/// номера заказа и имени заказчика.
class InvoiceScanScreen extends StatefulWidget {
  const InvoiceScanScreen({super.key});

  @override
  State<InvoiceScanScreen> createState() => _InvoiceScanScreenState();
}

class _InvoiceScanScreenState extends State<InvoiceScanScreen> {
  bool _busy = false;
  ScannedInvoice? _result;
  String? _photoPath;

  static final _numberRe = RegExp(r'\d{2}-\d{6,}');
  static final _nameRe = RegExp(r'^[А-ЯЁ][а-яё]+\s+[А-ЯЁ][а-яё]+(\s+[А-ЯЁ][а-яё]+)?$');
  static const _stopWords = {
    'секция', 'москва', 'подписать', 'отгрузить', 'ячейка', 'себе', 'стеллаж',
    'менеджер', 'кладовщик', 'код', 'арт', 'шт', 'примеч', 'наименование',
    'товара', 'количество', 'мест', 'номер', 'сборки', 'из', 'покупатель',
    'ордер', 'дата', 'лист', 'строк',
  };

  Future<void> _scan() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
    if (picked == null) return;
    setState(() {
      _busy = true;
      _result = null;
      _photoPath = picked.path;
    });
    try {
      final input = InputImage.fromFile(File(picked.path));
      final recognizer = TextRecognizer(script: TextRecognitionScript.cyrillic);
      final recognized = await recognizer.processImage(input);
      recognizer.close();

      final result = _parse(recognized);
      setState(() => _result = ScannedInvoice(
            orderNumber: result.$1,
            customerName: result.$2,
            photoPath: picked.path,
          ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка распознавания: $e')));
      }
    } finally {
      setState(() => _busy = false);
    }
  }

  /// Парсинг: номер заказа по шаблону 00-00000000,
  /// заказчик — блок ФИО, расположенный над номером на накладной.
  (String?, String?) _parse(RecognizedText text) {
    String? number;
    TextBlock? numberBlock;

    // 1) Ищем номер заказа
    for (final block in text.blocks) {
      for (final line in block.lines) {
        final m = _numberRe.firstMatch(line.text.replaceAll(' ', ''));
        if (m != null) {
          number = m.group(0);
          numberBlock = block;
          break;
        }
      }
      if (number != null) break;
    }

    // 2) Ищем ФИО заказчика
    String? customer;
    if (numberBlock != null) {
      final numTop = numberBlock.boundingBox.top;
      final numCenterX = numberBlock.boundingBox.center.dx;
      TextBlock? best;
      var bestDist = double.infinity;
      for (final block in text.blocks) {
        final t = block.text.trim();
        if (!_looksLikeName(t)) continue;
        // блок должен быть НАД номером и примерно в той же колонке
        if (block.boundingBox.bottom >= numTop) continue;
        final dx = (block.boundingBox.center.dx - numCenterX).abs();
        final dy = (numTop - block.boundingBox.bottom).abs();
        final dist = dx * 1.5 + dy;
        if (dist < bestDist) {
          bestDist = dist;
          best = block;
        }
      }
      customer = best?.text.trim();
    } else {
      // если номер не найден — берём первое подходящее ФИО
      for (final block in text.blocks) {
        if (_looksLikeName(block.text.trim())) {
          customer = block.text.trim();
          break;
        }
      }
    }
    return (number, customer);
  }

  bool _looksLikeName(String t) {
    final words = t.split(RegExp(r'\s+'));
    if (words.length < 2 || words.length > 3) return false;
    if (!_nameRe.hasMatch(t)) return false;
    final first = words.first.toLowerCase();
    if (_stopWords.contains(first)) return false;
    // отсекаем подписи вроде "Секция № 03"
    if (words.any((w) => w.contains(RegExp(r'[0-9№]')))) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование накладной')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_photoPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_photoPath!), height: 220, fit: BoxFit.cover),
              ),
            const SizedBox(height: 16),
            if (_busy)
              const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Распознаём текст...'),
                ]),
              ))
            else if (r == null)
              const Expanded(
                child: Center(child: Text(
                  'Сфотографируйте верхнюю часть накладной —\nшапку с номером заказа и ФИО заказчика',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 16),
                )),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    _line('Номер заказа', r.orderNumber ?? 'не распознан'),
                    const Divider(),
                    _line('Заказчик', r.customerName ?? 'не распознан'),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              if (r.orderNumber == null)
                const Text('Номер не найден. Сделайте фото чётче — чтобы был виден номер вида 00-00000000.',
                    style: TextStyle(color: Colors.red)),
            ],
            const Spacer(),
            FilledButton.icon(
              onPressed: _busy ? null : _scan,
              icon: const Icon(Icons.document_scanner),
              label: Text(r == null ? 'Сфотографировать накладную' : 'Переснять'),
            ),
            if (r != null && r.orderNumber != null) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () => Navigator.pop(context, r),
                icon: const Icon(Icons.check),
                label: const Text('Использовать'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _line(String k, String v) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 16),
          Flexible(child: Text(v, textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
        ],
      );
}
