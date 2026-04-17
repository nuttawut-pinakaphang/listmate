import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/services/database_helper.dart';

class DuplicateTitleHandler {
  static const Color _primaryColor = Colors.green;
  static const Color _dialogBackgroundColor = Color(0xFFE6E6FA);// สีพื้นหลังเดิม
  static final TextStyle _titleTextStyle = GoogleFonts.kanit(
    fontWeight: FontWeight.bold,
    fontSize: 20,
    color: Colors.black87,
  );
  static final TextStyle _contentTextStyle = GoogleFonts.kanit(
    fontSize: 16,
    color: Colors.black54,
  );
  static final TextStyle _buttonTextStyle = GoogleFonts.kanit(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: Colors.white,
  );

  static Future<String?> handle(
    BuildContext context,
    String currentTitle,
    DBHelper dbHelper,
  ) async {
    final bool? confirmAutoFix = await _showAutoFixConfirmationDialog(context);

    if (confirmAutoFix == true) {
      final newTitle = await dbHelper.findNextAvailableTitle(currentTitle);
      return newTitle;
    }
    
    // ถ้าผู้ใช้กดยกเลิก หรือปิด Dialog
    return null;
  }


  static Future<bool?> _showAutoFixConfirmationDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildDialog(
        context: context,
        title: 'ชื่อรายการสินค้าซํ้า',
        content: 'ใช้ชื่อรายการเดิม แต่มีตัวเลขต่อท้าย\nเช่น ร้านค้า(2) เป็นต้น',
        actions: [
          _buildActionButton(
            context: context,
            text: 'ตกลง',
            color: _primaryColor,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context: context,
            text: 'ยกเลิก',
            color: Colors.red, // Dialog นี้ยังใช้สีแดงได้
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }

  static Widget _buildDialog({
    required BuildContext context,
    required String title,
    required String content,
    required List<Widget> actions,
  }) {
    return AlertDialog(
      backgroundColor: _dialogBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      title: Text(title, style: _titleTextStyle, textAlign: TextAlign.center),
      content: Text(content, style: _contentTextStyle, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actions: [
        Row(
          children: actions.map((widget) => Expanded(child: widget)).toList(),
        ),
      ],
    );
  }

  static Widget _buildActionButton({
    required BuildContext context,
    required String text,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        elevation: 2,
      ),
      child: Text(text, style: _buttonTextStyle),
    );
  }
}