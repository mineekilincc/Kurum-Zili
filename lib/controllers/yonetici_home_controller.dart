import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/model/school_model.dart';
import 'package:kurumzili/model/student_model.dart';
import 'package:kurumzili/model/user_model.dart';

class YoneticiHomeController {
  final Users user;
  final VoidCallback onStateChanged;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Schools> allowedSchools = [];
  Schools? selectedSchool;
  List<Users> parents = [];
  Users? selectedParent; 
  int selectedIndex = 0;
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  YoneticiHomeController({required this.user, required this.onStateChanged}) {
    debugPrint(
      'YoneticiHomeController başlatıldı, user: ${user.name}, userid: ${user.userid}',
    );
  }

  // Public setLoading metodu
  void setLoading(bool value) {
    _isLoading = value;
    onStateChanged();
  }

  // Başlangıç verilerini yükle
  Future<void> loadInitialData() async {
    try {
      setLoading(true);
      await fetchAllowedSchools();
    } catch (e) {
      debugPrint('Başlangıç verileri yüklenirken hata: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  // İzin verilen okulları getir
  Future<void> fetchAllowedSchools() async {
    try {
      if (user.allowedSchoolIds.isEmpty) {
        debugPrint('Hata: allowedSchoolIds boş');
        allowedSchools = [];
        parents = [];
        onStateChanged();
        return;
      }

      debugPrint('fetchAllowedSchools: allowedSchoolIds: ${user.allowedSchoolIds}');
      final querySnapshot = await _firestore
          .collection('schools')
          .where('schoolId', whereIn: user.allowedSchoolIds)
          .get();

      allowedSchools = querySnapshot.docs
          .map((doc) => Schools.fromMap(doc.data(), doc.id))
          .toList();

      debugPrint('fetchAllowedSchools: ${allowedSchools.length} okul bulundu.');

      if (allowedSchools.isNotEmpty) {
        selectedSchool = allowedSchools.first;
        await _fetchParentsForSelectedSchool();
      } else {
        debugPrint('Hata: Hiç okul bulunamadı.');
        parents = [];
      }
      onStateChanged();
    } catch (e) {
      debugPrint('Okullar alınırken hata: $e');
      rethrow;
    }
  }

  // Seçili okula ait velileri getir
  Future<void> _fetchParentsForSelectedSchool() async {
    if (selectedSchool == null) {
      debugPrint('Hata: selectedSchool null');
      parents = [];
      onStateChanged();
      return;
    }

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('schoolId', isEqualTo: selectedSchool!.schoolId)
          .where('role', isEqualTo: 'Veli')
          .get();

      parents = querySnapshot.docs
          .map((doc) => Users.fromJson(doc.data(), doc.id))
          .toList();
      onStateChanged();
    } catch (e) {
      debugPrint('Veliler alınırken hata: $e');
      rethrow;
    }
  }

  // Seçili okulu değiştir
  Future<void> changeSelectedSchool(Schools school) async {
    try {
      setLoading(true);
      selectedSchool = school;
      await _fetchParentsForSelectedSchool();
      selectedParent = null;
    } catch (e) {
      debugPrint('Okul değiştirilirken hata: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  // Veliye bağlı öğrencilerin detaylarını getir
  Future<List<Map<String, String>>> fetchStudentDetailsForParent(Users parent) async {
    List<Map<String, String>> studentDetails = [];
    if (parent.studentId.isEmpty) {
      debugPrint('Veli için öğrenci ID listesi boş: ${parent.userid}');
      return studentDetails;
    }

    try {
      final studentsQuery = await _firestore
          .collection('students')
          .where('studentId', whereIn: parent.studentId)
          .get();

      for (var doc in studentsQuery.docs) {
        final data = doc.data();
        studentDetails.add({
          'name': data['adSoyad'] ?? 'İsim yok',
          'className': data['className'] ?? 'Sınıf bilgisi yok',
        });
      }
      debugPrint('Öğrenci detayları alındı: ${studentDetails.length} öğrenci bulundu.');
    } catch (e) {
      debugPrint('Öğrenci bilgileri alınırken hata: $e');
      rethrow;
    }
    return studentDetails;
  }

  // Yeni öğrenci ID'si oluştur
  String generateStudentId() {
    return _firestore.collection('students').doc().id;
  }

  // Veli bilgilerini güncelle
  Future<void> updateParentFullInfo({
    required String parentName,
    required String parentPhone,
    required List<String> studentIds,
    String? parentPassword,
  }) async {
    if (selectedParent == null) {
      debugPrint('Hata: Güncellenecek veli seçili değil.');
      throw Exception('Güncellenecek veli seçili değil.');
    }

    try {
      final studentNames = <String, String>{};

      for (var studentId in studentIds) {
        final studentDoc = await _firestore.collection('students').doc(studentId).get();
        if (studentDoc.exists) {
          final student = StudentModel.fromMap(studentDoc.data()!, studentId);
          studentNames[studentId] = student.adSoyad;
        }
      }

      final updateData = <String, dynamic>{
        'name': parentName,
        'phone': parentPhone,
        'studentId': studentIds,
        'studentNames': studentNames,
      };

      if (parentPassword != null && parentPassword.isNotEmpty) {
        updateData['password'] = parentPassword;
        selectedParent!.password = parentPassword;
      }

      await _firestore.collection('users').doc(selectedParent!.userid).update(updateData);

      selectedParent!.name = parentName;
      selectedParent!.phone = parentPhone;

      await _fetchParentsForSelectedSchool();
      debugPrint('Veli bilgileri güncellendi: ${selectedParent!.userid}');
      onStateChanged();
    } catch (e) {
      debugPrint('Veli güncellenirken hata: $e');
      rethrow;
    }
  }

  // Veli şifresini getir
  Future<String?> fetchParentPassword(Users parent) async {
    if (parent.userid.isEmpty) {
      debugPrint('Hata: Veli userid boş');
      return null;
    }

    try {
      final doc = await _firestore.collection('users').doc(parent.userid).get();
      if (doc.exists) {
        return doc.data()?['password'] as String?;
      }
      debugPrint('Veli şifresi bulunamadı: ${parent.userid}');
      return null;
    } catch (e) {
      debugPrint('Veli şifresi alınamadı: $e');
      return null;
    }
  }

  // Eş ekle
  Future<void> addSpouse(
    String spouseName,
    String spousePhone,
    String spousePassword,
  ) async {
    if (selectedParent == null || selectedSchool == null) {
      debugPrint('Hata: Veli veya okul seçili değil.');
      throw Exception('Veli veya okul seçili değil.');
    }

    try {
      final newUserDoc = _firestore.collection('users').doc();
      await newUserDoc.set(
        Users(
          userid: newUserDoc.id,
          password: spousePassword,
          role: 'Veli',
          phone: spousePhone,
          schoolId: selectedSchool!.schoolId,
          schoolName: selectedSchool!.schoolName,
          name: spouseName,
          studentId: selectedParent!.studentId,
          studentNames: selectedParent!.studentNames,
          allowedSchoolIds: [],
          createdAt: Timestamp.now(),
        ).toJson(),
      );

      await _fetchParentsForSelectedSchool();
      debugPrint('Yeni veli (eş) eklendi: ${newUserDoc.id}');
      onStateChanged();
    } catch (e) {
      debugPrint('Yeni veli (eş) eklenirken hata: $e');
      rethrow;
    }
  }

  // Kardeş ekle
  Future<void> addSiblingToMultipleParents({
    required String siblingName,
    required String siblingClass,
    required String studentId,
    required List<Users> parents,
  }) async {
    if (selectedSchool == null) {
      debugPrint('Hata: Okul seçili değil.');
      throw Exception('Okul seçili değil.');
    }

    try {
      final studentDoc = _firestore.collection('students').doc(studentId);
      await studentDoc.set(
        StudentModel(
          studentId: studentId,
          adSoyad: siblingName,
          className: siblingClass,
          schoolId: selectedSchool!.schoolId,
          status: true,
        ).toMap(),
      );

      for (var parent in parents) {
        final updatedStudentIds = [...parent.studentId, studentId];
        final updatedStudentNames = {
          ...parent.studentNames,
          studentId: siblingName,
        };

        await _firestore.collection('users').doc(parent.userid).update({
          'studentId': updatedStudentIds,
          'studentNames': updatedStudentNames,
        });
      }

      await _fetchParentsForSelectedSchool();
      debugPrint('Kardeş eklendi: $studentId');
      onStateChanged();
    } catch (e) {
      debugPrint('Kardeş eklenirken hata: $e');
      rethrow;
    }
  }

  // Veli sil
  Future<void> deleteParent(String parentUserId) async {
    if (parentUserId.isEmpty) {
      debugPrint('Hata: Veli ID bulunamadı.');
      throw Exception('Veli ID bulunamadı.');
    }

    try {
      setLoading(true);
      await _firestore.collection('users').doc(parentUserId).delete();
      await _fetchParentsForSelectedSchool();
      debugPrint('Veli silindi: $parentUserId');
    } catch (e) {
      debugPrint('Veli silinirken hata: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  // İlgili velileri bul
  Future<List<Users>> findRelatedParents(Users parent) async {
    if (parent.studentId.isEmpty) {
      debugPrint('Hata: Veli için öğrenci ID listesi boş');
      return [];
    }

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('studentId', arrayContainsAny: parent.studentId)
          .where('role', isEqualTo: 'Veli')
          .where('userid', isNotEqualTo: parent.userid)
          .get();

      return querySnapshot.docs
          .map((doc) => Users.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('İlgili veliler aranırken hata: $e');
      return [];
    }
  }

  // Navigasyon işlemleri
  void onItemTapped(BuildContext context, int index) {
    if (index == selectedIndex) return;

    selectedIndex = index;
    onStateChanged();

    switch (index) {
      case 0:
        break;
      case 1:
        if (allowedSchools.isEmpty) {
          _showNavigationError(context, 'Önce bir okul seçmeniz gerekiyor.');
          return;
        }
        Navigator.pushNamed(
          context,
          '/VeliEkle',
          arguments: {'allowedSchools': allowedSchools},
        );
        break;
      case 2:
        if (selectedSchool == null || allowedSchools.isEmpty) {
          _showNavigationError(context, 'Lütfen önce bir okul seçin.');
          return;
        }
        Navigator.pushNamed(
          context,
          '/ogretmenler',
          arguments: {
            'user': user,
            'selectedSchool': selectedSchool,
            'allowedSchools': allowedSchools,
          },
        );
        break;
      case 3:
        if (selectedSchool == null) {
          _showNavigationError(context, 'Lütfen önce bir okul seçin.');
          return;
        }
        Navigator.pushNamed(
          context,
          '/viewClasses',
          arguments: {
            'user': user,
            'selectedSchoolId': selectedSchool?.schoolId,
          },
        );
        break;
      case 4:
        Navigator.pushNamed(context, '/profile', arguments: user);
        break;
    }
  }

  void _showNavigationError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}