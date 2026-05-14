import 'package:flutter/material.dart';

/// ชุดสีหน้าแรก — โทนม่วงสดขึ้น (แทนที่ #65558F / #2A1EAA และเฉดพื้นเดิม)
abstract final class ListmatePalette {
  ListmatePalette._();

  static const Color primary = Color(0xFF6D28D9);
  static const Color primaryDark = Color(0xFF4C1D95);
  static const Color accent = Color(0xFF9333EA);

  static const Color surfaceSoft = Color(0xFFF5F3FF);
  static const Color surfaceMuted = Color(0xFFEDE9FE);
  static const Color surfaceHighlight = Color(0xFFE9D5FF);

  static const Color border = Color(0xFFDDD6FE);
  static const Color borderStrong = Color(0xFFC4B5FD);
  static const Color borderAccent = Color(0xFFA78BFA);

  static const Color dialogSurface = Color(0xFFEDE9FE);
}
