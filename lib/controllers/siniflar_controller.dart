import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../model/user_model.dart';
import '../model/student_model.dart';
import '../model/school_model.dart';

class SiniflarHomeController {
  final Users user;
  final VoidCallback onStateChanged;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Schools> allowedSchools = [];
  Schools? selectedSchool;
  List<Users> parents = [];
  Map<String, StudentModel> students = {};

  SiniflarHomeController({required this.user, required this.onStateChanged});

  Future<void> fetchAllowedSchools() async {
    if (user.allowedSchoolIds.isEmpty) {
      allowedSchools = [];
      return;
    }
    try {
      final snapshot = await _firestore
          .collection('schools')
          .where(FieldPath.documentId, whereIn: user.allowedSchoolIds)
          .get();

      allowedSchools = snapshot.docs
          .map((doc) => Schools.fromMap(doc.data(), doc.id))
          .toList();
      if (allowedSchools.isNotEmpty) selectedSchool = allowedSchools.first;
      onStateChanged();
    } catch (e) {
      debugPrint("Hata (fetchAllowedSchools): $e");
      allowedSchools = [];
    }
  }

  Future<void> fetchParentsForSelectedSchool() async {
    if (selectedSchool == null) {
      parents = [];
      return;
    }
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'Veli')
          .where('schoolId', isEqualTo: selectedSchool!.schoolId)
          .get();

      parents = querySnapshot.docs.map((doc) {
        return Users.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();

      parents.sort(
        (a, b) => (a.name ?? '').toLowerCase().compareTo(
          (b.name ?? '').toLowerCase(),
        ),
      );
      onStateChanged();
    } catch (e) {
      debugPrint("Veli verileri çekilirken hata: $e");
      parents = [];
    }
  }

  Future<void> fetchStudentsForSelectedSchool() async {
    if (selectedSchool == null) {
      students = {};
      return;
    }
    students.clear();
    try {
      final snapshot = await _firestore
          .collection('students')
          .where('schoolId', isEqualTo: selectedSchool!.schoolId)
          .get();
      for (var doc in snapshot.docs) {
        students[doc.id] = StudentModel.fromMap(doc.data(), doc.id);
      }
      onStateChanged();
    } catch (e) {
      debugPrint("Hata (fetchStudents): $e");
      students = {};
    }
  }

  Future<void> deleteClass(String className) async {
    if (selectedSchool == null || className == 'bossinif') return;

    try {
      final batch = _firestore.batch();
      final schoolRef = _firestore
          .collection('schools')
          .doc(selectedSchool!.schoolId);

      // Sınıfı classNames listesinden kaldır
      batch.update(schoolRef, {
        'classNames': FieldValue.arrayRemove([className]),
      });

      // bossinif sınıfı yoksa ekle
      final schoolDoc = await schoolRef.get();
      final schoolData = schoolDoc.data();
      if (schoolData != null &&
          !List<String>.from(
            schoolData['classNames'] ?? [],
          ).contains('bossinif')) {
        batch.update(schoolRef, {
          'classNames': FieldValue.arrayUnion(['bossinif']),
        });
      }

      // Sınıftaki öğrencileri bossinif sınıfına taşı
      final studentsToUpdate = students.entries
          .where(
            (entry) =>
                entry.value.className == className &&
                entry.value.schoolId == selectedSchool!.schoolId,
          )
          .map((entry) => entry.key)
          .toList();

      for (final studentId in studentsToUpdate) {
        final studentRef = _firestore.collection('students').doc(studentId);
        batch.update(studentRef, {'className': 'bossinif'});

        // İlgili velilerin studentclasses alanını güncelle
        final parentsToUpdate = parents
            .where((p) => p.studentId?.contains(studentId) ?? false)
            .toList();
        for (final parent in parentsToUpdate) {
          final parentRef = _firestore.collection('users').doc(parent.userid);
          final updatedStudentClasses = parent.studentclasses
              .asMap()
              .map(
                (i, classNameInList) => MapEntry(
                  i,
                  classNameInList == className ? 'bossinif' : classNameInList,
                ),
              )
              .values
              .toList();
          batch.update(parentRef, {'studentclasses': updatedStudentClasses});
        }
      }

      await batch.commit();
      await fetchStudentsForSelectedSchool();
      await fetchParentsForSelectedSchool();
      onStateChanged();
    } catch (e) {
      debugPrint("Sınıf silme hatası: $e");
      rethrow;
    }
  }

  void onItemTapped(BuildContext context, int index) {
    // Current index is 3 for 'Öğrenciler' or 'Sınıflar'
    if (index == 3) return;

    switch (index) {
      case 0: // Ana Sayfa
        Navigator.pushReplacementNamed(
          context,
          '/yoneticihome',
          arguments: user,
        );
        break;
      case 1: // Veli Ekle
        if (allowedSchools.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Önce bir okul seçmeniz gerekiyor.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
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
      case 2: // Öğretmenler
        if (selectedSchool == null || allowedSchools.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Önce bir okul seçmeniz gerekiyor.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        Navigator.pushReplacementNamed(
          context,
          '/ogretmenler',
          arguments: {
            'user': user,
            'selectedSchool': selectedSchool,
            'allowedSchools': allowedSchools,
          },
        );
        break;
      case 4: // Profil
        Navigator.pushReplacementNamed(context, '/profile', arguments: user);
        break;
    }
    onStateChanged();
  }
}