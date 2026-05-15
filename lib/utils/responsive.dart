import 'package:flutter/material.dart';

class ScreenSize {
  static double width(BuildContext ctx) => MediaQuery.of(ctx).size.width;
  static double height(BuildContext ctx) => MediaQuery.of(ctx).size.height;

  static bool isPhone(BuildContext ctx) => width(ctx) < 600;
  static bool isTablet(BuildContext ctx) => width(ctx) >= 600 && width(ctx) < 900;
  static bool isDesktop(BuildContext ctx) => width(ctx) >= 900;
  static bool isLandscape(BuildContext ctx) =>
      MediaQuery.of(ctx).orientation == Orientation.landscape;
}

class Responsive {
  static const double _base = 411; // Pixel 6 baseline
  static const double _minScale = 0.85;
  static const double _maxScale = 1.2;

  // Scale factor สำหรับ font, padding, spacing
  static double scale(BuildContext ctx) {
    final ratio = ScreenSize.width(ctx) / _base;
    return ratio.clamp(_minScale, _maxScale);
  }

  // Scaled size — ใช้แทน hardcoded values
  static double sp(BuildContext ctx, double size) => size * scale(ctx);

  // Constrain content width บน tablet/desktop
  static double maxWidth(BuildContext ctx) =>
      ScreenSize.isPhone(ctx) ? double.infinity : 800;

  static Widget constrained(BuildContext ctx, Widget child) {
    if (ScreenSize.isPhone(ctx)) return child;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth(ctx)),
        child: child,
      ),
    );
  }

  // BottomSheet บน phone, Dialog บน tablet
  static Future<T?> showAdaptiveSheet<T>({
    required BuildContext context,
    required Widget Function(BuildContext) builder,
    bool isScrollControlled = true,
  }) {
    if (ScreenSize.isPhone(context)) {
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: isScrollControlled,
        builder: builder,
      );
    } else {
      return showDialog<T>(
        context: context,
        builder: (ctx) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: builder(ctx),
          ),
        ),
      );
    }
  }
}
