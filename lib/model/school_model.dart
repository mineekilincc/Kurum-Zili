import 'package:flutter/material.dart';

class Schools {
  final String schoolId;
  final String schoolName;
  final bool status;
  final String? anons;
  final List<String>? classNames;
  final int kontenjan; // <-- Yeni eklendi

  Schools({
    required this.schoolId,
    required this.schoolName,
    required this.status,
    this.anons,
    this.classNames,
    required this.kontenjan,
  });

  factory Schools.fromMap(Map<String, dynamic> map, String id) {
    List<String>? classNames;

    if (map['classNames'] != null && map['classNames'] is List) {
      classNames = List<String>.from(
        map['classNames'].map((e) => e.toString()),
      );
    } else {
      classNames = [];
    }

    return Schools(
      schoolId: map['schoolId'] ?? id,
      schoolName: map['schoolName'] ?? '',
      status: map['status'] ?? false,
      anons: map['anons']?.toString(),
      classNames: classNames,
      kontenjan: map['kontenjan'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'schoolId': schoolId, // ✅ Eklenmeli
      'schoolName': schoolName,
      'status': status,
      'anons': anons,
      'classNames': classNames,
      'kontenjan': kontenjan,
    };
  }
}
