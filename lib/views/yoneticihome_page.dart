import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:kurumzili/controllers/yonetici_home_controller.dart';
import 'package:kurumzili/model/school_model.dart';
import 'package:kurumzili/model/user_model.dart';

class YoneticihomePage extends StatefulWidget {
  final Users user;

  const YoneticihomePage({super.key, required this.user});

  @override
  State<YoneticihomePage> createState() => _YoneticihomePageState();
}

class _YoneticihomePageState extends State<YoneticihomePage> {
  late final YoneticiHomeController _controller;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _controller = YoneticiHomeController(
      user: widget.user,
      onStateChanged: () {
        if (mounted) setState(() {});
      },
    );
    _controller.loadInitialData();
  }

  void _showAddSpouseModal() {
    final selectedParent = _controller.selectedParent;
    if (selectedParent == null) {
      _showSnackBar('Lütfen bir veli seçin.', Colors.red);
      return;
    }

    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController(text: '123456');
    bool _isDialogLoading = false;
    bool _obscurePassword = true;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Eş Ekle"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Eş Adı Soyadı'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Eş Telefonu'),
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
                      _obscurePassword ? Icons.visibility : Icons.visibility_off,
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
          actions: [
            TextButton(
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.pop(context);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  nameController.dispose();
                  phoneController.dispose();
                  passwordController.dispose();
                });
              },
              child: const Text("İptal"),
            ),
            ElevatedButton(
              onPressed: () async {
                final parentName = nameController.text.trim();
                final parentPhone = phoneController.text.trim();
                final parentPassword = passwordController.text.trim();

                if (parentName.isEmpty ||
                    parentPhone.isEmpty ||
                    parentPassword.isEmpty) {
                  _showSnackBar('Lütfen tüm alanları doldurun.', Colors.red);
                  return;
                }

                try {
                  setDialogState(() => _isDialogLoading = true);

                  await _controller.addSpouse(
                    parentName,
                    parentPhone,
                    parentPassword,
                  );

                  if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    nameController.dispose();
                    phoneController.dispose();
                    passwordController.dispose();
                  });

                  if (mounted) {
                    _showSnackBar("Yeni veli başarıyla oluşturuldu.", Colors.green);
                    setState(() {});
                  }
                } catch (e) {
                  if (mounted) {
                    _showSnackBar('Hata: $e', Colors.red);
                  }
                } finally {
                  if (mounted) {
                    setDialogState(() => _isDialogLoading = false);
                  }
                }
              },
              child: const Text("Kaydet"),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullUpdateModal() {
    final selectedParent = _controller.selectedParent;
    if (selectedParent == null) return;

    final nameController = TextEditingController(text: selectedParent.name);
    final phoneController = TextEditingController(text: selectedParent.phone);
    final passwordController = TextEditingController();
    bool _obscurePassword = true;
    bool _isDialogLoading = false;

    _controller.fetchParentPassword(selectedParent).then((password) {
      if (mounted) {
        passwordController.text = password ?? '';
      }
    });

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Veli Bilgilerini Güncelle'),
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
                        _obscurePassword ? Icons.visibility : Icons.visibility_off,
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
                if (Navigator.of(context).canPop()) {
                  Navigator.pop(context);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  nameController.dispose();
                  phoneController.dispose();
                  passwordController.dispose();
                });
              },
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedName = nameController.text.trim();
                final updatedPhone = phoneController.text.trim();
                final updatedPassword = passwordController.text.trim();

                if (updatedName.isEmpty || updatedPhone.isEmpty) {
                  _showSnackBar('Lütfen ad ve telefon alanlarını doldurun.', Colors.red);
                  return;
                }

                try {
                  setDialogState(() => _isDialogLoading = true);

                  await _controller.updateParentFullInfo(
                    parentName: updatedName,
                    parentPhone: updatedPhone,
                    studentIds: selectedParent.studentId,
                    parentPassword: updatedPassword.isEmpty ? null : updatedPassword,
                  );

                  if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    nameController.dispose();
                    phoneController.dispose();
                    passwordController.dispose();
                  });

                  if (mounted) {
                    _showSnackBar('Veli bilgileri güncellendi.', Colors.green);
                    setState(() {});
                  }
                } catch (e) {
                  if (mounted) {
                    _showSnackBar('Hata: $e', Colors.red);
                  }
                } finally {
                  if (mounted) {
                    setDialogState(() => _isDialogLoading = false);
                  }
                }
              },
              child: const Text('Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  void _showQRLogsModal(String userid) {
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<QuerySnapshot> fetchLogs() {
            Query query = _firestore
                .collection('qr_logs')
                .where('userid', isEqualTo: userid);

            if (selectedDate != null) {
              final startOfDay = DateTime(
                selectedDate!.year,
                selectedDate!.month,
                selectedDate!.day,
              );
              final endOfDay = startOfDay.add(const Duration(days: 1));
              query = query
                  .where(
                    'timestamp',
                    isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
                  )
                  .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay));
            } else {
              final tenDaysAgo = DateTime.now().subtract(
                const Duration(days: 10),
              );
              query = query.where(
                'timestamp',
                isGreaterThanOrEqualTo: Timestamp.fromDate(tenDaysAgo),
              );
            }
            query = query.orderBy('timestamp', descending: true);
            return query.get();
          }

          return AlertDialog(
            title: const Text('QR Logları'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedDate == null
                              ? 'Tarih seçilmedi'
                              : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.calendar_today),
                        onPressed: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: selectedDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (pickedDate != null) {
                            setDialogState(() {
                              selectedDate = pickedDate;
                            });
                          }
                        },
                      ),
                      if (selectedDate != null)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setDialogState(() {
                              selectedDate = null;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: FutureBuilder<QuerySnapshot>(
                      future: fetchLogs(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Text('Hata: ${snapshot.error}');
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return const Text(
                            'QR log kaydı bulunamadı.',
                            style: TextStyle(color: Colors.red),
                          );
                        }

                        final logs = snapshot.data!.docs;
                        return ListView.builder(
                          itemCount: logs.length,
                          itemBuilder: (context, index) {
                            final log = logs[index].data() as Map<String, dynamic>;
                            final Timestamp? ts = log['timestamp'] as Timestamp?;
                            final timestamp = ts?.toDate();
                            final mesaj = log['mesaj'] ?? 'Mesaj yok';
                            final tip = log['tip'] ?? 0;

                            String durumText = '';
                            if (tip == 1) durumText = 'Beklemede';
                            if (tip == 2) durumText = 'Teslim Edildi';

                            return ListTile(
                              title: Text(mesaj),
                              subtitle: timestamp != null
                                  ? RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text:
                                                '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute} ',
                                            style: const TextStyle(
                                              color: Colors.black,
                                            ),
                                          ),
                                          if (durumText.isNotEmpty)
                                            TextSpan(
                                              text: '- $durumText',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: tip == 1
                                                    ? Colors.orange
                                                    : tip == 2
                                                        ? Colors.green
                                                        : Colors.black,
                                              ),
                                            ),
                                        ],
                                      ),
                                    )
                                  : Text(
                                      durumText,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: tip == 1
                                            ? Colors.orange
                                            : tip == 2
                                                ? Colors.green
                                                : Colors.black,
                                      ),
                                    ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteParentConfirmationDialog(Users parentToDelete) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Veliyi Sil'),
        content: Text(
          '"${parentToDelete.name}" adlı veliyi silmek istediğinizden emin misiniz? \n\nBu işlem geri alınamaz. Öğrenciler sistemde kalmaya devam eder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _controller.deleteParent(parentToDelete.userid);
                if (mounted) {
                  _showSnackBar('Veli başarıyla silindi.', Colors.green);
                }
              } catch (e) {
                if (mounted) {
                  _showSnackBar('Hata: $e', Colors.red);
                }
              }
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  void _showStudentModal(Users parent) async {
    try {
      List<Map<String, String>> studentsData =
          await _controller.fetchStudentDetailsForParent(parent);

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Öğrenci Bilgisi'),
          content: studentsData.isEmpty
              ? const Text('Bu veliye ait öğrenci kaydı bulunamadı.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: studentsData
                      .map(
                        (data) => Text(
                          "• ${data['name']}   Sınıf: ${data['className']}",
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
    } catch (e) {
      if (mounted) {
        _showSnackBar('Hata: $e', Colors.red);
      }
    }
  }

  void _showParentActionsModal() {
    final selectedParent = _controller.selectedParent;
    if (selectedParent == null) {
      _showSnackBar('Lütfen bir veli seçin.', Colors.red);
      return;
    }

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
              "Seçilen Veli: ${selectedParent.name}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.group_add),
              label: const Text('Eş Ekle'),
              onPressed: () {
                Navigator.pop(context);
                _showAddSpouseModal();
              },
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.person_add),
              label: const Text('Kardeş Ekle'),
              onPressed: () {
                Navigator.pop(context);
                _showAddSiblingModal();
              },
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Bilgileri Güncelle'),
              onPressed: () {
                Navigator.pop(context);
                _showFullUpdateModal();
              },
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.history),
              label: const Text('QR Logları Görüntüle'),
              onPressed: () {
                if (selectedParent.userid.isNotEmpty) {
                  Navigator.pop(context);
                  _showQRLogsModal(selectedParent.userid);
                } else {
                  _showSnackBar('Velinin ID bilgisi bulunamadı!', Colors.red);
                }
              },
            ),
            const Divider(),
            ElevatedButton.icon(
              icon: const Icon(Icons.delete_forever),
              label: const Text('Veliyi Sil'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                _showDeleteParentConfirmationDialog(selectedParent);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSiblingModal() {
    final selectedParent = _controller.selectedParent;
    if (selectedParent == null) {
      _showSnackBar('Lütfen bir veli seçin.', Colors.red);
      return;
    }

    final siblingNameController = TextEditingController();
    final siblingClassController = TextEditingController();
    bool _isDialogLoading = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Kardeş Ekle"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: siblingNameController,
                decoration: const InputDecoration(
                  labelText: 'Kardeş Adı Soyadı',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Sınıf'),
                items: _controller.selectedSchool?.classNames
                        ?.map(
                          (className) => DropdownMenuItem<String>(
                            value: className,
                            child: Text(className),
                          ),
                        )
                        .toList() ??
                    [],
                onChanged: (value) {
                  if (value != null) {
                    siblingClassController.text = value;
                  }
                },
              ),
              if (_isDialogLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: CircularProgressIndicator(),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.pop(context);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  siblingNameController.dispose();
                  siblingClassController.dispose();
                });
              },
              child: const Text("İptal"),
            ),
            ElevatedButton(
              onPressed: () async {
                final siblingName = siblingNameController.text.trim();
                final siblingClass = siblingClassController.text.trim();

                if (siblingName.isEmpty || siblingClass.isEmpty) {
                  _showSnackBar('Lütfen tüm alanları doldurun.', Colors.red);
                  return;
                }

                try {
                  setDialogState(() => _isDialogLoading = true);

                  final newStudentId = _controller.generateStudentId();
                  final relatedParents = await _controller.findRelatedParents(selectedParent);
                  await _controller.addSiblingToMultipleParents(
                    siblingName: siblingName,
                    siblingClass: siblingClass,
                    studentId: newStudentId,
                    parents: [selectedParent, ...relatedParents],
                  );

                  if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    siblingNameController.dispose();
                    siblingClassController.dispose();
                  });

                  if (mounted) {
                    _showSnackBar("Kardeş başarıyla eklendi.", Colors.green);
                    setState(() {});
                  }
                } catch (e) {
                  if (mounted) {
                    _showSnackBar('Hata: $e', Colors.red);
                  }
                } finally {
                  if (mounted) {
                    setDialogState(() => _isDialogLoading = false);
                  }
                }
              },
              child: const Text("Kaydet"),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: color),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredParents = _controller.parents.where((parent) {
      final name = parent.name.toLowerCase();
      return name.contains(_searchQuery);
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Hoş Geldiniz, ${widget.user.name}",
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
      ),
      body: _controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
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
                        _controller.setLoading(true);
                        await _controller.changeSelectedSchool(school);
                        if (mounted) {
                          setState(() {
                            _searchQuery = '';
                            _controller.setLoading(false);
                          });
                        }
                      }
                    },
                    hint: _controller.allowedSchools.isEmpty
                        ? const Text('Okul bulunamadı')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Veli Ara',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) =>
                        setState(() => _searchQuery = value.toLowerCase()),
                  ),
                  const SizedBox(height: 16),
                  filteredParents.isEmpty
                      ? const Center(
                          child: Text("Aramaya uygun veli bulunamadı."),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredParents.length,
                          itemBuilder: (context, index) {
                            final parent = filteredParents[index];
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
                                title: Text(parent.name),
                                subtitle: Text(parent.phone),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.person),
                                      tooltip: "Öğrenci(leri) Görüntüle",
                                      onPressed: () => _showStudentModal(parent),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chevron_right),
                                      tooltip: "İşlemleri Görüntüle",
                                      onPressed: () {
                                        _controller.selectedParent = parent;
                                        _showParentActionsModal();
                                      },
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  _controller.selectedParent = parent;
                                  _showParentActionsModal();
                                },
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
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
    );
  }
}