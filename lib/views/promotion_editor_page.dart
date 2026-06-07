import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:listmate/config/app_config.dart';
import 'package:listmate/models/promotion_condition_draft.dart';
import 'package:listmate/services/promotion_voice_parser_service.dart';
import 'package:listmate/widget/voice.dart';
import 'package:listmate/widget/promotion__fields_section.dart';
import 'package:listmate/view_models/promotion_editor_view_model.dart';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' hide log;
import 'package:listmate/views/barcode_scanner_page.dart';
import 'package:listmate/repositories/item_repository.dart';
import 'package:listmate/theme/listmate_palette.dart';
import 'package:listmate/services/promotion_search_service.dart';
import 'package:listmate/services/promotion_image_parser_service.dart';

class PromotionEditorPage extends StatefulWidget {
  final int listId;
  final String listName;
  final bool isEditing;
  final String? editPromotionId;
  final String? editPromotionName;
  final String? editPromotionType;
  final int? itemIdToAutoEdit;
  final int? historyId;
  final Map<String, dynamic>? initialDraftItem;

  const PromotionEditorPage({
    super.key,
    required this.listId,
    required this.listName,
    this.isEditing = false,
    this.editPromotionId,
    this.editPromotionName,
    this.editPromotionType,
    this.historyId,
    this.itemIdToAutoEdit,
    this.initialDraftItem,
  });

  @override
  State<PromotionEditorPage> createState() =>
      _PromotionEditorPageState();
}

class _PromotionEditorPageState extends State<PromotionEditorPage> {
  final PromotionEditorViewModel _viewModel =
      PromotionEditorViewModel();
  final ItemRepository _itemRepository = ItemRepository();
  final _formKey = GlobalKey<FormState>();
  final SpeechWrapper _promoSpeech = SpeechWrapper();
  final SpeechWrapper _promotionNameSpeech = SpeechWrapper();
  bool _isListeningPromoFields = false;
  bool _isPromoDetailCollapsed = false;
  bool _isListeningPromotionName = false;

  late TextEditingController _promotionNameController;
  late TextEditingController _promoDiscountController;
  late TextEditingController _promoBuyController;
  late TextEditingController _promoFreeController;
  late TextEditingController _promoConditionController;
  late TextEditingController _promoMaxCapController;
  late TextEditingController _stepUpController;
  String? _selectedDiscountUnit = '%';
  String? _selectedConditionUnit = 'ชิ้น';
  bool _useSearchMode = true;
  late TextEditingController _searchModeController;
  List<ParsedPromoResult> _searchResults = [];
  bool _settingSearchModeText = false;
  final SpeechWrapper _searchModeSpeech = SpeechWrapper();
  bool _isListeningSearchMode = false;

  List<Map<String, dynamic>> get _itemsInPromotion => _viewModel.itemsInPromotion;
  bool get _hasChanges => _viewModel.hasChanges;
  set _hasChanges(bool value) => _viewModel.hasChanges = value;
  bool get _isInputUnlocked => _viewModel.isInputUnlocked;
  String get _promotionId => _viewModel.promotionId;
  int? get _selectedPromoTypeId => _viewModel.selectedPromoTypeId;
  int? get _selectedCatalogPromoId => _viewModel.selectedCatalogPromoId;
  List<Map<String, dynamic>> get _promotionTypes => _viewModel.promotionTypes;
  List<Map<String, dynamic>> get _availablePromotions =>
      _viewModel.availablePromotions;
  bool get _isLoading => _viewModel.isLoading;
  bool get _isBillLevelPromo =>
      _selectedCatalogPromoId == 4001 ||
      _selectedCatalogPromoId == 4002 ||
      _selectedCatalogPromoId == 4003 ||
      _selectedCatalogPromoId == 4004;
  bool get _isSpecialSetPromo => _selectedCatalogPromoId == 2005;
  bool get _isDiscountSetPromo => _selectedCatalogPromoId == 1005;
  bool get _isFreeGiftSetPromo =>
      _selectedCatalogPromoId == 3004 || _selectedCatalogPromoId == 3005;
  bool get _isAnySetPromo => _isSpecialSetPromo || _isDiscountSetPromo || _isFreeGiftSetPromo;
  bool _didHydrateConditionFromDb = false;
  bool _didAttemptSave = false;
  final Map<dynamic, int> _setRequiredQtyByItemId = {};
  final Map<dynamic, String> _setItemRoleByItemId = {};

  @override
  void initState() {
    super.initState();
    _viewModel.initialize(
      isEditing: widget.isEditing,
      editPromotionId: widget.editPromotionId,
      editPromotionType: widget.editPromotionType,
      historyId: widget.historyId,
      itemIdToAutoEdit: widget.itemIdToAutoEdit,
    );
    _promotionNameController = TextEditingController();
    _promoDiscountController = TextEditingController();
    _promoBuyController = TextEditingController();
    _promoFreeController = TextEditingController();
    _promoConditionController = TextEditingController();
    _promoMaxCapController = TextEditingController();
    _stepUpController = TextEditingController();
    _searchModeController = TextEditingController();
    _searchModeController.addListener(_onSearchModeTextChanged);
    _promotionNameController.addListener(_validatePromotionName);

    if (widget.isEditing && widget.editPromotionId != null) {
      _promotionNameController.text = widget.editPromotionName ?? '';
      _loadItemsFromDB();
    }

    _validatePromotionName();
    _updateInputLockState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _hasChanges = false;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _viewModel.loadPromotionCatalog(
        promotionIdIfEditing: widget.isEditing && widget.editPromotionId != null
            ? widget.editPromotionId
            : null,
        initialTypeName: widget.editPromotionType,
      );
      _hydrateConditionFieldsFromExistingPromotion();
      if (widget.isEditing && _selectedCatalogPromoId != null && _useSearchMode) {
        final label = _viewModel.existingDisplayName;
        if (label.isNotEmpty) {
          _settingSearchModeText = true;
          _searchModeController.text = label;
          _settingSearchModeText = false;
        }
      }
      if (mounted) setState(() {});
    });
  }

  void _validatePromotionName() {
    setState(() {
      _viewModel.updatePromotionNameState(_promotionNameController.text);
    });
  }

  Future<void> _loadItemsFromDB() async {
    setState(() => _viewModel.isLoading = true);
    await _viewModel.loadItemsFromDb(
      listId: widget.listId,
      historyId: widget.historyId,
    );

    final initialDraftItem = widget.initialDraftItem;
    if (initialDraftItem != null) {
      final draftItemId = initialDraftItem['item_id'];
      final alreadyInPromotion = _viewModel.itemsInPromotion.any(
        (item) => item['item_id'] == draftItemId,
      );
      if (!alreadyInPromotion) {
        _viewModel.upsertItem(
          resultData: initialDraftItem,
          isEditingItem: false,
          listId: widget.listId,
          historyId: widget.historyId,
          promotionName: _promotionNameController.text.trim(),
        );
      }
    }

    if (mounted) {
      _syncSetRequiredQtyWithItems();
      _tryHydrateSetPromoFromExistingCondition();
      setState(() {});

      final itemToEdit = _viewModel.consumeAutoEditItem();
      if (itemToEdit != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showAddItemDialog(itemToEdit: itemToEdit);
          }
        });
      }
    }
  }

  void _updateInputLockState() {
    setState(() => _viewModel.updateInputLockState());
  }

  Future<void> _handleSearchModeImagePressed() async {
    debugPrint('=== image pressed ===');
    final choice = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text('ถ่ายภาพ', style: GoogleFonts.kanit()),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text('เลือกจากแกลเลอรี', style: GoogleFonts.kanit()),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final picker = ImagePicker();
    XFile? file;
    try {
      file = await picker.pickImage(source: choice);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เปิดกล้องไม่ได้: $e', style: GoogleFonts.kanit())),
        );
      }
      return;
    }
    if (file == null || !mounted) return;

    final apiKey = AppConfig.geminiApiKey;
    if (apiKey.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ยังไม่ได้ตั้งค่า GEMINI_API_KEY', style: GoogleFonts.kanit())),
        );
      }
      return;
    }

    try {
      setState(() => _viewModel.isLoading = true);
      final bytes = await file.readAsBytes();
      final mimeType = file.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      final results = await PromotionImageParserService().scanImage(
        imageBytes: bytes,
        mimeType: mimeType,
        apiKey: apiKey,
      );
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searchModeController.text = '';
      });
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ไม่พบโปรโมชันในภาพ', style: GoogleFonts.kanit())),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e', style: GoogleFonts.kanit())),
        );
      }
    } finally {
      if (mounted) setState(() => _viewModel.isLoading = false);
    }
  }

  Future<void> _handleSearchModeMicPressed() async {
    if (_isListeningSearchMode) {
      await _searchModeSpeech.stopListening(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningSearchMode = false);
        },
      );
      return;
    }

    if (!_searchModeSpeech.isInitialized) {
      await _searchModeSpeech.initializeIfNeeded(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningSearchMode = _searchModeSpeech.isListening);
        },
      );
    }

    await _searchModeSpeech.startListening(
      onListeningStatusChange: () {
        if (!mounted) return;
        setState(() => _isListeningSearchMode = _searchModeSpeech.isListening);
      },
      onRawText: (text) {
        if (!mounted) return;
        _searchModeController.text = text;
        _searchModeController.selection = TextSelection.collapsed(offset: text.length);
      },
      onResult: (parsedResult) {},
    );
  }

  void _onSearchModeTextChanged() {
    if (_settingSearchModeText) return;
    final results = PromotionSearchService.parse(_searchModeController.text);
    setState(() {
      _searchResults = results;
      if (_viewModel.selectedCatalogPromoId != null) {
        _viewModel.clearCatalogPromoDirect();
        _promoDiscountController.clear();
        _promoConditionController.clear();
        _promoMaxCapController.clear();
        _stepUpController.clear();
        _promoBuyController.clear();
        _promoFreeController.clear();
      }
    });
  }

  void _selectPromoFromSearch(ParsedPromoResult result) {
    _settingSearchModeText = true;
    setState(() {
      _searchModeController.text = result.displayLabel;
      _searchModeController.selection = TextSelection.collapsed(
        offset: result.displayLabel.length,
      );
      _searchResults = [];
      _viewModel.setCatalogPromoDirect(result.promoTypeId, result.promoId);

      final parts = result.conditionValue.split('|');
      String p(int i) => parts.length > i ? parts[i] : '';

      switch (result.promoId) {
        case 1001:
          final legacy = result.conditionValue.split(':');
          _promoDiscountController.text = legacy[0];
          _selectedDiscountUnit = legacy.length > 1 && legacy[1] == 'bath' ? 'บาท' : '%';
          break;
        case 2001:
          _promoDiscountController.text = result.conditionValue;
          break;
        case 1002:
          _promoConditionController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedDiscountUnit = p(2) == 'bath' ? 'บาท' : '%';
          _selectedConditionUnit = p(3) == 'bath' ? 'บาท' : 'ชิ้น';
          break;
        case 1004:
          _stepUpController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedDiscountUnit = p(2) == 'bath' ? 'บาท' : '%';
          break;
        case 2002:
          _stepUpController.text = p(0);
          _promoDiscountController.text = p(1);
          break;
        case 2003:
          _promoConditionController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedConditionUnit = p(2) == 'bath' ? 'บาท' : 'ชิ้น';
          break;
        case 2005:
          _promoDiscountController.text = parts.length >= 2 ? p(1) : result.conditionValue;
          break;
        case 3001:
          break;
        case 3002:
          _promoBuyController.text = p(0);
          _promoFreeController.text = p(1);
          break;
        case 3003:
          _promoConditionController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedConditionUnit = 'บาท';
          break;
        case 4001:
          _promoDiscountController.text = result.conditionValue;
          break;
        case 4002:
          _promoDiscountController.text = result.conditionValue;
          break;
        case 4003:
          _promoConditionController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedDiscountUnit = p(2) == 'pct' ? '%' : 'บาท';
          _selectedConditionUnit = 'บาท';
          break;
        case 4004:
          _promoConditionController.text = p(0);
          _promoDiscountController.text = p(1);
          _selectedDiscountUnit = p(2) == 'pct' ? '%' : 'บาท';
          _selectedConditionUnit = 'ชิ้น';
          break;
      }
    });
    _settingSearchModeText = false;
  }

  void _showRequiredDetailsValidation() {
    setState(() {
      _didAttemptSave = true;
      _isPromoDetailCollapsed = false;
    });
    _formKey.currentState?.validate();
  }




  int _promotionFlag(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    if (raw is bool) return raw ? 1 : 0;
    return 0;
  }

  bool _isExistingItemEligibleForPromotion(Map<String, dynamic> item) {
    final promo = _promotionFlag(item['promotion']);
    final mappedPromotionId = (item['promotion_id'] ?? '').toString();
    return promo == 0 ||
        mappedPromotionId.isEmpty ||
        mappedPromotionId == _promotionId;
  }

  Future<void> _scanExistingItemAndAddToPromotion() async {
    final String? barcode = await BarcodeScannerPage.scan(context);
    if (barcode == null || barcode.isEmpty || barcode == '-1') return;
    if (!mounted) return;

    final trimmed = barcode.trim();
    final Map<String, dynamic>? item = await _viewModel.findItemByBarcode(
      barcode: trimmed,
      listId: widget.listId,
      historyId: widget.historyId,
    );
    if (!mounted) return;

    if (item == null) {
      _showErrorDialog(
        context,
        'ไม่พบสินค้า',
        'ไม่พบบาร์โค้ด "$trimmed" ในรายการสินค้านี้',
      );
      return;
    }

    final dynamic itemId = item['item_id'];
    if (_itemsInPromotion.any((i) => i['item_id'] == itemId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'สินค้านี้อยู่ในโปรโมชันนี้แล้ว',
            style: GoogleFonts.kanit(),
          ),
        ),
      );
      return;
    }

    final String name = (item['name'] ?? '').toString().trim();
    if (name.isNotEmpty && _viewModel.isDuplicateInPromotion(name)) {
      _showErrorDialog(
        context,
        'ชื่อสินค้าซ้ำ',
        'มีสินค้าชื่อ "$name" อยู่ในโปรโมชันนี้แล้ว',
      );
      return;
    }

    if (!_isExistingItemEligibleForPromotion(item)) {
      _showErrorDialog(
        context,
        'เพิ่มไม่ได้',
        'สินค้านี้อยู่ในโปรโมชันอื่นแล้ว\nกรุณานำออกจากโปรโมชันนั้นก่อน',
      );
      return;
    }

    setState(() {
      _viewModel.upsertItem(
        resultData: Map<String, dynamic>.from(item),
        isEditingItem: false,
        listId: widget.listId,
        historyId: widget.historyId,
        promotionName: _promotionNameController.text.trim(),
      );
      _syncSetRequiredQtyWithItems();
    });
  }

  void _hydrateConditionFieldsFromExistingPromotion() {
    if (!widget.isEditing) return;
    if (_didHydrateConditionFromDb) return;
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return;
    if (promoId == 2005 || promoId == 1005 || promoId == 3004 || promoId == 3005) {
      _tryHydrateSetPromoFromExistingCondition();
      _didHydrateConditionFromDb = true;
      return;
    }
    final draft = _viewModel.decodeExistingConditionDraft(promoId: promoId);
    if (draft == null) return;

    void assignIfPresent(TextEditingController controller, String? value) {
      if (value != null) {
        controller.text = value;
      }
    }

    assignIfPresent(_promoDiscountController, draft.discount);
    assignIfPresent(_promoConditionController, draft.condition);
    assignIfPresent(_promoMaxCapController, draft.maxCap);
    assignIfPresent(_promoBuyController, draft.buy);
    assignIfPresent(_promoFreeController, draft.free);
    assignIfPresent(_stepUpController, draft.stepUp);

    if (draft.discountUnit != null) {
      _selectedDiscountUnit = draft.discountUnit;
    }
    if (draft.conditionUnit != null) {
      _selectedConditionUnit = draft.conditionUnit;
    }
    _didHydrateConditionFromDb = true;
  }

  void _syncSetRequiredQtyWithItems() {
    final activeIds = <dynamic>{};
    for (final item in _itemsInPromotion) {
      final itemId = item['item_id'];
      activeIds.add(itemId);
      _setRequiredQtyByItemId.putIfAbsent(itemId, () => 1);
      _setItemRoleByItemId.putIfAbsent(itemId, () => 'buy');
    }
    _setRequiredQtyByItemId.removeWhere((key, _) => !activeIds.contains(key));
    _setItemRoleByItemId.removeWhere((key, _) => !activeIds.contains(key));
  }

  void _toggleItemRole(dynamic itemId) {
    setState(() {
      final current = _setItemRoleByItemId[itemId] ?? 'buy';
      _setItemRoleByItemId[itemId] = current == 'buy' ? 'free' : 'buy';
    });
  }

  int _safeSetRequiredQtyForItem(Map<String, dynamic> item) {
    final value = _setRequiredQtyByItemId[item['item_id']];
    if (value == null || value <= 0) return 1;
    return value;
  }

  Map<String, int> _parseFreeGiftMapFromConditionRaw(String raw, String key) {
    final text = raw.trim();
    if (text.isEmpty) return const {};
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return const {};
      final mapRaw = decoded[key];
      if (mapRaw is! Map) return const {};
      final result = <String, int>{};
      mapRaw.forEach((k, v) {
        final name = k.toString().trim();
        final qty = v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');
        if (name.isNotEmpty && qty != null && qty > 0) result[name] = qty;
      });
      return result;
    } catch (_) {
      return const {};
    }
  }

  double? _parseDiscountValueFromSetDiscountConditionRaw(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        final dynamic dvRaw = decoded['discountValue'];
        if (dvRaw is num && dvRaw > 0) return dvRaw.toDouble();
        if (dvRaw is String) {
          final parsed = double.tryParse(dvRaw.trim());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
    } catch (_) {}
    final parts = text.split('|');
    if (parts.isNotEmpty) {
      final v = double.tryParse(parts[0].trim());
      if (v != null && v > 0) return v;
    }
    return null;
  }

  String? _parseDiscountUnitFromSetDiscountConditionRaw(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        final unit = (decoded['discountUnit'] as String?)?.trim();
        if (unit == 'pct') return '%';
        if (unit == 'bath') return 'บาท';
      }
    } catch (_) {}
    final parts = text.split('|');
    if (parts.length >= 2) {
      final unit = parts[1].trim();
      if (unit == 'pct') return '%';
      if (unit == 'bath') return 'บาท';
    }
    return null;
  }

  double? _parseSetPriceFromConditionRaw(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        final dynamic setPriceRaw = decoded['setPrice'];
        if (setPriceRaw is num && setPriceRaw > 0) {
          return setPriceRaw.toDouble();
        }
        if (setPriceRaw is String) {
          final parsed = double.tryParse(setPriceRaw.trim());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
    } catch (_) {
      // รองรับฟอร์แมตเก่าที่ไม่ใช่ JSON
    }

    final legacyValueRaw = text.split(':').first.trim();
    final legacyValue = double.tryParse(legacyValueRaw);
    if (legacyValue != null && legacyValue > 0) return legacyValue;
    return null;
  }

  Map<String, int> _parseSetRequirementsByNameFromConditionRaw(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const <String, int>{};
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) return const <String, int>{};
      final reqRaw = decoded['requirements'];
      if (reqRaw is! Map) return const <String, int>{};

      final result = <String, int>{};
      reqRaw.forEach((key, value) {
        final name = key.toString().trim();
        if (name.isEmpty) return;
        final qty = value is num
            ? value.toInt()
            : int.tryParse(value.toString().trim());
        if (qty != null && qty > 0) {
          result[name] = qty;
        }
      });
      return result;
    } catch (_) {
      return const <String, int>{};
    }
  }

  void _tryHydrateSetPromoFromExistingCondition() {
    final promoId = _selectedCatalogPromoId;
    if (promoId != 2005 && promoId != 1005 && promoId != 3004 && promoId != 3005) return;
    final raw = _viewModel.existingConditionValue.trim();
    if (raw.isEmpty) return;

    if (promoId == 2005) {
      final parsedPrice = _parseSetPriceFromConditionRaw(raw);
      if (parsedPrice != null && _promoDiscountController.text.trim().isEmpty) {
        _promoDiscountController.text = parsedPrice.toString();
      }
    } else {
      final parsedDiscount = _parseDiscountValueFromSetDiscountConditionRaw(raw);
      if (parsedDiscount != null && _promoDiscountController.text.trim().isEmpty) {
        _promoDiscountController.text = parsedDiscount.toString();
      }
      final parsedUnit = _parseDiscountUnitFromSetDiscountConditionRaw(raw);
      if (parsedUnit != null) {
        _selectedDiscountUnit = parsedUnit;
      }
    }

    if (promoId == 3004) {
      final buyReq = _parseFreeGiftMapFromConditionRaw(raw, 'buyRequirements');
      final freeItems = _parseFreeGiftMapFromConditionRaw(raw, 'freeItems');
      for (final item in _itemsInPromotion) {
        final name = (item['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final itemId = item['item_id'];
        if (freeItems.containsKey(name)) {
          _setItemRoleByItemId[itemId] = 'free';
          final qty = freeItems[name];
          if (qty != null && qty > 0) _setRequiredQtyByItemId[itemId] = qty;
        } else if (buyReq.containsKey(name)) {
          _setItemRoleByItemId[itemId] = 'buy';
          final qty = buyReq[name];
          if (qty != null && qty > 0) _setRequiredQtyByItemId[itemId] = qty;
        }
      }
      return;
    }

    if (promoId == 3005) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final threshold = decoded['spendThreshold'];
          if (threshold != null && _promoConditionController.text.trim().isEmpty) {
            _promoConditionController.text = threshold.toString();
          }
          final freeRaw = decoded['freeItems'];
          if (freeRaw is Map) {
            for (final item in _itemsInPromotion) {
              final name = (item['name'] ?? '').toString().trim();
              if (name.isEmpty) continue;
              final itemId = item['item_id'];
              if (freeRaw.containsKey(name)) {
                _setItemRoleByItemId[itemId] = 'free';
                final qty = freeRaw[name];
                if (qty is num && qty.toInt() > 0) _setRequiredQtyByItemId[itemId] = qty.toInt();
              }
            }
          }
        }
      } catch (_) {}
      return;
    }

    final requirementsByName = _parseSetRequirementsByNameFromConditionRaw(raw);
    if (requirementsByName.isEmpty) return;

    for (final item in _itemsInPromotion) {
      final name = (item['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      final req = requirementsByName[name];
      if (req != null && req > 0) {
        _setRequiredQtyByItemId[item['item_id']] = req;
      }
    }
  }

  String _normalizePromoVoiceText(String text) {
    return PromotionVoiceParserService.normalizePromoVoiceText(text);
  }

  Map<String, String>? _extractVoiceInputByPromo(
    int promoId,
    String normalizedText,
  ) {
    return PromotionVoiceParserService.extractVoiceInputByPromo(
      promoId: promoId,
      normalizedText: normalizedText,
    );
  }

  bool _applySingleFieldVoiceEdit(int promoId, String normalizedText) {
    final updates = PromotionVoiceParserService.extractSingleFieldVoiceEdit(
      promoId: promoId,
      normalizedText: normalizedText,
    );
    if (updates == null) return false;

    setState(() {
      if (updates.containsKey('discount')) {
        _promoDiscountController.text = updates['discount']!;
      }
      if (updates.containsKey('condition')) {
        _promoConditionController.text = updates['condition']!;
      }
      if (updates.containsKey('maxCap')) {
        _promoMaxCapController.text = updates['maxCap']!;
      }
      if (updates.containsKey('buy')) {
        _promoBuyController.text = updates['buy']!;
      }
      if (updates.containsKey('free')) {
        _promoFreeController.text = updates['free']!;
      }
      if (updates.containsKey('stepUp')) {
        _stepUpController.text = updates['stepUp']!;
      }
      if (updates.containsKey('discountUnit')) {
        _selectedDiscountUnit = updates['discountUnit'];
      }
      if (updates.containsKey('conditionUnit')) {
        _selectedConditionUnit = updates['conditionUnit'];
      }
    });

    return true;
  }

  void _clearPromoFieldsForVoiceInput(int promoId) {
    // Voice input should replace current values for the selected promotion.
    _promoDiscountController.clear();
    _promoConditionController.clear();
    _promoMaxCapController.clear();
    _promoBuyController.clear();
    _promoFreeController.clear();
    _stepUpController.clear();

    if (promoId == 4002) {
      _selectedDiscountUnit = '%';
    } else if (promoId == 1002) {
      _selectedDiscountUnit = 'บาท';
    } else if (promoId == 2003 ||
        promoId == 4001 ||
        promoId == 4003 ||
        promoId == 4004 ||
        promoId == 1001 ||
        promoId == 1004 ||
        promoId == 1005) {
      _selectedDiscountUnit = 'บาท';
    }
    if (promoId == 3003) {
      _selectedConditionUnit = 'บาท';
    }
  }

  void _applyPromoSpeechToFields(String speechText) {
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return;

    final normalizedText = _normalizePromoVoiceText(speechText);
    final parsed = _extractVoiceInputByPromo(promoId, normalizedText);
    if (parsed == null) {
      // For free-when-threshold promos, avoid fallback partial parsing
      // otherwise both fields can accidentally get the same number.
      if (promoId == 3003 &&
          (normalizedText.contains('รับฟรี') ||
              normalizedText.contains('รับฟร')) &&
          normalizedText.contains('เมื่อซื้อครบ')) {
        return;
      }
      _applySingleFieldVoiceEdit(promoId, normalizedText);
      return;
    }

    setState(() {
      _clearPromoFieldsForVoiceInput(promoId);
      if (parsed.containsKey('discount')) {
        _promoDiscountController.text = parsed['discount']!;
      }
      if (parsed.containsKey('condition')) {
        _promoConditionController.text = parsed['condition']!;
      }
      if (parsed.containsKey('maxCap')) {
        _promoMaxCapController.text = parsed['maxCap']!;
      }
      if (parsed.containsKey('buy')) {
        _promoBuyController.text = parsed['buy']!;
      }
      if (parsed.containsKey('free')) {
        _promoFreeController.text = parsed['free']!;
      }
      if (parsed.containsKey('stepUp')) {
        _stepUpController.text = parsed['stepUp']!;
      }

      if (parsed.containsKey('discountUnit')) {
        _selectedDiscountUnit = parsed['discountUnit'];
      } else if (normalizedText.contains('เปอร์เซ็นต์') ||
          normalizedText.contains('%')) {
        _selectedDiscountUnit = '%';
      } else if (normalizedText.contains('บาท')) {
        _selectedDiscountUnit = 'บาท';
      }

      if (parsed.containsKey('conditionUnit')) {
        _selectedConditionUnit = parsed['conditionUnit'];
      } else if (normalizedText.contains('ชิ้น')) {
        _selectedConditionUnit = 'ชิ้น';
      } else if (normalizedText.contains('บาท')) {
        _selectedConditionUnit = 'บาท';
      }
    });
  }

  Future<void> _handlePromoFieldMicPressed() async {
    if (_isListeningPromoFields) {
      await _promoSpeech.stopListening(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningPromoFields = false);
        },
      );
      return;
    }

    if (!_promoSpeech.isInitialized) {
      await _promoSpeech.initializeIfNeeded(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningPromoFields = _promoSpeech.isListening);
        },
      );
    }

    await _promoSpeech.startListening(
      onListeningStatusChange: () {
        if (!mounted) return;
        setState(() => _isListeningPromoFields = _promoSpeech.isListening);
      },
      onRawText: _applyPromoSpeechToFields,
      onResult: (parsedResult) {
        if (parsedResult.containsKey('price') &&
            _promoDiscountController.text.trim().isEmpty) {
          setState(() {
            _promoDiscountController.text = parsedResult['price'] ?? '';
          });
        }
      },
    );
  }

  Future<void> _handlePromotionNameMicPressed() async {
    if (_isListeningPromotionName) {
      await _promotionNameSpeech.stopListening(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningPromotionName = false);
        },
      );
      return;
    }

    if (!_promotionNameSpeech.isInitialized) {
      await _promotionNameSpeech.initializeIfNeeded(
        onListeningStatusChange: () {
          if (!mounted) return;
          setState(() => _isListeningPromotionName = _promotionNameSpeech.isListening);
        },
      );
    }

    await _promotionNameSpeech.startListening(
      onListeningStatusChange: () {
        if (!mounted) return;
        setState(() => _isListeningPromotionName = _promotionNameSpeech.isListening);
      },
      onRawText: (text) {
        final promotionName = text.trim();
        if (promotionName.isEmpty) return;
        setState(() {
          _promotionNameController.text = promotionName;
          _promotionNameController.selection = TextSelection.fromPosition(
            TextPosition(offset: _promotionNameController.text.length),
          );
        });
      },
      onResult: (parsedResult) {
        final candidate = (parsedResult['name'] ?? '').trim();
        if (candidate.isEmpty) return;
        setState(() {
          _promotionNameController.text = candidate;
          _promotionNameController.selection = TextSelection.fromPosition(
            TextPosition(offset: _promotionNameController.text.length),
          );
        });
      },
    );
  }

  @override
  void dispose() {
    _promoSpeech.cancelListening(onListeningStatusChange: () {});
    _promotionNameSpeech.cancelListening(onListeningStatusChange: () {});
    _searchModeSpeech.cancelListening(onListeningStatusChange: () {});
    _promotionNameController.removeListener(_validatePromotionName);
    _promotionNameController.dispose();
    _promoDiscountController.dispose();
    _promoBuyController.dispose();
    _promoFreeController.dispose();
    _stepUpController.dispose();
    _searchModeController.dispose();
    _viewModel.dispose();
    _promoConditionController.dispose();
    _promoMaxCapController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({String? labelText, Widget? label, Widget? suffixIcon}) {
    const double r = 10;
    final OutlineInputBorder normal = OutlineInputBorder(
      borderRadius: BorderRadius.circular(r),
      borderSide: const BorderSide(color: ListmatePalette.borderAccent, width: 1),
    );
    return InputDecoration(
      labelText: labelText,
      label: label,
      suffixIcon: suffixIcon,
      labelStyle: TextStyle(color: Colors.grey[500]),
      floatingLabelStyle: const TextStyle(color: ListmatePalette.borderAccent),
      filled: true,
      fillColor: ListmatePalette.surfaceSoft,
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

  void _showErrorDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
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

  void _showPromoTypeInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: ListmatePalette.surfaceSoft,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ประเภทโปรโมชัน',
              style: GoogleFonts.kanit(fontSize: 18, fontWeight: FontWeight.bold, color: ListmatePalette.primaryDark),
            ),
            const SizedBox(height: 12),
            ..._promotionTypes.map((row) {
              final name = row['promo_type_name'] as String;
              final desc = row['description'] as String? ?? '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 7, right: 10),
                      decoration: const BoxDecoration(
                        color: ListmatePalette.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: GoogleFonts.kanit(fontWeight: FontWeight.w600, color: ListmatePalette.primaryDark)),
                          Text(desc, style: GoogleFonts.kanit(fontSize: 13, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showPromoInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: ListmatePalette.surfaceSoft,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'โปรโมชัน',
                style: GoogleFonts.kanit(fontSize: 18, fontWeight: FontWeight.bold, color: ListmatePalette.primaryDark),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: _availablePromotions.map((row) {
                    final name = row['promo_name'] as String? ?? '';
                    final desc = row['description'] as String? ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 7, right: 10),
                            decoration: const BoxDecoration(
                              color: ListmatePalette.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: GoogleFonts.kanit(fontWeight: FontWeight.w600, color: ListmatePalette.primaryDark)),
                                if (desc.isNotEmpty && desc != '-')
                                  Text(desc, style: GoogleFonts.kanit(fontSize: 13, color: Colors.grey[600])),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _removeItemFromPromotion(dynamic itemId, String itemName) async {
    final bool? didConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Center(
          child: Text(
            'นำออกจากโปรโมชัน',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        content: Text(
          'ต้องการนำ "$itemName" ออกจากโปรโมชันนี้ให้กลับเป็นสินค้าปกติ (ไม่มีโปรโมชัน) หรือไม่?',
          style: GoogleFonts.kanit(fontSize: 16),
        ),
        actions: [
          TextButton(
            child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF65558F),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'นำออก',
              style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (didConfirm == true && mounted) {
      setState(() {
        _viewModel.removeItemById(itemId);
        _syncSetRequiredQtyWithItems();
        _hasChanges = true;
      });
    }
  }

  Future<void> _deleteItem(dynamic itemId, String itemName) async {
    final bool? didConfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Center(
          child: Text(
            'ลบสินค้า',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        content: Text(
          'ต้องการลบ "$itemName" ออกจากรายการถาวรหรือไม่?\nการลบนี้ไม่สามารถย้อนกลับได้',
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

    if (didConfirm != true || !mounted) return;

    final int? id = itemId is int
        ? itemId
        : (itemId is num ? itemId.toInt() : int.tryParse(itemId.toString()));
    if (id != null) {
      try {
        await _itemRepository.deleteItem(id);
      } catch (e, st) {
        log('deleteItem failed: $e', stackTrace: st);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('ลบสินค้าไม่สำเร็จ: $e')));
        }
        return;
      }
    }

    setState(() {
      _viewModel.removeItemById(itemId);
      _syncSetRequiredQtyWithItems();
      _hasChanges = true;
    });
  }

  void _updateSetItemQuantity({
    required dynamic itemId,
    required int nextQuantity,
  }) {
    if (nextQuantity <= 0) return;
    setState(() {
      _setRequiredQtyByItemId[itemId] = nextQuantity;
    });
  }

  Widget _buildSetItemRow(Map<String, dynamic> item, {bool showRoleToggle = false}) {
    final name = (item['name'] ?? 'ไม่มีชื่อ').toString();
    final itemId = item['item_id'];
    final quantity = _safeSetRequiredQtyForItem(item);
    final role = _setItemRoleByItemId[itemId] ?? 'buy';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.kanit(fontSize: 16, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showRoleToggle) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => _toggleItemRole(itemId),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: role == 'free' ? Colors.green.shade100 : Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: role == 'free' ? Colors.green : Colors.blue,
                  ),
                ),
                child: Text(
                  role == 'free' ? 'ของแถม' : 'ต้องซื้อ',
                  style: GoogleFonts.kanit(
                    fontSize: 12,
                    color: role == 'free' ? Colors.green.shade800 : Colors.blue.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (_selectedCatalogPromoId != 3005 || role == 'free') ...[
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    splashRadius: 18,
                    icon: const Icon(Icons.remove, size: 18),
                    onPressed: quantity <= 1
                        ? null
                        : () => _updateSetItemQuantity(itemId: itemId, nextQuantity: quantity - 1),
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      quantity.toString(),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.kanit(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    splashRadius: 18,
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () => _updateSetItemQuantity(itemId: itemId, nextQuantity: quantity + 1),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSetItemsSection() {
    final isFreeGift = _isFreeGiftSetPromo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              isFreeGift ? 'สินค้าในโปรโมชัน' : 'สินค้าในเซต',
              style: GoogleFonts.kanit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
          if (isFreeGift)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Center(
                child: Text(
                  'กดปุ่ม "ต้องซื้อ / ของแถม" เพื่อกำหนดบทบาทสินค้า',
                  style: GoogleFonts.kanit(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Divider(height: 1),
          const SizedBox(height: 8),
          if (_itemsInPromotion.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F3F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'ยังไม่มีสินค้าในเซต',
                textAlign: TextAlign.center,
                style: GoogleFonts.kanit(color: Colors.grey[700], fontSize: 14),
              ),
            )
          else if (isFreeGift)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _itemsInPromotion
                  .map((item) => _buildSetItemRow(item, showRoleToggle: true))
                  .toList(),
            )
          else
            Column(
              children: _itemsInPromotion
                  .map((item) => _buildSetItemRow(item))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _scanAndShowDialog() async {
    await _showAddItemDialog();
  }


  Future<void> _showAddItemDialog({
    Map<String, dynamic>? itemToEdit,
    String? initialBarcode,
    Map<String, dynamic>? initialTemplate,
  }) async {
    final dialogFormKey = GlobalKey<FormState>();
    final barcodeController = TextEditingController();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final speechMain = SpeechWrapper();
    bool isListening = false;
    bool isEditingItem = itemToEdit != null;

    if (isEditingItem) {
      barcodeController.text = itemToEdit['barcode'] ?? '';
      nameController.text = itemToEdit['name'] ?? '';
      priceController.text = (itemToEdit['price'] ?? 0.0).toString();
      quantityController.text = (itemToEdit['quantity'] ?? 1).toString();
    } else if (initialBarcode != null) {
      barcodeController.text = initialBarcode;
      if (initialTemplate != null) {
        nameController.text = (initialTemplate['name'] ?? '').toString();
        priceController.text = (initialTemplate['price'] ?? '').toString();
      }
    }

    Future<String?> scanBarcodeDialog(BuildContext context) async {
      final result = await BarcodeScannerPage.scan(context);
      if (result == null || result.isEmpty || result == '-1') return null;
      return result;
    }

    final Map<String, dynamic>?
    resultData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> handleListenDialog() async {
              if (isListening) {
                await speechMain.stopListening(
                  onListeningStatusChange: () =>
                      setDialogState(() => isListening = false),
                );
              } else {
                if (!speechMain.isInitialized) {
                  await speechMain.initializeIfNeeded(
                    onListeningStatusChange: () {
                      setDialogState(
                        () => isListening = speechMain.isListening,
                      );
                    },
                  );
                }
                await speechMain.startListening(
                  onListeningStatusChange: () =>
                      setDialogState(() => isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      if (parsedResult.containsKey('name')) {
                        nameController.text = parsedResult['name'] ?? '';
                      }
                      if (parsedResult.containsKey('price')) {
                        priceController.text = parsedResult['price'] ?? '';
                      }
                      if (parsedResult.containsKey('quantity')) {
                        quantityController.text =
                            parsedResult['quantity'] ?? '1';
                      }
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
              titlePadding: EdgeInsets.zero,
              title: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                decoration: const BoxDecoration(
                  color: ListmatePalette.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: Text(
                  isEditingItem ? 'แก้ไขข้อมูลสินค้า' : 'ข้อมูลสินค้า',
                  style: GoogleFonts.kanit(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: dialogFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: barcodeController,
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(labelText: 'บาร์โค้ด'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 58,
                            width: 58,
                            child: ElevatedButton(
                              onPressed: () async {
                                final String? barcode =
                                    await scanBarcodeDialog(dialogContext);
                                if (barcode == null || !mounted) return;

                                final itemInDb = await _viewModel
                                    .findItemByBarcode(
                                      barcode: barcode,
                                      listId: widget.listId,
                                      historyId: widget.historyId,
                                    );
                                if (!mounted || !dialogContext.mounted) return;
                                final bool exists = itemInDb != null;

                                final bool isSameItemAsEditing =
                                    (isEditingItem &&
                                    exists &&
                                    itemInDb['item_id'] ==
                                        itemToEdit['item_id']);

                                if (exists && !isSameItemAsEditing) {
                                  _showErrorDialog(
                                    dialogContext,
                                    'เพิ่มบาร์โค้ดซ้ำ',
                                    'คุณเคยเพิ่มบาร์โค้ด “$barcode” แล้ว\nตอนนี้มีอยู่ในรายการสินค้าปัจจุบัน',
                                  );
                                } else {
                                  final templateItem = await _viewModel
                                      .findLatestItemTemplateByBarcode(barcode);
                                  if (!mounted) return;
                                  setDialogState(() {
                                    barcodeController.text = barcode;
                                    if (templateItem != null) {
                                      nameController.text =
                                          (templateItem['name'] ?? '')
                                              .toString();
                                      priceController.text =
                                          (templateItem['price'] ?? '')
                                              .toString();
                                    }
                                  });
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                backgroundColor: ListmatePalette.primary,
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
                        controller: nameController,
                        style: const TextStyle(color: ListmatePalette.primaryDark),
                        decoration: _fieldDecoration(
                          label: RichText(
                            text: TextSpan(
                              text: 'ชื่อสินค้า',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[500],
                                fontWeight: FontWeight.normal,
                                decoration: TextDecoration.none,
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
                              controller: priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(labelText: 'ราคา'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(labelText: 'จำนวน'),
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
                                  onPressed: handleListenDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isListening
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
                                    isListening ? Icons.stop : Icons.mic,
                                    size: 30,
                                  ),
                                ),
                                if (isListening)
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
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: <Widget>[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ListmatePalette.primary,
                          side: const BorderSide(color: ListmatePalette.primary, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(null),
                        child: Text(
                          'ยกเลิก',
                          style: GoogleFonts.kanit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ListmatePalette.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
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
                    if (dialogFormKey.currentState!.validate()) {
                      final newItemName = nameController.text.trim();
                      final dynamic currentItemId = itemToEdit?['item_id'];
                      bool isDuplicateInUIList = _viewModel.isDuplicateInPromotion(
                        newItemName,
                        editingItemId: isEditingItem ? currentItemId : null,
                      );

                      if (isDuplicateInUIList) {
                        _showErrorDialog(
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในโปรโมชันนี้แล้ว',
                        );
                        return;
                      }

                      final bool isDuplicateInDB = await _viewModel
                          .itemNameExistsInDb(
                            itemName: newItemName,
                            listId: widget.listId,
                            historyId: widget.historyId,
                            currentItemId: currentItemId,
                          );

                      if (isDuplicateInDB) {
                        if (!mounted || !dialogContext.mounted) return;
                        _showErrorDialog(
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในรายการนี้แล้ว (ในโปรโมชันอื่น หรือเป็นสินค้าปกติ)',
                        );
                        return;
                      }
                      if (!dialogContext.mounted) return;
                      final itemData = {
                        'item_id':
                            currentItemId ?? 'temp_${Random().nextInt(99999)}',
                        'barcode': barcodeController.text.trim(),
                        'name': nameController.text.trim(),
                        'price':
                            double.tryParse(priceController.text.trim()) ??
                            0.0,
                        'quantity':
                            int.tryParse(quantityController.text.trim()) ?? 1,
                      };
                      Navigator.of(dialogContext).pop(itemData);
                    }
                  },
                ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );

    if (resultData != null) {
      //แมปสินค้า
      setState(() {
        _viewModel.upsertItem(
          resultData: resultData,
          isEditingItem: isEditingItem,
          listId: widget.listId,
          historyId: widget.historyId,
          promotionName: _promotionNameController.text.trim(),
        );
        _syncSetRequiredQtyWithItems();
      });
    }
  }

  //ไม่มีบาร์โค้ด
  Future<void> _showNoBarcodeDialog({Map<String, dynamic>? itemToEdit}) async {
    final dialogFormKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final speechMain = SpeechWrapper();
    bool isListening = false;
    bool isEditingItem = itemToEdit != null;

    if (isEditingItem) {
      nameController.text = itemToEdit['name'] ?? '';
      priceController.text = (itemToEdit['price'] ?? 0.0).toString();
      quantityController.text = (itemToEdit['quantity'] ?? 1).toString();
    }

    final Map<String, dynamic>?
    resultData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> handleListenDialog() async {
              if (isListening) {
                await speechMain.stopListening(
                  onListeningStatusChange: () =>
                      setDialogState(() => isListening = false),
                );
              } else {
                if (!speechMain.isInitialized) {
                  await speechMain.initializeIfNeeded(
                    onListeningStatusChange: () {
                      setDialogState(
                        () => isListening = speechMain.isListening,
                      );
                    },
                  );
                }
                await speechMain.startListening(
                  onListeningStatusChange: () =>
                      setDialogState(() => isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      if (parsedResult.containsKey('name')) {
                        nameController.text = parsedResult['name'] ?? '';
                      }
                      if (parsedResult.containsKey('price')) {
                        priceController.text = parsedResult['price'] ?? '';
                      }
                      if (parsedResult.containsKey('quantity')) {
                        quantityController.text =
                            parsedResult['quantity'] ?? '1';
                      }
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
                  key: dialogFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        style: const TextStyle(color: ListmatePalette.primaryDark),
                        decoration: _fieldDecoration(
                          label: RichText(
                            text: TextSpan(
                              text: 'ชื่อสินค้า',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[500],
                                fontWeight: FontWeight.normal,
                                decoration: TextDecoration.none,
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
                              controller: priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(labelText: 'ราคา'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(labelText: 'จำนวน'),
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
                                  onPressed: handleListenDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isListening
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
                                    isListening ? Icons.stop : Icons.mic,
                                    size: 30,
                                  ),
                                ),
                                if (isListening)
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
                    if (dialogFormKey.currentState!.validate()) {
                      final newItemName = nameController.text.trim();
                      final dynamic currentItemId = itemToEdit?['item_id'];
                      bool isDuplicateInUIList = _viewModel.isDuplicateInPromotion(
                        newItemName,
                        editingItemId: isEditingItem ? currentItemId : null,
                      );

                      if (isDuplicateInUIList) {
                        _showErrorDialog(
                          //ชื่อสินค้าซํ้า
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในโปรโมชันนี้แล้ว',
                        );
                        return;
                      }

                      final bool isDuplicateInDB = await _viewModel
                          .itemNameExistsInDb(
                            itemName: newItemName,
                            listId: widget.listId,
                            historyId: widget.historyId,
                            currentItemId: currentItemId,
                          );

                      if (isDuplicateInDB) {
                        if (!mounted || !dialogContext.mounted) return;
                        _showErrorDialog(
                          //ชื่อในโปรโมชันซํ้าในmain
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในรายการสินค้านี้แล้ว (หน้าหลัก หรือในโปรโมชันสินค้าอื่น)',
                        );
                        return;
                      }
                      if (!dialogContext.mounted) return;
                      final itemData = {
                        'item_id':
                            currentItemId ?? 'temp_${Random().nextInt(99999)}',
                        'barcode': '', // ไม่มีบาร์โค้ด
                        'name': nameController.text.trim(),
                        'price':
                            double.tryParse(priceController.text.trim()) ??
                            0.0,
                        'quantity':
                            int.tryParse(quantityController.text.trim()) ?? 1,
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
        _viewModel.upsertItem(
          resultData: resultData,
          isEditingItem: isEditingItem,
          listId: widget.listId,
          historyId: widget.historyId,
          promotionName: _promotionNameController.text.trim(),
        );
        _syncSetRequiredQtyWithItems();
      });
    }
  }

  Future<bool> _saveChanges() async {
    setState(() {
      _didAttemptSave = true;
      _isPromoDetailCollapsed = false;
    });
    if (!_formKey.currentState!.validate()) {
      _showErrorDialog(context, 'ข้อมูลไม่ครบ', 'กรุณากรอกข้อมูลให้ครบถ้วน');
      return false;
    }
    final promotionName = _promotionNameController.text.trim();
    final conditionValue = _buildConditionValueForSave();
    try {
      final result = await _viewModel.saveChanges(
        promotionName: promotionName,
        listId: widget.listId,
        historyId: widget.historyId,
        conditionValue: conditionValue,
      );
      if (!result.success) {
        if (mounted) {
          final isIncompleteError = result.errorTitle == 'ข้อมูลไม่ครบ';
          _showErrorDialog(
            context,
            isIncompleteError
                ? 'ข้อมูลไม่ครบ'
                : (result.errorTitle ?? 'เกิดข้อผิดพลาด'),
            isIncompleteError
                ? 'กรุณากรอกข้อมูลให้ครบถ้วน'
                : (result.errorMessage ?? 'ไม่สามารถบันทึกข้อมูลได้'),
          );
        }
        return false;
      }
      setState(() {});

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
      debugPrint("Error in _saveChanges: ${e.toString()}");
      if (mounted) {
        /* ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('เกิดข้อผิดพลาดในการบันทึกกลุ่ม: ${e.toString()}')),
        );*/
      }
      return false;
    }
  }

  String? _buildConditionValueForSave() {
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return '';
    if (promoId == 2005) {
      final setPriceRaw = _promoDiscountController.text.trim();
      final setPrice = double.tryParse(setPriceRaw);
      if (setPrice == null || setPrice <= 0) return null;

      final requirements = <String, int>{};
      for (final item in _itemsInPromotion) {
        final itemName = (item['name'] ?? '').toString().trim();
        if (itemName.isEmpty) continue;
        final requiredQty = _safeSetRequiredQtyForItem(item);
        requirements[itemName] = requiredQty;
      }
      if (requirements.isEmpty) return null;

      return jsonEncode({
        'setPrice': setPrice,
        'unit': 'bath',
        'requirements': requirements,
      });
    }
    if (promoId == 3004) {
      final buyReq = <String, int>{};
      final freeItems = <String, int>{};
      for (final item in _itemsInPromotion) {
        final itemName = (item['name'] ?? '').toString().trim();
        if (itemName.isEmpty) continue;
        final qty = _safeSetRequiredQtyForItem(item);
        final role = _setItemRoleByItemId[item['item_id']] ?? 'buy';
        if (role == 'free') {
          freeItems[itemName] = qty;
        } else {
          buyReq[itemName] = qty;
        }
      }
      if (buyReq.isEmpty || freeItems.isEmpty) return null;
      return jsonEncode({'buyRequirements': buyReq, 'freeItems': freeItems});
    }
    if (promoId == 3005) {
      final thresholdRaw = _promoConditionController.text.trim();
      final threshold = double.tryParse(thresholdRaw);
      if (threshold == null || threshold <= 0) return null;

      final freeItems = <String, int>{};
      for (final item in _itemsInPromotion) {
        final itemName = (item['name'] ?? '').toString().trim();
        if (itemName.isEmpty) continue;
        final qty = _safeSetRequiredQtyForItem(item);
        final role = _setItemRoleByItemId[item['item_id']] ?? 'buy';
        if (role == 'free') {
          freeItems[itemName] = qty;
        }
      }
      if (freeItems.isEmpty) return null;
      return jsonEncode({'spendThreshold': threshold, 'freeItems': freeItems});
    }
    if (promoId == 1005) {
      final discountRaw = _promoDiscountController.text.trim();
      final discountValue = double.tryParse(discountRaw);
      if (discountValue == null || discountValue <= 0) return null;
      final unit = _selectedDiscountUnit == '%' ? 'pct' : 'bath';

      final requirements = <String, int>{};
      for (final item in _itemsInPromotion) {
        final itemName = (item['name'] ?? '').toString().trim();
        if (itemName.isEmpty) continue;
        final requiredQty = _safeSetRequiredQtyForItem(item);
        requirements[itemName] = requiredQty;
      }
      if (requirements.isEmpty) return null;

      return jsonEncode({
        'discountValue': discountValue,
        'discountUnit': unit,
        'requirements': requirements,
      });
    }
    final draft = PromotionConditionDraft(
      discount: _promoDiscountController.text.trim(),
      condition: _promoConditionController.text.trim(),
      maxCap: _promoMaxCapController.text.trim(),
      buy: _promoBuyController.text.trim(),
      free: _promoFreeController.text.trim(),
      stepUp: _stepUpController.text.trim(),
      discountUnit: _selectedDiscountUnit,
      conditionUnit: _selectedConditionUnit,
    );
    return _viewModel.buildConditionValueForSave(
      promoId: promoId,
      draft: draft,
    );
  }

  Future<bool> _handleWillPop() async {
    if (!_hasChanges) {
      return true;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Center(
          child: Text(
            'ยังไม่ได้บันทึก',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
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
              if (saveSuccess && dialogContext.mounted) {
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _handleWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            widget.isEditing ? 'แก้ไขโปรโมชัน' : 'สร้างโปรโมชันใหม่',
            style: GoogleFonts.kanit(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          backgroundColor: ListmatePalette.primary,
          foregroundColor: Colors.white,
          actions: [
            Padding(
              padding: const EdgeInsets.only(
                right: 10.0,
                top: 8.0,
                bottom: 8.0,
              ),
              child: ElevatedButton(
                onPressed: () async {
                  final ctx = context;
                  bool success = await _saveChanges();
                  if (success && ctx.mounted) {
                    Navigator.of(ctx).pop(true);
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
          autovalidateMode: _didAttemptSave
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _promotionNameController,
                      style: const TextStyle(color: ListmatePalette.primaryDark),
                      decoration: _fieldDecoration(
                        labelText: 'ชื่อโปรโมชัน',
                        suffixIcon: IconButton(
                          onPressed: _handlePromotionNameMicPressed,
                          icon: Icon(
                            _isListeningPromotionName ? Icons.stop : Icons.mic,
                            color: _isListeningPromotionName
                                ? Colors.red
                                : const Color(0xFF65558F),
                          ),
                          tooltip: _isListeningPromotionName
                              ? 'หยุดพูดชื่อโปรโมชัน'
                              : 'พูดชื่อโปรโมชันสินค้า',
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'กรุณากรอกชื่อโปรโมชัน';
                        }
                        return null;
                      },
                      onChanged: (_) {
                        _validatePromotionName();
                      },
                    ),
                    const SizedBox(height: 16),
                    ToggleButtons(
                      isSelected: [_useSearchMode, !_useSearchMode],
                      onPressed: (index) async {
                        final toSearch = index == 0;
                        if (!toSearch && _viewModel.selectedPromoTypeId != null) {
                          await _viewModel.reloadPromotionsOnly(
                            _viewModel.selectedPromoTypeId!,
                          );
                        }
                        if (!mounted) return;
                        setState(() {
                          _useSearchMode = toSearch;
                          _searchResults = [];
                          if (toSearch && _searchModeController.text.isEmpty) {
                            final promoId = _selectedCatalogPromoId;
                            final discount = _promoDiscountController.text.trim();
                            if (promoId == 1001 && discount.isNotEmpty) {
                              final unit = _selectedDiscountUnit == 'บาท' ? ' บาท' : '%';
                              _settingSearchModeText = true;
                              _searchModeController.text = 'ลด $discount$unit';
                              _settingSearchModeText = false;
                            } else if (promoId == 2001 && discount.isNotEmpty) {
                              _settingSearchModeText = true;
                              _searchModeController.text = 'ลดเหลือ $discount บาท';
                              _settingSearchModeText = false;
                            }
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      selectedColor: Colors.white,
                      fillColor: ListmatePalette.primaryDark,
                      color: ListmatePalette.primaryDark,
                      constraints: const BoxConstraints(minHeight: 36, minWidth: 120),
                      children: [
                        Text('กรอกเพื่อค้นหา', style: GoogleFonts.kanit(fontSize: 13)),
                        Text('เลือกจากรายการ', style: GoogleFonts.kanit(fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_useSearchMode) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _searchModeController,
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              decoration: _fieldDecoration(
                                labelText: 'พิมพ์ชื่อโปรโมชัน',
                                suffixIcon: IconButton(
                                  onPressed: _handleSearchModeMicPressed,
                                  icon: Icon(
                                    _isListeningSearchMode ? Icons.stop : Icons.mic,
                                    color: _isListeningSearchMode ? Colors.red : const Color(0xFF65558F),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 58,
                            width: 58,
                            child: ElevatedButton(
                              onPressed: _handleSearchModeImagePressed,
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                backgroundColor: ListmatePalette.primaryDark,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
                            ),
                          ),
                        ],
                      ),
                      if (_searchResults.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Container(
                          decoration: BoxDecoration(
                            color: ListmatePalette.surfaceSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: ListmatePalette.primaryDark.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            children: _searchResults.map((r) => ListTile(
                              dense: true,
                              title: Text(r.displayLabel, style: GoogleFonts.kanit(color: ListmatePalette.primaryDark)),
                              trailing: const Icon(Icons.chevron_right, size: 18),
                              onTap: () => _selectPromoFromSearch(r),
                            )).toList(),
                          ),
                        ),
                      ],
                      if (_selectedCatalogPromoId != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: ListmatePalette.primaryDark.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: ListmatePalette.primaryDark.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.local_offer_outlined, size: 18, color: ListmatePalette.primaryDark),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _searchModeController.text,
                                  style: GoogleFonts.kanit(color: ListmatePalette.primaryDark, fontWeight: FontWeight.w600),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18, color: ListmatePalette.primaryDark),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () {
                                  setState(() {
                                    _searchModeController.clear();
                                    _searchResults = [];
                                    _viewModel.clearCatalogPromoDirect();
                                    _promoDiscountController.clear();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                    if (_selectedCatalogPromoId != null) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => setState(() => _isPromoDetailCollapsed = !_isPromoDetailCollapsed),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isPromoDetailCollapsed ? 'ดูเพิ่มเติม' : 'ดูน้อยลง',
                                style: GoogleFonts.kanit(
                                  color: ListmatePalette.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Icon(
                                _isPromoDetailCollapsed ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                                color: ListmatePalette.primary,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (!_isPromoDetailCollapsed || _selectedCatalogPromoId == null) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _selectedPromoTypeId,
                            style: const TextStyle(color: ListmatePalette.primaryDark),
                            dropdownColor: ListmatePalette.surfaceSoft,
                            iconEnabledColor: ListmatePalette.primaryDark,
                            iconDisabledColor: Colors.grey,
                            hint: Text(
                              'เลือกประเภทโปรโมชัน',
                              style: GoogleFonts.kanit(color: Colors.grey[600]),
                            ),
                            items: _promotionTypes.map((Map<String, dynamic> row) {
                              final id = row['promo_type_id'] as int;
                              final name = row['promo_type_name'] as String;
                              return DropdownMenuItem<int>(
                                value: id,
                                child: Text(
                                  name,
                                  style: GoogleFonts.kanit(color: ListmatePalette.primaryDark),
                                ),
                              );
                            }).toList(),
                            onChanged: (int? newValue) async {
                              if (newValue != null) {
                                if (newValue == 4 && _itemsInPromotion.isNotEmpty) {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('เปลี่ยนประเภทโปรโมชัน', style: GoogleFonts.kanit()),
                                      content: Text(
                                        'การเปลี่ยนเป็น "ลดทั้งบิล" จะลบสินค้าทั้งหมดออกจากโปรโมชันนี้\nต้องการดำเนินการต่อหรือไม่?',
                                        style: GoogleFonts.kanit(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx, false),
                                          child: Text('ยกเลิก', style: GoogleFonts.kanit()),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx, true),
                                          child: Text('ยืนยัน', style: GoogleFonts.kanit(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm != true) return;
                                }
                                await _viewModel.setPromoTypeAndLoadPromotions(newValue);
                                if (mounted) setState(() {});
                              }
                            },
                            validator: (value) {
                              if (value == null) {
                                return 'กรุณาเลือกประเภทโปรโมชัน';
                              }
                              return null;
                            },
                            decoration: _fieldDecoration(labelText: 'ประเภทโปรโมชัน'),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.help_outline),
                          color: Colors.grey[600],
                          onPressed: () => _showPromoTypeInfo(context),
                        ),
                      ],
                    ),
                    if (_selectedPromoTypeId != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              key: ValueKey('catalog_$_selectedCatalogPromoId'),
                              initialValue: _selectedCatalogPromoId,
                              style: const TextStyle(color: ListmatePalette.primaryDark),
                              dropdownColor: ListmatePalette.surfaceSoft,
                              iconEnabledColor: ListmatePalette.primaryDark,
                              iconDisabledColor: Colors.grey,
                              hint: Text(
                                'เลือกโปรโมชัน',
                                style: GoogleFonts.kanit(color: Colors.grey[600]),
                              ),
                              items: _availablePromotions.map((
                                Map<String, dynamic> row,
                              ) {
                                final id = row['promo_id'] as int;
                                final label = row['promo_name'] as String? ?? '';
                                return DropdownMenuItem<int>(
                                  value: id,
                                  child: Text(
                                    label,
                                    style: GoogleFonts.kanit(color: ListmatePalette.primaryDark),
                                  ),
                                );
                              }).toList(),
                              onChanged: _availablePromotions.isEmpty
                                  ? null
                                  : (int? newValue) {
                                      setState(() {
                                        _didHydrateConditionFromDb = false;
                                        _viewModel.setCatalogPromoId(newValue);
                                        if (newValue != 3002) {
                                          _promoBuyController.clear();
                                          _promoFreeController.clear();
                                        }
                                        if (newValue != 1002 &&
                                            newValue != 2003 &&
                                            newValue != 3003 &&
                                            newValue != 4003 &&
                                            newValue != 4004) {
                                          _promoConditionController.clear();
                                        }
                                        if (newValue != 4002 &&
                                            newValue != 4003 &&
                                            newValue != 4004) {
                                          _promoMaxCapController.clear();
                                        }
                                        if (newValue != 2002 && newValue != 1004) {
                                          _stepUpController.clear();
                                        }
                                        if (newValue != 2001 && newValue != 1001) {
                                          _promoDiscountController.clear();
                                        }
                                        if (newValue == 1001) {
                                          _selectedDiscountUnit ??= 'บาท';
                                        } else if (newValue == 1002) {
                                          _selectedDiscountUnit ??= 'บาท';
                                          _selectedConditionUnit ??= 'ชิ้น';
                                        } else if (newValue == 1004) {
                                          _selectedDiscountUnit ??= 'บาท';
                                        } else if (newValue == 1005) {
                                          _selectedDiscountUnit ??= 'บาท';
                                        } else if (newValue == 2003) {
                                          _selectedDiscountUnit = 'บาท';
                                          _selectedConditionUnit ??= 'ชิ้น';
                                        } else if (newValue == 3003) {
                                          _selectedConditionUnit = 'บาท';
                                        } else if (newValue == 4002) {
                                          _selectedDiscountUnit = '%';
                                        } else if (newValue == 4001 ||
                                            newValue == 4003 ||
                                            newValue == 4004) {
                                          _selectedDiscountUnit = 'บาท';
                                        } else if (newValue == 4003) {
                                          _selectedConditionUnit = 'บาท';
                                        } else if (newValue == 4004) {
                                          _selectedConditionUnit = 'ชิ้น';
                                        }
                                        if (newValue == 3002 ||
                                            newValue == 2001 ||
                                            newValue == 1001 ||
                                            newValue == 1002 ||
                                            newValue == 1004 ||
                                            newValue == 1005 ||
                                            newValue == 3004 ||
                                            newValue == 3005 ||
                                            newValue == 2003 ||
                                            newValue == 3003 ||
                                            newValue == 4001 ||
                                            newValue == 4002 ||
                                            newValue == 4003 ||
                                            newValue == 4004 ||
                                            newValue == 2002) {
                                          _hydrateConditionFieldsFromExistingPromotion();
                                        }
                                      });
                                    },
                              validator: (value) {
                                if (_availablePromotions.isEmpty) return null;
                                if (value == null) {
                                  return 'กรุณาเลือกโปรโมชัน';
                                }
                                return null;
                              },
                              decoration: _fieldDecoration(labelText: 'โปรโมชัน'),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.help_outline),
                            color: Colors.grey[600],
                            onPressed: _availablePromotions.isEmpty ? null : () => _showPromoInfo(context),
                          ),
                        ],
                      ),
                      if (_selectedCatalogPromoId != null) ...[
                        const SizedBox(height: 12),
                        PromotionFieldsSection(
                          promoId: _selectedCatalogPromoId,
                          showRequiredValidation: _didAttemptSave,
                          discountController: _promoDiscountController,
                          conditionController: _promoConditionController,
                          maxCapController: _promoMaxCapController,
                          stepUpController: _stepUpController,
                          buyController: _promoBuyController,
                          freeController: _promoFreeController,
                          discountUnitValue: _selectedDiscountUnit,
                          conditionUnitValue: _selectedConditionUnit,
                          onDiscountUnitChanged: (value) {
                            setState(() {
                              _selectedDiscountUnit = value;
                            });
                          },
                          onConditionUnitChanged: (value) {
                            setState(() {
                              _selectedConditionUnit = value;
                            });
                          },
                          onMicPressed: _handlePromoFieldMicPressed,
                          isListening: _isListeningPromoFields,
                        ),
                      ],
                    ],
                    ],
                    ],
                  ],
                ),
              ),
              if (_isAnySetPromo) _buildSetItemsSection(),
              if (!_isBillLevelPromo) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'สินค้าในโปรโมชัน (${_itemsInPromotion.length} รายการ)',
                          style: GoogleFonts.kanit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (!_isInputUnlocked) {
                            _showRequiredDetailsValidation();
                            return;
                          }
                          if (value == 'new') _scanAndShowDialog();
                          if (value == 'scan') _scanExistingItemAndAddToPromotion();
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: 'new',
                            child: Row(
                              children: [
                                const Icon(Icons.add, color: ListmatePalette.primary, size: 20),
                                const SizedBox(width: 8),
                                Text('เพิ่มสินค้าใหม่', style: GoogleFonts.kanit()),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'scan',
                            child: Row(
                              children: [
                                Image.asset('assets/images/barcode.png', width: 20, height: 20, color: ListmatePalette.primary),
                                const SizedBox(width: 8),
                                Text('สแกนสินค้าที่มีอยู่', style: GoogleFonts.kanit()),
                              ],
                            ),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: ListmatePalette.primary, width: 1.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add, size: 16, color: ListmatePalette.primary),
                              const SizedBox(width: 4),
                              Text(
                                'เพิ่มสินค้า',
                                style: GoogleFonts.kanit(fontSize: 13, fontWeight: FontWeight.bold, color: ListmatePalette.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _itemsInPromotion.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                'ยังไม่มีสินค้าในโปรโมชันนี้',
                                style: GoogleFonts.kanit(fontSize: 16, color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'กดปุ่ม + เพื่อเพิ่มสินค้า',
                                style: GoogleFonts.kanit(fontSize: 14, color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(8.0),
                          itemCount: _itemsInPromotion.length,
                          itemBuilder: (context, index) {
                            final item = _itemsInPromotion[index];
                            final String name = item['name'] ?? 'ไม่มีชื่อ';
                            final String quantity = (item['quantity'] ?? 1)
                                .toString();
                            final String price = (item['price'] ?? 0.0)
                                .toStringAsFixed(2);

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 5,
                              ),
                              child: Material(
                                color: Colors.white,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(color: ListmatePalette.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  children: [
                                    ListTile(
                                      contentPadding: const EdgeInsets.only(
                                        left: 24,
                                        right: 4,
                                      ),
                                      title: Text(
                                        name,
                                        style: GoogleFonts.kanit(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'x$quantity ฿$price',
                                        style: GoogleFonts.kanit(
                                          fontSize: 13,
                                          color: ListmatePalette.primaryDark.withValues(alpha: 0.72),
                                        ),
                                      ),
                                      trailing: PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.more_vert,
                                          size: 22,
                                          color: ListmatePalette.primary,
                                        ),
                                  tooltip: 'ตัวเลือก',
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      if (item['barcode'] != null &&
                                          item['barcode']
                                              .toString()
                                              .isNotEmpty) {
                                        _showAddItemDialog(itemToEdit: item);
                                      } else {
                                        _showNoBarcodeDialog(itemToEdit: item);
                                      }
                                    } else if (value == 'remove') {
                                      _removeItemFromPromotion(
                                        item['item_id'],
                                        name,
                                      );
                                    } else if (value == 'delete') {
                                      _deleteItem(item['item_id'], name);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text(
                                        'แก้ไข',
                                        style: GoogleFonts.kanit(),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'remove',
                                      child: Text(
                                        'นำออก',
                                        style: GoogleFonts.kanit(),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        'ลบ',
                                        style: GoogleFonts.kanit(
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                      ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 10,
                                        color: ListmatePalette.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
