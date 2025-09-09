import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Firestore için eklendi
import '../model/user_model.dart';
import '../views/profile_page.dart';
import '../views/qrscan_page.dart';

class VeliHomeController {
  final Users user;
  int selectedIndex = 0;
  final VoidCallback onStateChanged;

  List<String> studentNames = [];
  String? selectedStudent;
  String? selectedStudentClass;
  DateTime? selectedDate; // Seçilen tarih

  // QR Logları için yeni liste
  List<Map<String, dynamic>> qrLogs = [];

  VeliHomeController({required this.user, required this.onStateChanged}) {
    fetchStudents();
    // Başlangıçta logları çekmek için fetchQrLogs() burada değil, öğrenci seçilince çağrılacak
  }

  /// Öğrencileri çek ve varsayılan seçim yap
  Future<void> fetchStudents() async {
    if (user.studentId == null || user.studentId!.isEmpty) {
      studentNames = [];
      selectedStudent = null;
      selectedStudentClass = null;
      onStateChanged();
      return;
    }

    try {
      final studentDocs = await FirebaseFirestore.instance
          .collection('students')
          .where(FieldPath.documentId, whereIn: user.studentId)
          .get();

      studentNames = studentDocs.docs
          .map((doc) => doc['adSoyad'] as String)
          .toList();

      if (studentNames.isNotEmpty) {
        selectedStudent = studentNames.first;

        // Burada className doğru alınıyor
        selectedStudentClass =
            studentDocs.docs.firstWhere(
                  (doc) => doc['adSoyad'] == selectedStudent,
                )['className']
                as String?;

        // İlk öğrenci seçildiğinde QR loglarını çek
        fetchQrLogs();
      }

      onStateChanged();
    } catch (e) {
      debugPrint("Öğrencileri çekerken hata: $e");
      studentNames = [];
      selectedStudent = null;
      selectedStudentClass = null;
      onStateChanged();
    }
  }

  /// Dropdown'dan öğrenci seçildiğinde
  void onStudentSelected(String? studentName) {
    if (studentName != null) {
      selectedStudent = studentName;

      // Seçili öğrencinin sınıf adı
      FirebaseFirestore.instance
          .collection('students')
          .where('adSoyad', isEqualTo: studentName)
          .limit(1)
          .get()
          .then((snapshot) {
            if (snapshot.docs.isNotEmpty) {
              selectedStudentClass =
                  snapshot.docs.first['className'] as String?;
              fetchQrLogs();
            } else {
              selectedStudentClass = null;
              qrLogs = [];
              onStateChanged();
            }
          });
    }
  }

  /// Tarih seçildiğinde çağrılır
  void onDateSelected(DateTime date) {
    selectedDate = date;
    fetchQrLogs(); // Seçilen tarihe göre logları yeniden çek
  }

  /// Tarih filtresini temizler
  void clearDateFilter() {
    selectedDate = null;
    fetchQrLogs(); // Filtresiz logları yeniden çek
  }

  /// QR loglarını Firestore'dan çeker
  Future<void> fetchQrLogs() async {
  if (selectedStudentClass == null || selectedStudent == null) {
    qrLogs = []; // Öğrenci seçili değilse logları temizle
    onStateChanged();
    return;
  }

  try {
    // Firestore'dan schoolId ile logları çek
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('qr_logs')
        .where('schoolId', isEqualTo: user.schoolId)
        .orderBy('timestamp', descending: true)
        .get();

    // Bugünün başlangıcını hesapla
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Filtreyi lokal olarak uygula (sınıf adı ve öğrenci adına göre)
    qrLogs = querySnapshot.docs
        .map((doc) => doc.data() as Map<String, dynamic>)
        .where((log) {
          // Sınıf adı kontrolü (büyük/küçük harf ve boşluk toleransı ile)
          final sinifAdi = (log['sinifAdi'] ?? '').toString().trim().toLowerCase();
          final selectedClass = selectedStudentClass!.trim().toLowerCase();
          
          // Öğrenci adı kontrolü
          final userAdSoyad = (log['userAdSoyad'] ?? '').toString().trim();
          
          // Temel filtre: sınıf ve öğrenci adı eşleşmeli (tip kontrolü yapılmadan)
          bool matches = sinifAdi == selectedClass && userAdSoyad == selectedStudent;
          
          // Eğer tarih filtresi varsa, o tarihe ait logları filtrele
          if (matches && selectedDate != null) {
            final logDate = (log['timestamp'] as Timestamp).toDate();
            final logDay = DateTime(logDate.year, logDate.month, logDate.day);
            final filterDay = DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day);
            
            // Sadece seçilen güne ait logları göster
            matches = logDay.isAtSameMomentAs(filterDay);
          }
          
          return matches;
        })
        .toList();

    // Bugün okutulan QR kodları en üstte göstermek için sıralama
    qrLogs.sort((a, b) {
      final aTimestamp = (a['timestamp'] as Timestamp).toDate();
      final bTimestamp = (b['timestamp'] as Timestamp).toDate();
      
      // Tarih filtresi yoksa bugün okutulanları üste getir
      if (selectedDate == null) {
        // Bugün okutulan QR kodları
        final aIsToday = aTimestamp.isAfter(today) || aTimestamp.isAtSameMomentAs(today);
        final bIsToday = bTimestamp.isAfter(today) || bTimestamp.isAtSameMomentAs(today);
        
        if (aIsToday && !bIsToday) return -1; // a bugün, b bugün değil
        if (!aIsToday && bIsToday) return 1;  // a bugün değil, b bugün
      }
      
      // Tarih filtresine göre veya normal sıralama
      return bTimestamp.compareTo(aTimestamp); // Yeniden eskiye
    });

    onStateChanged(); // UI'ı güncelle
  } catch (e) {
    print("QR loglarını çekerken bir hata oluştu: $e");
    qrLogs = [];
    onStateChanged();
  }
}


  /// Alt menü tıklamaları
  void onItemTapped(BuildContext context, int index) {
    selectedIndex = index;
    switch (index) {
      case 1:
        if (selectedStudent != null && selectedStudentClass != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QRScanPage(
                user: user,
                selectedStudentName: selectedStudent!,
                selectedStudentClass: selectedStudentClass!,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lütfen önce öğrenci seçin.')),
          );
        }
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProfilePage(user: user)),
        );
        break;
    }
    onStateChanged();
  }

  void dispose() {}
}
