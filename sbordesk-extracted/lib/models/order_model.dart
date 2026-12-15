import 'package:hive/hive.dart';

part 'order_model.g.dart';

@HiveType(typeId: 0)
class OrderItem extends HiveObject {
  @HiveField(0)
  String number;

  @HiveField(1)
  String status;

  @HiveField(2)
  String? nuances;

  @HiveField(3)
  String? invoicePhotoPath;

  @HiveField(4)
  int places;

  @HiveField(5)
  DateTime? completedAt;

  @HiveField(6)
  String? customerName;

  OrderItem({
    required this.number,
    this.status = 'pending',
    this.nuances,
    this.invoicePhotoPath,
    this.places = 0,
    this.completedAt,
    this.customerName,
  });
}
