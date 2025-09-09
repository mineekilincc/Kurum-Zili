import 'package:flutter/material.dart';
import 'package:kurumzili/views/schoolmanagement_page.dart';
import '../controllers/mmhome_controller.dart';
import '../model/user_model.dart';

class MainManagerHomePage extends StatefulWidget {
  const MainManagerHomePage({super.key, required Users user});

  @override
  State<MainManagerHomePage> createState() => _MainManagerHomePageState();
}

class _MainManagerHomePageState extends State<MainManagerHomePage> {
  final MainManagerHomeController _controller = MainManagerHomeController();
  bool isLoading = true;
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      await _controller.loadManagersAndSchools();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    }
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isManagerSelected = _controller.selectedManager != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yönetici - Okul Atama'),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20),
        actions: [
          IconButton(
            icon: const Icon(Icons.school),
            tooltip: 'Okul Yönetimi',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SchoolManagementPage()),
              );
              _loadData(); // sayfa dönünce yeniden veri yükle
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Yönetici Seçimi
                  DropdownButtonFormField<Users>(
                    hint: const Text('Bir yönetici seçin'),
                    value: _controller.selectedManager,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    items: _controller.managers
                        .map(
                          (manager) => DropdownMenuItem<Users>(
                            value: manager,
                            child: Text(
                              '${manager.name ?? 'İsimsiz Yönetici'} (0${manager.phone})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (manager) {
                      setState(() {
                        _controller.selectedManager = manager;
                        _controller.loadSelectedSchoolsForManager();
                        _searchText = '';
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // 🔍 Arama Kutusu
                  TextField(
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Okul ara...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchText = value.toLowerCase();
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // ✅ Okul Listesi
                  Expanded(
                    child: _controller.allSchools.isEmpty
                        ? const Center(child: Text('Hiç okul bulunamadı.'))
                        : ListView(
                            children: [
                              // ✅ Seçili okullar
                              ..._controller.selectedSchools
                                  .where(
                                    (school) => school.schoolName
                                        .toLowerCase()
                                        .contains(_searchText),
                                  )
                                  .map(
                                    (school) => CheckboxListTile(
                                      title: Text(school.schoolName),
                                      value: true,
                                      onChanged: (bool? value) {
                                        setState(
                                          () =>
                                              _controller.toggleSchool(school),
                                        );
                                      },
                                    ),
                                  ),

                              // ✅ Seçili olmayan okullar
                              ..._controller.allSchools
                                  .where(
                                    (school) =>
                                        !_controller.selectedSchools.any(
                                          (s) => s.schoolId == school.schoolId,
                                        ) &&
                                        school.schoolName
                                            .toLowerCase()
                                            .contains(_searchText),
                                  )
                                  .map(
                                    (school) => CheckboxListTile(
                                      title: Text(school.schoolName),
                                      value: false,
                                      onChanged: isManagerSelected
                                          ? (bool? value) {
                                              setState(
                                                () => _controller.toggleSchool(
                                                  school,
                                                ),
                                              );
                                            }
                                          : null,
                                    ),
                                  ),
                            ],
                          ),
                  ),

                  if (!isManagerSelected)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Okulları seçebilmek için önce bir yönetici seçin.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 8),

                  // Kaydet Butonu
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isManagerSelected
                          ? () async {
                              try {
                                await _controller.saveSelections();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Seçilen okullar kaydedildi!',
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Hata: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isManagerSelected
                            ? const Color.fromARGB(255, 13, 22, 74)
                            : Colors.grey,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Kaydet'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
