import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../controllers/schoolmanagement_controller.dart';
import '../model/school_model.dart';

class SchoolManagementPage extends StatefulWidget {
  const SchoolManagementPage({super.key});

  @override
  State<SchoolManagementPage> createState() => _SchoolManagementPageState();
}

class _SchoolManagementPageState extends State<SchoolManagementPage> {
  final SchoolManagementController _controller = SchoolManagementController();
  List<Schools> _schools = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSchools();
  }

  Future<void> _loadSchools() async {
    setState(() => _isLoading = true);
    try {
      _schools = await _controller.getSchools();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _showSchoolDialog({Schools? school}) async {
    final TextEditingController nameController = TextEditingController(
      text: school?.schoolName ?? '',
    );
    final TextEditingController kontenjanController = TextEditingController(
      text: school?.kontenjan.toString() ?? '',
    );

    // Yönetici alanları
    final TextEditingController adminNameController = TextEditingController();
    final TextEditingController adminPhoneController = TextEditingController();
    final TextEditingController adminPasswordController =
        TextEditingController();

    bool status = school?.status ?? true;

    await showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(school == null ? 'Yeni Okul Ekle' : 'Okulu Düzenle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Okul bilgileri
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Okul Adı'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: kontenjanController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Kontenjan'),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: const Text('Okul Aktif mi?'),
                      value: status,
                      onChanged: (val) {
                        setDialogState(() {
                          status = val;
                        });
                      },
                    ),
                    const Divider(),
                    const Text(
                      'Yönetici Bilgileri',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextField(
                      controller: adminNameController,
                      decoration: const InputDecoration(labelText: 'Ad Soyad'),
                    ),
                    TextField(
                      controller: adminPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Telefon'),
                    ),

                    TextField(
                      controller: adminPasswordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Parola'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;

                    final newSchool = Schools(
                      schoolId: school?.schoolId ?? '',
                      schoolName: nameController.text.trim(),
                      status: status,
                      anons: school?.anons ?? '',
                      classNames: school?.classNames ?? [],
                      kontenjan:
                          int.tryParse(kontenjanController.text.trim()) ?? 0,
                    );

                    if (school == null) {
                      // 🔹 Yeni okul ekle ve ID al
                      final newSchoolId = await _controller.addSchool(
                        newSchool,
                      );

                      // 🔹 Yönetici bilgileri girildiyse oluştur
                      if (adminNameController.text.trim().isNotEmpty &&
                          adminPhoneController.text.trim().isNotEmpty) {
                        final adminDoc = FirebaseFirestore.instance
                            .collection('users')
                            .doc();
                        await adminDoc.set({
                          'userid': adminDoc.id,
                          'name': adminNameController.text.trim(),
                          'phone': adminPhoneController.text.trim(),
                          'password': adminPasswordController.text.trim(),
                          'role': 'Yönetici',
                          'schoolId': newSchoolId,
                          'schoolName': nameController.text.trim(),
                          'allowedSchoolIds': [newSchoolId],
                        });
                      }
                    } else {
                      // Okul güncelle
                      await _controller.updateSchool(newSchool);
                    }

                    Navigator.pop(context);
                    await _loadSchools();
                  },
                  child: Text(school == null ? 'Ekle' : 'Güncelle'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteSchool(String schoolId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Silmek istediğinize emin misiniz?"),
        content: const Text(
          "Bu işlem geri alınamaz. Bu okulun tüm kullanıcıları ve QR kayıtları da silinecek.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("İptal"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Sil"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // 🔥 Okul ve ilişkili tüm verileri sil
        await _controller.deleteSchoolAndRelatedData(schoolId);
        await _loadSchools();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Okul ve ilişkili tüm veriler silindi.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Silme sırasında hata: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Okul Yönetimi',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSchoolDialog(),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _schools.isEmpty
          ? const Center(child: Text("Hiç okul bulunamadı."))
          : ListView.builder(
              itemCount: _schools.length,
              itemBuilder: (context, index) {
                final school = _schools[index];
                return ListTile(
                  title: Text(school.schoolName),
                  subtitle: Text(school.status ? 'Aktif' : 'Pasif'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showSchoolDialog(school: school),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteSchool(school.schoolId),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
