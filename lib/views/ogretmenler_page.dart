import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/controllers/ogretmenler_controller.dart';
import 'package:kurumzili/model/school_model.dart';
import 'package:kurumzili/model/user_model.dart';

class OgretmenlerPage extends StatefulWidget {
  final Users user;
  final Schools selectedSchool;
  final List<Schools> allowedSchools;

  const OgretmenlerPage({
    super.key,
    required this.user,
    required this.selectedSchool,
    required this.allowedSchools,
  });

  @override
  State<OgretmenlerPage> createState() => _OgretmenlerPageState();
}

class _OgretmenlerPageState extends State<OgretmenlerPage> {
  late final OgretmenlerController _controller;
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _controller = OgretmenlerController(
      user: widget.user,
      initialSchool: widget.selectedSchool,
      allowedSchools: widget.allowedSchools,
      onStateChanged: () {
        if (mounted) setState(() {});
      },
    );
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    await _controller.fetchTeachers();
    await _controller.fetchClasses(); // Sınıfları çek
    setState(() => _isLoading = false);
  }

  void _showTeacherActionsModal(Users teacher) {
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
              "Seçilen Öğretmen: ${teacher.name}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Bilgileri Güncelle'),
              onPressed: () {
                Navigator.pop(context);
                _showUpdateTeacherModal(teacher);
              },
            ),
            const Divider(),
            ElevatedButton.icon(
              icon: const Icon(Icons.delete_forever),
              label: const Text('Öğretmeni Sil'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                _showDeleteTeacherConfirmationDialog(teacher);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTeacherModal() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();
    String? selectedClass;
    bool _obscurePassword = true;
    bool _isDialogLoading = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Yeni Öğretmen Ekle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Ad Soyad'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Telefon'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedClass,
                  decoration: const InputDecoration(
                    labelText: 'Sınıf Seçiniz',
                    border: OutlineInputBorder(),
                  ),
                  items: _controller.classes
                      .map(
                        (className) => DropdownMenuItem<String>(
                          value: className,
                          child: Text(className),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedClass = value;
                    });
                  },
                  hint: _controller.classes.isEmpty
                      ? const Text('Sınıf bulunamadı')
                      : const Text('Sınıf seçiniz'),
                ),
                if (_isDialogLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                nameController.dispose();
                phoneController.dispose();
                passwordController.dispose();
                Navigator.pop(context);
              },
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                final password = passwordController.text.trim();

                if (name.isEmpty ||
                    phone.isEmpty ||
                    password.isEmpty ||
                    selectedClass == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lütfen tüm alanları doldurun.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                setDialogState(() => _isDialogLoading = true);

                try {
                  await _controller.addTeacher(
                    name: name,
                    phone: phone,
                    password: password,
                    className: selectedClass!,
                  );

                  if (!mounted) return;

                  nameController.dispose();
                  phoneController.dispose();
                  passwordController.dispose();
                  Navigator.pop(context);

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Öğretmen başarıyla eklendi.'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  setState(() {}); // UI güncelleme
                } catch (e) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Hata: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  if (mounted) {
                    setDialogState(() => _isDialogLoading = false);
                  }
                }
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  void _showUpdateTeacherModal(Users teacher) {
    final nameController = TextEditingController(text: teacher.name);
    final phoneController = TextEditingController(text: teacher.phone);
    final passwordController = TextEditingController(text: '123456');
    bool _obscurePassword = true;
    bool _isDialogLoading = true;

    _controller.fetchTeacherPassword(teacher).then((password) {
      passwordController.text = password ?? '';
      _isDialogLoading = false;
      if (mounted) setState(() {});
    });

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Öğretmen Bilgilerini Güncelle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Ad Soyad'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Telefon'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                if (_isDialogLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                nameController.dispose();
                phoneController.dispose();
                passwordController.dispose();
                Navigator.pop(context);
              },
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedName = nameController.text.trim();
                final updatedPhone = phoneController.text.trim();
                final updatedPassword = passwordController.text.trim();

                if (updatedName.isEmpty ||
                    updatedPhone.isEmpty ||
                    updatedPassword.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lütfen tüm alanları doldurun.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                setDialogState(() => _isDialogLoading = true);

                try {
                  await _controller.updateTeacherInfo(
                    teacher: teacher,
                    name: updatedName,
                    phone: updatedPhone,
                    password: updatedPassword,
                  );

                  if (!mounted) return;

                  nameController.dispose();
                  phoneController.dispose();
                  passwordController.dispose();
                  Navigator.pop(context);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Öğretmen bilgileri güncellendi.'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  setState(() {});
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Hata: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  setDialogState(() => _isDialogLoading = false);
                }
              },
              child: const Text('Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteTeacherConfirmationDialog(Users teacher) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Öğretmeni Sil'),
        content: Text(
          '"${teacher.name}" adlı öğretmeni silmek istediğinizden emin misiniz? \n\nBu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _deleteTeacher(teacher);
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTeacher(Users teacher) async {
    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(teacher.userid)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Öğretmen başarıyla silindi.'),
          backgroundColor: Colors.green,
        ),
      );
      await _loadInitialData();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Hata: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildBody() {
    final filteredTeachers = _controller.teachers.where((teacher) {
      final name = teacher.name.toLowerCase();
      return name.contains(_searchQuery);
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<Schools>(
            value: _controller.selectedSchool,
            decoration: const InputDecoration(
              labelText: "Okul Seçiniz",
              border: OutlineInputBorder(),
            ),
            items: _controller.allowedSchools
                .map(
                  (school) => DropdownMenuItem<Schools>(
                    value: school,
                    child: Text(school.schoolName),
                  ),
                )
                .toList(),
            onChanged: (school) async {
              if (school != null) {
                setState(() => _isLoading = true);
                await _controller.changeSelectedSchool(school);
                setState(() {
                  _searchQuery = '';
                  _isLoading = false;
                });
              }
            },
            hint: _controller.allowedSchools.isEmpty
                ? const Text('Okul bulunamadı')
                : null,
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Öğretmen Ara',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) =>
                setState(() => _searchQuery = value.toLowerCase()),
          ),
          const SizedBox(height: 16),
          filteredTeachers.isEmpty
              ? const Center(child: Text("Aramaya uygun öğretmen bulunamadı."))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredTeachers.length,
                  itemBuilder: (context, index) {
                    final teacher = filteredTeachers[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE5DBFF),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Color.fromARGB(255, 116, 87, 161),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(teacher.name),
                        subtitle: Text(teacher.phone),
                        trailing: IconButton(
                          icon: const Icon(Icons.chevron_right),
                          tooltip: "İşlemleri Görüntüle",
                          onPressed: () {
                            _controller.selectedTeacher = teacher;
                            _showTeacherActionsModal(teacher);
                          },
                        ),
                        onTap: () {
                          _controller.selectedTeacher = teacher;
                          _showTeacherActionsModal(teacher);
                        },
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Hoş Geldiniz, ${widget.user.name}",
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _controller.selectedIndex,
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
            label: 'Öğrenciler',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTeacherModal,
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        child: const Icon(Icons.add),
      ),
    );
  }
}
