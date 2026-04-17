import 'package:flutter/material.dart';
import 'package:listmate/screen/promotion_group_editor_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import 'package:listmate/widget/voice.dart';
import 'package:listmate/services/database_helper.dart';
import 'dart:developer';
import 'package:uuid/uuid.dart';

// หน้าเพิ่มสินค้า (ปกติ)
class AddNormalProductPage extends StatefulWidget {
  final String? titleText;
  final int? historyId;
  final Map<String, dynamic>? editItem;
  final bool isEditing;
  final String? initialBarcode;
  final Map<String, dynamic>? initialData;
  final int? titleId;

  const AddNormalProductPage({
    super.key,
    this.titleText,
    this.editItem,
    this.isEditing = false,
    this.initialBarcode,
    this.initialData,
    this.titleId,
    this.historyId,
  });

  @override
  State<AddNormalProductPage> createState() => _AddNormalProductPageState();
}

class _AddNormalProductPageState extends State<AddNormalProductPage> {
  final _formKey = GlobalKey<FormState>();
  final DBHelper _dbHelper = DBHelper();

  final Uuid _uuid = Uuid();
  bool _isMovingToPromo = false;

  late TextEditingController _barcodeController;
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _quantityController;

  final SpeechWrapper _speechMain = SpeechWrapper();
  bool _isListening = false;
  bool _manualVoiceOverride = false;
  bool _isInputUnlocked = false; //ควบคุมการล็อคก่อนจัดการบาร์โค้ด

  // START: ADDED - ตัวแปรใหม่เพื่อเช็คโหมด
  bool _isHistoryMode = false;
  // END: ADDED

  @override
  void initState() {
    super.initState();

    // START: ADDED - ตรวจสอบว่ากำลังทำงานใน "โหมดประวัติ" หรือไม่
    _isHistoryMode = widget.historyId != null;
    // END: ADDED

    _isInputUnlocked = widget.isEditing || (widget.initialData != null);
    _barcodeController = TextEditingController();
    _nameController = TextEditingController();
    _priceController = TextEditingController();
    _quantityController = TextEditingController(text: '1');

    if (widget.isEditing && widget.editItem != null) {
      final item = widget.editItem!;
      _barcodeController.text = item['barcode'] ?? '';
      _nameController.text = item['name'] ?? '';
      _priceController.text = (item['price'] ?? '0.0').toString();
      _quantityController.text = (item['quantity'] ?? '1').toString();
    } else if (widget.initialData != null) {
      final data = widget.initialData!;
      _barcodeController.text = data['barcode'] ?? '';
      _nameController.text = data['name'] ?? '';
      _priceController.text = (data['price'] ?? '0.0').toString();
      _quantityController.text = (data['quantity'] ?? '1').toString();
    } else if (widget.initialBarcode != null) {
      _barcodeController.text = widget.initialBarcode!;
    }

    _barcodeController.addListener(_updateInputLockState);
    _updateInputLockState();

    Future.delayed(Duration.zero, () async {
      await _speechMain.initializeIfNeeded(
        onListeningStatusChange: () {
          if (mounted) {
            setState(() => _isListening = _speechMain.isListening);
          }
        },
      );
    });
  }

  @override
  void dispose() {
    _barcodeController.removeListener(_updateInputLockState);
    _barcodeController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _speechMain.stopListening(onListeningStatusChange: () {});
    super.dispose();
  }

  void _updateInputLockState() {
    final hasBarcode = _barcodeController.text.trim().isNotEmpty;
    if (hasBarcode) {
      _manualVoiceOverride = false;
    }
    final bool shouldBeUnlocked =
        widget.isEditing || hasBarcode || _manualVoiceOverride;
    if (shouldBeUnlocked != _isInputUnlocked) {
      setState(() {
        _isInputUnlocked = shouldBeUnlocked;
      });
    }
  }

  // START: MODIFIED - อัปเกรดฟังก์ชัน _scanBarcode
  Future<void> _scanBarcode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const SimpleBarcodeScannerPage()),
    );

    if (result == null || result.isEmpty || result == '-1' || !mounted) return;

    final currentContext = context;

    if (widget.titleId == null && widget.historyId == null) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(content: Text('เกิดข้อผิดพลาด: ไม่พบรหัสรายการ')),
      );
      return;
    }

    Map<String, dynamic>? itemInDb;
    final int? currentItemId =
        widget.isEditing ? widget.editItem!['item_id'] : null;

    if (_isHistoryMode) {
      itemInDb = await _dbHelper.getItemByBarcodeAndHistoryId(
        result,
        widget.historyId!,
      );
    } else {
      itemInDb = await _dbHelper.getItemByBarcodeAndTitleId(
        result,
        widget.titleId!,
      );
    }

    final bool exists = itemInDb != null;
    final bool isSameItemAsEditing =
        (widget.isEditing && exists && itemInDb!['item_id'] == currentItemId);

    if (!mounted) return;

    if (exists && !isSameItemAsEditing) {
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
                    crossAxisAlignment: CrossAxisAlignment.center,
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
      _barcodeController.text = result;
    }
  }

  Future<void> _handleListenMain() async {
    if (_isListening) {
      await _speechMain.stopListening(
        onListeningStatusChange: () => setState(() => _isListening = false),
      );
    } else {
      if (!_speechMain.isInitialized) {
        await _speechMain.initializeIfNeeded(
          onListeningStatusChange: () {
            setState(() {
              _isListening = _speechMain.isListening;
            });
          },
        );
      }

      await _speechMain.startListening(
        onListeningStatusChange: () => setState(() => _isListening = true),
        onResult: (parsedResult) {
          setState(() {
            _nameController.text = parsedResult['name'] ?? '';
            _priceController.text = parsedResult['price'] ?? '';
            _quantityController.text = parsedResult['quantity'] ?? '';
          });
        },
      );
    }
  }

  Future<int?> _showDuplicateNameDialog(String itemName) async {
    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final dialogBackgroundColor = Color(0xFFE6E6FA);
        // ignore: unused_local_variable
        final titleTextStyle = GoogleFonts.kanit(
          fontWeight: FontWeight.bold,
          fontSize: 20,
          color: Colors.black87,
        );
        // ignore: unused_local_variable
        final contentTextStyle = GoogleFonts.kanit(
          fontSize: 16,
          color: Colors.black54,
        );
        // ignore: unused_local_variable
        final buttonTextStyle = GoogleFonts.kanit(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: Colors.white,
        );

        return AlertDialog(
          backgroundColor: dialogBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          title: Text(
            'พบชื่อสินค้าซ้ำ',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: Text(
            'มีสินค้า "$itemName" อยู่ในรายการแล้ว\nใช้ชื่อสินค้าซ้ำ แต่มีต่อท้ายตัวเลข \nเช่น นม(2) หรือไม่?',
            style: GoogleFonts.kanit(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          actions: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(2),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                    child: Text(
                      'ตกลง',
                      style: GoogleFonts.kanit(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                    child: Text(
                      'ยกเลิก',
                      style: GoogleFonts.kanit(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<String> _getSuffixedName(String baseName) async {
    final int? listId =
        widget.isEditing
            ? (widget.editItem!['title_Id'] ?? widget.historyId)
            : (widget.titleId ?? widget.historyId);
    final bool isHistory =
        widget.isEditing
            ? (widget.editItem!['history_id'] != null)
            : (widget.historyId != null);

    if (listId == null) return baseName;

    List<String> allNames = [];
    if (isHistory) {
      allNames = await _dbHelper.getAllItemNamesInHistory(listId);
    } else {
      allNames = await _dbHelper.getAllItemNamesInTitle(listId);
    }

    final nameSet = allNames.toSet();

    int suffix = 2;
    String nextName = '$baseName($suffix)';

    while (nameSet.contains(nextName)) {
      suffix++;
      nextName = '$baseName($suffix)';
    }

    return nextName;
  }

  void _clearAllFields() {
    _barcodeController.removeListener(_updateInputLockState);
    _barcodeController.clear();
    _nameController.clear();
    _priceController.clear();
    _quantityController.text = '1';
    _manualVoiceOverride = false;
    _isInputUnlocked = widget.isEditing;

    setState(() {
      _formKey.currentState?.reset();
    });
    _barcodeController.addListener(_updateInputLockState);
  }

  Future<void> _saveItemToDB() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (widget.titleId == null && widget.historyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('เกิดข้อผิดพลาด: ไม่พบรหัสรายการ')),
      );
      return;
    }

    try {
      final String currentName = _nameController.text.trim();
      final int? currentItemId =
          widget.isEditing ? widget.editItem!['item_id'] : null;

      //ตรวจสอบชื่อซ้ำ
      bool nameExists = false;
      if (_isHistoryMode) {
        nameExists = await _dbHelper.itemExistsWithNameInHistory(
          currentName,
          widget.historyId!,
          excludeItemId: currentItemId,
        );
      } else {
        nameExists = await _dbHelper.itemExistsWithNameInTitle(
          currentName,
          widget.titleId!,
          excludeItemId: currentItemId,
        );
      }

      String nameToSave = currentName;
      if (nameExists && mounted) {
        final int? choice = await _showDuplicateNameDialog(currentName);
        if (choice == null) {
          return;
        } else if (choice == 2) {
          //เพิ่มต่อท้ายตัวเลข
          final int id = _isHistoryMode ? widget.historyId! : widget.titleId!;
          List<String> allNames =
              _isHistoryMode
                  ? await _dbHelper.getAllItemNamesInHistory(id)
                  : await _dbHelper.getAllItemNamesInTitle(id);

          final nameSet = allNames.toSet();
          int suffix = 2;
          String nextName = '$currentName($suffix)';
          while (nameSet.contains(nextName)) {
            suffix++;
            nextName = '$currentName($suffix)';
          }
          nameToSave = nextName;
        }
      }

      final Map<String, dynamic> mainItemData = {
        'barcode': _barcodeController.text.trim(),
        'name': nameToSave,
        'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
        'quantity': int.tryParse(_quantityController.text.trim()) ?? 1,
        'promotion': 0, // สินค้าปกติ
        'promo_group_id': null,
        'promo_group_name': null,
        'promo_type': null,
      };

      if (widget.isEditing) {
        //โหมดแก้ไข
        final originalItem = widget.editItem!;
        mainItemData['item_id'] = originalItem['item_id'];
        mainItemData['title_Id'] = originalItem['title_Id'];
        mainItemData['history_id'] = originalItem['history_id'];

        log('🖨️ ข้อมูลที่บันทึก (โหมดแก้ไข)');
        log('Item: $mainItemData');

        await _dbHelper.updateItem(originalItem['item_id'], mainItemData);

        final String? oldPromoGroupId =
            originalItem['promo_group_id'] as String?;
        if (oldPromoGroupId != null) {
          final List<Map<String, dynamic>> oldPromoGroupItems = await _dbHelper
              .getItemsByPromoGroup(
                oldPromoGroupId,
                listId: _isHistoryMode ? null : originalItem['title_Id'],
                historyId: _isHistoryMode ? originalItem['history_id'] : null,
                excludeItemId: originalItem['item_id'],
              );
          for (final oldItem in oldPromoGroupItems) {
            log('Deleting old promo item: ${oldItem['item_id']}');
            await _dbHelper.deleteItem(oldItem['item_id']);
          }
        }
      } else {
        //โหมดเพิ่มสินค้าใหม่
        final completeItemData = {
          ...mainItemData,
          'title_Id': widget.titleId,
          'history_id': widget.historyId,
        };
        log('🖨️ข้อมูลที่บันทึก (โหมดเพิ่มใหม่)');
        log('Saving Item: $completeItemData');
        await _dbHelper.insertItem(completeItemData);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      log('❌ เกิดข้อผิดพลาดในการบันทึก: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
      }
    }
  }

  Future<void> _navigateToPromoEditor() async {
    if (_isMovingToPromo) return; 
    setState(() => _isMovingToPromo = true);

    final item = widget.editItem!;
    final int itemId = item['item_id'];
    final int listId = item['title_Id'];
    final int? historyId = item['history_id'];
    final String listName = widget.titleText ?? "ประวัติ";
    final String newGroupId = _uuid.v4();
    final String baseGroupName = "กลุ่มโปรโมชันใหม่";
    final String newGroupName = await _dbHelper.getNextAvailablePromoGroupName(
      baseGroupName,
      listId,
    );
    final String newGroupType = "1 แถม 1";

    try {
      await _dbHelper.createOrUpdatePromotionGroup(
        groupId: newGroupId,
        listId: listId,
        name: newGroupName,
        type: newGroupType,
      );

      final Map<String, dynamic> updatedItemData = Map.from(item);
      updatedItemData['promotion'] = 1;
      updatedItemData['promo_group_id'] = newGroupId;
      updatedItemData['promo_group_name'] = newGroupName;
      updatedItemData['promo_type'] = newGroupType;
      updatedItemData.remove('title');

      await _dbHelper.updateItem(itemId, updatedItemData);

      if (!mounted) return;
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (context) => PromotionGroupEditorPage(
                listId: listId,
                listName: listName,
                historyId: historyId,
                isEditing: true,
                editGroupId: newGroupId,
                editGroupName: newGroupName,
                editGroupType: newGroupType,
              ),
        ),
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      log('เกิดข้อผิดพลาดในย้ายไปกลุ่มโปรโมชัน: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isMovingToPromo = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.9,
            color: const Color(0xFFF9F8FF),
            child: Column(
              children: [
                _buildSheetHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      MediaQuery.of(context).viewInsets.bottom + 100,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMainProductForm(),
                          _buildPromotionSection(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomSheet: _buildActionButtons(),
    );
  }

  Widget _buildSheetHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF65558F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Center(
        child: Container(
          width: 50,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildMainProductForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'ใส่ข้อมูลสินค้า',
              style: GoogleFonts.kanit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _barcodeController,
                decoration: const InputDecoration(
                  labelText: 'บาร์โค้ด',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    vertical: 16.0,
                    horizontal: 12.0,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 58,
              width: 58,
              child: ElevatedButton(
                onPressed: _scanBarcode,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: const Color(0xFF2A1EAA),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Image.asset(
                  'assets/images/barcode.png',
                  width: 50,
                  height: 50,
                  color: Colors.white,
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
                setState(() {
                  _updateInputLockState();
                });
              },
            ),
          ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _nameController,
          readOnly: !_isInputUnlocked,
          decoration: InputDecoration(
            filled: !_isInputUnlocked,
            fillColor: _isInputUnlocked ? Colors.transparent : Colors.grey[200],
            label: RichText(
              text: TextSpan(
                text: 'ชื่อสินค้า',
                style: DefaultTextStyle.of(
                  context,
                ).style.copyWith(fontSize: 18, color: Colors.black54),
                children: const <TextSpan>[
                  TextSpan(
                    text: '*',
                    style: TextStyle(color: Colors.red, fontSize: 16),
                  ),
                ],
              ),
            ),
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16.0,
              horizontal: 12.0,
            ),
          ),
          style: const TextStyle(color: Colors.black, fontSize: 16),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return '*กรุณากรอกชื่อสินค้า';
            }
            return null;
          },
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                readOnly: !_isInputUnlocked,
                decoration: InputDecoration(
                  filled: !_isInputUnlocked,
                  fillColor:
                      _isInputUnlocked ? Colors.transparent : Colors.grey[200],
                  labelText: 'ราคา',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                readOnly: !_isInputUnlocked,
                decoration: InputDecoration(
                  filled: !_isInputUnlocked,
                  fillColor:
                      _isInputUnlocked ? Colors.transparent : Colors.grey[200],
                  labelText: 'จำนวน',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildVoiceInputSection(),
      ],
    );
  }

  Widget _buildVoiceInputSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF322F35),
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4C000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
                BoxShadow(
                  color: Color.fromARGB(36, 58, 52, 227),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                  spreadRadius: 3,
                ),
              ],
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'รูปแบบการพูด\n',
                    style: GoogleFonts.kanit(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 2,
                    ),
                  ),
                  TextSpan(
                    text:
                        '1. ชื่อสินค้า + ราคา + จำนวน\n2. ชื่อสินค้า + จำนวน + ราคา',
                    style: GoogleFonts.kanit(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 16),
        Expanded(
          flex: 1,
          child: Column(
            children: [
              ElevatedButton(
                onPressed: _isInputUnlocked ? _handleListenMain : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isInputUnlocked
                          ? (_isListening
                              ? const Color.fromARGB(255, 150, 150, 150)
                              : Colors.red)
                          : Colors.grey,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(20),
                ),
                child: Icon(_isListening ? Icons.stop : Icons.mic, size: 30),
              ),
              if (_isListening)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'กำลังฟัง...',
                    style: GoogleFonts.kanit(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPromotionSection() {
    final bool isAlreadyPromo =
        (widget.isEditing && widget.editItem!['promotion'] == 1);

    if (!widget.isEditing || isAlreadyPromo) {
      // ถ้ากำลัง "เพิ่มใหม่", หรือถ้า "เป็นโปรโมชันอยู่แล้ว" -> ไม่ต้องโชว์ปุ่มนี้
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'เพิ่มเติม', //เพิ่งเจอว่าเป็นสินค้าโปรโมชัน 1แถม1
          style: GoogleFonts.kanit(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ListTile(
            leading: Image.asset(
              'assets/images/discount.png',
              width: 28,
              height: 28,
              color: const Color(0xFF65558F), 
            ),
            title: Text(
              'ย้ายไปกลุ่มโปรโมชัน',
              style: GoogleFonts.kanit(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              'สินค้านี้จะถูกย้ายออกจากรายการปกติ',
              style: GoogleFonts.kanit(),
            ),
            trailing:
                _isMovingToPromo
                    ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                    : const Icon(
                      Icons.keyboard_arrow_right,
                      color: Color(0xFF65558F),
                    ),
            onTap: _isMovingToPromo ? null : _navigateToPromoEditor,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      height: 90,
      decoration: BoxDecoration(
        color: const Color(0xFF65558F),
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 78, 65, 112).withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.cancel),
              label: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.redAccent,
                side: const BorderSide(color: Color(0xFF65558F)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () {
                _clearAllFields();
                Navigator.pop(context);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: Text('บันทึก', style: GoogleFonts.kanit(fontSize: 18)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF65558F)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _saveItemToDB,
            ),
          ),
        ],
      ),
    );
  }
}
