import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/order_model.dart';
import 'models/shift_model.dart';
import 'screens/shift_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(OrderItemAdapter());
  Hive.registerAdapter(ShiftAdapter());
  await Hive.openBox<Shift>('shifts');
  runApp(const SborDeskApp());
}

class SborDeskApp extends StatelessWidget {
  const SborDeskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SborDesk',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: const ShiftScreen(),
    );
  }
}
