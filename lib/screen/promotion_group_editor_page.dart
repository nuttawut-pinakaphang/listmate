import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import 'package:listmate/widget/voice.dart';
import 'package:listmate/services/database_helper.dart';
import 'dart:developer';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'dart:math';

class PromotionGroupEditorPage extends StatefulWidget {
  final int listId;
  final String listName;
  final bool isEditing;
  final String? editGroupId;
  final String? editGroupName;
  final String? editGroupType;
  final int? itemIdToAutoEdit;
  final int? historyId;

  const PromotionGroupEditorPage({
    super.key,
    required this.listId,
    required this.listName,
    this.isEditing = false,
    this.editGroupId,
    this.editGroupName,
    this.editGroupType,
    this.historyId,
    this.itemIdToAutoEdit,
  });

  @override
  State<PromotionGroupEditorPage> createState() =>
      _PromotionGroupEditorPageState();
}

class _PromotionGroupEditorPageState extends State<PromotionGroupEditorPage> {
  final DBHelper _dbHelper = DBHelper();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _groupNameController;
  List<Map<String, dynamic>> _itemsInGroup = [];
  bool _isGroupNameEmpty = true;
  bool _hasChanges = false;
  bool _isInputUnlocked = false;

  late String _promoGroupId;
  String? _selectedPromoType;
  final List<String> _promoTypes = ['1 แถม 1', 'อื่นๆ'];//เพิ่มประเภทโปรโมชัน
  int? _autoEditItemId;

  bool _isHistoryMode = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isHistoryMode = widget.historyId != null;
    _autoEditItemId = widget.itemIdToAutoEdit;
    _groupNameController = TextEditingController();
    _groupNameController.addListener(_validateGroupName);
    _itemsInGroup = [];

    if (widget.isEditing && widget.editGroupId != null) {
      _promoGroupId = widget.editGroupId!;
      _groupNameController.text = widget.editGroupName ?? '';
      _selectedPromoType = widget.editGroupType;
      _loadItemsFromDB();
    } else {
      _promoGroupId = DateTime.now().millisecondsSinceEpoch.toString();
      _selectedPromoType = null;
    }

    _validateGroupName();
    _updateInputLockState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _hasChanges = false;
      });
    });
  }

  void _validateGroupName() {
    final bool isEmpty = _groupNameController.text.trim().isEmpty;
    if (_isGroupNameEmpty != isEmpty) {
      setState(() {
        _isGroupNameEmpty = isEmpty;
      });
    }
    if (mounted) {
      setState(() {
        _hasChanges = true;
      });
    }
    _updateInputLockState();
  }

  Future<void> _loadItemsFromDB() async {
    setState(() => _isLoading = true); 

    List<Map<String, dynamic>> itemsFromDb;
    if (_isHistoryMode) {
      itemsFromDb = await _dbHelper.getItemsByPromoGroup(
        _promoGroupId,
        historyId: widget.historyId,
      );
    } else {
      itemsFromDb = await _dbHelper.getItemsByPromoGroup(
        _promoGroupId,
        listId: widget.listId,
      );
    }

    if (mounted) {
      setState(() {
        _itemsInGroup =
            itemsFromDb.map((item) {
              return Map<String, dynamic>.from(item);
            }).toList();

        _isLoading = false; 
      });

      if (_autoEditItemId != null) {
        final itemToEdit = _itemsInGroup.firstWhere(
          (item) => item['item_id'] == _autoEditItemId,
          orElse: () => <String, dynamic>{},
        );
        _autoEditItemId = null;
        if (itemToEdit.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showAddItemDialog(itemToEdit: itemToEdit);
            }
          });
        }
      }
    }
  }

  void _updateInputLockState() {
    //พิมพ์ชื่อกลุ่มสินค้า+กดเลือกประเ๓ทโปรโมชัน = เพิ่มสินค้าโปรโมชันได้
    final bool newLockState = !_isGroupNameEmpty && _selectedPromoType != null;

    if (_isInputUnlocked != newLockState) {
      setState(() {
        _isInputUnlocked = newLockState;
      });
    }
  }

  @override
  void dispose() {
    _groupNameController.removeListener(_validateGroupName);
    _groupNameController.dispose();
    super.dispose();
  }

  void _showErrorDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: const Color(0xFFE6E6FA),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
            ),
            title: Text(
              title,
              style: GoogleFonts.kanit(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            content: Text(
              content,
              style: GoogleFonts.kanit(),
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  'ตกลง',
                  style: GoogleFonts.kanit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteItem(dynamic itemId, String itemName) async {
    final bool? didConfirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Center(
              child: Text(
                'ลบสินค้า',
                style: GoogleFonts.kanit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: Text(
              'คุณต้องการลบ "$itemName" ออกจากกลุ่มนี้ใช่หรือไม่?',
              style: GoogleFonts.kanit(fontSize: 16),
            ),
            actions: [
              TextButton(
                child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'ลบ',
                  style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (didConfirm == true) {
      setState(() {
        _itemsInGroup.removeWhere((item) => item['item_id'] == itemId);
        _hasChanges = true;
      });
    }
  }

  Future<void> _scanAndShowDialog() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const SimpleBarcodeScannerPage()),
    );
    if (!mounted || result == null || result.isEmpty || result == '-1') return;

    bool exists;
    if (_isHistoryMode) {
      exists = await _dbHelper.itemExistsWithBarcodeInHistory(
        result,
        widget.historyId!,
      );
    } else {
      exists = await _dbHelper.itemExistsWithBarcodeInTitle(
        result,
        widget.listId,
      );
    }

    if (!mounted) return;
    if (exists) {
      showDialog(
        context: context,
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
      await _showAddItemDialog(initialBarcode: result);
    }
  }

  Future<void> _showAddItemDialog({
    Map<String, dynamic>? itemToEdit,
    String? initialBarcode,
  }) async {
    final _dialogFormKey = GlobalKey<FormState>();
    final _barcodeController = TextEditingController();
    final _nameController = TextEditingController();
    final _priceController = TextEditingController();
    final _quantityController = TextEditingController(text: '1');
    final _speechMain = SpeechWrapper();
    bool _isListening = false;
    bool isEditingItem = itemToEdit != null;

    if (isEditingItem) {
      _barcodeController.text = itemToEdit['barcode'] ?? '';
      _nameController.text = itemToEdit['name'] ?? '';
      _priceController.text = (itemToEdit['price'] ?? 0.0).toString();
      _quantityController.text = (itemToEdit['quantity'] ?? 1).toString();
    } else if (initialBarcode != null) {
      _barcodeController.text = initialBarcode;
    }

    Future<String?> _scanBarcodeDialog(BuildContext context) async {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => const SimpleBarcodeScannerPage(),
        ),
      );
      if (result == null || result.isEmpty || result == '-1') return null;
      return result;
    }

    final Map<String, dynamic>?
    resultData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> _handleListenDialog() async {
              if (_isListening) {
                await _speechMain.stopListening(
                  onListeningStatusChange:
                      () => setDialogState(() => _isListening = false),
                );
              } else {
                if (!_speechMain.isInitialized) {
                  await _speechMain.initializeIfNeeded(
                    onListeningStatusChange: () {
                      setDialogState(
                        () => _isListening = _speechMain.isListening,
                      );
                    },
                  );
                }
                await _speechMain.startListening(
                  onListeningStatusChange:
                      () => setDialogState(() => _isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      _nameController.text = parsedResult['name'] ?? '';
                      _priceController.text = parsedResult['price'] ?? '';
                      _quantityController.text =
                          parsedResult['quantity'] ?? '1';
                    });
                  },
                );
              }
            }

            return AlertDialog(
              backgroundColor: const Color.fromARGB(255, 248, 248, 248),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Center(
                child: Text(
                  isEditingItem ? 'แก้ไขข้อมูลสินค้า' : 'ข้อมูลสินค้า',
                  style: GoogleFonts.kanit(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: _dialogFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                              onPressed: () async {
                                final String? barcode =
                                    await _scanBarcodeDialog(dialogContext);
                                if (barcode == null || !mounted) return;

                                Map<String, dynamic>? itemInDb;
                                if (_isHistoryMode) {
                                  itemInDb = await _dbHelper
                                      .getItemByBarcodeAndHistoryId(
                                        barcode,
                                        widget.historyId!,
                                      );
                                } else {
                                  itemInDb = await _dbHelper
                                      .getItemByBarcodeAndTitleId(
                                        barcode,
                                        widget.listId,
                                      );
                                }
                                final bool exists = itemInDb != null;

                                final bool isSameItemAsEditing =
                                    (isEditingItem &&
                                        exists &&
                                        itemInDb!['item_id'] ==
                                            itemToEdit!['item_id']);

                                if (exists && !isSameItemAsEditing) {
                                  _showErrorDialog(
                                    dialogContext,
                                    'เพิ่มบาร์โค้ดซ้ำ',
                                    'คุณเคยเพิ่มบาร์โค้ด “$barcode” แล้ว\nตอนนี้มีอยู่ในรายการสินค้าปัจจุบัน',
                                  );
                                } else {
                                  setDialogState(
                                    () => _barcodeController.text = barcode,
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                backgroundColor: const Color(0xFF65558F),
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          label: RichText(
                            text: TextSpan(
                              text: 'ชื่อสินค้า',
                              style: DefaultTextStyle.of(
                                context,
                              ).style.copyWith(
                                fontSize: 18,
                                color: Colors.black54,
                              ),
                              children: const <TextSpan>[
                                TextSpan(
                                  text: '*',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '*กรุณากรอกชื่อสินค้า';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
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
                              decoration: const InputDecoration(
                                labelText: 'จำนวน',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF322F35),
                                borderRadius: BorderRadius.circular(4),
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
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          '1. ชื่อสินค้า + ราคา + จำนวน\n2. ชื่อสินค้า + จำนวน + ราคา',
                                      style: GoogleFonts.kanit(
                                        color: Colors.white70,
                                        fontSize: 13,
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
                                  onPressed: _handleListenDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        _isListening
                                            ? const Color.fromARGB(
                                              255,
                                              150,
                                              150,
                                              150,
                                            )
                                            : Colors.red,
                                    foregroundColor: Colors.white,
                                    shape: const CircleBorder(),
                                    padding: const EdgeInsets.all(20),
                                  ),
                                  child: Icon(
                                    _isListening ? Icons.stop : Icons.mic,
                                    size: 30,
                                  ),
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
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(
                    'ยกเลิก',
                    style: GoogleFonts.kanit(
                      color: Colors.red,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    'บันทึก',
                    style: GoogleFonts.kanit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () async {
                    if (_dialogFormKey.currentState!.validate()) {
                      final newItemName = _nameController.text.trim();
                      final dynamic currentItemId = itemToEdit?['item_id'];
                      bool isDuplicateInUIList = _itemsInGroup.any((item) {
                        if (isEditingItem && currentItemId != null) {
                          return item['item_id'] != currentItemId &&
                              item['name'] == newItemName;
                        }
                        return item['name'] == newItemName;
                      });

                      if (isDuplicateInUIList) {
                        _showErrorDialog(
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในกลุ่มนี้แล้ว',
                        );
                        return;
                      }

                      bool isDuplicateInDB;
                      if (_isHistoryMode) {
                        isDuplicateInDB = await _dbHelper
                            .itemExistsWithNameInHistory(
                              newItemName,
                              widget.historyId!,
                              excludeItemId:
                                  (currentItemId is int) ? currentItemId : null,
                              excludeGroupId: _promoGroupId,
                            );
                      } else {
                        isDuplicateInDB = await _dbHelper
                            .itemExistsWithNameInTitle(
                              newItemName,
                              widget.listId,
                              excludeItemId:
                                  (currentItemId is int) ? currentItemId : null,
                              excludeGroupId: _promoGroupId,
                            );
                      }

                      if (isDuplicateInDB) {
                        if (!mounted) return;
                        _showErrorDialog(
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในรายการนี้แล้ว (ในกลุ่มอื่น หรือเป็นสินค้าปกติ)',
                        );
                        return;
                      }

                      final itemData = {
                        'item_id':
                            currentItemId ?? 'temp_${Random().nextInt(99999)}',
                        'barcode': _barcodeController.text.trim(),
                        'name': _nameController.text.trim(),
                        'price':
                            double.tryParse(_priceController.text.trim()) ??
                            0.0,
                        'quantity':
                            int.tryParse(_quantityController.text.trim()) ?? 1,
                      };
                      Navigator.of(dialogContext).pop(itemData);
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );

    if (resultData != null) {//แมปสินค้า
      setState(() {
        if (isEditingItem) {
          int index = _itemsInGroup.indexWhere(
            (item) => item['item_id'] == resultData['item_id'],
          );
          if (index != -1) {
            Map<String, dynamic> updatedItem = Map.from(_itemsInGroup[index]);
            updatedItem['name'] = resultData['name'];
            updatedItem['barcode'] = resultData['barcode'];
            updatedItem['price'] = resultData['price'];
            updatedItem['quantity'] = resultData['quantity'];

            _itemsInGroup[index] = updatedItem;
          }
        } else {
          _itemsInGroup.add({
            ...resultData,
            'title_Id': widget.listId,
            'history_id': widget.historyId,
            'promotion': 1,
            'promo_group_id': _promoGroupId,
            'promo_group_name': _groupNameController.text.trim(),
            'promo_type': _selectedPromoType,
          });
        }
        _hasChanges = true; //เปลี่ยนแปลง
      });
    }
  }

  //ไม่มีบาร์โค้ด
  Future<void> _showNoBarcodeDialog({Map<String, dynamic>? itemToEdit}) async {
    final _dialogFormKey = GlobalKey<FormState>();
    final _nameController = TextEditingController();
    final _priceController = TextEditingController();
    final _quantityController = TextEditingController(text: '1');
    final _speechMain = SpeechWrapper();
    bool _isListening = false;
    bool isEditingItem = itemToEdit != null;

    if (isEditingItem) {
      _nameController.text = itemToEdit['name'] ?? '';
      _priceController.text = (itemToEdit['price'] ?? 0.0).toString();
      _quantityController.text = (itemToEdit['quantity'] ?? 1).toString();
    }

    final Map<String, dynamic>?
    resultData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> _handleListenDialog() async {
              if (_isListening) {
                await _speechMain.stopListening(
                  onListeningStatusChange:
                      () => setDialogState(() => _isListening = false),
                );
              } else {
                if (!_speechMain.isInitialized) {
                  await _speechMain.initializeIfNeeded(
                    onListeningStatusChange: () {
                      setDialogState(
                        () => _isListening = _speechMain.isListening,
                      );
                    },
                  );
                }
                await _speechMain.startListening(
                  onListeningStatusChange:
                      () => setDialogState(() => _isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      _nameController.text = parsedResult['name'] ?? '';
                      _priceController.text = parsedResult['price'] ?? '';
                      _quantityController.text =
                          parsedResult['quantity'] ?? '1';
                    });
                  },
                );
              }
            }

            return AlertDialog(
              backgroundColor: const Color.fromARGB(255, 248, 248, 248),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Center(
                child: Text(
                  isEditingItem ? 'แก้ไขข้อมูลสินค้า' : 'ข้อมูลสินค้า',
                  style: GoogleFonts.kanit(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: _dialogFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          label: RichText(
                            text: TextSpan(
                              text: 'ชื่อสินค้า',
                              style: DefaultTextStyle.of(
                                context,
                              ).style.copyWith(
                                fontSize: 18,
                                color: Colors.black54,
                              ),
                              children: const <TextSpan>[
                                TextSpan(
                                  text: '*',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '*กรุณากรอกชื่อสินค้า';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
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
                              decoration: const InputDecoration(
                                labelText: 'จำนวน',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF322F35),
                                borderRadius: BorderRadius.circular(4),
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
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          '1. ชื่อสินค้า + ราคา + จำนวน\n2. ชื่อสินค้า + จำนวน + ราคา',
                                      style: GoogleFonts.kanit(
                                        color: Colors.white70,
                                        fontSize: 13,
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
                                  onPressed: _handleListenDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        _isListening
                                            ? const Color.fromARGB(
                                              255,
                                              150,
                                              150,
                                              150,
                                            )
                                            : Colors.red,
                                    foregroundColor: Colors.white,
                                    shape: const CircleBorder(),
                                    padding: const EdgeInsets.all(20),
                                  ),
                                  child: Icon(
                                    _isListening ? Icons.stop : Icons.mic,
                                    size: 30,
                                  ),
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
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(
                    'ยกเลิก',
                    style: GoogleFonts.kanit(
                      color: Colors.red,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    'บันทึก',
                    style: GoogleFonts.kanit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () async {
                    if (_dialogFormKey.currentState!.validate()) {
                      final newItemName = _nameController.text.trim();
                      final dynamic currentItemId = itemToEdit?['item_id'];
                      final bool _isHistoryMode = widget.historyId != null;
                      bool isDuplicateInUIList = _itemsInGroup.any((item) {
                        if (isEditingItem && currentItemId != null) {
                          return item['item_id'] != currentItemId &&
                              item['name'] == newItemName;
                        }
                        return item['name'] == newItemName;
                      });

                      if (isDuplicateInUIList) {
                        _showErrorDialog(//ชื่อสินค้าซํ้า
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในกลุ่มนี้แล้ว',
                        );
                        return;
                      }

                      bool isDuplicateInDB;
                      if (_isHistoryMode) {
                        isDuplicateInDB = await _dbHelper
                            .itemExistsWithNameInHistory(
                              newItemName,
                              widget.historyId!,
                              excludeItemId:
                                  (currentItemId is int) ? currentItemId : null,
                              excludeGroupId: _promoGroupId,
                            );
                      } else {
                        isDuplicateInDB = await _dbHelper
                            .itemExistsWithNameInTitle(
                              newItemName,
                              widget.listId,
                              excludeItemId:
                                  (currentItemId is int) ? currentItemId : null,
                              excludeGroupId: _promoGroupId,
                            );
                      }

                      if (isDuplicateInDB) {
                        if (!mounted) return;
                        _showErrorDialog(//ชื่อในกลุ่มซํ้าในmain
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในรายการสินค้านี้แล้ว (หน้าหลัก หรือในกลุ่มสินค้าอื่น)',
                        );
                        return;
                      }

                      final itemData = {
                        'item_id':
                            currentItemId ?? 'temp_${Random().nextInt(99999)}',
                        'barcode': '', // ไม่มีบาร์โค้ด
                        'name': _nameController.text.trim(),
                        'price':
                            double.tryParse(_priceController.text.trim()) ??
                            0.0,
                        'quantity':
                            int.tryParse(_quantityController.text.trim()) ?? 1,
                      };
                      Navigator.of(dialogContext).pop(itemData);
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );

    if (resultData != null) {
      setState(() {
        if (isEditingItem) {
          int index = _itemsInGroup.indexWhere(
            (item) => item['item_id'] == resultData['item_id'],
          );
          if (index != -1) {
            Map<String, dynamic> updatedItem = Map.from(_itemsInGroup[index]);
            updatedItem['name'] = resultData['name'];
            updatedItem['barcode'] = resultData['barcode'];
            updatedItem['price'] = resultData['price'];
            updatedItem['quantity'] = resultData['quantity'];

            _itemsInGroup[index] = updatedItem;
          }
        } else {
          _itemsInGroup.add({
            ...resultData,
            'title_Id': widget.listId,
            'history_id': widget.historyId,
            'promotion': 1,
            'promo_group_id': _promoGroupId,
            'promo_group_name': _groupNameController.text.trim(),
            'promo_type': _selectedPromoType,
          });
        }
        _hasChanges = true;
      });
    }
  }

  Future<bool> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return false;
    }
    if (_selectedPromoType == null) {
      if (mounted) {
        _showErrorDialog(context, 'ข้อมูลไม่ครบ', 'กรุณาเลือกประเภทโปรโมชัน');
      }
      return false;
    }
    if (_itemsInGroup.isEmpty) {
      if (mounted) {
        _showErrorDialog(
          context,
          'ข้อมูลไม่ครบ',
          'กรุณาเพิ่มสินค้าอย่างน้อย 1 รายการในกลุ่มนี้',
        );
      }
      return false;
    }

    final groupName = _groupNameController.text.trim();

    try {
      bool isDuplicate;
      if (_isHistoryMode) {
        isDuplicate = await _dbHelper.checkDuplicatePromoGroupNameInHistory(
          groupName,
          widget.historyId!,
          _promoGroupId,
        );
      } else {
        isDuplicate = await _dbHelper.checkDuplicatePromoGroupName(
          groupName,
          widget.listId,
          _promoGroupId,
        );
      }

      if (isDuplicate) {
        if (!mounted) return false;
        _showErrorDialog(
          context,
          'ชื่อกลุ่มสินค้าซ้ำ',
          'มีกลุ่มสินค้า "$groupName" อยู่ในรายการนี้แล้ว',
        );
        return false;
      }
    } catch (e) {
      if (!mounted) return false;
      print("Error checking duplicate: ${e.toString()}");
      _showErrorDialog(
        context,
        'เกิดข้อผิดพลาด',
        'ไม่สามารถตรวจสอบชื่อกลุ่มสินค้าซ้ำได้: ${e.toString()}',
      );
      return false;
    }

    try {
      await _dbHelper.createOrUpdatePromotionGroup(
        groupId: _promoGroupId,
        listId: widget.listId,
        name: groupName,
        type: _selectedPromoType!,
      );

      for (var i = 0; i < _itemsInGroup.length; i++) {
        _itemsInGroup[i]['promo_group_name'] = groupName;
        _itemsInGroup[i]['promo_type'] = _selectedPromoType;
      }

      await _dbHelper.savePromoItems(
        _itemsInGroup,
        _promoGroupId,
        groupName, // ส่งชื่อกลุ่มที่อัปเดตแล้ว
        _selectedPromoType!, // ส่งประเภทที่อัปเดตแล้ว
        widget.listId,
        widget.historyId,
      );

      setState(() {
        _hasChanges = false;
      });

      if (mounted) {
        /*ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('บันทึกกลุ่มสินค้าโปรโมชันแล้ว', style: GoogleFonts.kanit()),
            backgroundColor: Colors.green,
          ),
        );*/
      }
      return true;
    } catch (e) {
      print("Error in _saveChanges: ${e.toString()}");
      if (mounted) {
        /* ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('เกิดข้อผิดพลาดในการบันทึกกลุ่ม: ${e.toString()}')),
        );*/
      }
      return false;
    }
  }

  Future<bool> _handleWillPop() async {
    if (!_hasChanges) {
      return true;
    }

    final result = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Center(
              child: Text(
                'ยังไม่ได้บันทึก',
                style: GoogleFonts.kanit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: Text(
              'คุณต้องการบันทึกการเปลี่ยนแปลงหรือไม่?',
              style: GoogleFonts.kanit(fontSize: 16),
            ),
            actions: [
              TextButton(
                child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
                onPressed: () => Navigator.of(dialogContext).pop('dont_save'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'บันทึก',
                  style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                ),
                onPressed: () async {
                  bool saveSuccess = await _saveChanges();
                  if (saveSuccess) {
                    if (mounted)
                      Navigator.of(dialogContext).pop('save_and_exit');
                  }
                },
              ),
            ],
          ),
    );

    if (result == 'save_and_exit') {
      if (mounted) Navigator.of(context).pop(true);
    }

    if (result == 'dont_save') {
      if (mounted) Navigator.of(context).pop(false);
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _handleWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditing ? 'แก้ไขกลุ่มสินค้า' : 'สร้างกลุ่มสินค้าใหม่',
            style: GoogleFonts.kanit(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(
                right: 10.0,
                top: 8.0,
                bottom: 8.0,
              ),
              child: ElevatedButton(
                onPressed: () async {
                  bool success = await _saveChanges();
                  if (success && mounted) {
                    Navigator.of(context).pop(true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'บันทึก',
                  style: GoogleFonts.kanit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _groupNameController,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อกลุ่มสินค้า',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'กรุณากรอกชื่อกลุ่มสินค้า';
                        }
                        return null;
                      },
                      onChanged: (_) {
                        _validateGroupName();
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedPromoType,
                      hint: Text(
                        'ประเภทโปรโมชัน',
                        style: GoogleFonts.kanit(color: Colors.grey[600]),
                      ),
                      items:
                          _promoTypes.map((String type) {
                            return DropdownMenuItem<String>(
                              value: type,
                              child: Text(type, style: GoogleFonts.kanit()),
                            );
                          }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedPromoType = newValue;
                            _hasChanges = true; //การเปลี่ยนแปลง
                          });
                          _updateInputLockState();
                        }
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'กรุณาเลือกประเภทโปรโมชัน';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'โปรโมชัน',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Center(
                  child: Text(
                    'สินค้าในกลุ่ม (${_itemsInGroup.length} รายการ)',
                    style: GoogleFonts.kanit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              Expanded(
                child:
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _itemsInGroup.isEmpty
                        ? Center(
                          child: Text(
                            'ยังไม่มีสินค้าในกลุ่มนี้\nกดปุ่ม + เพื่อเพิ่มสินค้า',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.kanit(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        )
                        : ListView.builder(
                          padding: const EdgeInsets.all(8.0),
                          itemCount: _itemsInGroup.length,
                          itemBuilder: (context, index) {
                            final item = _itemsInGroup[index];
                            final String name = item['name'] ?? 'ไม่มีชื่อ';
                            final String quantity =
                                (item['quantity'] ?? 1).toString();
                            final String price = (item['price'] ?? 0.0)
                                .toStringAsFixed(2);

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                                vertical: 4.0,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.only(
                                  left: 16.0,
                                  right: 8.0,
                                ),
                                title: Text(
                                  name,
                                  style: GoogleFonts.kanit(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  'x$quantity @$price',
                                  style: GoogleFonts.kanit(),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blueGrey,
                                      ),
                                      onPressed: () {
                                        if (item['barcode'] != null &&
                                            item['barcode'].isNotEmpty) {
                                          _showAddItemDialog(itemToEdit: item);
                                        } else {
                                          _showNoBarcodeDialog(
                                            itemToEdit: item,
                                          );
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () {
                                        _deleteItem(item['item_id'], name);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
              ),
            ],
          ),
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 60.0),
          child: SpeedDial(
            icon: Icons.add,
            activeIcon: Icons.close,
            backgroundColor: const Color(0xFF65558F),
            foregroundColor: Colors.white,
            buttonSize: const Size(56.0, 56.0),
            overlayColor: Colors.black,
            overlayOpacity: 0.4,
            spacing: 8,
            children: [
              SpeedDialChild(
                child: Image.asset(
                  'assets/images/barcode.png',
                  width: 24,
                  height: 24,
                  color: Colors.white,
                ),
                backgroundColor: const Color(0xFF65558F),
                foregroundColor: Colors.white,
                label: 'สแกนบาร์โค้ด',
                onTap:
                    (_isGroupNameEmpty || _selectedPromoType == null)
                        ? null
                        : _scanAndShowDialog,
              ),
              SpeedDialChild(
                child: Image.asset(
                  'assets/images/nobarcode.png',
                  width: 24,
                  height: 24,
                  color: Colors.white,
                ),
                backgroundColor: const Color(0xFF65558F),
                foregroundColor: Colors.white,
                label: 'ไม่มีบาร์โค้ด',
                onTap:
                    (_isGroupNameEmpty || _selectedPromoType == null)
                        ? null
                        : _showNoBarcodeDialog,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
