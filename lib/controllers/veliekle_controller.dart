import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/school_model.dart';

class VeliEkleController {
  final nameController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final studentNameController = TextEditingController();
  final studentClassController = TextEditingController();

  String selectedRole = 'Veli';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Schools> allowedSchools = [];
  Schools? selectedSchool;
  List<String> classNames = [];

  // 🔹 Kontenjan sayaçları
  Map<String, int> _addedStudentsCount = {};

  Future<void> setAllowedSchools(List<Schools> schools) async {
    allowedSchools = schools;
    selectedSchool = allowedSchools.isNotEmpty ? allowedSchools.first : null;
    if (selectedSchool != null) {
      await onSchoolSelected(selectedSchool);
    }
  }

  Future<void> onSchoolSelected(Schools? school) async {
    selectedSchool = school;
    studentClassController.clear();
    classNames = [];

    if (school != null) {
      try {
        final schoolDoc = await _firestore
            .collection('schools')
            .doc(school.schoolId)
            .get();
        if (schoolDoc.exists && schoolDoc.data()?['classNames'] != null) {
          classNames = List<String>.from(
            schoolDoc.data()!['classNames'].map((e) => e.toString()),
          );
        }
      } catch (e) {
        debugPrint("HATA: classNames çekilirken hata: $e");
      }
    }
  }

  Future<String?> addUser() async {
    try {
      final name = nameController.text.trim();
      final phone = phoneController.text.trim();

      if (selectedSchool != null) {
        // 🔹 Sayaç güncelleme
        _addedStudentsCount[selectedSchool!.schoolId] =
            (_addedStudentsCount[selectedSchool!.schoolId] ?? 0) + 1;

        int currentStudentCount = 0;

        if (_addedStudentsCount[selectedSchool!.schoolId]! % 5 == 0 ||
            _addedStudentsCount[selectedSchool!.schoolId]! == 1) {
          currentStudentCount = await _firestore
              .collection('students')
              .where('schoolId', isEqualTo: selectedSchool!.schoolId)
              .get()
              .then((snap) => snap.size);

          _addedStudentsCount[selectedSchool!.schoolId] = currentStudentCount + 1;
        } else {
          currentStudentCount = _addedStudentsCount[selectedSchool!.schoolId]! - 1;
        }

        if (currentStudentCount >= selectedSchool!.kontenjan) {
          return "Kontenjan dolu! Yeni öğrenci eklenemez.";
        }
      }

      final newUserRef = _firestore.collection('users').doc();
      List<String> studentIds = [];

      if (selectedSchool != null) {
        final newStudentRef = _firestore.collection('students').doc();
        final newStudentData = {
          'studentId': newStudentRef.id,
          'adSoyad': studentNameController.text.trim(),
          'classNames': studentClassController.text.trim(),
          'schoolId': selectedSchool!.schoolId,
          'status': true,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await newStudentRef.set(newStudentData);
        studentIds.add(newStudentRef.id);
      }

      final userData = {
        'userid': newUserRef.id,
        'role': selectedRole,
        'name': name,
        'password': passwordController.text.trim(),
        'phone': phone,
        'schoolId': selectedSchool?.schoolId ?? '',
        'schoolName': selectedSchool?.schoolName ?? '',
        'studentId': studentIds,
        //'studentNames': {},
        'notificationId': '',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await newUserRef.set(userData);
      return null;
    } catch (e) {
      debugPrint("HATA: $e");
      return 'Kullanıcı eklenirken bir hata oluştu: $e';
    }
  }

  String? textValidator(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) return "$fieldName boş olamaz";
    final regex = RegExp(r"^[a-zA-ZçÇşŞğĞüÜöÖıİ\s]+$");
    if (!regex.hasMatch(value.trim())) {
      return "$fieldName yalnızca harf içerebilir";
    }
    return null;
  }

  void dispose() {
    nameController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    studentNameController.dispose();
    studentClassController.dispose();
  }
}
