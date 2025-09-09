import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../controllers/ogretmen_qr_controller.dart';
import '../model/user_model.dart';

class OgretmenQrPage extends StatefulWidget {
  final Users user;

  const OgretmenQrPage({super.key, required this.user});

  @override
  State<OgretmenQrPage> createState() => _OgretmenQrPageState();
}

class _OgretmenQrPageState extends State<OgretmenQrPage> {
  late final OgretmenQrController _controller;

  @override
  void initState() {
    super.initState();
    _controller = OgretmenQrController(
      user: widget.user,
      onUpdate: () => setState(() {}),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
      initialDate: _controller.selectedDate ?? DateTime.now(),
    );
    if (picked != null) {
      _controller.onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Öğretmen QR Kodları',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
      ),
      body: Column(
        children: [
          // Sınıf Dropdown
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: _controller.selectedClass,
              hint: const Text("Sınıf Seçiniz"),
              items: widget.user.className.map((className) {
                return DropdownMenuItem(
                  value: className,
                  child: Text(className),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _controller.onClassSelected(value);
                  });
                }
              },
              decoration: const InputDecoration(
                labelText: 'Sınıf Seçin',
                border: OutlineInputBorder(),
              ),
            ),
          ),

          // Gün seçimi (opsiyonel)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: ElevatedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.date_range),
              label: Text(
                _controller.selectedDate == null
                    ? 'Tarih Seç'
                    : DateFormat('dd/MM/yyyy').format(_controller.selectedDate!),
              ),
            ),
          ),

          // QR Log Listesi
          Expanded(
            child: _controller.qrLogs.isEmpty
                ? const Center(
                    child: Text('Seçili sınıfa ait QR logu bulunmamaktadır.'),
                  )
                : ListView.builder(
                    itemCount: _controller.qrLogs.length,
                    itemBuilder: (context, index) {
                      final log = _controller.qrLogs[index];
                      final timestamp =
                          (log['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
                      final formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(timestamp);
                      final message = log['mesaj'] ?? '';
                      final type = log['tip'] != null ? (log['tip'] == 1 ? 'Giriş' : 'Çıkış') : 'Log';
                      final userAd = log['userAdSoyad'] ?? '';

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          title: Text(
                            message, // Mesaj üstte
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            "$userAd\n$type - $formattedDate",
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _controller.selectedIndex,
        selectedItemColor: const Color.fromARGB(255, 13, 22, 74),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          _controller.onItemTapped(context, index);
          setState(() {}); // UI güncellemesi
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.qr_code), label: 'QR Kodlar'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
