import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../model/user_model.dart';

class QRScanController {
  final Users user;
  final String? selectedStudentName;
  final String? selectedStudentClass; // bu ID olabilir

  final MobileScannerController scannerController = MobileScannerController();
  String? _lastScannedEntry; // artık QR + öğrenci bazlı

  QRScanController({
    required this.user,
    this.selectedStudentName,
    this.selectedStudentClass,
  });

  /// Öğretmene bildirim gönderme fonksiyonu
  Future<void> _sendNotificationToTeacherFromLog(
    DocumentReference qrLogRef,
    BuildContext context,
  ) async {
    try {
      final qrLogDoc = await qrLogRef.get();
      if (!qrLogDoc.exists) return;

      final data = qrLogDoc.data() as Map<String, dynamic>;
      final String mesaj = data['mesaj'] ?? 'Öğrenci bekleniyor';
      final String sinifAdi = data['sinifAdi'] ?? 'Bilinmiyor';

      // İlgili öğretmenleri al
      debugPrint('Öğretmen arama başlıyor - schoolId: ${user.schoolId}, sınıf: $sinifAdi');
      final teachersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Ogretmen')
          .where('schoolId', isEqualTo: user.schoolId)
          .get();
      debugPrint('Bulunan öğretmen sayısı: ${teachersSnapshot.docs.length}');

      bool bildirimGonderildi = false;

      for (var teacherDoc in teachersSnapshot.docs) {
        final teacherData = teacherDoc.data();
        final List classNames = teacherData['studentclasses'] ?? [];
        debugPrint('Öğretmen: ${teacherData['name']}, Sınıfları: $classNames');

        // Öğretmenin sınıfları ile QR log kaydındaki sınıf adı eşleşiyor mu kontrol et
        if (!classNames.contains(sinifAdi)) {
          debugPrint('${teacherData['name']} öğretmeni $sinifAdi sınıfında değil');
          continue;
        }
        debugPrint('${teacherData['name']} öğretmeni $sinifAdi sınıfında bulundu');
        
        // FCM token kontrolü - notificationId alanını kontrol et
        final fcmToken = teacherData['notificationId'];
        if (fcmToken == null || fcmToken.isEmpty) {
          debugPrint('${teacherData['name']} için FCM token bulunamadı');
          continue;
        }
        debugPrint('${teacherData['name']} için FCM token bulundu: ${fcmToken.substring(0, 20)}...');

        // Bildirim gönder
        try {
          debugPrint('Bildirim gönderiliyor: ${teacherData['name']} - userId: ${teacherDoc.id}');
          final callable = FirebaseFunctions.instance.httpsCallable(
            'sendNotification',
          );
          final result = await callable.call({
            'userId': teacherDoc.id,
            'title': 'Öğrenci Bekleniyor',
            'body': mesaj,
          });
          debugPrint('Bildirim gönderme sonucu: $result');
          bildirimGonderildi = true;
          debugPrint('Bildirim başarıyla gönderildi: ${teacherData['name']} - $mesaj');
        } catch (e) {
          debugPrint('Bildirim gönderme hatası (${teacherData['name']}): $e');
        }
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Bildirim gönderildi: ${teacherData['name']}'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      if (!bildirimGonderildi && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bu sınıf için uygun öğretmen bulunamadı'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('Bildirim gönderme hatası: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bildirim gönderilemedi: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// QR kod okutulduktan sonra çağrılır
  Future<bool> handleScannedCode(String qrData, BuildContext context) async {
    debugPrint('--- QR KOD İŞLEME BAŞLADI ---');
    debugPrint('Giriş yapan kullanıcı ID: ${user.userid}');
    debugPrint('Giriş yapan kullanıcının School ID değeri: ${user.schoolId}');
    debugPrint('Okutulan QR Verisi: $qrData');
    debugPrint('----------------------------------');


    final studentId = selectedStudentName ?? 'unknownStudent';
    final currentEntry = '$qrData-$studentId';

    if (_lastScannedEntry == currentEntry) return false;
    _lastScannedEntry = currentEntry;

    final qrLogsRef = FirebaseFirestore.instance.collection('qr_logs');

    // QR kod okul ile uyuşuyor mu kontrolü
    if (qrData != user.schoolId) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hata: Bu QR kod sizin okulunuz için geçerli değil!'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      _lastScannedEntry = null;
      return false;
    }

    // 8 dakikalık tekrar okutma kontrolü
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastScannedEntry = prefs.getString('lastScannedEntry');
      final lastScannedTime = prefs.getInt('lastScannedTime');
      final currentTime = DateTime.now().millisecondsSinceEpoch;

      if (lastScannedEntry != null && lastScannedTime != null) {
        const int limit = 8 * 60 * 1000; // 8 dakika
        final elapsedTime = currentTime - lastScannedTime;

        if (currentEntry == lastScannedEntry && elapsedTime < limit) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Bu QR kodu tekrar okutmak için 8 dakika bekleyin.',
                ),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return false;
        }
      }

      await prefs.setString('lastScannedEntry', currentEntry);
      await prefs.setInt('lastScannedTime', currentTime);
    } catch (e) {
      debugPrint('SharedPreferences kontrol hatası: $e');
    }

    // Mesaj ve sınıf adı oluştur
    String studentClassName = selectedStudentClass ?? 'Bilinmiyor';
    String mesaj = '${selectedStudentName ?? 'Öğrenci'} bekleniyor';

    try {
      if (selectedStudentClass != null) {
        // Öğrenci bilgisi (ID -> className)
        final studentDoc = await FirebaseFirestore.instance
            .collection('students')
            .doc(selectedStudentClass)
            .get();

        if (studentDoc.exists) {
          studentClassName = studentDoc.get('className') ?? studentClassName;
        }
      }

      // Okul anonsu
      final schoolDoc = await FirebaseFirestore.instance
          .collection('schools')
          .doc(user.schoolId)
          .get();

      if (schoolDoc.exists) {
        final String anons = schoolDoc.get('anons') ?? '';
        mesaj = anons
            .replaceAll('XXX', studentClassName)
            .replaceAll('YYY', selectedStudentName ?? 'Öğrenci');
      }
    } catch (e) {
      debugPrint('Mesaj oluşturma hatası: $e');
      mesaj =
          '$studentClassName sınıfından ${selectedStudentName ?? 'Öğrenci'} bekleniyor.';
    }

    // QR logunu Firestore'a ekle ve referansını al
    DocumentReference qrLogRef;
    try {
      qrLogRef = await qrLogsRef.add({
        'qrData': qrData,
        'userid': user.userid,
        'schoolId': user.schoolId,
        'userAdSoyad': user.name,
        'sinifAdi': studentClassName,
        'mesaj': mesaj,
        'teslimZamani': 1,
        'timestamp': FieldValue.serverTimestamp(),
        // Tip değerini kaldırıyoruz, böylece tüm QR logları gösterilebilir
        'microtime': DateTime.now().millisecondsSinceEpoch,
      });

      // Öğretmene bildirim gönder (logdan mesaj alacak şekilde)
      await _sendNotificationToTeacherFromLog(qrLogRef, context);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('QR kod kaydedildi: $qrData'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('QR log kaydetme hatası: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR kod kaydedilemedi!'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }

    Future.delayed(const Duration(seconds: 2), () => _lastScannedEntry = null);

    return true;
  }

  void dispose() {
    scannerController.dispose();
  }
}
