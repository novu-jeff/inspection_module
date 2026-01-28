import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose(); // ✅ clean camera release
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Meter Serial')),
      body: MobileScanner(
        controller: _controller,
        onDetect: (capture) async {
          if (_hasScanned) return; // ✅ prevent duplicate detection
          _hasScanned = true;

          final barcode = capture.barcodes.first;
          final value = barcode.rawValue;

          if (value != null && value.isNotEmpty) {
            await _controller.stop(); // ✅ stop camera first
            if (mounted) Navigator.pop(context, value);
          }
        },
      ),
    );
  }
}
