import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/model/user_model.dart';

class ProfilePageController {
  // Controller'lar
  final TextEditingController nameController = TextEditingController();
  final TextEditingController schoolController = TextEditingController();
  final TextEditingController classController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final Users user;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ProfilePageController({required this.user}) {
    loadUser(user);
  }

  void loadUser(Users user) {
    nameController.text = user.name ?? '';
    phoneController.text = user.phone ?? '';
    schoolController.text = user.schoolName ?? '';
    classController.text = user.studentclasses?.join(', ') ?? '';
    passwordController.text = user.password ?? '';
  }

  void dispose() {
    nameController.dispose();
    schoolController.dispose();
    classController.dispose();
    phoneController.dispose();
    passwordController.dispose();
  }

  /// Telefon numarası benzersiz mi kontrol eder
  Future<bool> isPhoneUnique(String phone, String schoolId) async {
    final querySnapshot = await _firestore
        .collection('users')
        .where('phone', isEqualTo: phone)
        .where('schoolId', isEqualTo: schoolId)
        .get();

    // Eğer sorguda kullanıcı yoksa true, ama kendisi hariç başka varsa false
    return querySnapshot.docs.every((doc) => doc.id == user.userid);
  }

  /// Güncelleme fonksiyonu
  Future<void> updateProfile() async {
    final newPhone = phoneController.text.trim();

    if (newPhone.isEmpty) {
      throw 'Telefon boş olamaz';
    }

    final isUnique = await isPhoneUnique(newPhone, user.schoolId ?? '');
    if (!isUnique) {
      throw 'Bu telefon numarası zaten başka bir kullanıcıya ait!';
    }

    // Eğer benzersiz ise Firestore güncellemesi
    await _firestore.collection('users').doc(user.userid).update({
      'name': nameController.text.trim(),
      'phone': newPhone,
      'password': passwordController.text.trim(),
    });
  }
}
