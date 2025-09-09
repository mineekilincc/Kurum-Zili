import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/user_model.dart';
import '../model/school_model.dart';

class MainManagerHomeController {
  List<Users> managers = [];
  List<Schools> allSchools = [];
  List<Schools> selectedSchools = [];
  Users? selectedManager;

  /// Firestore’dan yöneticileri ve okulları yükle
  Future<void> loadManagersAndSchools() async {
    try {
      // Yönetici kullanıcılar
      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Yönetici')
          .get();
      managers = userSnapshot.docs.map((doc) {
        final user = Users.fromJson(doc.data());
        user.userid = doc.id;
        return user;
      }).toList();

      // Okullar
      final schoolSnapshot = await FirebaseFirestore.instance
          .collection('schools')
          .get();
      allSchools = schoolSnapshot.docs.map((doc) {
        final data = doc.data();

        // Firestore'daki 'classNames' alanını işle
        List<String>? classNames;
        if (data['classNames'] != null && data['classNames'] is List) {
          classNames = List<String>.from(
            data['classNames'].map((e) => e.toString()),
          );
        } else {
          print(
            "UYARI: classNames alanı eksik veya geçersiz: ${data['classNames']}",
          );
          classNames = [];
        }

        return Schools(
          schoolId: data['schoolId'] ?? doc.id,
          schoolName: data['schoolName'] ?? '',
          status: data['status'] ?? false,
          anons: data['anons']?.toString(),
          classNames: classNames,
          kontenjan: data['kontenjan'] is int
              ? data['kontenjan']
              : int.tryParse(data['kontenjan']?.toString() ?? '0') ?? 0,
        );
      }).toList();
    } catch (e) {
      print("Veri çekilirken hata oluştu: $e");
      throw Exception('Veri çekilirken hata: $e');
    }
  }

  /// Yönetici seçildiğinde o yöneticinin izinli olduğu okulları yükle
  void loadSelectedSchoolsForManager() {
    if (selectedManager != null) {
      selectedSchools = allSchools
          .where(
            (school) =>
                selectedManager!.allowedSchoolIds.contains(school.schoolId),
          )
          .toList();
    } else {
      selectedSchools = [];
    }
  }

  /// Checkbox'a tıklandığında seçili okulu listeye ekler veya listeden çıkarır
  void toggleSchool(Schools school) {
    final isSelected = selectedSchools.any(
      (s) => s.schoolId == school.schoolId,
    );

    if (isSelected) {
      selectedSchools.removeWhere((s) => s.schoolId == school.schoolId);
    } else {
      selectedSchools.add(school);
    }
  }

  /// Seçilen okulları veritabanına kaydet
  Future<void> saveSelections() async {
    if (selectedManager == null) {
      throw Exception('Önce bir yönetici seçin.');
    }

    final schoolIds = selectedSchools.map((s) => s.schoolId).toList();

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(selectedManager!.userid)
          .update({'allowedSchoolIds': schoolIds});
    } catch (e) {
      throw Exception('Kaydetme hatası: $e');
    }
  }
}
