import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/scan_gate.dart';
import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'scan_result.dart';

/// Камера сверху, под ней результат. Найденный товар сразу идёт в корзину.
/// Закрывается с true, если нужно перейти к продаже.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.store});

  final Store store;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _camera = MobileScannerController();
  final _manual = TextEditingController();
  final _gate = ScanGate();
  String _code = '';
  bool _added = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Камеру со своим контроллером выключаем и включаем сами,
  /// иначе после блокировки телефона останется чёрный экран.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_camera.value.hasCameraPermission) return;
    if (state == AppLifecycleState.inactive) unawaited(_camera.stop());
    if (state == AppLifecycleState.resumed) unawaited(_camera.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _found(String code) {
    if (code.isEmpty) return;
    final product = widget.store.findByBarcode(code);
    final added = product != null && widget.store.changeQty(product, 1);
    if (added) HapticFeedback.mediumImpact();
    setState(() {
      _code = code;
      _added = added;
    });
  }

  void _onDetect(BarcodeCapture capture) {
    // Пока открыта шторка нового товара, камеру не слушаем.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value != null && _gate.accept(value, DateTime.now())) _found(value);
  }

  void _undo() {
    final product = widget.store.findByBarcode(_code);
    if (product == null) return;
    widget.store.changeQty(product, -1);
    setState(() => _added = false);
  }

  void _submitManual() {
    FocusScope.of(context).unfocus();
    _found(_manual.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              _header(),
              const SizedBox(height: 12),
              _viewfinder(),
              const SizedBox(height: 12),
              _manualField(),
              const SizedBox(height: 12),
              if (_code.isNotEmpty)
                ScanResult(
                  store: widget.store,
                  code: _code,
                  canUndo: _added,
                  onUndo: _undo,
                  onMore: () => _found(_code),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => CartStrip(store: widget.store),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        IconButton(
          tooltip: S.back,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        const SizedBox(width: 4),
        const Expanded(child: ScreenTitle(S.scan)),
        ValueListenableBuilder(
          valueListenable: _camera,
          builder: (context, state, _) {
            if (state.torchState == TorchState.unavailable) {
              return const SizedBox.shrink();
            }
            final on = state.torchState == TorchState.on;
            return IconButton.filledTonal(
              tooltip: S.torch,
              isSelected: on,
              onPressed: _camera.toggleTorch,
              icon: Icon(on ? Icons.flashlight_on : Icons.flashlight_off),
            );
          },
        ),
      ],
    );
  }

  Widget _viewfinder() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radiusL),
      child: SizedBox(
        height: 260,
        child: ColoredBox(
          color: C.ink,
          child: MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            overlayBuilder: (context, constraints) => const _Aim(),
            errorBuilder: (context, error) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  S.noCamera,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _manualField() {
    return TextField(
      controller: _manual,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _submitManual(),
      decoration: InputDecoration(
        hintText: S.manualCode,
        suffixIcon: IconButton(
          tooltip: S.find,
          icon: const Icon(Icons.search),
          onPressed: _submitManual,
        ),
      ),
    );
  }
}

/// Рамка прицела: куда подносить штрихкод.
class _Aim extends StatelessWidget {
  const _Aim();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 240,
          height: 120,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 2),
            borderRadius: BorderRadius.circular(radiusS),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xB315161A),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            S.aim,
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
