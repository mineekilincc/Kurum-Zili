import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../model/user_model.dart';

class OgretmenQrController {
  final Users user;
  final Function onUpdate;

  String? selectedClass;
  DateTime? selectedDate; // Tek gün seçimi
  List<Map<String, dynamic>> qrLogs = [];
  int selectedIndex = 1;
  OgretmenQrController({required this.user, required this.onUpdate}) {
    if (user.className.isNotEmpty) {
      selectedClass = user.className.first;
    }
    fetchQrLogs();
  }

  /// Sınıf seçildiğinde çağrılır
  void onClassSelected(String? className) {
    if (className == null) return;
    selectedClass = className;
    fetchQrLogs();
  }

  /// Gün seçildiğinde çağrılır
  void onDateSelected(DateTime? date) {
    selectedDate = date;
    fetchQrLogs();
  }

  /// QR loglarını Firestore'dan çek
  Future<void> fetchQrLogs() async {
    if (selectedClass == null) {
      qrLogs = [];
      onUpdate();
      return;
    }

    try {
      Query query = FirebaseFirestore.instance
          .collection('qr_logs')
          .where('schoolId', isEqualTo: user.schoolId)
          .where('sinifAdi', isEqualTo: selectedClass)
          .orderBy('timestamp', descending: true);

      // Eğer tarih seçiliyse sadece o günün loglarını al
      if (selectedDate != null) {
        final startOfDay = DateTime(
          selectedDate!.year,
          selectedDate!.month,
          selectedDate!.day,
        );
        final endOfDay = startOfDay.add(const Duration(days: 1));
        query = query
            .where(
              'timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
            )
            .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay));
      }

      QuerySnapshot snapshot = await query.get();
      qrLogs = snapshot.docs.map((doc) {
        return {'id': doc.id, ...doc.data() as Map<String, dynamic>};
      }).toList();

      onUpdate();
    } catch (e) {
      qrLogs = [];
      print('QR logları alınamadı: $e');
      onUpdate();
    }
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

    onUpdate();
  }
}
