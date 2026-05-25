import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:listmate/services/barcode_service.dart';
import 'package:listmate/models/scan_mode.dart';
import 'package:listmate/theme/listmate_palette.dart';

class QuickScanSubtractPage extends StatefulWidget {
  final int listId;
  final String listName;
  final int? historyId;

  const QuickScanSubtractPage({
    super.key,
    required this.listId,
    required this.listName,
    this.historyId,
  });

  @override
  State<QuickScanSubtractPage> createState() => _QuickScanSubtractPageState();
}

class _QuickScanSubtractPageState extends State<QuickScanSubtractPage>
    with SingleTickerProviderStateMixin {
  final BarcodeService _barcodeService = BarcodeService();
  final MobileScannerController _scannerController = MobileScannerController(
    formats: [BarcodeFormat.ean13, BarcodeFormat.ean8],
  );
  bool _isTorchOn = false;
  bool _isFrontCamera = false;
  double _currentZoomScale = 0.0;
  double _baseZoomScale = 0.0;

  bool _isProcessing = false;

  String _lastScannedItem = "";
  String _lastScanResult = "";
  bool _lastScanSuccess = true;
  bool _showScanOverlay = false;
  String _overlayMessage = "";
  bool _overlayIsSuccess = true;
  Timer? _overlayTimer;

  late AnimationController _animationController;
  late Animation<double> _laserAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _laserAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_animationController)..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        _animationController.forward();
      }
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scannerController.dispose();
    _overlayTimer?.cancel();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final String? barcode = capture.barcodes.first.rawValue;
    if (barcode == null) return;

    setState(() {
      _isProcessing = true;
      _lastScannedItem = "กำลังสแกน: $barcode";
      _lastScanResult = "";
      _overlayTimer?.cancel();
    });

    final result = await _barcodeService.processQuickScanQuantity(
      barcode,
      ScanMode.subtract,
      widget.listId,
      widget.historyId,
    );

    if (result['status'] == 'updated') {
      setState(() {
        _lastScannedItem = "${result['name']}";
        _lastScanResult = "-1 (รวม: ${result['newQuantity']})";
        _lastScanSuccess = true;
        _overlayMessage = "ลบ \"${result['name']}\" 1 จำนวน";
        _overlayIsSuccess = true;
        _showScanOverlay = true;
      });
    } else if (result['status'] == 'not_found') {
      setState(() {
        _lastScannedItem = "ไม่พบ: $barcode";
        _lastScanResult = "ไม่พบสินค้าในรายการ";
        _lastScanSuccess = false;

        _overlayMessage = "ไม่พบ \"$barcode\" ในรายการ";
        _overlayIsSuccess = false;
        _showScanOverlay = true;
      });
    } else {
      final String message = result['message'] ?? 'ไม่พบสินค้าในรายการ';
      setState(() {
        _lastScannedItem = "ไม่สำเร็จ";
        _lastScanResult = message;
        _lastScanSuccess = false;
        _overlayMessage = message;
        _overlayIsSuccess = false;
        _showScanOverlay = true;
      });
    }

    _overlayTimer?.cancel();
  }

  void _resumeScanningFromTap() {
    if (_showScanOverlay) {
      _overlayTimer?.cancel();
      if (mounted) {
        setState(() {
          _showScanOverlay = false;
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _isTorchOn = !_isTorchOn;
    });
  }

  Future<void> _switchCamera() async {
    try {
      await _scannerController.switchCamera();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _isFrontCamera = !_isFrontCamera;
    });
  }

  Future<void> _setFocusPoint(Offset localPosition, Size size) async {
    if (size.width <= 0 || size.height <= 0) return;
    final point = Offset(
      localPosition.dx / size.width,
      localPosition.dy / size.height,
    );
    try {
      await _scannerController.setFocusPoint(point);
    } catch (_) {}
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoomScale = _currentZoomScale;
  }

  Future<void> _handleScaleUpdate(ScaleUpdateDetails details) async {
    final nextZoom = (_baseZoomScale + ((details.scale - 1) * 0.5)).clamp(
      0.0,
      1.0,
    );
    if ((nextZoom - _currentZoomScale).abs() < 0.01) return;
    _currentZoomScale = nextZoom;
    try {
      await _scannerController.setZoomScale(_currentZoomScale);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final mediaSize = MediaQuery.of(context).size;
    final double scanWidth = mediaSize.width * 0.8;
    final double scanHeight = mediaSize.height * 0.25;
    final Rect scanWindow = Rect.fromCenter(
      center: Offset(mediaSize.width / 2, (mediaSize.height / 2) - 50),
      width: scanWidth,
      height: scanHeight,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('สแกนลบสินค้า', style: GoogleFonts.kanit()),
        backgroundColor: ListmatePalette.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _switchCamera,
            icon: const Icon(Icons.flip_camera_ios),
            tooltip: 'สลับกล้อง',
          ),
          IconButton(
            onPressed: _toggleTorch,
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
            tooltip: _isTorchOn ? 'ปิดแฟลช' : 'เปิดแฟลช',
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              if (_showScanOverlay) {
                _resumeScanningFromTap();
                return;
              }
              _setFocusPoint(details.localPosition, size);
            },
            onScaleStart: _handleScaleStart,
            onScaleUpdate: _handleScaleUpdate,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Colors.black),
                ),
                MobileScanner(
                  controller: _scannerController,
                  onDetect: _onBarcodeDetected,
                  scanWindow: scanWindow,
                ),
                CustomPaint(
                  painter: ScannerOverlayPainter(scanWindow),
                  child: Container(),
                ),
                AnimatedBuilder(
                  animation: _laserAnimation,
                  builder: (context, child) {
                    return Positioned(
                      top:
                          scanWindow.top +
                          (scanWindow.height * _laserAnimation.value),
                      left: scanWindow.left,
                      child: Container(
                        height: 2.0,
                        width: scanWindow.width,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withValues(alpha:0.7),
                              blurRadius: 4.0,
                              spreadRadius: 1.0,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.black.withValues(alpha:0.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [_buildResultDisplay(), const SizedBox(height: 16)],
                    ),
                  ),
                ),
                if (_showScanOverlay) _buildScanOverlayNotification(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildScanOverlayNotification() {
    return Container(
      color: Colors.black.withValues(alpha:0.3),
      alignment: Alignment.center,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha:0.85),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _overlayIsSuccess ? Icons.check_circle : Icons.error,
                color: _overlayIsSuccess ? Colors.green : Colors.red,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                _overlayIsSuccess ? 'ลบจำนวนสินค้า' : 'ไม่สำเร็จ',
                style: GoogleFonts.kanit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _overlayMessage,
                style: GoogleFonts.kanit(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                "(แตะเพื่อสแกนต่อ)",
                style: GoogleFonts.kanit(
                  color: Colors.white.withValues(alpha:0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultDisplay() {
    Color bgColor =
        _isProcessing
            ? Colors.blue.shade900
            : (_lastScanSuccess ? Colors.green.shade900 : Colors.red.shade900);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha:0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bgColor),
      ),
      child: Column(
        children: [
          Text(
            _lastScannedItem.isEmpty ? "กรุณาสแกนสินค้า..." : _lastScannedItem,
            style: GoogleFonts.kanit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          if (_lastScanResult.isNotEmpty)
            Text(
              _lastScanResult,
              style: GoogleFonts.kanit(
                fontSize: 16,
                color: Colors.white.withValues(alpha:0.9),
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  final Rect scanWindow;
  final double borderRadius;

  ScannerOverlayPainter(this.scanWindow, {this.borderRadius = 12.0});

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint =
        Paint()
          ..color = Colors.black.withValues(alpha:0.6)
          ..style = PaintingStyle.fill;
    final borderPaint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

    final RRect scanWindowRRect = RRect.fromRectAndRadius(
      scanWindow,
      Radius.circular(borderRadius),
    );

    final path = Path.combine(
      PathOperation.difference,
      Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
      Path()..addRRect(scanWindowRRect),
    );

    canvas.drawPath(path, backgroundPaint);
    canvas.drawRRect(scanWindowRRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
