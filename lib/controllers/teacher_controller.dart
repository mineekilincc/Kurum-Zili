import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/views/profile_page.dart';
import '../model/user_model.dart';

class TeacherHomeController {
  final Users user;
  final VoidCallback onStateChanged;
  int selectedIndex = 0;

  String? selectedClass;
  List<Map<String, dynamic>> qrLogs = [];

  TeacherHomeController({required this.user, required this.onStateChanged});

  void selectClassAndFetchLogs(String className) async {
    selectedClass = className;
    qrLogs = [];
    onStateChanged();

    try {
      // Bugünün başlangıç ve bitiş zamanlarını al
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('qr_logs')
          .where('schoolId', isEqualTo: user.schoolId)
          .where('sinifAdi', isEqualTo: className)
          .where('tip', isEqualTo: 1)
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
          )
          .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
          .orderBy('timestamp', descending: true)
          .get();

      qrLogs = snapshot.docs
          .map(
            (doc) => {
              'id': doc.id, // Firestore doküman ID’si
              ...doc.data(),
            },
          )
          .toList();
    } catch (e) {
      debugPrint("QR logları alınırken hata oluştu: $e");
    }
    onStateChanged();
  }

  void onItemTapped(BuildContext context, int index) {
    if (selectedIndex == index) return;
    selectedIndex = index;

    switch (index) {
      case 0:
        // Ana Sayfa: mevcut sayfayı yenile
        Navigator.pushReplacementNamed(
          context,
          '/teacherHome',
          arguments: user, // Users objesini gönder
        );
        break;
      case 1:
        // QR Kodlar
        Navigator.pushNamed(
          context,
          '/ogretmenqr',
          arguments: user, // Users objesini güvenli şekilde gönder
        );
        break;
      case 2:
        // Profil sayfası
        Navigator.pushNamed(context, '/profile', arguments: user);
        break;
    }

    onStateChanged();
  }
}
