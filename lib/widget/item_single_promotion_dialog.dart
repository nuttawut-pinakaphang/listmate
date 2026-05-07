import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/models/item_single_promo_result.dart';
import 'package:listmate/models/promotion_condition_draft.dart';
import 'package:listmate/repositories/promotion_repository.dart';
import 'package:listmate/services/promotion_condition_codec_service.dart';
import 'package:listmate/services/promotion_voice_parser_service.dart';
import 'package:listmate/widget/promotion__fields_section.dart';
import 'package:listmate/widget/voice.dart';

bool _isBillReceiptPromoTypeId(int promoTypeId) => promoTypeId == 4;
bool _isPromotionType20To40(int promoTypeId) =>
    promoTypeId >= 20 && promoTypeId <= 40;

int _firstDigitOfPromoId(int promoId) {
  final text = promoId.abs().toString();
  if (text.isEmpty) return 0;
  return int.tryParse(text[0]) ?? 0;
}

List<Map<String, dynamic>> _filterTypesForItemSingle(
  List<Map<String, dynamic>> types,
) => types
    .where((t) => !_isBillReceiptPromoTypeId(t['promo_type_id'] as int))
    .toList();

List<Map<String, dynamic>> _filterPromosForItemSingle(
  List<Map<String, dynamic>> promos,
) => promos.where((p) {
  final promoId = p['promo_id'] as int? ?? 0;
  final promoTypeId = p['promo_type_id'] as int? ?? 0;

  // type 4 = group only
  if (promoTypeId == 4) return false;

  // type 20-40 = ใช้ได้ทั้งเดี่ยวและกลุ่ม
  if (promoTypeId >= 20 && promoTypeId <= 40) return true;

  // type 1-3 = แยกเดี่ยว/กลุ่มด้วยเลขหลักแรกของ promo_id
  if (promoTypeId >= 1 && promoTypeId <= 3) {
    return _firstDigitOfPromoId(promoId) == 1;
  }

  // fallback เดิม
  final isSingleByRange =
      (promoId >= 100 && promoId <= 499) ||
      (promoId >= 1000 && promoId <= 1999);
  return isSingleByRange;
}).toList();

// (โปรเซต 2204)
Future<ItemSinglePromoResult?> showItemSinglePromotionDialog(
  BuildContext context, {
  ItemSinglePromoResult? initial,
}) {
  return showDialog<ItemSinglePromoResult>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => ItemSinglePromotionDialog(initial: initial),
  );
}

class ItemSinglePromotionDialog extends StatefulWidget {
  final ItemSinglePromoResult? initial;

  const ItemSinglePromotionDialog({super.key, this.initial});

  @override
  State<ItemSinglePromotionDialog> createState() =>
      _ItemSinglePromotionDialogState();
}

class _ItemSinglePromotionDialogState extends State<ItemSinglePromotionDialog> {
  final PromotionRepository _repository = PromotionRepository();

  List<Map<String, dynamic>> _promotionTypes = [];
  List<Map<String, dynamic>> _availablePromotions = [];

  int? _selectedPromoTypeId;
  int? _selectedCatalogPromoId;

  final _promoDiscountController = TextEditingController();
  final _promoBuyController = TextEditingController();
  final _promoFreeController = TextEditingController();
  final _promoConditionController = TextEditingController();
  final _promoMaxCapController = TextEditingController();
  final _stepUpController = TextEditingController();

  String? _selectedDiscountUnit = '%';
  String? _selectedConditionUnit = 'ชิ้น';

  final _formKey = GlobalKey<FormState>();
  bool _didAttemptSave = false;
  bool _loading = true;
  String _selectedCatalogName = '';

  final SpeechWrapper _promoSpeech = SpeechWrapper();
  bool _isListeningPromoFields = false;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final types = await _repository.getAllPromotionTypes();
    if (!mounted) return;
    setState(() {
      _promotionTypes = _filterTypesForItemSingle(types);
      _loading = false;
    });
    final init = widget.initial;
    if (init != null) {
      await _applyInitial(init);
    }
  }

  Future<void> _applyInitial(ItemSinglePromoResult init) async {
    int? typeId;
    for (final row in _promotionTypes) {
      final id = row['promo_type_id'] as int;
      final promos = await _repository.getPromotionsByTypeId(id);
      if (promos.any((p) => p['promo_id'] == init.promoId)) {
        typeId = id;
        break;
      }
    }
    if (typeId == null) return;
    final promos = await _repository.getPromotionsByTypeId(typeId);
    final filtered = _filterPromosForItemSingle(promos);
    String catName = '';
    for (final p in filtered) {
      if (p['promo_id'] == init.promoId) {
        catName = (p['promo_name'] as String?) ?? '';
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _selectedPromoTypeId = typeId;
      _availablePromotions = filtered;
      _selectedCatalogPromoId = init.promoId;
      _selectedCatalogName = catName;
    });
    _hydrateFieldsFromCondition(init.promoId, init.conditionValue);
  }

  void _hydrateFieldsFromCondition(int promoId, String raw) {
    final draft = PromotionConditionCodecService.decode(
      promoId: promoId,
      raw: raw,
    );
    if (draft == null) return;
    if (draft.discount != null) _promoDiscountController.text = draft.discount!;
    if (draft.condition != null)
      _promoConditionController.text = draft.condition!;
    if (draft.maxCap != null) _promoMaxCapController.text = draft.maxCap!;
    if (draft.buy != null) _promoBuyController.text = draft.buy!;
    if (draft.free != null) _promoFreeController.text = draft.free!;
    if (draft.stepUp != null) _stepUpController.text = draft.stepUp!;
    if (draft.discountUnit != null) _selectedDiscountUnit = draft.discountUnit;
    if (draft.conditionUnit != null)
      _selectedConditionUnit = draft.conditionUnit;
  }

  @override
  void dispose() {
    _promoDiscountController.dispose();
    _promoBuyController.dispose();
    _promoFreeController.dispose();
    _promoConditionController.dispose();
    _promoMaxCapController.dispose();
    _stepUpController.dispose();
    _promoSpeech.cancelListening(onListeningStatusChange: () {});
    super.dispose();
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
    _promoDiscountController.clear();
    _promoConditionController.clear();
    _promoMaxCapController.clear();
    _promoBuyController.clear();
    _promoFreeController.clear();
    _stepUpController.clear();

    if (promoId == 3402) {
      _selectedDiscountUnit = '%';
    } else if (promoId == 1102 ||
        promoId == 1103 ||
        promoId == 2101 ||
        promoId == 2102) {
      _selectedDiscountUnit = 'บาท';
    } else if (promoId == 1203 ||
        promoId == 1204 ||
        promoId == 2202 ||
        promoId == 2203 ||
        promoId == 202 ||
        promoId == 3401 ||
        promoId == 3403 ||
        promoId == 3404 ||
        promoId == 1101) {
      _selectedDiscountUnit = 'บาท';
    }
    if (promoId == 1302 || promoId == 2302) {
      _selectedConditionUnit = 'บาท';
    }
  }

  void _applyPromoSpeechToFields(String speechText) {
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return;

    final normalizedText = _normalizePromoVoiceText(speechText);
    final parsed = _extractVoiceInputByPromo(promoId, normalizedText);
    if (parsed == null) {
      if ((promoId == 303 || promoId == 1302 || promoId == 2302) &&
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

  Future<void> _onPromoTypeChanged(int? typeId) async {
    if (typeId == null) return;
    final promos = await _repository.getPromotionsByTypeId(typeId);
    final filtered = _filterPromosForItemSingle(promos);
    if (!mounted) return;
    setState(() {
      _selectedPromoTypeId = typeId;
      _availablePromotions = filtered;
      _selectedCatalogPromoId = null;
      _clearPromoFields();
    });
  }

  void _clearPromoFields() {
    _promoDiscountController.clear();
    _promoBuyController.clear();
    _promoFreeController.clear();
    _promoConditionController.clear();
    _promoMaxCapController.clear();
    _stepUpController.clear();
    _selectedDiscountUnit = '%';
    _selectedConditionUnit = 'ชิ้น';
  }

  void _onCatalogPromoChanged(int? promoId) {
    var name = '';
    if (promoId != null) {
      for (final p in _availablePromotions) {
        if (p['promo_id'] == promoId) {
          name = (p['promo_name'] as String?) ?? '';
          break;
        }
      }
    }
    setState(() {
      _didAttemptSave = false;
      _selectedCatalogPromoId = promoId;
      _selectedCatalogName = name;
      _clearPromoFields();
      if (promoId == 1101) {
        _selectedDiscountUnit = 'บาท';
      } else if (promoId == 1102 ||
          promoId == 1103 ||
          promoId == 2101 ||
          promoId == 2102) {
        _selectedDiscountUnit = 'บาท';
      } else if (promoId == 1203 || promoId == 2202) {
        _selectedDiscountUnit = 'บาท';
        _selectedConditionUnit = 'ชิ้น';
      } else if (promoId == 1204 || promoId == 2203) {
        _selectedDiscountUnit = 'บาท';
        _selectedConditionUnit = 'บาท';
      } else if (promoId == 1302 || promoId == 2302) {
        _selectedConditionUnit = 'บาท';
      } else if (promoId == 3402) {
        _selectedDiscountUnit = '%';
      } else if (promoId == 3401 || promoId == 3403 || promoId == 3404) {
        _selectedDiscountUnit = 'บาท';
      }
    });
  }

  String? _buildConditionValueForSave() {
    final promoId = _selectedCatalogPromoId;
    if (promoId == null) return null;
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
    return PromotionConditionCodecService.encode(
      promoId: promoId,
      draft: draft,
    );
  }

  void _submit() {
    setState(() => _didAttemptSave = true);
    if (_selectedPromoTypeId == null || _selectedCatalogPromoId == null) {
      return;
    }
    final encoded = _buildConditionValueForSave();
    final pid = _selectedCatalogPromoId!;
    if (encoded == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'กรุณากรอกข้อมูลให้ครบถ้วน',
            style: GoogleFonts.kanit(),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      ItemSinglePromoResult(
        promoId: pid,
        conditionValue: encoded,
        catalogPromoName: _selectedCatalogName.isEmpty
            ? null
            : _selectedCatalogName,
      ),
    );
  }

  bool get _canSave =>
      _selectedPromoTypeId != null &&
      (_availablePromotions.isEmpty || _selectedCatalogPromoId != null);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF9F8FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'โปรโมชันสินค้า',
        textAlign: TextAlign.center,
        style: GoogleFonts.kanit(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _loading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            : SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  autovalidateMode: _didAttemptSave
                      ? AutovalidateMode.always
                      : AutovalidateMode.disabled,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<int>(
                        value: _selectedPromoTypeId,
                        hint: Text(
                          'เลือกประเภทโปรโมชัน',
                          style: GoogleFonts.kanit(color: Colors.grey[600]),
                        ),
                        items: _promotionTypes.map((row) {
                          final id = row['promo_type_id'] as int;
                          final name = row['promo_type_name'] as String;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              name,
                              style: GoogleFonts.kanit(
                                color: _isPromotionType20To40(id)
                                    ? Colors.red
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => _onPromoTypeChanged(v),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'ประเภทโปรโมชัน',
                        ),
                      ),
                      if (_selectedPromoTypeId != null) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          value: _selectedCatalogPromoId,
                          hint: Text(
                            'เลือกโปรโมชัน',
                            style: GoogleFonts.kanit(color: Colors.grey[600]),
                          ),
                          items: _availablePromotions.map((row) {
                            final id = row['promo_id'] as int;
                            final label = row['promo_name'] as String? ?? '';
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(
                                label,
                                style: GoogleFonts.kanit(
                                  color:
                                      _selectedPromoTypeId != null &&
                                          _isPromotionType20To40(
                                            _selectedPromoTypeId!,
                                          )
                                      ? Colors.red
                                      : null,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: _availablePromotions.isEmpty
                              ? null
                              : _onCatalogPromoChanged,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'โปรโมชัน',
                          ),
                        ),
                      ],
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
                          onDiscountUnitChanged: (v) {
                            setState(() => _selectedDiscountUnit = v);
                          },
                          onConditionUnitChanged: (v) {
                            setState(() => _selectedConditionUnit = v);
                          },
                          onMicPressed: _handlePromoFieldMicPressed,
                          isListening: _isListeningPromoFields,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close, color: Colors.red),
          label: Text(
            'ยกเลิก',
            style: GoogleFonts.kanit(color: Colors.red, fontSize: 16),
          ),
        ),
        ElevatedButton.icon(
          onPressed: (!_canSave || _loading) ? null : _submit,
          icon: const Icon(Icons.save, color: Colors.white),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            disabledBackgroundColor: Colors.grey.shade400,
          ),
          label: Text(
            'บันทึก',
            style: GoogleFonts.kanit(color: Colors.white, fontSize: 16),
          ),
        ),
      ],
    );
  }
}
