import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/widget/voice.dart';
import 'package:listmate/widget/promotion__fields_section.dart';
import 'package:listmate/view_models/promotion_group_editor_view_model.dart';
import 'dart:developer';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'dart:math';
import 'package:listmate/views/barcode_scanner_page.dart';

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
  final PromotionGroupEditorViewModel _viewModel =
      PromotionGroupEditorViewModel();
  final _formKey = GlobalKey<FormState>();
  final SpeechWrapper _promoSpeech = SpeechWrapper();
  bool _isListeningPromoFields = false;

  late TextEditingController _groupNameController;
  late TextEditingController _promoDiscountController;
  late TextEditingController _promoBuyController;
  late TextEditingController _promoFreeController;
  late TextEditingController _promoConditionController;
  late TextEditingController _promoMaxCapController;
  late TextEditingController _stepUpController;
  String? _selectedDiscountUnit = '%';
  String? _selectedConditionUnit = 'ชิ้น';

  List<Map<String, dynamic>> get _itemsInGroup => _viewModel.itemsInGroup;
  bool get _isGroupNameEmpty => _viewModel.isGroupNameEmpty;
  bool get _hasChanges => _viewModel.hasChanges;
  set _hasChanges(bool value) => _viewModel.hasChanges = value;
  bool get _isInputUnlocked => _viewModel.isInputUnlocked;
  String get _promoGroupId => _viewModel.promoGroupId;
  int? get _selectedPromoTypeId => _viewModel.selectedPromoTypeId;
  int? get _selectedCatalogPromoId => _viewModel.selectedCatalogPromoId;
  List<Map<String, dynamic>> get _promotionTypes => _viewModel.promotionTypes;
  List<Map<String, dynamic>> get _availablePromotions =>
      _viewModel.availablePromotions;
  bool get _isHistoryMode => _viewModel.isHistoryMode;
  bool get _isLoading => _viewModel.isLoading;
  bool get _isBillLevelPromo501To504 =>
      _selectedCatalogPromoId == 501 ||
      _selectedCatalogPromoId == 502 ||
      _selectedCatalogPromoId == 503 ||
      _selectedCatalogPromoId == 504;
  bool _didHydrateConditionFromDb = false;

  @override
  void initState() {
    super.initState();
    _viewModel.initialize(
      isEditing: widget.isEditing,
      editGroupId: widget.editGroupId,
      editGroupType: widget.editGroupType,
      historyId: widget.historyId,
      itemIdToAutoEdit: widget.itemIdToAutoEdit,
    );
    _groupNameController = TextEditingController();
    _promoDiscountController = TextEditingController();
    _promoBuyController = TextEditingController();
    _promoFreeController = TextEditingController();
    _promoConditionController = TextEditingController();
    _promoMaxCapController = TextEditingController();
    _stepUpController = TextEditingController();
    _groupNameController.addListener(_validateGroupName);

    if (widget.isEditing && widget.editGroupId != null) {
      _groupNameController.text = widget.editGroupName ?? '';
      _loadItemsFromDB();
    }

    _validateGroupName();
    _updateInputLockState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _hasChanges = false;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _viewModel.loadPromotionCatalog(
        promoGroupIdIfEditing: widget.isEditing && widget.editGroupId != null
            ? widget.editGroupId
            : null,
        initialTypeName: widget.editGroupType,
      );
      _hydrateConditionFieldsFromExistingGroup();
      if (mounted) setState(() {});
    });
  }

  void _validateGroupName() {
    setState(() {
      _viewModel.updateGroupNameState(_groupNameController.text);
    });
  }

  Future<void> _loadItemsFromDB() async {
    setState(() => _viewModel.isLoading = true);
    await _viewModel.loadItemsFromDb(
      listId: widget.listId,
      historyId: widget.historyId,
    );

    if (mounted) {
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

  void _hydrateConditionFieldsFromExistingGroup() {
    if (!widget.isEditing) return;
    if (_didHydrateConditionFromDb) return;
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return;

    final raw = _viewModel.existingConditionValue.trim();
    if (raw.isEmpty) return;

    if (promoId == 201) {
      final parts = raw.split(':');
      if (parts.length != 2) return;

      final buyQty = int.tryParse(parts[0].trim());
      final freeQty = int.tryParse(parts[1].trim());
      if (buyQty == null || freeQty == null || buyQty <= 0 || freeQty <= 0) {
        return;
      }

      _promoBuyController.text = buyQty.toString();
      _promoFreeController.text = freeQty.toString();
      _didHydrateConditionFromDb = true;
      return;
    }

    if (promoId == 102 || promoId == 103 || promoId == 104) {
      final numericPart = raw.split(':').first.trim();
      final value = double.tryParse(numericPart);
      if (value == null || value <= 0) return;
      _promoDiscountController.text = numericPart;
      if (promoId == 103) _selectedDiscountUnit = '%';
      if (promoId == 104) _selectedDiscountUnit = 'บาท';
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 105 || promoId == 106 || promoId == 203) {
      final parts = raw.split(':');
      if (parts.length != 4) return;
      final discountValue = double.tryParse(parts[0].trim());
      final discountUnitToken = parts[1].trim().toLowerCase();
      final thresholdValue = double.tryParse(parts[2].trim());
      final thresholdUnitToken = parts[3].trim().toLowerCase();
      if (discountValue == null ||
          discountValue <= 0 ||
          thresholdValue == null ||
          thresholdValue <= 0) {
        return;
      }
      _promoDiscountController.text = parts[0].trim();
      _promoConditionController.text = parts[2].trim();
      _selectedDiscountUnit = discountUnitToken == 'bath' ? 'บาท' : '%';
      _selectedConditionUnit = promoId == 106
          ? 'ชิ้น'
          : (thresholdUnitToken == 'bath' ? 'บาท' : 'ชิ้น');
      _didHydrateConditionFromDb = true;
    }
    if (promoId == 202) {
      final parts = raw.split(':');
      if (parts.length != 4) return;
      final targetPrice = double.tryParse(parts[0].trim());
      if (targetPrice == null || targetPrice <= 0) return;
      _promoDiscountController.text = parts[0].trim();
      _selectedDiscountUnit = 'บาท';
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 205) {
      final parts = raw.split(':');
      if (parts.length != 2) return;
      final nth = int.tryParse(parts[0].trim());
      final specialPrice = double.tryParse(parts[1].trim());
      if (nth == null || nth <= 1 || specialPrice == null || specialPrice < 0) {
        return;
      }
      _stepUpController.text = nth.toString();
      _promoDiscountController.text = parts[1].trim();
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 301) {
      final parts = raw.split(':');
      if (parts.length != 2) return;
      final specialPrice = double.tryParse(parts[0].trim());
      final maxRedeemQty = int.tryParse(parts[1].trim());
      if (specialPrice == null || specialPrice < 0) return;
      if (maxRedeemQty == null || maxRedeemQty <= 0) return;
      _promoDiscountController.text = parts[0].trim();
      _promoConditionController.text = parts[1].trim();
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 302) {
      final text = raw.trim();
      if (text.isEmpty) {
        _promoDiscountController.clear();
        _didHydrateConditionFromDb = true;
        return;
      }
      final freeQty = int.tryParse(text);
      if (freeQty == null || freeQty <= 0) return;
      _promoDiscountController.text = freeQty.toString();
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 303) {
      final parts = raw.split(':');
      if (parts.length != 3) return;
      final freeQtyRaw = parts[0].trim();
      final thresholdRaw = parts[1].trim();
      final unitToken = parts[2].trim().toLowerCase();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) return;
      if (threshold == null || threshold <= 0) return;
      if (unitToken != 'unit' && unitToken != 'bath') return;

      _promoDiscountController.text = freeQtyRaw;
      _promoConditionController.text = thresholdRaw;
      _selectedConditionUnit = unitToken == 'bath' ? 'บาท' : 'ชิ้น';
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 401) {
      final parts = raw.split(':');
      if (parts.length != 2) return;
      final specialPrice = double.tryParse(parts[0].trim());
      final maxDiscountQty = int.tryParse(parts[1].trim());
      if (specialPrice == null || specialPrice < 0) return;
      if (maxDiscountQty == null || maxDiscountQty <= 0) return;
      _promoDiscountController.text = parts[0].trim();
      _promoConditionController.text = parts[1].trim();
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 402) {
      final parts = raw.split(':');
      if (parts.length != 3) return;
      final maxDiscountQty = int.tryParse(parts[0].trim());
      final unitToken = parts[1].trim().toLowerCase();
      final discountValue = double.tryParse(parts[2].trim());
      if (maxDiscountQty == null || maxDiscountQty <= 0) return;
      if (discountValue == null || discountValue <= 0) return;
      if (unitToken != 'bath' && unitToken != 'pct') return;
      if (unitToken == 'pct' && discountValue > 100) return;
      _promoConditionController.text = parts[0].trim();
      _promoDiscountController.text = parts[2].trim();
      _selectedDiscountUnit = unitToken == 'bath' ? 'บาท' : '%';
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 501) {
      final amount = double.tryParse(raw);
      if (amount == null || amount <= 0) return;
      _promoDiscountController.text = raw;
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 502) {
      final parts = raw.split(':');
      if (parts.length != 1 && parts.length != 2) return;
      final percent = double.tryParse(parts[0].trim());
      if (percent == null || percent <= 0 || percent > 100) return;
      _promoDiscountController.text = parts[0].trim();
      if (parts.length == 2) {
        final maxCapRaw = parts[1].trim();
        if (maxCapRaw.isNotEmpty) {
          final maxCap = double.tryParse(maxCapRaw);
          if (maxCap == null || maxCap <= 0) return;
          _promoConditionController.text = maxCapRaw;
        }
      }
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 503) {
      final parts = raw.split(':');
      if (parts.length != 2) return;
      final amount = double.tryParse(parts[0].trim());
      final threshold = double.tryParse(parts[1].trim());
      if (amount == null || amount <= 0) return;
      if (threshold == null || threshold <= 0) return;
      _promoDiscountController.text = parts[0].trim();
      _promoConditionController.text = parts[1].trim();
      _didHydrateConditionFromDb = true;
    }

    if (promoId == 504) {
      final parts = raw.split(':');
      if (parts.length != 2 && parts.length != 3) return;
      final percent = double.tryParse(parts[0].trim());
      final threshold = double.tryParse(parts[1].trim());
      if (percent == null || percent <= 0 || percent > 100) return;
      if (threshold == null || threshold <= 0) return;
      _promoDiscountController.text = parts[0].trim();
      _promoConditionController.text = parts[1].trim();
      if (parts.length == 3) {
        final maxCapRaw = parts[2].trim();
        if (maxCapRaw.isNotEmpty) {
          final maxCap = double.tryParse(maxCapRaw);
          if (maxCap != null && maxCap > 0) {
            _promoMaxCapController.text = maxCapRaw;
          }
        }
      }
      _didHydrateConditionFromDb = true;
    }
  }

  String _normalizePromoVoiceText(String text) {
    return text
        .toLowerCase()
        .replaceAll(',', '')
        .replaceAll('เปอร์เซ็น', 'เปอร์เซ็นต์')
        .replaceAll('เปอเซ็นต์', 'เปอร์เซ็นต์')
        .replaceAll('เปอเซ็น', 'เปอร์เซ็นต์')
        .replaceAll('บาทถ้วน', 'บาท')
        .trim();
  }

  List<String> _extractNumbersFromPromoSpeech(String text) {
    final matches = RegExp(r'\d+(?:\.\d+)?').allMatches(text);
    return matches.map((match) => match.group(0)!).toList();
  }

  String? _extractPriceWithBahtSatang(String text) {
    final bahtSatangRegex = RegExp(
      r'([0-9]+)\s*บาท(?:\s*([0-9]{1,2})\s*สตางค์)?',
      caseSensitive: false,
    );
    final bahtSatangMatch = bahtSatangRegex.firstMatch(text);
    if (bahtSatangMatch != null) {
      final baht = bahtSatangMatch.group(1) ?? '0';
      final satang = bahtSatangMatch.group(2)?.padLeft(2, '0') ?? '00';
      return '$baht.$satang';
    }

    final satangOnlyRegex = RegExp(
      r'([0-9]{1,2})\s*สตางค์',
      caseSensitive: false,
    );
    final satangOnlyMatch = satangOnlyRegex.firstMatch(text);
    if (satangOnlyMatch != null) {
      final satang = satangOnlyMatch.group(1)?.padLeft(2, '0') ?? '00';
      return '0.$satang';
    }

    final numberRegex = RegExp(r'\d+(?:\.\d+)?');
    final numberMatch = numberRegex.firstMatch(text);
    return numberMatch?.group(0);
  }

  String? _extractDiscountPriceFromSpeech(String normalizedText) {
    // Promo 102 accepts only these speech styles:
    // - "ลดเหลือ <ราคา>"
    // - "ราคา <ราคา>"
    // - "<ราคา>"
    final hasAllowedKeyword = normalizedText.contains('ลดเหลือ') ||
        normalizedText.contains('ราคา');

    if (hasAllowedKeyword) {
      return _extractPriceWithBahtSatang(normalizedText);
    }

    // Fallback: accept plain number only, e.g. "79" / "79.50"
    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    return _extractPriceWithBahtSatang(normalizedText);
  }

  String? _extractDiscountPercentFromSpeech(String normalizedText) {
    // Promo 103 accepts:
    // - "ลด 35 %"
    // - "ลด 35"
    // - "35"
    // - "35%"
    final hasAllowedShape = normalizedText.contains('ลด') ||
        normalizedText.contains('%') ||
        normalizedText.contains('เปอร์เซ็นต์') ||
        RegExp(r'^\s*\d+(?:\.\d+)?\s*$').hasMatch(normalizedText);
    if (!hasAllowedShape) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  String? _extractDiscountAmountFromSpeech(String normalizedText) {
    // Discount-amount field (promo 104): accept discount wording or plain amount.
    final hasAllowedKeyword = normalizedText.contains('ลดราคา') ||
        normalizedText.contains('ลด') ||
        normalizedText.contains('บาท');
    if (hasAllowedKeyword) {
      return _extractPriceWithBahtSatang(normalizedText);
    }
    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;
    return _extractPriceWithBahtSatang(normalizedText);
  }

  String? _extractBundlePriceFromSpeech(String normalizedText) {
    // Promo 202 accepts:
    // - "99"
    // - "ลดเหลือ 99"
    // - "ราคา 99"
    // - "ซื้อคู่ 99"
    final hasAllowedKeyword = normalizedText.contains('ลดเหลือ') ||
        normalizedText.contains('ราคา') ||
        normalizedText.contains('ซื้อคู่');

    if (hasAllowedKeyword) {
      return _extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(r'^\s*\d+(?:\.\d+)?\s*$').hasMatch(
      normalizedText,
    );
    if (!plainNumberOnly) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  Map<String, String>? _extractMultiBundlePriceFromSpeech(String normalizedText) {
    // Promo 203 accepts keyword-based format:
    // "ราคา 20 บาท เมื่อซื้อครบ 50 ชิ้น" or "ราคา 20 บาท เมื่อซื้อครบ 50 บาท"
    if (!normalizedText.contains('ราคา') ||
        !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final conditionPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        _extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    if (discountValue == null) return null;

    String? conditionValue;
    if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
      conditionValue = _extractPriceWithBahtSatang(conditionPart);
    } else {
      conditionValue =
          RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0);
    }
    if (conditionValue == null) return null;

    final afterThresholdKeyword = normalizedText.split('เมื่อซื้อครบ').last;
    String conditionUnit = 'ชิ้น';
    if (afterThresholdKeyword.contains('บาท')) {
      conditionUnit = 'บาท';
    } else if (afterThresholdKeyword.contains('ชิ้น')) {
      conditionUnit = 'ชิ้น';
    }

    return {
      'discount': discountValue,
      'condition': conditionValue,
      'discountUnit': 'บาท',
      'conditionUnit': conditionUnit,
    };
  }

  String? _extractSpecialSetPriceFromSpeech(String normalizedText) {
    // Promo 204 accepts:
    // - "20"
    // - "ราคา 20"
    if (normalizedText.contains('ราคา')) {
      return _extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(r'^\s*\d+(?:\.\d+)?\s*$').hasMatch(
      normalizedText,
    );
    if (!plainNumberOnly) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  Map<String, String>? _extractPriceWhenThresholdMetFromSpeech(
    String normalizedText,
  ) {
    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;

    final discountPart = parts.first.trim();
    final conditionPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        _extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    if (discountValue == null) return null;

    final conditionValue =
        RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0);
    if (conditionValue == null) return null;

    return {
      'discount': discountValue,
      'condition': conditionValue,
      'discountUnit': 'บาท',
      'conditionUnit': 'ชิ้น',
    };
  }

  Map<String, String>? _extractNextItemSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    // Promo 205 accepts:
    // "ชิ้นที่ 2 ในราคา 50 บาท" (price supports satang)
    if (!normalizedText.contains('ชิ้นที่') ||
        !normalizedText.contains('ในราคา')) {
      return null;
    }

    final itemPart = normalizedText.split('ในราคา').first.trim();
    final pricePart = normalizedText.split('ในราคา').sublist(1).join(' ').trim();

    final stepUp =
        RegExp(r'\d+(?:\.\d+)?').firstMatch(itemPart)?.group(0);
    final price =
        _extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);

    if (stepUp == null || price == null) return null;

    return {
      'stepUp': stepUp,
      'discount': price,
      'discountUnit': 'บาท',
    };
  }

  Map<String, String>? _extractTradeInSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    // Promo 301 accepts:
    // "ราคา 20 จำนวน 20" (price supports satang)
    if (!normalizedText.contains('ราคา') || !normalizedText.contains('จำนวน')) {
      return null;
    }

    final parts = normalizedText.split('จำนวน');
    if (parts.length < 2) return null;
    final pricePart = parts.first.trim();
    final qtyPart = parts.sublist(1).join(' ').trim();

    final price =
        _extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);
    final quantity = RegExp(r'\d+').firstMatch(qtyPart)?.group(0);

    if (price == null || quantity == null) return null;

    return {
      'discount': price,
      'condition': quantity,
      'discountUnit': 'บาท',
    };
  }

  Map<String, String>? _extractMemberSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    // Promo 401 accepts:
    // "ราคา 100 บาท จำนวน 1"
    if (!normalizedText.contains('ราคา') || !normalizedText.contains('จำนวน')) {
      return null;
    }

    final parts = normalizedText.split('จำนวน');
    if (parts.length < 2) return null;
    final pricePart = parts.first.trim();
    final qtyPart = parts.sublist(1).join(' ').trim();

    final price =
        _extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);
    final quantity = RegExp(r'\d+').firstMatch(qtyPart)?.group(0);
    if (price == null || quantity == null) return null;

    return {
      'discount': price,
      'condition': quantity,
      'discountUnit': 'บาท',
    };
  }

  Map<String, String>? _extractMemberDiscountFromSpeech(String normalizedText) {
    // Promo 402 accepts:
    // - "ลดราคา 25 บาท/% จำนวน 2 ชิ้น"
    // - "ลด 25 บาท/% จำนวน 2 ชิ้น"
    if (!(normalizedText.contains('ลดราคา') || normalizedText.contains('ลด')) ||
        !normalizedText.contains('จำนวน')) {
      return null;
    }

    final parts = normalizedText.split('จำนวน');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final qtyPart = parts.sublist(1).join(' ').trim();

    String? discountValue;
    if (discountPart.contains('บาท') || discountPart.contains('สตางค์')) {
      discountValue = _extractPriceWithBahtSatang(discountPart);
    } else {
      discountValue =
          RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    }
    final quantity = RegExp(r'\d+').firstMatch(qtyPart)?.group(0);
    if (discountValue == null || quantity == null) return null;

    String discountUnit = 'บาท';
    if (discountPart.contains('%') || discountPart.contains('เปอร์เซ็นต์')) {
      discountUnit = '%';
    }

    return {
      'discount': discountValue,
      'condition': quantity,
      'discountUnit': discountUnit,
    };
  }

  String? _extractMaxDiscountCapFromSpeech(String normalizedText) {
    if (!(normalizedText.contains('ลดสูงสุด') ||
        normalizedText.contains('สูงสุด'))) {
      return null;
    }
    final capPart = normalizedText.split('สูงสุด').last.trim();
    return _extractPriceWithBahtSatang(capPart);
  }

  Map<String, String>? _extractGroupPercentDiscountFromSpeech(
    String normalizedText,
  ) {
    // Promo 502 accepts:
    // "ลดราคา 10 % ลดสูงสุด 2 บาท"
    // "ลด 10 % สูงสุด 2 บาท"
    if (!(normalizedText.contains('ลด') ||
            normalizedText.contains('ลดราคา')) ||
        !(normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'))) {
      return null;
    }

    final parts = normalizedText.split('สูงสุด');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final capPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    final maxCapValue = _extractPriceWithBahtSatang(capPart);
    if (discountValue == null || maxCapValue == null) return null;

    return {
      'discount': discountValue,
      'condition': maxCapValue,
      'discountUnit': '%',
      'conditionUnit': 'บาท',
    };
  }

  Map<String, String>? _extractGroupAmountDiscountWhenThresholdFromSpeech(
    String normalizedText,
  ) {
    // Promo 503 accepts:
    // - "ลด 100 บาท เมื่อซื้อครบ 1000 บาท"
    // - "ลดราคา 100 บาท เมื่อซื้อครบ 1000 บาท"
    if (!(normalizedText.contains('ลด') ||
            normalizedText.contains('ลดราคา')) ||
        !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final thresholdPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        _extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    final thresholdValue =
        _extractPriceWithBahtSatang(thresholdPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(thresholdPart)?.group(0);
    if (discountValue == null || thresholdValue == null) return null;

    return {
      'discount': discountValue,
      'condition': thresholdValue,
      'discountUnit': 'บาท',
      'conditionUnit': 'บาท',
    };
  }

  Map<String, String>? _extractGroupPercentDiscountWhenThresholdFromSpeech(
    String normalizedText,
  ) {
    // Promo 504 accepts:
    // - "ลด 10 % เมื่อซื้อครบ 100 บาท"
    // - "ลดราคา 10 % เมื่อซื้อครบ 100 บาท"
    // and optional max cap:
    // - "ลดสูงสุด 10 บาท" / "สูงสุด 10 บาท"
    final hasDiscountKeyword =
        normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา');
    if (!hasDiscountKeyword || !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final discountMatch = RegExp(
      r'(?:ลดราคา|ลด)\s*(\d+(?:\.\d+)?)\s*(?:%|เปอร์เซ็นต์)?',
    ).firstMatch(normalizedText);
    final thresholdMatch = RegExp(
      r'เมื่อซื้อครบ\s*([0-9]+(?:\.[0-9]+)?(?:\s*บาท(?:\s*[0-9]{1,2}\s*สตางค์)?)?)',
    ).firstMatch(normalizedText);
    final maxCapMatch = RegExp(
      r'(?:ลดสูงสุด|สูงสุด)\s*([0-9]+(?:\.[0-9]+)?(?:\s*บาท(?:\s*[0-9]{1,2}\s*สตางค์)?)?)',
    ).firstMatch(normalizedText);

    final discountValue = discountMatch?.group(1);
    final thresholdRaw = thresholdMatch?.group(1);
    final thresholdValue = thresholdRaw == null
        ? null
        : (_extractPriceWithBahtSatang(thresholdRaw) ??
            RegExp(r'\d+(?:\.\d+)?').firstMatch(thresholdRaw)?.group(0));
    if (discountValue == null || thresholdValue == null) return null;

    String? maxCapValue;
    final maxCapRaw = maxCapMatch?.group(1);
    if (maxCapRaw != null && maxCapRaw.trim().isNotEmpty) {
      maxCapValue =
          _extractPriceWithBahtSatang(maxCapRaw) ??
          RegExp(r'\d+(?:\.\d+)?').firstMatch(maxCapRaw)?.group(0);
    }

    return {
      'discount': discountValue,
      'condition': thresholdValue,
      'discountUnit': '%',
      'conditionUnit': 'บาท',
      if (maxCapValue != null) 'maxCap': maxCapValue,
    };
  }

  String? _extractGroupAmountDiscountFromSpeech(String normalizedText) {
    // Promo 501 accepts:
    // - "20"
    // - "ลด 20"
    // - "ลดราคา 20"
    if (normalizedText.contains('ลดราคา') || normalizedText.contains('ลด ')) {
      return _extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(
      normalizedText,
    );
    if (!plainNumberOnly) return null;

    return _extractPriceWithBahtSatang(normalizedText);
  }

  String? _extractFreeQuantityFromSpeech(String normalizedText) {
    // Promo 302 accepts:
    // - "รับฟรีจำนวน 2 ชิ้น"
    // - "2 ชิ้น"
    // - "2"
    if (normalizedText.contains('รับฟรีจำนวน') ||
        normalizedText.contains('รับฟรี') ||
        normalizedText.contains('ชิ้น')) {
      final qtyMatch = RegExp(r'\d+').firstMatch(normalizedText);
      return qtyMatch?.group(0);
    }

    final plainNumberOnly = RegExp(r'^\s*\d+\s*$').hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    final qtyMatch = RegExp(r'\d+').firstMatch(normalizedText);
    return qtyMatch?.group(0);
  }

  Map<String, String>? _extractTradeInFreeWhenThresholdFromSpeech(
    String normalizedText,
  ) {
    // Promo 303 accepts:
    // - "รับฟรีจำนวน 2 ชิ้น เมื่อซื้อครบ 50 ชิ้น/บาท"
    // - "รับฟรี 2 ชิ้น เมื่อซื้อครบ 50 ชิ้น/บาท"
    if (!(normalizedText.contains('รับฟรี') ||
            normalizedText.contains('รับฟร')) ||
        !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;
    final freePart = parts.first.trim();
    final conditionPart = parts.sublist(1).join(' ').trim();

    final freeQtyFromKeyword = RegExp(
      r'รับฟร\S*(?:\s*จำนวน)?\s*(\d+)',
    ).firstMatch(normalizedText)?.group(1);
    final freeQty =
        freeQtyFromKeyword ??
        RegExp(r'\d+').firstMatch(freePart)?.group(0);
    if (freeQty == null) return null;

    String? conditionValue;
    String conditionUnit = 'ชิ้น';
    if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
      conditionValue = _extractPriceWithBahtSatang(conditionPart);
      conditionUnit = 'บาท';
    } else {
      conditionValue =
          RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0);
      conditionUnit = 'ชิ้น';
    }
    if (conditionValue == null) return null;

    return {
      'discount': freeQty,
      'condition': conditionValue,
      'conditionUnit': conditionUnit,
    };
  }

  Map<String, String>? _extractVoiceInputByPromo(
    int promoId,
    String normalizedText,
  ) {
    final numbers = _extractNumbersFromPromoSpeech(normalizedText);
    String first() => numbers[0];
    String second() => numbers.length > 1 ? numbers[1] : '';

    switch (promoId) {
      case 102:
        final discount = _extractDiscountPriceFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 103:
        final discount = _extractDiscountPercentFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': '%'};
      case 104:
        final discount = _extractDiscountAmountFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 105:
        if (numbers.length < 2) return null;
        return {'discount': first(), 'condition': second()};
      case 504:
        final parsed504 = _extractGroupPercentDiscountWhenThresholdFromSpeech(
          normalizedText,
        );
        if (parsed504 == null) return null;
        return parsed504;
      case 503:
        final parsed503 = _extractGroupAmountDiscountWhenThresholdFromSpeech(
          normalizedText,
        );
        if (parsed503 == null) return null;
        return parsed503;
      case 203:
        return _extractMultiBundlePriceFromSpeech(normalizedText);
      case 106:
        final parsed106 = _extractPriceWhenThresholdMetFromSpeech(normalizedText);
        if (parsed106 != null) return parsed106;
        if (numbers.length < 2) return null;
        return {
          'discount': first(),
          'condition': second(),
          'discountUnit': 'บาท',
          'conditionUnit': 'ชิ้น',
        };
      case 201:
        if (numbers.length < 2) return null;
        return {'buy': first(), 'free': second()};
      case 202:
        final discount = _extractBundlePriceFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 204:
        final discount = _extractSpecialSetPriceFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 501:
        final discount = _extractGroupAmountDiscountFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 302:
        final freeQty = _extractFreeQuantityFromSpeech(normalizedText);
        if (freeQty == null) return null;
        return {'discount': freeQty};
      case 205:
        final parsed205 = _extractNextItemSpecialPriceFromSpeech(normalizedText);
        if (parsed205 == null) return null;
        return parsed205;
      case 301:
        final parsed301 = _extractTradeInSpecialPriceFromSpeech(normalizedText);
        if (parsed301 == null) return null;
        return parsed301;
      case 401:
        final parsed401 = _extractMemberSpecialPriceFromSpeech(normalizedText);
        if (parsed401 == null) return null;
        return parsed401;
      case 402:
        final parsed402 = _extractMemberDiscountFromSpeech(normalizedText);
        if (parsed402 == null) return null;
        return parsed402;
      case 303:
        final parsed303 = _extractTradeInFreeWhenThresholdFromSpeech(
          normalizedText,
        );
        if (parsed303 == null) return null;
        return parsed303;
      case 502:
        final parsed502 = _extractGroupPercentDiscountFromSpeech(normalizedText);
        if (parsed502 == null) return null;
        return parsed502;
      default:
        if (numbers.isEmpty) return null;
        return {
          'discount': first(),
          if (numbers.length > 1) 'condition': second(),
        };
    }
  }

  bool _applySingleFieldVoiceEdit(int promoId, String normalizedText) {
    final numbers = _extractNumbersFromPromoSpeech(normalizedText);
    final amountFromSpeech = _extractPriceWithBahtSatang(normalizedText);
    if (numbers.isEmpty && amountFromSpeech == null) return false;

    String pickValue() {
      if (amountFromSpeech != null &&
          (normalizedText.contains('บาท') || normalizedText.contains('สตางค์'))) {
        return amountFromSpeech;
      }
      return numbers.first;
    }

    final wantsDiscount = normalizedText.contains('ลด ') ||
        (promoId == 106 && normalizedText.contains('ราคา'));
    final wantsCondition = normalizedText.contains('เมื่อซื้อครบ');
    final wantsBuy = promoId == 201 &&
        normalizedText.contains('ซื้อ') &&
        !normalizedText.contains('แถม');
    final wantsFree = promoId == 201 &&
        normalizedText.contains('แถม') &&
        !normalizedText.contains('ซื้อ');
    final wantsFreeQty303 = promoId == 303 &&
        (normalizedText.contains('รับฟรี') ||
            normalizedText.contains('รับฟร'));
    final wantsStepUp = promoId == 205 && normalizedText.contains('ชิ้นที่');
    final wantsStepUpPrice = promoId == 205 && normalizedText.contains('ในราคา');
    final wantsPrice = (promoId == 301 || promoId == 203) &&
        normalizedText.contains('ราคา');
    final wantsQuantity = promoId == 301 && normalizedText.contains('จำนวน');
    final wantsPrice401 = promoId == 401 && normalizedText.contains('ราคา');
    final wantsQuantity401 = promoId == 401 && normalizedText.contains('จำนวน');
    final wantsQuantity402 = promoId == 402 && normalizedText.contains('จำนวน');
    final wantsDiscount502 = promoId == 502 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsMaxCap502 = promoId == 502 &&
        (normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'));
    final wantsDiscount503 = promoId == 503 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsCondition503 =
        promoId == 503 && normalizedText.contains('เมื่อซื้อครบ');
    final wantsDiscount504 = promoId == 504 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsCondition504 =
        promoId == 504 && normalizedText.contains('เมื่อซื้อครบ');
    final wantsMaxCap504 = promoId == 504 &&
        (normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'));

    if (!wantsDiscount &&
        !wantsCondition &&
        !wantsBuy &&
        !wantsFree &&
        !wantsFreeQty303 &&
        !wantsStepUp &&
        !wantsStepUpPrice &&
        !wantsPrice &&
        !wantsQuantity &&
        !wantsPrice401 &&
        !wantsQuantity401 &&
        !wantsQuantity402 &&
        !wantsDiscount502 &&
        !wantsMaxCap502 &&
        !wantsDiscount503 &&
        !wantsCondition503 &&
        !wantsDiscount504 &&
        !wantsCondition504 &&
        !wantsMaxCap504) {
      return false;
    }

    setState(() {
      if (wantsDiscount) {
        _promoDiscountController.text = pickValue();
        if (promoId == 106) {
          _selectedDiscountUnit = 'บาท';
        } else if (normalizedText.contains('เปอร์เซ็นต์') ||
            normalizedText.contains('%')) {
          _selectedDiscountUnit = '%';
        } else if (normalizedText.contains('บาท') ||
            normalizedText.contains('สตางค์')) {
          _selectedDiscountUnit = 'บาท';
        }
      }

      if (wantsCondition) {
        final conditionPart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').last.trim()
            : normalizedText;
        String? conditionValue;
        if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
          conditionValue = _extractPriceWithBahtSatang(conditionPart);
        } else {
          conditionValue =
              RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0);
        }
        if (conditionValue != null) {
          _promoConditionController.text = conditionValue;
        }
        if (promoId == 106) {
          _selectedConditionUnit = 'ชิ้น';
        } else if (normalizedText.contains('ชิ้น')) {
          _selectedConditionUnit = 'ชิ้น';
        } else if (normalizedText.contains('บาท') ||
            normalizedText.contains('สตางค์')) {
          _selectedConditionUnit = 'บาท';
        }
      }

      if (wantsBuy && promoId == 201) {
        _promoBuyController.text = numbers.first;
      }

      if (wantsFree && promoId == 201) {
        _promoFreeController.text = numbers.first;
      }

      if (wantsFreeQty303 && promoId == 303) {
        final freePart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').first.trim()
            : normalizedText;
        final freeQty = RegExp(r'\d+').firstMatch(freePart)?.group(0);
        if (freeQty != null) {
          _promoDiscountController.text = freeQty;
        }
      }

      if (wantsStepUp && promoId == 205) {
        _stepUpController.text = numbers.first;
      }

      if (wantsStepUpPrice && promoId == 205) {
        _promoDiscountController.text = pickValue();
        _selectedDiscountUnit = 'บาท';
      }

      if (wantsPrice && promoId == 301) {
        _promoDiscountController.text = pickValue();
        _selectedDiscountUnit = 'บาท';
      }

      if (wantsPrice && promoId == 203) {
        _promoDiscountController.text = pickValue();
        _selectedDiscountUnit = 'บาท';
      }

      if (wantsQuantity && promoId == 301) {
        _promoConditionController.text = numbers.first;
      }

      if (wantsPrice401 && promoId == 401) {
        _promoDiscountController.text = pickValue();
        _selectedDiscountUnit = 'บาท';
      }

      if (wantsQuantity401 && promoId == 401) {
        _promoConditionController.text = numbers.first;
      }

      if (wantsQuantity402 && promoId == 402) {
        _promoConditionController.text = numbers.first;
      }

      if (wantsDiscount502 && promoId == 502) {
        final discountPart = normalizedText.contains('สูงสุด')
            ? normalizedText.split('สูงสุด').first.trim()
            : normalizedText;
        final discountValue =
            RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
        if (discountValue != null) {
          _promoDiscountController.text = discountValue;
        }
        _selectedDiscountUnit = '%';
      }

      if (wantsMaxCap502 && promoId == 502) {
        final maxCap = _extractMaxDiscountCapFromSpeech(normalizedText);
        if (maxCap != null) {
          _promoConditionController.text = maxCap;
        }
      }

      if (wantsDiscount503 && promoId == 503) {
        final discountPart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').first.trim()
            : normalizedText;
        final discountValue = _extractPriceWithBahtSatang(discountPart);
        if (discountValue != null) {
          _promoDiscountController.text = discountValue;
        }
        _selectedDiscountUnit = 'บาท';
      }

      if (wantsCondition503 && promoId == 503) {
        final conditionPart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').last.trim()
            : normalizedText;
        final conditionValue = _extractPriceWithBahtSatang(conditionPart);
        if (conditionValue != null) {
          _promoConditionController.text = conditionValue;
        }
        _selectedConditionUnit = 'บาท';
      }

      if (wantsDiscount504 && promoId == 504) {
        final discountPart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').first.trim()
            : normalizedText;
        final discountValue =
            RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
        if (discountValue != null) {
          _promoDiscountController.text = discountValue;
        }
        _selectedDiscountUnit = '%';
      }

      if (wantsCondition504 && promoId == 504) {
        final conditionPart = normalizedText.contains('เมื่อซื้อครบ')
            ? normalizedText.split('เมื่อซื้อครบ').last.split('สูงสุด').first.trim()
            : normalizedText;
        final conditionValue = _extractPriceWithBahtSatang(conditionPart);
        if (conditionValue != null) {
          _promoConditionController.text = conditionValue;
        }
        _selectedConditionUnit = 'บาท';
      }

      if (wantsMaxCap504 && promoId == 504) {
        final maxCap = _extractMaxDiscountCapFromSpeech(normalizedText);
        if (maxCap != null) {
          _promoMaxCapController.text = maxCap;
        }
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

    if (promoId == 103 || promoId == 502 || promoId == 504) {
      _selectedDiscountUnit = '%';
    } else if (promoId == 104 ||
        promoId == 106 ||
        promoId == 202 ||
        promoId == 203 ||
        promoId == 501 ||
        promoId == 503) {
      _selectedDiscountUnit = 'บาท';
    }
  }

  void _applyPromoSpeechToFields(String speechText) {
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return;

    final normalizedText = _normalizePromoVoiceText(speechText);
    final parsed = _extractVoiceInputByPromo(promoId, normalizedText);
    if (parsed == null) {
      // For promo 303, avoid fallback partial parsing when full pattern fails,
      // otherwise both fields can accidentally get the same number.
      if (promoId == 303 &&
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

  @override
  void dispose() {
    _promoSpeech.cancelListening(onListeningStatusChange: () {});
    _groupNameController.removeListener(_validateGroupName);
    _groupNameController.dispose();
    _promoDiscountController.dispose();
    _promoBuyController.dispose();
    _promoFreeController.dispose();
    _stepUpController.dispose();
    _viewModel.dispose();
    _promoConditionController.dispose();
    _promoMaxCapController.dispose();
    super.dispose();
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
        _viewModel.removeItemById(itemId);
      });
    }
  }

  Future<void> _scanAndShowDialog() async {
    await _showAddItemDialog();
  }

  Future<void> _showAddItemDialog({
    Map<String, dynamic>? itemToEdit,
    String? initialBarcode,
    Map<String, dynamic>? initialTemplate,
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
      if (initialTemplate != null) {
        _nameController.text = (initialTemplate['name'] ?? '').toString();
        _priceController.text = (initialTemplate['price'] ?? '').toString();
      }
    }

    Future<String?> _scanBarcodeDialog(BuildContext context) async {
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
            Future<void> _handleListenDialog() async {
              if (_isListening) {
                await _speechMain.stopListening(
                  onListeningStatusChange: () =>
                      setDialogState(() => _isListening = false),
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
                  onListeningStatusChange: () =>
                      setDialogState(() => _isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      if (parsedResult.containsKey('name')) {
                        _nameController.text = parsedResult['name'] ?? '';
                      }
                      if (parsedResult.containsKey('price')) {
                        _priceController.text = parsedResult['price'] ?? '';
                      }
                      if (parsedResult.containsKey('quantity')) {
                        _quantityController.text =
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

                                final itemInDb = await _viewModel
                                    .findItemByBarcode(
                                      barcode: barcode,
                                      listId: widget.listId,
                                      historyId: widget.historyId,
                                    );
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
                                  final templateItem = await _viewModel
                                      .findLatestItemTemplateByBarcode(barcode);
                                  if (!mounted) return;
                                  setDialogState(
                                    () {
                                      _barcodeController.text = barcode;
                                      if (templateItem != null) {
                                        _nameController.text =
                                            (templateItem['name'] ?? '')
                                                .toString();
                                        _priceController.text =
                                            (templateItem['price'] ?? '')
                                                .toString();
                                      }
                                    },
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
                              style: DefaultTextStyle.of(context).style
                                  .copyWith(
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
                                    backgroundColor: _isListening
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
                      bool isDuplicateInUIList = _viewModel.isDuplicateInGroup(
                        newItemName,
                        editingItemId: isEditingItem ? currentItemId : null,
                      );

                      if (isDuplicateInUIList) {
                        _showErrorDialog(
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในกลุ่มนี้แล้ว',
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

    if (resultData != null) {
      //แมปสินค้า
      setState(() {
        _viewModel.upsertItem(
          resultData: resultData,
          isEditingItem: isEditingItem,
          listId: widget.listId,
          historyId: widget.historyId,
          promoGroupName: _groupNameController.text.trim(),
        );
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
                  onListeningStatusChange: () =>
                      setDialogState(() => _isListening = false),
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
                  onListeningStatusChange: () =>
                      setDialogState(() => _isListening = true),
                  onResult: (parsedResult) {
                    setDialogState(() {
                      if (parsedResult.containsKey('name')) {
                        _nameController.text = parsedResult['name'] ?? '';
                      }
                      if (parsedResult.containsKey('price')) {
                        _priceController.text = parsedResult['price'] ?? '';
                      }
                      if (parsedResult.containsKey('quantity')) {
                        _quantityController.text =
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
                              style: DefaultTextStyle.of(context).style
                                  .copyWith(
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
                                    backgroundColor: _isListening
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
                      bool isDuplicateInUIList = _viewModel.isDuplicateInGroup(
                        newItemName,
                        editingItemId: isEditingItem ? currentItemId : null,
                      );

                      if (isDuplicateInUIList) {
                        _showErrorDialog(
                          //ชื่อสินค้าซํ้า
                          dialogContext,
                          'ชื่อสินค้าซ้ำ',
                          'มีสินค้าชื่อ "$newItemName" อยู่ในกลุ่มนี้แล้ว',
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
                        if (!mounted) return;
                        _showErrorDialog(
                          //ชื่อในกลุ่มซํ้าในmain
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
        _viewModel.upsertItem(
          resultData: resultData,
          isEditingItem: isEditingItem,
          listId: widget.listId,
          historyId: widget.historyId,
          promoGroupName: _groupNameController.text.trim(),
        );
      });
    }
  }

  Future<bool> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return false;
    }
    final groupName = _groupNameController.text.trim();
    final conditionValue = _buildConditionValueForSave();
    try {
      final result = await _viewModel.saveChanges(
        groupName: groupName,
        listId: widget.listId,
        historyId: widget.historyId,
        conditionValue: conditionValue,
      );
      if (!result.success) {
        if (mounted) {
          _showErrorDialog(
            context,
            result.errorTitle ?? 'เกิดข้อผิดพลาด',
            result.errorMessage ?? 'ไม่สามารถบันทึกข้อมูลได้',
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

  String? _buildConditionValueForSave() {
    if (_selectedCatalogPromoId == 102) {
      final raw = _promoDiscountController.text.trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      return raw;
    }
    if (_selectedCatalogPromoId == 103) {
      final raw = _promoDiscountController.text.trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0 || value > 100) return null;
      return '$raw:pct';
    }
    if (_selectedCatalogPromoId == 104) {
      final raw = _promoDiscountController.text.trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      return '$raw:bath';
    }
    if (_selectedCatalogPromoId == 105) {
      final discountRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final discountValue = double.tryParse(discountRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (discountValue == null || discountValue <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      final discountUnitToken = _selectedDiscountUnit == 'บาท' ? 'bath' : 'pct';
      final thresholdUnitToken = _selectedConditionUnit == 'บาท'
          ? 'bath'
          : 'unit';
      return '$discountRaw:$discountUnitToken:$thresholdRaw:$thresholdUnitToken';
    }
    if (_selectedCatalogPromoId == 202) {
      final targetPriceRaw = _promoDiscountController.text.trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      return '$targetPriceRaw:bath:2:unit';
    }
    if (_selectedCatalogPromoId == 203) {
      final targetPriceRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:unit';
    }
    if (_selectedCatalogPromoId == 205) {
      final nthRaw = _stepUpController.text.trim();
      final specialPriceRaw = _promoDiscountController.text.trim();
      final nth = int.tryParse(nthRaw);
      final specialPrice = double.tryParse(specialPriceRaw);
      if (nth == null || nth <= 1) return null;
      if (specialPrice == null || specialPrice < 0) return null;
      return '$nthRaw:$specialPriceRaw';
    }
    if (_selectedCatalogPromoId == 106) {
      final targetPriceRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:unit';
    }
    if (_selectedCatalogPromoId == 201) {
      final buyQty = int.tryParse(_promoBuyController.text.trim());
      final freeQty = int.tryParse(_promoFreeController.text.trim());
      if (buyQty == null || freeQty == null) return null;
      if (buyQty <= 0 || freeQty <= 0) return null;
      return '$buyQty:$freeQty';
    }
    if (_selectedCatalogPromoId == 301) {
      final specialPriceRaw = _promoDiscountController.text.trim();
      final maxRedeemQtyRaw = _promoConditionController.text.trim();
      final specialPrice = double.tryParse(specialPriceRaw);
      final maxRedeemQty = int.tryParse(maxRedeemQtyRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxRedeemQty == null || maxRedeemQty <= 0) return null;
      return '$specialPriceRaw:$maxRedeemQtyRaw';
    }
    if (_selectedCatalogPromoId == 302) {
      final freeQtyRaw = _promoDiscountController.text.trim();
      if (freeQtyRaw.isEmpty) return '';
      final freeQty = int.tryParse(freeQtyRaw);
      if (freeQty == null || freeQty <= 0) return null;
      return freeQtyRaw;
    }
    if (_selectedCatalogPromoId == 303) {
      final freeQtyRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) {
        return null;
      }
      if (threshold == null || threshold <= 0) return null;
      final thresholdUnitToken = _selectedConditionUnit == 'บาท'
          ? 'bath'
          : 'unit';
      return '$freeQtyRaw:$thresholdRaw:$thresholdUnitToken';
    }
    if (_selectedCatalogPromoId == 401) {
      final specialPriceRaw = _promoDiscountController.text.trim();
      final maxDiscountQtyRaw = _promoConditionController.text.trim();
      final specialPrice = double.tryParse(specialPriceRaw);
      final maxDiscountQty = int.tryParse(maxDiscountQtyRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxDiscountQty == null || maxDiscountQty <= 0) return null;
      return '$specialPriceRaw:$maxDiscountQtyRaw';
    }
    if (_selectedCatalogPromoId == 402) {
      final maxDiscountQtyRaw = _promoConditionController.text.trim();
      final discountRaw = _promoDiscountController.text.trim();
      final maxDiscountQty = int.tryParse(maxDiscountQtyRaw);
      final discountValue = double.tryParse(discountRaw);
      if (maxDiscountQty == null || maxDiscountQty <= 0) return null;
      if (discountValue == null || discountValue <= 0) return null;
      final unitToken = _selectedDiscountUnit == 'บาท' ? 'bath' : 'pct';
      if (unitToken == 'pct' && discountValue > 100) return null;
      return '$maxDiscountQtyRaw:$unitToken:$discountRaw';
    }
    if (_selectedCatalogPromoId == 501) {
      final amountRaw = _promoDiscountController.text.trim();
      final amount = double.tryParse(amountRaw);
      if (amount == null || amount <= 0) return null;
      return amountRaw;
    }
    if (_selectedCatalogPromoId == 502) {
      final percentRaw = _promoDiscountController.text.trim();
      final maxCapRaw = _promoConditionController.text.trim();
      final percent = double.tryParse(percentRaw);
      if (percent == null || percent <= 0 || percent > 100) return null;
      if (maxCapRaw.isEmpty) return percentRaw;
      final maxCap = double.tryParse(maxCapRaw);
      if (maxCap == null || maxCap <= 0) return null;
      return '$percentRaw:$maxCapRaw';
    }
    if (_selectedCatalogPromoId == 503) {
      final amountRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final amount = double.tryParse(amountRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (amount == null || amount <= 0) return null;
      if (threshold == null || threshold <= 0) return null;
      return '$amountRaw:$thresholdRaw';
    }
    if (_selectedCatalogPromoId == 504) {
      final percentRaw = _promoDiscountController.text.trim();
      final thresholdRaw = _promoConditionController.text.trim();
      final maxCapRaw = _promoMaxCapController.text.trim();
      final percent = double.tryParse(percentRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (percent == null || percent <= 0 || percent > 100) return null;
      if (threshold == null || threshold <= 0) return null;
      if (maxCapRaw.isNotEmpty) {
        final maxCap = double.tryParse(maxCapRaw);
        if (maxCap == null || maxCap <= 0) return null;
        return '$percentRaw:$thresholdRaw:$maxCapRaw';
      }
      return '$percentRaw:$thresholdRaw';
    }
    return '';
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
              if (saveSuccess) {
                if (mounted) Navigator.of(dialogContext).pop('save_and_exit');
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
                    DropdownButtonFormField<int>(
                      value: _selectedPromoTypeId,
                      hint: Text(
                        'เลือกประเภทโปรโมชัน',
                        style: GoogleFonts.kanit(color: Colors.grey[600]),
                      ),
                      items: _promotionTypes.map((Map<String, dynamic> row) {
                        final id = row['promo_type_id'] as int;
                        final name = row['promo_type_name'] as String;
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(name, style: GoogleFonts.kanit()),
                        );
                      }).toList(),
                      onChanged: (int? newValue) async {
                        if (newValue != null) {
                          await _viewModel.setPromoTypeAndLoadPromotions(
                            newValue,
                          );
                          if (mounted) setState(() {});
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
                        labelText: 'ประเภทโปรโมชัน',
                      ),
                    ),
                    if (_selectedPromoTypeId != null) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _selectedCatalogPromoId,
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
                            child: Text(label, style: GoogleFonts.kanit()),
                          );
                        }).toList(),
                        onChanged: _availablePromotions.isEmpty
                            ? null
                            : (int? newValue) {
                                setState(() {
                                  _didHydrateConditionFromDb = false;
                                  _viewModel.setCatalogPromoId(newValue);
                                  if (newValue != 201) {
                                    _promoBuyController.clear();
                                    _promoFreeController.clear();
                                  }
                                  if (newValue != 105 &&
                                      newValue != 106 &&
                                      newValue != 203 &&
                                      newValue != 301 &&
                                      newValue != 303 &&
                                      newValue != 401 &&
                                      newValue != 402 &&
                                      newValue != 502 &&
                                      newValue != 503 &&
                                      newValue != 504) {
                                    _promoConditionController.clear();
                                  }
                                  if (newValue != 504) {
                                    _promoMaxCapController.clear();
                                  }
                                  if (newValue != 205) {
                                    _stepUpController.clear();
                                  }
                                  if (newValue != 102 &&
                                      newValue != 103 &&
                                      newValue != 104) {
                                    _promoDiscountController.clear();
                                  }
                                  if (newValue == 103) {
                                    _selectedDiscountUnit = '%';
                                  } else if (newValue == 104) {
                                    _selectedDiscountUnit = 'บาท';
                                  } else if (newValue == 105) {
                                    _selectedDiscountUnit ??= '%';
                                    _selectedConditionUnit ??= 'ชิ้น';
                                  } else if (newValue == 106) {
                                    _selectedDiscountUnit = 'บาท';
                                    _selectedConditionUnit ??= 'ชิ้น';
                                  } else if (newValue == 202) {
                                    _selectedDiscountUnit = 'บาท';
                                  } else if (newValue == 203) {
                                    _selectedDiscountUnit = 'บาท';
                                    _selectedConditionUnit = 'ชิ้น';
                                  } else if (newValue == 303) {
                                    _selectedConditionUnit ??= 'ชิ้น';
                                  } else if (newValue == 402) {
                                    _selectedDiscountUnit ??= '%';
                                  } else if (newValue == 502) {
                                    _selectedDiscountUnit = '%';
                                  } else if (newValue == 501 ||
                                      newValue == 503) {
                                    _selectedDiscountUnit = 'บาท';
                                  } else if (newValue == 504) {
                                    _selectedDiscountUnit = '%';
                                    _selectedConditionUnit = 'บาท';
                                  }
                                  if (newValue == 201 ||
                                      newValue == 202 ||
                                      newValue == 102 ||
                                      newValue == 103 ||
                                      newValue == 104 ||
                                      newValue == 105 ||
                                      newValue == 203 ||
                                      newValue == 301 ||
                                      newValue == 302 ||
                                      newValue == 303 ||
                                      newValue == 401 ||
                                      newValue == 402 ||
                                      newValue == 501 ||
                                      newValue == 502 ||
                                      newValue == 503 ||
                                      newValue == 504 ||
                                      newValue == 205 ||
                                      newValue == 106) {
                                    _hydrateConditionFieldsFromExistingGroup();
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
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'โปรโมชัน',
                        ),
                      ),
                      if (_selectedCatalogPromoId != null) ...[
                        const SizedBox(height: 12),
                        PromotionFieldsSection(
                          promoId: _selectedCatalogPromoId,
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
                ),
              ),
              if (!_isBillLevelPromo501To504) ...[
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
                  child: _isLoading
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
                            final String quantity = (item['quantity'] ?? 1)
                                .toString();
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
                                  'x$quantity ฿$price',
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
                                          _showNoBarcodeDialog(itemToEdit: item);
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
            ],
          ),
        ),
        floatingActionButton: _isBillLevelPromo501To504
            ? null
            : Padding(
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
                      onTap: !_isInputUnlocked ? null : _scanAndShowDialog,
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
                      onTap: !_isInputUnlocked ? null : _showNoBarcodeDialog,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
