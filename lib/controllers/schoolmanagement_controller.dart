// schoolmanagement_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/school_model.dart';

// Sınıf tanımının doğru olduğundan emin olun
class SchoolManagementController {
  final CollectionReference schoolsCollection = FirebaseFirestore.instance
      .collection('schools');

  ///  Tüm okulları Firestore'dan çek
  Future<List<Schools>> getSchools() async {
    try {
      final snapshot = await schoolsCollection.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Schools.fromMap(data, doc.id);
      }).toList();
    } catch (e) {
      throw Exception("Okullar yüklenirken hata oluştu: $e");
    }
  }

  ///  Yeni okul ekle (Firestore otomatik ID oluşturur)
  /// Yeni okul eklerken opsiyonel yönetici atama
  // schoolmanagement_controller.dart
  Future<String> addSchool(Schools school) async {
    try {
      final docRef = schoolsCollection.doc(); // Firestore otomatik ID
      final generatedId = docRef.id;

      final schoolWithId = Schools(
        schoolId: generatedId,
        schoolName: school.schoolName,
        status: school.status,
        anons: school.anons,
        classNames: school.classNames,
        kontenjan: school.kontenjan,
      );

      await docRef.set(schoolWithId.toMap());
      return generatedId; // 🔹 ID'yi döndür
    } catch (e) {
      throw Exception("Okul eklenirken hata oluştu: $e");
    }
  }

  /// Okul silindiğinde yöneticiyi kontrol et
  Future<void> deleteSchoolAndRelatedData(String schoolId) async {
    final batch = FirebaseFirestore.instance.batch();

    try {
      // 1️⃣ Okulu sil
      final schoolRef = schoolsCollection.doc(schoolId);
      batch.delete(schoolRef);

      // 2️⃣ Users koleksiyonu: Öğretmen, Veli, Öğrenci
      final usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      for (var doc in usersSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final role = data['role'] ?? '';
        final allowedSchools = List<String>.from(
          data['allowedSchoolIds'] ?? [],
        );
        final userSchoolId = data['schoolId'] ?? '';

        if (role == 'Yönetici') {
          // Yönetici: allowedSchoolIds güncelle
          if (allowedSchools.contains(schoolId)) {
            allowedSchools.remove(schoolId);
            if (allowedSchools.isEmpty) {
              batch.delete(doc.reference); // başka okul yoksa sil
            } else {
              batch.update(doc.reference, {'allowedSchoolIds': allowedSchools});
            }
          }
        } else {
          // Öğretmen, Veli, Öğrenci: schoolId eşleşiyorsa sil
          if (userSchoolId == schoolId) {
            batch.delete(doc.reference);
          }
        }
      }

      // 3️⃣ Students koleksiyonu: schoolId eşleşiyorsa sil
      final studentsSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('schoolId', isEqualTo: schoolId)
          .get();

      for (var studentDoc in studentsSnapshot.docs) {
        batch.delete(studentDoc.reference);
      }

      // 4️⃣ qr_logs koleksiyonu: schoolId eşleşiyorsa sil
      final qrLogsSnapshot = await FirebaseFirestore.instance
          .collection('qr_logs')
          .where('schoolId', isEqualTo: schoolId)
          .get();

      for (var qrDoc in qrLogsSnapshot.docs) {
        batch.delete(qrDoc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw Exception(
        "Okul ve ilişkili tüm veriler silinirken hata oluştu: $e",
      );
    }
  }

  ///  Okul güncelle
  Future<void> updateSchool(Schools school) async {
    try {
      await schoolsCollection.doc(school.schoolId).update(school.toMap());
    } catch (e) {
      throw Exception("Okul güncellenirken hata oluştu: $e");
    }
  }

  ///  Okulu sil
  Future<void> deleteSchool(String schoolId) async {
    try {
      await schoolsCollection.doc(schoolId).delete();
    } catch (e) {
      throw Exception("Okul silinirken hata oluştu: $e");
    }
  }

  ///  ID'ye göre okul getir
  Future<Schools?> getSchoolById(String schoolId) async {
    try {
      final doc = await schoolsCollection.doc(schoolId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return Schools.fromMap(data, doc.id);
      } else {
        return null;
      }
    } catch (e) {
      throw Exception("Okul getirilirken hata oluştu: $e");
    }
  }
}
