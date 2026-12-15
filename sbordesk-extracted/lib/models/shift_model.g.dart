part of 'shift_model.dart';

class ShiftAdapter extends TypeAdapter<Shift> {
  @override
  final int typeId = 1;

  @override
  Shift read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (var i = 0; i < numOfFields; i++) {
      final field = reader.readByte();
      fields[field] = reader.read();
    }
    return Shift(
      startTime: fields[0] as DateTime,
      endTime: fields[1] as DateTime?,
      orders: (fields[2] as List?)?.cast<OrderItem>() ?? <OrderItem>[],
      reportSent: fields[3] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, Shift obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.startTime)
      ..writeByte(1)
      ..write(obj.endTime)
      ..writeByte(2)
      ..write(obj.orders)
      ..writeByte(3)
      ..write(obj.reportSent);
  }
}
