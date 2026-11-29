import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/qr/qr_link.dart';

/// Kamera-Scanner für Anlagen-QR-Codes.
///
/// Pop mit der erkannten Anlagen-ID (`String`), sobald ein gültiger
/// Anlagen-Code erkannt wurde, sonst ohne Ergebnis.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _beendet = false;
  bool _warnungGezeigt = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _erkannt(BarcodeCapture capture) {
    if (_beendet) return;

    for (final barcode in capture.barcodes) {
      final inhalt = barcode.rawValue;
      if (inhalt == null || inhalt.isEmpty) continue;

      final id = anlagenIdAusQr(inhalt);
      if (id != null) {
        _beendet = true;
        Navigator.of(context).pop(id);
        return;
      }
    }

    if (!_warnungGezeigt && mounted) {
      _warnungGezeigt = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kein gültiger Anlagen-QR-Code.')),
      );
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (mounted) _warnungGezeigt = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR-Code scannen')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _erkannt),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 32,
            child: Text(
              'Anlagen-QR-Code in den Rahmen halten',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
