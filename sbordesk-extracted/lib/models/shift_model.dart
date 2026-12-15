import 'package:hive/hive.dart';
import 'order_model.dart';

part 'shift_model.g.dart';

@HiveType(typeId: 1)
class Shift extends HiveObject {
  @HiveField(0)
  DateTime startTime;

  @HiveField(1)
  DateTime? endTime;

  @HiveField(2)
  List<OrderItem> orders;

  @HiveField(3)
  bool reportSent;

  Shift({
    required this.startTime,
    this.endTime,
    List<OrderItem>? orders,
    this.reportSent = false,
  }) : orders = orders ?? [];
}
