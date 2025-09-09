import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/veli_home_controller.dart';
import '../model/user_model.dart';
import 'package:intl/intl.dart'; // Tarih formatlama için eklendi

class VelihomePage extends StatefulWidget {
  final Users user;
  const VelihomePage({super.key, required this.user});

  @override
  State<VelihomePage> createState() => _VelihomePageState();
}

class _VelihomePageState extends State<VelihomePage> {
  late final VeliHomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VeliHomeController(
      user: widget.user,
      onStateChanged: () => setState(() {}),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Hoş Geldiniz, ${_controller.user.name ?? ''}",
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          if (_controller.studentNames.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: DropdownButtonFormField<String>(
                value: _controller.selectedStudent,
                items: _controller.studentNames
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: _controller.onStudentSelected,
                decoration: const InputDecoration(
                  labelText: 'Öğrenci Seçin',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.child_care),
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Text('Sisteme kayıtlı öğrenciniz bulunmamaktadır.'),
              ),
            ),
          // Tarih filtreleme butonları
          if (_controller.selectedStudent != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Tarih seçme butonu
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2023),
                        lastDate: DateTime(2100),
                        initialDate: _controller.selectedDate ?? DateTime.now(),
                      );
                      if (picked != null) {
                        // Tarih seçildiğinde controller'a bildir
                        _controller.onDateSelected(picked);
                        setState(() {}); // UI güncelle
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _controller.selectedDate == null
                          ? 'Tarih Filtrele'
                          : DateFormat('dd/MM/yyyy').format(_controller.selectedDate!),
                    ),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: const Color.fromARGB(255, 13, 22, 74),
                    ),
                  ),
                  
                  // Filtre temizleme butonu (sadece tarih seçiliyse göster)
                  if (_controller.selectedDate != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _controller.clearDateFilter();
                          setState(() {}); // UI güncelle
                        },
                        icon: const Icon(Icons.clear),
                        label: const Text('Filtreyi Temizle'),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // QR Loglarını listeleyecek kısım
          Expanded(
            child: _controller.qrLogs.isEmpty
                ? const Center(
                    child: Text(
                      'Seçili öğrenciye ait QR logu bulunmamaktadır.',
                    ),
                  )
                : Column(
                    children: [
                      // Başlık
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          _controller.selectedDate != null
                              ? '${DateFormat('dd/MM/yyyy').format(_controller.selectedDate!)} tarihine ait tüm QR kodlar'
                              : 'Tüm QR kodlar listelenmektedir, bugün okutulanlar en üstte',
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      // QR Logları Listesi
                      Expanded(
                        child: ListView.builder(
                    itemCount: _controller.qrLogs.length,
                    itemBuilder: (context, index) {
                      final log = _controller.qrLogs[index];

                      // Timestamp'ı DateTime formatına çevir
                      final timestamp = (log['timestamp'] as Timestamp)
                          .toDate();
                      final formattedDate = DateFormat(
                        'dd/MM/yyyy HH:mm',
                      ).format(timestamp);

                      // Log tipi - Tip kontrolü yapılmadan doğrudan göster
                      final type = log['tip'] != null ? (log['tip'] == 1 ? 'Giriş' : 'Çıkış') : 'QR Log';

                      // Bugün mü kontrolü
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final isToday = timestamp.isAfter(today) || timestamp.isAtSameMomentAs(today);

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        elevation: 3,
                        // Bugün okutulan QR kodları için farklı renk
                        color: isToday ? const Color.fromARGB(255, 240, 249, 255) : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          // Bugün okutulan QR kodları için kenarlık
                          side: isToday 
                              ? const BorderSide(color: Color.fromARGB(255, 13, 22, 74), width: 1.5) 
                              : BorderSide.none,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Başlık: tip ve tarih
                              Row(
                                children: [
                                  // Bugün okutulan QR kodları için ikon
                                  if (isToday)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 8.0),
                                      child: Icon(
                                        Icons.new_releases,
                                        color: Colors.orange,
                                        size: 20,
                                      ),
                                    ),
                                  Expanded(
                                    child: Text(
                                      '$formattedDate - $type',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isToday 
                                            ? Colors.blue.shade800 
                                            : const Color.fromARGB(255, 13, 22, 74),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Öğrenci adı
                              Text(
                                'Öğrenci: ${log['userAdSoyad'] ?? '-'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 4),

                              // Sınıf
                              Text(
                                'Sınıf: ${log['sinifAdi'] ?? '-'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 4),

                              // QR kodu
                              Text(
                                'QR Kod: ${log['qrData'] ?? '-'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 4),

                              // Teslim zamanı
                              Text(
                                'Teslim Zamanı: ${log['teslimZamani'] ?? '-'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 6),

                              // Mesaj
                              Text(
                                'Mesaj: ${log['message'] ?? '-'}',
                                style: TextStyle(fontSize: 14, 
                                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                       ),
                     ],
                   ),
          ),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _controller.selectedIndex,
        selectedItemColor: const Color.fromARGB(255, 13, 22, 74),
        onTap: (index) => _controller.onItemTapped(context, index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'QR Kod Okut',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
