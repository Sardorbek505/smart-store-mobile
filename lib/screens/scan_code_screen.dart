import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../strings.dart';

/// Камера только чтобы считать код в поле «Штрихкод».
/// Возвращает код или null, если закрыли.
Future<String?> scanCode(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.push<String>(
    context,
    MaterialPageRoute(builder: (_) => const _ScanCodeScreen()),
  );
}

class _ScanCodeScreen extends StatefulWidget {
  const _ScanCodeScreen();

  @override
  State<_ScanCodeScreen> createState() => _ScanCodeScreenState();
}

class _ScanCodeScreenState extends State<_ScanCodeScreen> {
  bool _found = false; // камера присылает код много раз, берём первый

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (_found || code == null) return;
    _found = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(S.scanCode)),
      body: MobileScanner(
        onDetect: _onDetect,
        errorBuilder: (context, error) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(S.noCamera, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
