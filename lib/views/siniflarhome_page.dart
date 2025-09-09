import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../controllers/siniflar_controller.dart';
import '../model/user_model.dart';
// removed unused imports

class SiniflarHomePage extends StatefulWidget {
  final Users user;
  final String? selectedSchoolId;

  const SiniflarHomePage({
    super.key,
    required this.user,
    this.selectedSchoolId,
  });

  @override
  State<SiniflarHomePage> createState() => _SiniflarHomePageState();
}

class _SiniflarHomePageState extends State<SiniflarHomePage> {
  late final SiniflarHomeController _controller;
  final _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedClassName;
  List<String> _filteredStudentIds = [];
  List<String> _classNames = [];

  @override
  void initState() {
    super.initState();
    _controller = SiniflarHomeController(
      user: widget.user,
      onStateChanged: () {
        if (mounted) setState(() {});
      },
    );
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    await _controller.fetchAllowedSchools();

    // Eğer dışarıdan selectedSchoolId geldi ise onu seç
    if (widget.selectedSchoolId != null &&
        _controller.allowedSchools.isNotEmpty) {
      _controller.selectedSchool = _controller.allowedSchools.firstWhere(
        (s) => s.schoolId == widget.selectedSchoolId,
        orElse: () => _controller.allowedSchools.first,
      );
    }

    if (_controller.selectedSchool != null) {
      await _controller.fetchParentsForSelectedSchool();
      await _controller.fetchStudentsForSelectedSchool();
      await _fetchClassNames();
    }

    _updateFilteredStudents();

    debugPrint('Çekilen öğrenciler: ${_controller.students}');
    debugPrint('Çekilen sınıf isimleri: $_classNames');
    debugPrint(
      'Seçilen sınıf: $_selectedClassName, _filteredStudentIds: $_filteredStudentIds',
    );
    setState(() => _isLoading = false);
  }

  Future<void> _fetchClassNames() async {
  if (_controller.selectedSchool == null) {
    if (!mounted) return;
    setState(() {
      _classNames = [];
      _selectedClassName = null;
    });
    return;
  }

  try {
    final schoolDoc = await _firestore
        .collection('schools')
        .doc(_controller.selectedSchool!.schoolId)
        .get();

    final data = schoolDoc.data();
    List<String> classNamesList = [];

    if (data != null &&
        data['classNames'] != null &&
        data['classNames'] is List) {
      classNamesList = List<String>.from(data['classNames'])..sort();
    }

    if (!mounted) return; // EKRANDAN AYRILDIYSA ÇIK
    setState(() {
      _classNames = classNamesList;
    });
  } catch (e) {
    debugPrint("Sınıf isimlerini çekme hatası: $e");
    if (!mounted) return;
    setState(() {
      _classNames = [];
      _selectedClassName = null;
    });
  }
}


  void _updateFilteredStudents() {
    if (_controller.selectedSchool == null || _selectedClassName == null) {
      _filteredStudentIds = [];
    } else {
      _filteredStudentIds = _controller.students.entries
          .where(
            (entry) =>
                entry.value.schoolId == _controller.selectedSchool!.schoolId &&
                entry.value.className == _selectedClassName,
          )
          .map((entry) => entry.key)
          .toList();
    }
    _searchQuery = '';
    debugPrint(
      'Filtrelenen öğrenciler güncellendi. Sınıf: $_selectedClassName, Sayı: ${_filteredStudentIds.length}',
    );
  }

  Future<void> _showStudentEditDialog(
    BuildContext stateContext, // State context'i parametre olarak aldık
    String studentId,
    String oldStudentName,
  ) async {
    final selectedSchool = _controller.selectedSchool;
    final oldClassName = _selectedClassName;
    if (selectedSchool == null || oldClassName == null) return;

    String newStudentName = oldStudentName;
    String newClassName = oldClassName;
    final nameController = TextEditingController(text: oldStudentName);

    await showDialog(
      context: stateContext,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Öğrenci Düzenle'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Öğrenci Adı'),
                    onChanged: (value) => newStudentName = value.trim(),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: newClassName,
                    decoration: const InputDecoration(
                      labelText: 'Sınıf Seçimi',
                    ),
                    items: _classNames
                        .map(
                          (cn) => DropdownMenuItem(value: cn, child: Text(cn)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null)
                        setDialogState(() => newClassName = value);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (newStudentName.isEmpty) return;

                    Navigator.pop(dialogContext); // önce dialogu kapat
                    if (!mounted) return;
                    setState(() => _isLoading = true);

                    try {
                      final batch = _firestore.batch();
                      final studentRef = _firestore
                          .collection('students')
                          .doc(studentId);

                      batch.update(studentRef, {
                        'adSoyad': newStudentName,
                        'className': newClassName,
                      });

                      final parentsToUpdate = _controller.parents.where(
                        (p) => p.studentId?.contains(studentId) ?? false,
                      );

                      for (final parent in parentsToUpdate) {
                        final updatedStudentNames = Map<String, String>.from(
                          parent.studentNames ?? {},
                        );
                        updatedStudentNames[studentId] = newStudentName;

                        batch.update(
                          _firestore.collection('users').doc(parent.userid),
                          {
                            'studentNames': updatedStudentNames,
                            'studentclasses': updatedStudentNames.keys.toList(),
                          },
                        );
                      }

                      await batch.commit();

                      if (!mounted) return;
                      ScaffoldMessenger.of(stateContext).showSnackBar(
                        const SnackBar(
                          content: Text("Öğrenci başarıyla güncellendi"),
                          backgroundColor: Colors.green,
                        ),
                      );

                      _selectedClassName = newClassName;
                      await _loadInitialData();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(
                          stateContext,
                        ).showSnackBar(SnackBar(content: Text('Hata: $e')));
                      }
                    } finally {
                      if (mounted) setState(() => _isLoading = false);
                    }
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
  }

  Future<void> _deleteClass(String classNameToDelete) async {
    final schoolId = _controller.selectedSchool?.schoolId;
    if (schoolId == null || classNameToDelete.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final batch = _firestore.batch();

      // 1️⃣ Sınıfı 'schools' belgesinden kaldır
      final schoolRef = _firestore.collection('schools').doc(schoolId);
      batch.update(schoolRef, {
        'classNames': FieldValue.arrayRemove([classNameToDelete]),
      });

      // 2️⃣ O sınıfta olan öğrencileri "Boş" sınıfa aktar
      final studentsToUpdate = _controller.students.entries
          .where(
            (entry) =>
                entry.value.schoolId == schoolId &&
                entry.value.className == classNameToDelete,
          )
          .toList();

      for (final entry in studentsToUpdate) {
        final studentRef = _firestore.collection('students').doc(entry.key);
        batch.update(studentRef, {'className': 'Boş'});

        // Veli bilgilerini de güncelle
        final parentsToUpdate = _controller.parents.where(
          (p) => p.studentId?.contains(entry.key) ?? false,
        );
        for (final parent in parentsToUpdate) {
          final parentRef = _firestore.collection('users').doc(parent.userid);
          final updatedStudentNames = Map<String, String>.from(
            parent.studentNames ?? {},
          );
          updatedStudentNames[entry.key] =
              entry.value.adSoyad; // öğrenci adı aynı
          batch.update(parentRef, {
            'studentNames': updatedStudentNames,
            'studentclasses': updatedStudentNames.keys.toList(),
          });
        }
      }

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sınıf "$classNameToDelete" silindi ve öğrenciler "Boş" sınıfa aktarıldı.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await _loadInitialData(); // Arayüzü güncelle
    } catch (e) {
      debugPrint("Sınıf silme hatası: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showDeleteClassDialog(String? className) async {
    if (className == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sınıfı Sil'),
        content: Text(
          '"$className" sınıfını silmek istediğinizden emin misiniz? Öğrenciler "Boş" sınıfa aktarılacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _deleteClass(className);
    }
  }

  Future<String?> _showAddClassDialog(BuildContext parentContext) async {
    String newClassName = '';
    return await showDialog<String>(
      context: parentContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yeni Sınıf Ekle'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Sınıf adı'),
          onChanged: (value) => newClassName = value.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(newClassName),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(
    String studentId,
    String studentName,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Öğrenciyi Sil'),
        content: Text(
          '"$studentName" isimli öğrenciyi silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _deleteStudent(studentId);
    }
  }

  Future<void> _deleteStudent(String studentId) async {
    final student = _controller.students[studentId];
    if (student == null) return;

    setState(() => _isLoading = true);

    try {
      final batch = _firestore.batch();

      // 1️⃣ Öğrenci belgesini sil
      final studentRef = _firestore.collection('students').doc(studentId);
      batch.delete(studentRef);

      // 2️⃣ İlgili velilerin öğrenci bilgilerini güncelle
      final parentsToUpdate = _controller.parents.where(
        (p) => p.studentId?.contains(studentId) ?? false,
      );

      for (final parent in parentsToUpdate) {
        final parentRef = _firestore.collection('users').doc(parent.userid);
        final updatedStudentNames = Map<String, String>.from(
          parent.studentNames ?? {},
        );
        updatedStudentNames.remove(studentId); // Öğrenciyi kaldır
        batch.update(parentRef, {
          'studentNames': updatedStudentNames,
          'studentclasses': updatedStudentNames.keys.toList(),
        });
      }

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Öğrenci "${student.adSoyad}" ve ilgili veli verileri başarıyla güncellendi.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await _loadInitialData(); // Arayüzü güncelle
    } catch (e) {
      debugPrint("Öğrenci silme hatası: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addClassToFirestore(String className) async {
    final schoolId = _controller.selectedSchool?.schoolId;
    if (schoolId == null ||
        className.isEmpty ||
        _classNames.contains(className)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            className.isEmpty
                ? 'Sınıf adı boş olamaz.'
                : 'Bu sınıf zaten mevcut.',
          ),
        ),
      );
      return;
    }

    try {
      final docRef = _firestore.collection('schools').doc(schoolId);

      // --- DEĞİŞİKLİK BURADA: 'classNames' listesine yeni sınıf adını ekliyoruz ---
      await docRef.update({
        'classNames': FieldValue.arrayUnion([className]),
      });

      await _loadInitialData(); // Veriyi yeniden yükleyerek arayüzü güncelle
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sınıf başarıyla eklendi.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint("Sınıf ekleme hatası: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  void _showStudentQRLogsModal(String studentName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.9,
          child: Column(
            children: [
              AppBar(
                title: Text(
                  '$studentName Logları',
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: const Color.fromARGB(255, 13, 22, 74),
                automaticallyImplyLeading: false,
                leading: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ),
              Expanded(
                child: FutureBuilder<QuerySnapshot>(
                  future: _firestore
                      .collection('qr_logs')
                      .where('mesaj', isEqualTo: '$studentName bekleniyor')
                      .orderBy('timestamp', descending: true)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Hata: ${snapshot.error}"));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("Bu öğrenciye ait QR log bulunamadı."),
                      );
                    }
                    final logs = snapshot.data!.docs;
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: logs.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final logData =
                            logs[index].data() as Map<String, dynamic>? ?? {};
                        final userAdSoyad =
                            logData['userAdSoyad'] ?? 'Bilinmiyor';
                        final timestamp = logData['timestamp'] as Timestamp?;
                        final dateStr = timestamp != null
                            ? '${timestamp.toDate().day.toString().padLeft(2, '0')}.${timestamp.toDate().month.toString().padLeft(2, '0')}.${timestamp.toDate().year} ${timestamp.toDate().hour.toString().padLeft(2, '0')}:${timestamp.toDate().minute.toString().padLeft(2, '0')}'
                            : 'Bilinmiyor';
                        return ListTile(
                          title: Text(userAdSoyad),
                          subtitle: Text('Tarih: $dateStr'),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showStudentActionsModal(String studentId, String studentName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Seçilen Öğrenci: $studentName",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Öğrenci Düzenle'),
              onPressed: () {
                Navigator.pop(context);
                _showStudentEditDialog(context,studentId, studentName);
              },
            ),

            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.qr_code),
              label: const Text('QR Logları Göster'),
              onPressed: () {
                Navigator.pop(context);
                _showStudentQRLogsModal(studentName);
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.delete),
              label: const Text('Öğrenciyi Sil'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                _showDeleteConfirmationDialog(studentId, studentName);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Sınıfları Görüntüle",
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        selectedItemColor: const Color.fromARGB(255, 13, 22, 74),
        onTap: (index) => _controller.onItemTapped(context, index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.add), label: 'Veli Ekle'),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_add_alt_1_sharp),
            label: 'Öğretmenler',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.child_care),
            label: 'Sınıflar',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final searchedStudentIds = _filteredStudentIds.where((id) {
      final student = _controller.students[id];
      if (student == null) return false;
      return student.adSoyad.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList()
      ..sort((a, b) {
        final studentA = _controller.students[a];
        final studentB = _controller.students[b];
        if (studentA == null || studentB == null) return 0;
        return studentA.adSoyad.toLowerCase().compareTo(studentB.adSoyad.toLowerCase());
      });

    debugPrint('searchedStudentIds: $searchedStudentIds');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_classNames.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Sınıf bulunamadı. Lütfen yeni bir sınıf oluşturun."),
            )
          else
            DropdownButtonFormField<String>(
              value: _selectedClassName,
              decoration: const InputDecoration(
                labelText: "Sınıf Seçiniz",
                border: OutlineInputBorder(),
              ),
              items: [
                // Eğer classNames boş değilse ekle
                ..._classNames.map(
                  (className) => DropdownMenuItem<String>(
                    value: className,
                    child: Text(className),
                  ),
                ),
                // Her zaman "Yeni Sınıf Ekle" seçeneği
                const DropdownMenuItem<String>(
                  value: 'add_class',
                  child: Row(
                    children: [
                      Icon(Icons.add, size: 20, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        "Yeni Sınıf Ekle",
                        style: TextStyle(color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ],
              onChanged: (selected) async {
                if (selected == 'add_class') {
                  String? newClass = await _showAddClassDialog(context);
                  if (newClass != null && newClass.isNotEmpty) {
                    await _addClassToFirestore(newClass);
                  }
                } else if (selected != null) {
                  setState(() {
                    _selectedClassName = selected;
                    _updateFilteredStudents();
                  });
                }
              },
            ),

          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Öğrenci Ara',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 16),
          searchedStudentIds.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text("Bu sınıfta öğrenci bulunamadı."),
                  ),
                )
              : Column(
                  children: List.generate(searchedStudentIds.length, (index) {
                    final studentId = searchedStudentIds[index];
                    final student = _controller.students[studentId];
                    if (student == null) return const SizedBox.shrink();

                    final List<Users> associatedParents = _controller.parents
                        .where((p) => p.studentId.contains(studentId))
                        .toList();
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE5DBFF),
                          child: Text('${index + 1}'),
                        ),
                        title: Text(student.adSoyad),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.person),
                              tooltip: 'Veli Bilgisini Görüntüle',
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: Text(
                                      '${student.adSoyad} Veli Bilgisi',
                                    ),
                                    content: associatedParents.isEmpty
                                        ? const Text(
                                            'Bu öğrenciye atanmış veli bulunamadı.',
                                          )
                                        : Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: associatedParents
                                                .map(
                                                  (parent) => Text(
                                                    'Veli: ${parent.name}',
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Tamam'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              tooltip: 'Diğer İşlemler',
                              onPressed: () => _showStudentActionsModal(
                                studentId,
                                student.adSoyad,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
        ],
      ),
    );
  }
}
