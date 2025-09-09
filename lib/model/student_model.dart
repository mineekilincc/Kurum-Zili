class StudentModel {
  final String studentId;
  final String adSoyad;
  final String className;
  final String schoolId;
  final bool status;

  StudentModel({
    required this.studentId,
    required this.adSoyad,
    required this.className,
    required this.schoolId,
    required this.status,
  });

  // Firestore'dan veri çekerken kullanılan factory
  factory StudentModel.fromMap(Map<String, dynamic> map, String documentId) {
    return StudentModel(
      studentId: documentId,
      adSoyad: map['adSoyad'] ?? '',
      className: map['className'] ?? '',
      schoolId: map['schoolId'] ?? '',
      status: map['status'] ?? false,
    );
  }

  // Firestore'a veri gönderirken kullanılan toMap()
  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'adSoyad': adSoyad,
      'className': className,
      'schoolId': schoolId,
      'status': status,
    };
  }
}
