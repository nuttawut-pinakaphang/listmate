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
      case 101:
        return 'ป้ายเหลือง/ป้ายแดง';
      case 1201:
        final s = decoded?.discount ?? raw;
        if (s.isNotEmpty) return 'ลดเหลือ $s บาท';
        break;
      case 1101:
        final d = decoded?.discount;
        if (d != null && d.isNotEmpty) {
          final u = decoded?.discountUnit == 'บาท' ? 'บาท' : '%';
          return 'ลด $d $u';
        }
        break;
      case 106:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final u = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          final condU = promoId == 106
              ? 'ชิ้น'
              : (decoded.conditionUnit == 'บาท' ? 'บาท' : 'ชิ้น');
          return 'ลด ${decoded.discount}$u เมื่อซื้อครบ ${decoded.condition} $condU';
        }
        break;
      case 1102:
      case 2101:
      case 1103:
      case 2102:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final u = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          final condU = (promoId == 1102 || promoId == 2101) ? 'ชิ้น' : 'บาท';
          return 'ซื้อครบ ${decoded.condition} $condU ลด ${decoded.discount}$u';
        }
        break;
      case 200:
        return '1 แถม 1';
      case 201:
        if (decoded != null &&
            (decoded.buy ?? '').isNotEmpty &&
            (decoded.free ?? '').isNotEmpty) {
          return 'ซื้อ ${decoded.buy} แถม ${decoded.free}';
        }
        break;
      case 202:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          return 'ซื้อคู่ ${decoded.discount} บาท';
        }
        break;
      case 203:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          return 'ราคา ${decoded.discount} บาท เมื่อซื้อครบ ${decoded.condition} ชิ้น';
        }
        break;
      case 204:
        final s204 = _displayNameFor204Set(raw);
        if (s204 != null) return s204;
        break;
      case 205:
        if (decoded != null &&
            (decoded.stepUp ?? '').isNotEmpty &&
            (decoded.discount ?? '').isNotEmpty) {
          return 'ชิ้นที่ ${decoded.stepUp} ราคา ${decoded.discount}';
        }
        break;
      case 301:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          return 'แลกซื้อ ${decoded.discount} บาท';
        }
        break;
      case 302:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          final q = decoded.discount!;
          return q == '0' || q.isEmpty ? 'แลกซื้อฟรี' : 'แลกซื้อฟรี $q ชิ้น';
        }
        break;
      case 303:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          return 'แลกซื้อฟรี เมื่อซื้อครบ ${decoded.condition} บาท';
        }
        break;
      case 401:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          return 'สมาชิกซื้อในราคา ${decoded.discount} บาท';
        }
        break;
      case 402:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          final u = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          return 'สมาชิกลด ${decoded.discount}$u';
        }
        break;
      case 3401:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          return 'ลดราคา ${decoded.discount} บาท';
        }
        break;
      case 3402:
        if (decoded != null && (decoded.discount ?? '').isNotEmpty) {
          final cap = (decoded.maxCap ?? '').trim();
          if (cap.isNotEmpty)
            return 'ลดราคา ${decoded.discount}% สูงสุด $cap บาท';
          return 'ลดราคา ${decoded.discount}%';
        }
        break;
      case 3403:
      case 3404:
        if (decoded != null &&
            (decoded.discount ?? '').isNotEmpty &&
            (decoded.condition ?? '').isNotEmpty) {
          final unit = decoded.discountUnit == 'บาท' ? 'บาท' : '%';
          final thresholdUnit = promoId == 3403 ? 'บาท' : 'ชิ้น';
          if (unit == '%') {
            final cap = (decoded.maxCap ?? '').trim();
            if (cap.isNotEmpty) {
              return 'ซื้อครบ ${decoded.condition} $thresholdUnit ลด ${decoded.discount}% สูงสุด $cap บาท';
            }
          }
          return 'ซื้อครบ ${decoded.condition} $thresholdUnit ลด ${decoded.discount}$unit';
        }
        break;
    }

    final cat = catalogPromoName?.trim() ?? '';
    if (cat.isNotEmpty) return cat;
    return 'โปรโมชัน';
  }

  /// ราคาพิเศษเมื่อเป็นเซต — รูปแบบ JSON หรือ legacy ราคาเดี่ยว
  static String? _displayNameFor204Set(String raw) {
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
