import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/views/teacherhome_page.dart';
import '../model/user_model.dart';
import '../model/school_model.dart';
import '../views/mmhome_page.dart';
import '../views/velihome_page.dart';
import '../views/yoneticihome_page.dart';

class LoginController {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
  }

  void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _saveNotificationId(String userId) async {
    try {
      // FCM token'ını al
      String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        debugPrint("FCM token alınamadı.");
        return;
      }
      debugPrint("Notification ID (FCM Token): $token");

      // Firestore'a token'ı notificationId olarak kaydet
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'notificationId': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint("Notification ID Firestore'a kaydedildi: $token");

      // Token yenilenirse tekrar kaydet
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'notificationId': newToken,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint("Yenilenen Notification ID kaydedildi: $newToken");
      });
    } catch (e) {
      debugPrint("Notification ID kaydetme hatası: $e");
    }
  }

  Future<void> login(BuildContext context) async {
    final phone = phoneController.text.trim();
    final password = passwordController.text.trim();

    if (phone.isEmpty || password.isEmpty) {
      _showError(context, "Telefon ve şifre boş olamaz.");
      return;
    }

    try {
      // Telefon + şifre ile kullanıcıyı bul
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: phone)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      if (!context.mounted) return;

      if (snapshot.docs.isEmpty) {
        _showError(context, "Telefon veya şifre hatalı.");
        return;
      }

      final userDoc = snapshot.docs.first;
      final userData = userDoc.data();
      final user = Users.fromJson(userData, userDoc.id);
      final roleLower = user.role.toLowerCase();

      // Notification ID'yi (FCM token) kaydet
      await _saveNotificationId(userDoc.id);

      // Eğer uygulama yöneticisi değilse school kontrolü yap
      if (roleLower != 'uygulama yöneticisi') {
        final snapSchool = await FirebaseFirestore.instance
            .collection('schools')
            .where('schoolId', isEqualTo: user.schoolId)
            .limit(1)
            .get();

        if (snapSchool.docs.isEmpty) {
          _showError(context, "Kullanıcıya ait okul bulunamadı.");
          return;
        }

        final schoolDoc = snapSchool.docs.first;
        final schoolData = schoolDoc.data();
        final school = Schools.fromMap(schoolData, schoolDoc.id);

        if (!school.status) {
          _showError(
            context,
            "Bu okul şu anda aktif değil. Lütfen yöneticiyle iletişime geçin.",
          );
          return;
        }
      }

      // Role bazlı yönlendirme
      Widget targetPage;

      if (roleLower == 'uygulama yöneticisi') {
        targetPage = MainManagerHomePage(user: user);
      } else if (roleLower == 'yönetici') {
        targetPage = YoneticihomePage(user: user);
      } else if (roleLower == 'öğretmen') {
        targetPage = TeacherHomePage(user: user);
      } else {
        targetPage = VelihomePage(user: user);
      }

      if (!context.mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => targetPage),
      );
    } catch (e) {
      if (context.mounted) {
        _showError(context, "Bir hata oluştu: $e");
      }
    }
  }
}
