import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kurumzili/controllers/teacher_controller.dart';
import '../controllers/teacher_controller.dart';
import '../model/user_model.dart';

class TeacherHomePage extends StatefulWidget {
  final Users user;

  const TeacherHomePage({super.key, required this.user});

  @override
  State<TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<TeacherHomePage> {
  late final TeacherHomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TeacherHomeController(
      user: widget.user,
      onStateChanged: () => setState(() {}),
    );
  }

  void _showConfirmationDialog(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Onay"),
          content: const Text("Öğrenci teslim edildi olarak işaretlensin mi?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Vazgeç"),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseFirestore.instance
                    .collection('qr_logs')
                    .doc(docId)
                    .update({'tip': 2});
                _controller.selectClassAndFetchLogs(_controller.selectedClass!);
              },
              child: const Text("Evet"),
            ),
          ],
        );
      },
    );
  }

  @override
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
      body: Column(
        children: [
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
                  _controller.selectClassAndFetchLogs(value);
                }
              },
            ),
          ),
          Expanded(child: _buildQrLogsList()),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _controller.selectedIndex,
        selectedItemColor: const Color.fromARGB(255, 13, 22, 74),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          // Controller içindeki onItemTapped kullan
          _controller.onItemTapped(context, index);
          setState(() {}); // UI güncellemesi
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code),
            label: 'QR Kodlar',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildQrLogsList() {
    if (_controller.selectedClass == null) {
      return const Center(child: Text("Lütfen bir sınıf seçin."));
    }

    if (_controller.qrLogs.isEmpty) {
      return const Center(child: Text("Bu sınıf için QR kaydı bulunamadı."));
    }

    return ListView.builder(
      itemCount: _controller.qrLogs.length,
      itemBuilder: (context, index) {
        final log = _controller.qrLogs[index];
        final message = log['mesaj'] ?? '';
        final userName = log['userAdSoyad'] ?? 'Bilinmeyen';
        final timeStamp = log['timestamp'];
        final docId = log['id']; // Firestore belge ID’si

        final formattedTime = () {
          if (timeStamp is Timestamp)
            return DateFormat('dd/MM/yyyy HH:mm').format(timeStamp.toDate());
          if (timeStamp is DateTime)
            return DateFormat('dd/MM/yyyy HH:mm').format(timeStamp);
          return 'Zaman yok';
        }();

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: ListTile(
            title: Text(
              message, // Mesaj üstte
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              "$userName\n$formattedTime",
            ), // Veli adı ve tarih altta
            trailing: Checkbox(
              value: false,
              onChanged: (_) {
                _showConfirmationDialog(context, docId);
              },
            ),
          ),
        );
      },
    );
  }
}
