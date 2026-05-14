import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/widget/voice.dart';
import 'package:listmate/views/barcode_scanner_page.dart';
import 'package:listmate/theme/listmate_palette.dart';

class PromoItemDialog extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final void Function(Map<String, dynamic>) onSave;
  final List<String> existingBarcodes;

  const PromoItemDialog({
    super.key,
    this.initialData,
    required this.onSave,
    required this.existingBarcodes,
  });

  @override
  State<PromoItemDialog> createState() => _PromoItemDialogState();
}

class _PromoItemDialogState extends State<PromoItemDialog> {
  late TextEditingController promoNameController;
  late TextEditingController promoBarcodeController;
  late TextEditingController promoPriceController;
  late TextEditingController promoQuantityController;

  final SpeechWrapper speechPromo = SpeechWrapper();
  bool isListeningPromo = false;

  bool _isInputUnlocked = false;
  bool _manualVoiceOverride = false;

  @override
  void initState() {
    super.initState();
    promoBarcodeController = TextEditingController(
      text: widget.initialData?['barcode'] ?? '',
    );
    promoNameController = TextEditingController(
      text: widget.initialData?['name'] ?? '',
    );
    promoPriceController = TextEditingController(
      text: widget.initialData?['price']?.toString() ?? '',
    );
    promoQuantityController = TextEditingController(
      text: widget.initialData?['quantity']?.toString() ?? '1',
    );

    _isInputUnlocked =
        (widget.initialData != null) ||
        promoBarcodeController.text.trim().isNotEmpty;

    promoBarcodeController.addListener(_updateInputLockState);
  }

  @override
  void dispose() {
    promoBarcodeController.removeListener(_updateInputLockState);
    promoBarcodeController.dispose();
    promoNameController.dispose();
    promoPriceController.dispose();
    promoQuantityController.dispose();
    speechPromo.stopListening(onListeningStatusChange: () {});
    super.dispose();
  }

  void _updateInputLockState() {
    final hasBarcode = promoBarcodeController.text.trim().isNotEmpty;

    if (hasBarcode) {
      _manualVoiceOverride = false;
    }
    final bool shouldBeUnlocked =
        (widget.initialData != null) || hasBarcode || _manualVoiceOverride;

    if (shouldBeUnlocked != _isInputUnlocked) {
      setState(() {
        _isInputUnlocked = shouldBeUnlocked;
      });
    }
  }

  Future<void> _scanBarcode(TextEditingController controller) async {
    final result = await BarcodeScannerPage.scan(context);

    if (result == null || result.isEmpty || result == '-1' || !mounted) return;

    final currentContext = context;
    final bool exists = widget.existingBarcodes.contains(result);

    if (exists) {
      showDialog(
        context: currentContext,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
            ),
            backgroundColor: Colors.transparent,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6E6FA),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'เพิ่มบาร์โค้ดซ้ำ',
                        style: GoogleFonts.kanit(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'คุณเคยเพิ่มบาร์โค้ด “$result” แล้ว\nตอนนี้มีอยู่ในรายการสินค้าปัจจุบัน',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.kanit(fontSize: 16),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: -18,
                  right: -18,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else {
      promoBarcodeController.text = result;
    }
  }

  Future<void> handleListenPromo() async {
    if (isListeningPromo) {
      await speechPromo.stopListening(
        onListeningStatusChange: () => setState(() => isListeningPromo = false),
      );
    } else {
      if (!speechPromo.isInitialized) {
        await speechPromo.initializeIfNeeded(
          onListeningStatusChange: () {
            if (mounted) {
              setState(() {
                isListeningPromo = speechPromo.isListening;
              });
            }
          },
        );
      }

      await speechPromo.startListening(
        onListeningStatusChange: () => setState(() => isListeningPromo = true),
        onResult: (parsedResult) {
          if (mounted) {
            setState(() {
              if (parsedResult.containsKey('name')) {
                promoNameController.text = parsedResult['name'] ?? '';
              }
              if (parsedResult.containsKey('price')) {
                promoPriceController.text = parsedResult['price'] ?? '';
              }
              if (parsedResult.containsKey('quantity')) {
                promoQuantityController.text = parsedResult['quantity'] ?? '1';
              }
            });
          }
        },
      );
    }
  }

  InputDecoration _fieldDecoration({String? labelText, Widget? label, bool readOnly = false}) {
    const double r = 10;
    final OutlineInputBorder normal = OutlineInputBorder(
      borderRadius: BorderRadius.circular(r),
      borderSide: const BorderSide(color: ListmatePalette.borderAccent, width: 1),
    );
    return InputDecoration(
      labelText: labelText,
      label: label,
      labelStyle: TextStyle(color: Colors.grey[500]),
      floatingLabelStyle: const TextStyle(color: ListmatePalette.borderAccent),
      filled: true,
      fillColor: readOnly ? Colors.grey[200] : ListmatePalette.surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: normal,
      enabledBorder: normal,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: const BorderSide(color: ListmatePalette.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
      ),
    );
  }

  void saveItem() {
    final itemData = {
      'barcode': promoBarcodeController.text.trim(),
      'name': promoNameController.text.trim(),
      'price': double.tryParse(promoPriceController.text.trim()) ?? 0.0,
      'quantity': int.tryParse(promoQuantityController.text.trim()) ?? 1,
    };

    widget.onSave(itemData);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFE6E6FA),
      title: Center(
        child: Text(
          widget.initialData == null ? 'เพิ่มสินค้าโปรโมชัน' : 'แก้ไขสินค้า',
          style: GoogleFonts.kanit(),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: promoBarcodeController,
                    style: const TextStyle(color: ListmatePalette.primaryDark),
                    decoration: _fieldDecoration(labelText: 'บาร์โค้ด'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 58,
                  width: 58,
                  child: ElevatedButton(
                    onPressed: () => _scanBarcode(promoBarcodeController),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: const Color(0xFF2A1EAA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    child: Image.asset(
                      'assets/images/barcode.png',
                      width: 50,
                      height: 50,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
            if (!_isInputUnlocked)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  child: Text(
                    'ไม่มีบาร์โค้ด? (กดที่นี่)',
                    style: GoogleFonts.kanit(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  onPressed: () {
                    _manualVoiceOverride = true;
                    _updateInputLockState();
                  },
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: promoNameController,
              readOnly: !_isInputUnlocked,
              decoration: _fieldDecoration(
                readOnly: !_isInputUnlocked,
                label: RichText(
                  text: TextSpan(
                    text: 'ชื่อสินค้า',
                    style: DefaultTextStyle.of(
                      context,
                    ).style.copyWith(fontSize: 18, color: ListmatePalette.borderAccent),
                    children: const <TextSpan>[
                      TextSpan(
                        text: '*',
                        style: TextStyle(color: Colors.red, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              style: const TextStyle(color: ListmatePalette.primaryDark, fontSize: 16),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '*กรุณากรอกชื่อสินค้า';
                }
                return null;
              },
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: promoPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    readOnly: !_isInputUnlocked,
                    style: const TextStyle(color: ListmatePalette.primaryDark),
                    decoration: _fieldDecoration(labelText: 'ราคา', readOnly: !_isInputUnlocked),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: promoQuantityController,
                    keyboardType: TextInputType.number,
                    readOnly: !_isInputUnlocked,
                    style: const TextStyle(color: ListmatePalette.primaryDark),
                    decoration: _fieldDecoration(labelText: 'จำนวน', readOnly: !_isInputUnlocked),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: ElevatedButton.icon(
                icon: Icon(isListeningPromo ? Icons.stop : Icons.mic),
                label: Text(isListeningPromo ? 'หยุดฟัง' : 'กดพูด'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isInputUnlocked ? Colors.red : Colors.grey,
                  foregroundColor: Colors.white,
                ),
                onPressed: handleListenPromo,
              ),
            ),
            if (isListeningPromo)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'กำลังฟัง...',
                  style: GoogleFonts.kanit(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.deepPurple,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('ยกเลิก', style: GoogleFonts.kanit(color: Colors.red)),
        ),
        ElevatedButton(
          onPressed: saveItem,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: Text('บันทึก', style: GoogleFonts.kanit(color: Colors.white)),
        ),
      ],
    );
  }
}
