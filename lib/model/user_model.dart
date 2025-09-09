import 'package:cloud_firestore/cloud_firestore.dart';

class Users {
  String userid;
  String password;
  String role;
  String phone;
  String schoolId;
  String schoolName;
  String name;
  String? notificationId;

  List<String> studentId;
  List<String> studentclasses;
  List<String> className;
  Map<String, String> studentNames;

  // Yöneticiye özel
  final List<String> allowedSchoolIds;

  final Timestamp? createdAt;

  Users({
    required this.userid,
    required this.password,
    required this.role,
    required this.phone,
    required this.schoolId,
    required this.schoolName,
    required this.name,
    this.notificationId,
    List<String>? studentId,
    List<String>? studentclasses,
    List<String>? className,
    Map<String, String>? studentNames,
    List<String>? allowedSchoolIds,
    this.createdAt,
  })  : studentId = studentId ?? [],
        studentclasses = studentclasses ?? [],
        className = className ?? [],
        studentNames = studentNames ?? {},
        allowedSchoolIds = allowedSchoolIds ?? [];

  /// Firestore’dan veri çekerken kullanılır
  factory Users.fromJson(Map<String, dynamic> json, [String? docId]) {
    return Users(
      userid: docId ?? json['userid']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      schoolId: json['schoolId']?.toString() ?? '',
      schoolName: json['schoolName']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      notificationId: json['notificationId']?.toString(),
      studentId: (json['studentId'] as List?)?.map((e) => e.toString()).toList() ?? [],
      studentclasses: (json['studentclasses'] as List?)?.map((e) => e.toString()).toList() ?? [],
      className: (json['className'] as List?)?.map((e) => e.toString()).toList() ?? [],
      studentNames: (json['studentNames'] as Map?)?.map((k, v) => MapEntry(k.toString(), v.toString())) ?? {},
      allowedSchoolIds: (json['allowedSchoolIds'] as List?)?.map((e) => e.toString()).toList() ?? [],
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  /// Firestore’a veri gönderirken kullanılır
  Map<String, dynamic> toJson() {
    return {
      'userid': userid,
      'password': password,
      'role': role,
      'phone': phone,
      'schoolId': schoolId,
      'schoolName': schoolName,
      'name': name,
      'notificationId': notificationId,
      'studentId': studentId,
      'studentclasses': studentclasses,
      'className': className,
      'studentNames': studentNames,
      'allowedSchoolIds': allowedSchoolIds,
      'createdAt': createdAt,
    };
  }
}
