// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alarm.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AlarmAdapter extends TypeAdapter<Alarm> {
  @override
  final int typeId = 0;

  @override
  Alarm read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Alarm(
      id: fields[3] as int?,
      time: fields[0] as DateTime,
      days: (fields[1] as Map).cast<String, bool>(),
      isEnabled: fields[2] == null ? false : fields[2] as bool,
      label: fields[4] == null ? '' : fields[4] as String,
      isSleep: fields[5] == null ? false : fields[5] as bool,
      skipDates: (fields[6] as List?)?.cast<String>(),
      date: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Alarm obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.time)
      ..writeByte(1)
      ..write(obj.days)
      ..writeByte(2)
      ..write(obj.isEnabled)
      ..writeByte(3)
      ..write(obj.id)
      ..writeByte(4)
      ..write(obj.label)
      ..writeByte(5)
      ..write(obj.isSleep)
      ..writeByte(6)
      ..write(obj.skipDates)
      ..writeByte(7)
      ..write(obj.date);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlarmAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
