import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../model/school_model.dart';
import '../model/user_model.dart';

class OgretmenlerController {
  final Users user;
  final VoidCallback onStateChanged;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Schools> allowedSchools = [];
  Schools? selectedSchool;
  List<Users> teachers = [];
  Users? selectedTeacher;
  int selectedIndex = 2;
  List<String> classes = []; // Sınıfları saklamak için

  OgretmenlerController({
    required this.user,
    required Schools initialSchool,
    required this.allowedSchools,
    required this.onStateChanged,
  }) {
    debugPrint('OgretmenlerController başlatıldı, user: ${user.name}, userid: ${user.userid}');
    selectedSchool = initialSchool;
  }

  Future<void> fetchTeachers() async {
    if (selectedSchool == null) {
      debugPrint('Hata: selectedSchool null');
      return;
    }

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('schoolId', isEqualTo: selectedSchool!.schoolId)
          .where('role', isEqualTo: 'Öğretmen')
          .get();

      teachers = querySnapshot.docs
          .map((doc) => Users.fromJson(doc.data(), doc.id))
          .toList();
      debugPrint('fetchTeachers: ${teachers.length} öğretmen bulundu.');
      onStateChanged();
    } catch (e) {
      debugPrint('Öğretmenler alınırken hata: $e');
    }
  }

  Future<void> fetchClasses() async {
    if (selectedSchool == null) {
      debugPrint('Hata: selectedSchool null');
      return;
    }

    try {
      final schoolDoc = await _firestore
          .collection('schools')
          .doc(selectedSchool!.schoolId)
          .get();

      if (schoolDoc.exists) {
        classes = (schoolDoc.data()?['className'] as List<dynamic>?)?.cast<String>() ?? [];
        debugPrint('fetchClasses: ${classes.length} sınıf bulundu: $classes');
      } else {
        classes = [];
        debugPrint('Hata: Okul bulunamadı.');
      }
      onStateChanged();
    } catch (e) {
      debugPrint('Sınıflar alınırken hata: $e');
    }
  }

  Future<void> changeSelectedSchool(Schools school) async {
    selectedSchool = school;
    await fetchTeachers();
    await fetchClasses(); // Okul değiştiğinde sınıfları yeniden çek
    selectedTeacher = null;
    onStateChanged();
  }

  Future<String?> fetchTeacherPassword(Users teacher) async {
    if (teacher.userid.isEmpty) return null;

    try {
      final doc = await _firestore.collection('users').doc(teacher.userid).get();
      if (doc.exists) {
        return doc.data()?['password'] as String?;
      }
    } catch (e) {
      debugPrint('Öğretmen şifresi alınamadı: $e');
    }
    return null;
  }

  Future<void> updateTeacherInfo({
    required Users teacher,
    required String name,
    required String phone,
    required String password,
  }) async {
    try {
      await _firestore.collection('users').doc(teacher.userid).update({
        'name': name,
        'phone': phone,
        'password': password,
      });

      final index = teachers.indexWhere((t) => t.userid == teacher.userid);
      if (index != -1) {
        teachers[index].name = name;
        teachers[index].phone = phone;
        teachers[index].password = password;
      }

      onStateChanged();
    } catch (e) {
      debugPrint('Öğretmen güncellenirken hata: $e');
      rethrow;
    }
  }

  Future<void> addTeacher({
    required String name,
    required String phone,
    required String password,
    required String className,
  }) async {
    if (selectedSchool == null) {
      debugPrint('Hata: selectedSchool null');
      throw Exception('Okul seçili değil.');
    }

    try {
      final newUserDoc = _firestore.collection('users').doc();
      await newUserDoc.set(
        Users(
          userid: newUserDoc.id,
          password: password,
          role: 'Öğretmen',
          phone: phone,
          schoolId: selectedSchool!.schoolId,
          schoolName: selectedSchool!.schoolName,
          name: name,
          studentId: [],
          studentclasses: [className], // Seçilen sınıfı ekle
          className: [className],
          studentNames: {},
          allowedSchoolIds: [],
          createdAt: Timestamp.now(),
        ).toJson(),
      );

      await fetchTeachers(); // Öğretmen listesini güncelle
      debugPrint('Yeni öğretmen eklendi: $name');
      onStateChanged();
    } catch (e) {
      debugPrint('Öğretmen eklenirken hata: $e');
      rethrow;
    }
  }

  void onItemTapped(BuildContext context, int index) {
    if (index == selectedIndex) return;

    selectedIndex = index;

    switch (index ) {
      case 0:
        Navigator.pushReplacementNamed(
          context,
          '/yoneticihome',
          arguments: user,
        );
        break;
      case 1:
        Navigator.pushReplacementNamed(
          context,
          '/VeliEkle',
          arguments: {
            'user': user,
            'selectedSchool': selectedSchool,
            'allowedSchools': allowedSchools,
          },
        );
        break;
      case 2:
        // Already on the Teachers page, no navigation needed
        break;
      case 3:
        Navigator.pushReplacementNamed(
          context,
          '/viewClasses',
          arguments: {
            'user': user,
            'selectedSchool': selectedSchool,
            'allowedSchools': allowedSchools,
          },
        );
        break;
      case 4:
        Navigator.pushReplacementNamed(context, '/profile', arguments: user);
        break;
    }

    onStateChanged();
  }
}