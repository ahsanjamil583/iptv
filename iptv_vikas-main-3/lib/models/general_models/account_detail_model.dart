// To parse this JSON data, do
//
//     final accountDetailModel = accountDetailModelFromJson(jsonString);

import 'dart:convert';

AccountDetailModel accountDetailModelFromJson(String str) => AccountDetailModel.fromJson(json.decode(str));

String accountDetailModelToJson(AccountDetailModel data) => json.encode(data.toJson());

class AccountDetailModel {
  UserInfo? userInfo;
  ServerInfo? serverInfo;

  AccountDetailModel({
    this.userInfo,
    this.serverInfo,
  });

  factory AccountDetailModel.fromJson(Map<String, dynamic> json) => AccountDetailModel(
    userInfo: json["user_info"] == null ? null : UserInfo.fromJson(json["user_info"]),
    serverInfo: json["server_info"] == null ? null : ServerInfo.fromJson(json["server_info"]),
  );

  Map<String, dynamic> toJson() => {
    "user_info": userInfo?.toJson(),
    "server_info": serverInfo?.toJson(),
  };
}

class ServerInfo {
  dynamic url;
  dynamic port;
  dynamic httpsPort;
  dynamic serverProtocol;
  dynamic rtmpPort;
  dynamic timezone;
  dynamic timestampNow;
  DateTime? timeNow;
  dynamic process;

  ServerInfo({
    this.url,
    this.port,
    this.httpsPort,
    this.serverProtocol,
    this.rtmpPort,
    this.timezone,
    this.timestampNow,
    this.timeNow,
    this.process,
  });

  factory ServerInfo.fromJson(Map<String, dynamic> json) => ServerInfo(
    url: json["url"],
    port: json["port"],
    httpsPort: json["https_port"],
    serverProtocol: json["server_protocol"],
    rtmpPort: json["rtmp_port"],
    timezone: json["timezone"],
    timestampNow: json["timestamp_now"],
    timeNow: json["time_now"] == null ? null : DateTime.parse(json["time_now"]),
    process: json["process"],
  );

  Map<String, dynamic> toJson() => {
    "url": url,
    "port": port,
    "https_port": httpsPort,
    "server_protocol": serverProtocol,
    "rtmp_port": rtmpPort,
    "timezone": timezone,
    "timestamp_now": timestampNow,
    "time_now": timeNow?.toIso8601String(),
    "process": process,
  };
}

class UserInfo {
  dynamic username;
  dynamic password;
  dynamic message;
  dynamic auth;
  dynamic status;
  dynamic expDate;
  dynamic isTrial;
  dynamic activeCons;
  dynamic createdAt;
  dynamic maxConnections;
  List<dynamic>? allowedOutputFormats;

  UserInfo({
    this.username,
    this.password,
    this.message,
    this.auth,
    this.status,
    this.expDate,
    this.isTrial,
    this.activeCons,
    this.createdAt,
    this.maxConnections,
    this.allowedOutputFormats,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) => UserInfo(
    username: json["username"],
    password: json["password"],
    message: json["message"],
    auth: json["auth"],
    status: json["status"],
    expDate: json["exp_date"],
    isTrial: json["is_trial"],
    activeCons: json["active_cons"],
    createdAt: json["created_at"],
    maxConnections: json["max_connections"],
    allowedOutputFormats: json["allowed_output_formats"] == null ? [] : List<String>.from(json["allowed_output_formats"]!.map((x) => x)),
  );

  Map<String, dynamic> toJson() => {
    "username": username,
    "password": password,
    "message": message,
    "auth": auth,
    "status": status,
    "exp_date": expDate,
    "is_trial": isTrial,
    "active_cons": activeCons,
    "created_at": createdAt,
    "max_connections": maxConnections,
    "allowed_output_formats": allowedOutputFormats == null ? [] : List<dynamic>.from(allowedOutputFormats!.map((x) => x)),
  };
}
