part of 'order_model.dart';

class OrderItemAdapter extends TypeAdapter<OrderItem> {
  @override
  final int typeId = 0;

  @override
  OrderItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (var i = 0; i < numOfFields; i++) {
      final field = reader.readByte();
      fields[field] = reader.read();
    }
    return OrderItem(
      number: fields[0] as String,
      status: fields[1] as String? ?? 'pending',
      nuances: fields[2] as String?,
      invoicePhotoPath: fields[3] as String?,
      places: fields[4] as int? ?? 0,
      completedAt: fields[5] as DateTime?,
      customerName: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, OrderItem obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.number)
      ..writeByte(1)
      ..write(obj.status)
      ..writeByte(2)
      ..write(obj.nuances)
      ..writeByte(3)
      ..write(obj.invoicePhotoPath)
      ..writeByte(4)
      ..write(obj.places)
      ..writeByte(5)
      ..write(obj.completedAt)
      ..writeByte(6)
      ..write(obj.customerName);
  }
}
