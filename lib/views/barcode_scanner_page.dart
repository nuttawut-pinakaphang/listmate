import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:listmate/theme/listmate_palette.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  static Future<String?> scan(BuildContext context) {
    return Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
    );
  }

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.ean13, BarcodeFormat.ean8],
  );
  bool _isTorchOn = false;
  bool _isFrontCamera = false;
  bool _handledResult = false;
  double _currentZoomScale = 0.0;
  double _baseZoomScale = 0.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handledResult) return;
    final String? rawValue = capture.barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    _handledResult = true;
    await _controller.stop();
    if (!mounted) return;
    Navigator.of(context).pop(rawValue);
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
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
      await _controller.switchCamera();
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
      await _controller.setFocusPoint(point);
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
      await _controller.setZoomScale(_currentZoomScale);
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
        title: Text('สแกนบาร์โค้ด', style: GoogleFonts.kanit()),
        backgroundColor: ListmatePalette.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flip_camera_ios),
            onPressed: _switchCamera,
            tooltip: 'สลับกล้อง',
          ),
          IconButton(
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: _toggleTorch,
            tooltip: _isTorchOn ? 'ปิดแฟลช' : 'เปิดแฟลช',
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _setFocusPoint(details.localPosition, size),
            onScaleStart: _handleScaleStart,
            onScaleUpdate: _handleScaleUpdate,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Colors.black),
                ),
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  scanWindow: scanWindow,
                ),
                CustomPaint(
                  painter: ScannerOverlayPainter(scanWindow),
                  child: Container(),
                ),
                _AnimatedLaser(scanWindow: scanWindow),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedLaser extends StatefulWidget {
  final Rect scanWindow;

  const _AnimatedLaser({required this.scanWindow});

  @override
  State<_AnimatedLaser> createState() => _AnimatedLaserState();
}

class _AnimatedLaserState extends State<_AnimatedLaser>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _laserAnimation;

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _laserAnimation,
      builder: (context, child) {
        return Positioned(
          top:
              widget.scanWindow.top +
              (widget.scanWindow.height * _laserAnimation.value),
          left: widget.scanWindow.left,
          child: Container(
            height: 2.0,
            width: widget.scanWindow.width,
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
