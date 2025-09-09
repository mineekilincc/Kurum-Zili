import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../controllers/qrscan_controller.dart';
import '../model/user_model.dart';
// --> BU SATIRI KONTROL EDİN: Yol doğru mu?
import '../views/velihome_page.dart';

class QRScanPage extends StatefulWidget {
  final Users user;
  final String? selectedStudentName;
  final String? selectedStudentClass;

  const QRScanPage({
    super.key,
    required this.user,
    this.selectedStudentName,
    this.selectedStudentClass,
  });

  @override
  State<QRScanPage> createState() => _QRScanPageState();
}

class _QRScanPageState extends State<QRScanPage> {
  late final QRScanController _controller;

  @override
  void initState() {
    super.initState();
    _controller = QRScanController(
      user: widget.user,
      selectedStudentName: widget.selectedStudentName,
      selectedStudentClass: widget.selectedStudentClass,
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
        title: const Text('QR Tarayıcı', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
      ),
      body: MobileScanner(
        controller: _controller.scannerController,
        onDetect: (barcodeCapture) async {
          final String? code = barcodeCapture.barcodes.first.rawValue;
          if (code != null) {
            bool success = await _controller.handleScannedCode(code, context);

            if (success && mounted) {
              // Yönlendirme mantığınız burada doğru.
              // VeliHomePage bir sınıf ve siz burada bu sınıftan yeni bir nesne yaratıyorsunuz.
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => VelihomePage(user: _controller.user)
                ),
              );
            }
          }
        },
      ),
    );
  }
}