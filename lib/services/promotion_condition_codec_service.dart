import 'package:listmate/models/promotion_condition_draft.dart';

class PromotionConditionCodecService {
  PromotionConditionCodecService._();

  static PromotionConditionDraft? decode({
    required int promoId,
    required String raw,
  }) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    if (promoId == 201) {
      final parts = text.split(':');
      if (parts.length != 2) return null;
      final buyQty = int.tryParse(parts[0].trim());
      final freeQty = int.tryParse(parts[1].trim());
      if (buyQty == null || freeQty == null || buyQty <= 0 || freeQty <= 0) {
        return null;
      }
      return PromotionConditionDraft(
        buy: buyQty.toString(),
        free: freeQty.toString(),
      );
    }

    if (promoId == 102 || promoId == 1101) {
      final numericPart = text.split(':').first.trim();
      final value = double.tryParse(numericPart);
      if (value == null || value <= 0) return null;
      String? unit;
      if (promoId == 1101) {
        final parts = text.split(':');
        if (parts.length != 2) return null;
        final token = parts[1].trim().toLowerCase();
        if (token != 'bath' && token != 'pct') return null;
        unit = token == 'bath' ? 'บาท' : '%';
      }
      return PromotionConditionDraft(
        discount: numericPart,
        discountUnit: unit,
      );
    }

    if (promoId == 106 ||
        promoId == 203 ||
        promoId == 1102 ||
        promoId == 1103 ||
        promoId == 2101 ||
        promoId == 2102) {
      final parts = text.split(':');
      if (parts.length != 4) return null;
      final discountValue = double.tryParse(parts[0].trim());
      final discountUnitToken = parts[1].trim().toLowerCase();
      final thresholdValue = double.tryParse(parts[2].trim());
      final thresholdUnitToken = parts[3].trim().toLowerCase();
      if (discountValue == null ||
          discountValue <= 0 ||
          thresholdValue == null ||
          thresholdValue <= 0) {
        return null;
      }
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: parts[2].trim(),
        discountUnit: discountUnitToken == 'bath' ? 'บาท' : '%',
        conditionUnit: (promoId == 106 || promoId == 1102 || promoId == 2101)
            ? 'ชิ้น'
            : ((promoId == 1103 || promoId == 2102)
                  ? 'บาท'
                  : (thresholdUnitToken == 'bath' ? 'บาท' : 'ชิ้น')),
      );
    }

    if (promoId == 202) {
      final parts = text.split(':');
      if (parts.length != 4) return null;
      final targetPrice = double.tryParse(parts[0].trim());
      if (targetPrice == null || targetPrice <= 0) return null;
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        discountUnit: 'บาท',
      );
    }

    if (promoId == 205) {
      final parts = text.split(':');
      if (parts.length != 2) return null;
      final nth = int.tryParse(parts[0].trim());
      final specialPrice = double.tryParse(parts[1].trim());
      if (nth == null || nth <= 1 || specialPrice == null || specialPrice < 0) {
        return null;
      }
      return PromotionConditionDraft(
        stepUp: nth.toString(),
        discount: parts[1].trim(),
      );
    }

    if (promoId == 301) {
      final parts = text.split(':');
      if (parts.length != 2) return null;
      final specialPrice = double.tryParse(parts[0].trim());
      final maxRedeemQtyRaw = parts[1].trim();
      final maxRedeemQty = maxRedeemQtyRaw.isEmpty
          ? null
          : int.tryParse(maxRedeemQtyRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxRedeemQty != null && maxRedeemQty <= 0) return null;
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: maxRedeemQtyRaw,
      );
    }

    if (promoId == 302) {
      if (text.isEmpty) {
        return const PromotionConditionDraft(discount: '');
      }
      final freeQty = int.tryParse(text);
      if (freeQty == null || freeQty <= 0) return null;
      return PromotionConditionDraft(discount: freeQty.toString());
    }

    if (promoId == 303) {
      final parts = text.split(':');
      if (parts.length != 3) return null;
      final freeQtyRaw = parts[0].trim();
      final thresholdRaw = parts[1].trim();
      final unitToken = parts[2].trim().toLowerCase();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) return null;
      if (threshold == null || threshold <= 0) return null;
      if (unitToken != 'unit' && unitToken != 'bath') return null;

      return PromotionConditionDraft(
        discount: freeQtyRaw,
        condition: thresholdRaw,
        conditionUnit: unitToken == 'bath' ? 'บาท' : 'ชิ้น',
      );
    }

    if (promoId == 401) {
      final parts = text.split(':');
      if (parts.length != 2) return null;
      final specialPrice = double.tryParse(parts[0].trim());
      final maxDiscountQtyRaw = parts[1].trim();
      final maxDiscountQty = maxDiscountQtyRaw.isEmpty
          ? null
          : int.tryParse(maxDiscountQtyRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxDiscountQty != null && maxDiscountQty <= 0) return null;
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: maxDiscountQtyRaw,
      );
    }

    if (promoId == 402) {
      final parts = text.split(':');
      if (parts.length != 3) return null;
      final maxDiscountQtyRaw = parts[0].trim();
      final maxDiscountQty = maxDiscountQtyRaw.isEmpty
          ? null
          : int.tryParse(maxDiscountQtyRaw);
      final unitToken = parts[1].trim().toLowerCase();
      final discountValue = double.tryParse(parts[2].trim());
      if (maxDiscountQty != null && maxDiscountQty <= 0) return null;
      if (discountValue == null || discountValue <= 0) return null;
      if (unitToken != 'bath' && unitToken != 'pct') return null;
      if (unitToken == 'pct' && discountValue > 100) return null;
      return PromotionConditionDraft(
        condition: maxDiscountQtyRaw,
        discount: parts[2].trim(),
        discountUnit: unitToken == 'bath' ? 'บาท' : '%',
      );
    }

    if (promoId == 501) {
      final amount = double.tryParse(text);
      if (amount == null || amount <= 0) return null;
      return PromotionConditionDraft(discount: text);
    }

    if (promoId == 502) {
      final parts = text.split(':');
      if (parts.length != 1 && parts.length != 2) return null;
      final percent = double.tryParse(parts[0].trim());
      if (percent == null || percent <= 0 || percent > 100) return null;
      String? maxCap;
      if (parts.length == 2) {
        final maxCapRaw = parts[1].trim();
        if (maxCapRaw.isNotEmpty) {
          final parsed = double.tryParse(maxCapRaw);
          if (parsed == null || parsed <= 0) return null;
          maxCap = maxCapRaw;
        }
      }
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: maxCap,
      );
    }

    if (promoId == 503) {
      final parts = text.split(':');
      if (parts.length != 2) return null;
      final amount = double.tryParse(parts[0].trim());
      final threshold = double.tryParse(parts[1].trim());
      if (amount == null || amount <= 0) return null;
      if (threshold == null || threshold <= 0) return null;
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: parts[1].trim(),
      );
    }

    if (promoId == 504) {
      final parts = text.split(':');
      if (parts.length != 2 && parts.length != 3) return null;
      final percent = double.tryParse(parts[0].trim());
      final threshold = double.tryParse(parts[1].trim());
      if (percent == null || percent <= 0 || percent > 100) return null;
      if (threshold == null || threshold <= 0) return null;

      String? maxCap;
      if (parts.length == 3) {
        final maxCapRaw = parts[2].trim();
        if (maxCapRaw.isNotEmpty) {
          final parsed = double.tryParse(maxCapRaw);
          if (parsed != null && parsed > 0) {
            maxCap = maxCapRaw;
          }
        }
      }
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        condition: parts[1].trim(),
        maxCap: maxCap,
      );
    }

    return null;
  }

  static String? encode({
    required int promoId,
    required PromotionConditionDraft draft,
  }) {
    if (promoId == 102) {
      final raw = (draft.discount ?? '').trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      return raw;
    }
    if (promoId == 1101) {
      final raw = (draft.discount ?? '').trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      final unitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      if (unitToken == 'pct' && value > 100) return null;
      return '$raw:$unitToken';
    }
    if (promoId == 1102 || promoId == 2101) {
      final discountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final discountValue = double.tryParse(discountRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (discountValue == null || discountValue <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      final discountUnitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      return '$discountRaw:$discountUnitToken:$thresholdRaw:unit';
    }
    if (promoId == 1103 || promoId == 2102) {
      final discountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final discountValue = double.tryParse(discountRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (discountValue == null || discountValue <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      final discountUnitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      return '$discountRaw:$discountUnitToken:$thresholdRaw:bath';
    }
    if (promoId == 202) {
      final targetPriceRaw = (draft.discount ?? '').trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      return '$targetPriceRaw:bath:2:unit';
    }
    if (promoId == 203) {
      final targetPriceRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:unit';
    }
    if (promoId == 205) {
      final nthRaw = (draft.stepUp ?? '').trim();
      final specialPriceRaw = (draft.discount ?? '').trim();
      final nth = int.tryParse(nthRaw);
      final specialPrice = double.tryParse(specialPriceRaw);
      if (nth == null || nth <= 1) return null;
      if (specialPrice == null || specialPrice < 0) return null;
      return '$nthRaw:$specialPriceRaw';
    }
    if (promoId == 106) {
      final targetPriceRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:unit';
    }
    if (promoId == 201) {
      final buyQty = int.tryParse((draft.buy ?? '').trim());
      final freeQty = int.tryParse((draft.free ?? '').trim());
      if (buyQty == null || freeQty == null) return null;
      if (buyQty <= 0 || freeQty <= 0) return null;
      return '$buyQty:$freeQty';
    }
    if (promoId == 301) {
      final specialPriceRaw = (draft.discount ?? '').trim();
      final maxRedeemQtyRaw = (draft.condition ?? '').trim();
      final specialPrice = double.tryParse(specialPriceRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxRedeemQtyRaw.isNotEmpty) {
        final maxRedeemQty = int.tryParse(maxRedeemQtyRaw);
        if (maxRedeemQty == null || maxRedeemQty <= 0) return null;
      }
      return '$specialPriceRaw:$maxRedeemQtyRaw';
    }
    if (promoId == 302) {
      final freeQtyRaw = (draft.discount ?? '').trim();
      if (freeQtyRaw.isEmpty) return '';
      final freeQty = int.tryParse(freeQtyRaw);
      if (freeQty == null || freeQty <= 0) return null;
      return freeQtyRaw;
    }
    if (promoId == 303) {
      final freeQtyRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) {
        return null;
      }
      if (threshold == null || threshold <= 0) return null;
      final thresholdUnitToken = draft.conditionUnit == 'บาท' ? 'bath' : 'unit';
      return '$freeQtyRaw:$thresholdRaw:$thresholdUnitToken';
    }
    if (promoId == 401) {
      final specialPriceRaw = (draft.discount ?? '').trim();
      final maxDiscountQtyRaw = (draft.condition ?? '').trim();
      final specialPrice = double.tryParse(specialPriceRaw);
      if (specialPrice == null || specialPrice < 0) return null;
      if (maxDiscountQtyRaw.isNotEmpty) {
        final maxDiscountQty = int.tryParse(maxDiscountQtyRaw);
        if (maxDiscountQty == null || maxDiscountQty <= 0) return null;
      }
      return '$specialPriceRaw:$maxDiscountQtyRaw';
    }
    if (promoId == 402) {
      final maxDiscountQtyRaw = (draft.condition ?? '').trim();
      final discountRaw = (draft.discount ?? '').trim();
      final discountValue = double.tryParse(discountRaw);
      if (maxDiscountQtyRaw.isNotEmpty) {
        final maxDiscountQty = int.tryParse(maxDiscountQtyRaw);
        if (maxDiscountQty == null || maxDiscountQty <= 0) return null;
      }
      if (discountValue == null || discountValue <= 0) return null;
      final unitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      if (unitToken == 'pct' && discountValue > 100) return null;
      return '$maxDiscountQtyRaw:$unitToken:$discountRaw';
    }
    if (promoId == 501) {
      final amountRaw = (draft.discount ?? '').trim();
      final amount = double.tryParse(amountRaw);
      if (amount == null || amount <= 0) return null;
      return amountRaw;
    }
    if (promoId == 502) {
      final percentRaw = (draft.discount ?? '').trim();
      final maxCapRaw = (draft.condition ?? '').trim();
      final percent = double.tryParse(percentRaw);
      if (percent == null || percent <= 0 || percent > 100) return null;
      if (maxCapRaw.isEmpty) return percentRaw;
      final maxCap = double.tryParse(maxCapRaw);
      if (maxCap == null || maxCap <= 0) return null;
      return '$percentRaw:$maxCapRaw';
    }
    if (promoId == 503) {
      final amountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final amount = double.tryParse(amountRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (amount == null || amount <= 0) return null;
      if (threshold == null || threshold <= 0) return null;
      return '$amountRaw:$thresholdRaw';
    }
    if (promoId == 504) {
      final percentRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final maxCapRaw = (draft.maxCap ?? '').trim();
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
}
