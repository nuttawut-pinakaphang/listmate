import 'dart:convert' show jsonDecode;

import 'package:listmate/services/promotion_condition_codec_service.dart';

class PromotionDisplayNameService {
  PromotionDisplayNameService._();

  static String forPromoLine({
    required int promoId,
    required String conditionValue,
    String? catalogPromoName,
  }) {
    final raw = conditionValue.trim();
    final decoded = PromotionConditionCodecService.decode(
      promoId: promoId,
      raw: raw,
    );

    switch (promoId) {
      case 2001:
        final s = decoded?.discount ?? raw;
        if (s.isNotEmpty) return 'ลดเหลือ $s บาท';
        break;
      case 1001:
        final d = decoded?.discount;
        if (d != null && d.isNotEmpty) {
          final u = decoded?.discountUnit == 'บาท' ? 'บาท' : '%';
          return 'ลด $d $u';
        }
        break;
      case 1005:
        try {
          final o = jsonDecode(raw);
          if (o is Map<String, dynamic>) {
            final dvRaw = o['discountValue'];
            final dv = dvRaw is num
                ? dvRaw.toDouble()
                : double.tryParse(dvRaw?.toString() ?? '');
            final unit = (o['discountUnit'] as String?)?.trim() ?? 'bath';
            if (dv != null && dv > 0) {
              final uLabel = unit == 'pct' ? '%' : 'บาท';
              return 'ซื้อครบเซต ลด $dv $uLabel';
            }
          }
        } catch (_) {}
        break;
      case 2003:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final condU = decoded.conditionUnit ?? 'ชิ้น';
          return 'ซื้อครบ ${decoded.condition} $condU ลดเหลือ ${decoded.discount} บาท';
        }
        break;
      case 1002:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final u = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          final condU = decoded.conditionUnit ?? 'ชิ้น';
          return 'ซื้อครบ ${decoded.condition} $condU ลด ${decoded.discount}$u';
        }
        break;
      case 3001:
        return '1 แถม 1';
      case 3002:
        if (decoded != null &&
            (decoded.buy ?? '').isNotEmpty &&
            (decoded.free ?? '').isNotEmpty) {
          return 'ซื้อ ${decoded.buy} แถม ${decoded.free}';
        }
        break;
      case 2005:
        final specialSetName = _displayNameForSpecialSet(raw);
        if (specialSetName != null) return specialSetName;
        break;
      case 1004:
        if (decoded != null &&
            (decoded.stepUp ?? '').isNotEmpty &&
            (decoded.discount ?? '').isNotEmpty) {
          final u = decoded.discountUnit == '%' ? '%' : 'บาท';
          return 'ชิ้นที่ ${decoded.stepUp} ลด ${decoded.discount} $u';
        }
        break;
      case 2002:
        if (decoded != null &&
            (decoded.stepUp ?? '').isNotEmpty &&
            (decoded.discount ?? '').isNotEmpty) {
          return 'ชิ้นที่ ${decoded.stepUp} ราคา ${decoded.discount}';
        }
        break;
      case 3003:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          return 'ซื้อครบ ${decoded.condition} บาท รับฟรี ${decoded.discount} ชิ้น';
        }
        break;
      case 3004:
        try {
          final o = jsonDecode(raw);
          if (o is Map<String, dynamic>) {
            final freeRaw = o['freeItems'];
            if (freeRaw is Map && freeRaw.isNotEmpty) {
              final freeNames = freeRaw.keys.take(2).join(', ');
              return 'ซื้อครบเซต รับฟรี $freeNames';
            }
          }
        } catch (_) {}
        break;
      case 3005:
        try {
          final o = jsonDecode(raw);
          if (o is Map<String, dynamic>) {
            final threshold = o['spendThreshold'];
            final freeRaw = o['freeItems'];
            if (threshold != null && freeRaw is Map && freeRaw.isNotEmpty) {
              final freeNames = freeRaw.keys.take(2).join(', ');
              return 'ซื้อครบ $threshold บาท รับฟรี $freeNames';
            }
          }
        } catch (_) {}
        break;
      case 4001:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          return 'ลดทั้งบิล ${decoded.discount} บาท';
        }
        break;
      case 4002:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          final cap = (decoded.maxCap ?? '').trim();
          if (cap.isNotEmpty) {
            return 'ลดทั้งบิล ${decoded.discount}% สูงสุด $cap บาท';
          }
          return 'ลดทั้งบิล ${decoded.discount}%';
        }
        break;
      case 4003:
      case 4004:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final unit = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          final thresholdUnit = promoId == 4003 ? 'บาท' : 'ชิ้น';
          if (unit == '%') {
            final cap = (decoded.maxCap ?? '').trim();
            if (cap.isNotEmpty) {
              return 'ซื้อครบ ${decoded.condition} $thresholdUnit ลดทั้งบิล ${decoded.discount}% สูงสุด $cap บาท';
            }
          }
          return 'ซื้อครบ ${decoded.condition} $thresholdUnit ลดทั้งบิล ${decoded.discount}$unit';
        }
        break;
    }

    final cat = catalogPromoName?.trim() ?? '';
    if (cat.isNotEmpty) return cat;
    return 'โปรโมชัน';
  }

  /// ราคาพิเศษเมื่อเป็นเซต — รูปแบบ JSON หรือ legacy ราคาเดี่ยว
  static String? _displayNameForSpecialSet(String raw) {
    if (raw.isEmpty) return null;
    try {
      final o = jsonDecode(raw);
      if (o is Map<String, dynamic>) {
        final setPriceRaw = o['setPrice'];
        final setPrice = setPriceRaw is num
            ? setPriceRaw.toDouble()
            : double.tryParse(setPriceRaw?.toString() ?? '');
        if (setPrice == null || setPrice <= 0) return null;
        final req = o['requirements'];
        if (req is Map && req.isNotEmpty) {
          return 'เซต $setPrice บาท (${req.length} รายการ)';
        }
        return 'เซต $setPrice บาท';
      }
    } catch (_) {
      final legacy = raw.split(':').first.trim();
      final p = double.tryParse(legacy);
      if (p != null && p > 0) return 'เซต $p บาท';
    }
    return null;
  }
}
