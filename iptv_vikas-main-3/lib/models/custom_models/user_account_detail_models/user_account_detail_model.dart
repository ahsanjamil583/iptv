import 'package:hive/hive.dart';

part 'user_account_detail_model.g.dart';

@HiveType(typeId: 0)
class UserAccountDetailModel {
  UserAccountDetailModel({required this.userName,required this.accountStatus,required this.expiryDate,required this.isTrialAccount,required this.activeConnections,required this.createdAt,required this.maxConnections,required this.password,required this.hostUrl});

  @HiveField(0)
  final String userName;

  @HiveField(1)
  final String accountStatus;

  @HiveField(2)
  final String expiryDate;

  @HiveField(3)
  final String isTrialAccount;

  @HiveField(4)
  final String activeConnections;

  @HiveField(5)
  final String createdAt;

  @HiveField(6)
  final String maxConnections;

  @HiveField(7)
  final String password;

  @HiveField(8)
  final String hostUrl;

  /*@HiveField(9)
  final String videoHostUrl;

  @HiveField(10)
  final String videoUrl;

  @HiveField(11)
  final String videoPort;*/

}