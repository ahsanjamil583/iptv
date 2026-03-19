// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_account_detail_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserAccountDetailModelAdapter
    extends TypeAdapter<UserAccountDetailModel> {
  @override
  final int typeId = 0;

  @override
  UserAccountDetailModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserAccountDetailModel(
      userName: fields[0] as String,
      accountStatus: fields[1] as String,
      expiryDate: fields[2] as String,
      isTrialAccount: fields[3] as String,
      activeConnections: fields[4] as String,
      createdAt: fields[5] as String,
      maxConnections: fields[6] as String,
      password: fields[7] as String,
      hostUrl: fields[8] as String,
    );
  }

  @override
  void write(BinaryWriter writer, UserAccountDetailModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.userName)
      ..writeByte(1)
      ..write(obj.accountStatus)
      ..writeByte(2)
      ..write(obj.expiryDate)
      ..writeByte(3)
      ..write(obj.isTrialAccount)
      ..writeByte(4)
      ..write(obj.activeConnections)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.maxConnections)
      ..writeByte(7)
      ..write(obj.password)
      ..writeByte(8)
      ..write(obj.hostUrl);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserAccountDetailModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
