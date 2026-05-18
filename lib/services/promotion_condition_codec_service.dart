import 'package:listmate/models/promotion_condition_draft.dart';

class PromotionConditionCodecService {
  PromotionConditionCodecService._();

  static PromotionConditionDraft? decode({
    required int promoId,
    required String raw,
  }) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    if (promoId == 3002) {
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

    if (promoId == 2001 || promoId == 1001) {
      final numericPart = text.split(':').first.trim();
      final value = double.tryParse(numericPart);
      if (value == null || value <= 0) return null;
      String? unit;
      if (promoId == 1001) {
        final parts = text.split(':');
        if (parts.length != 2) return null;
        final token = parts[1].trim().toLowerCase();
        if (token != 'bath' && token != 'pct') return null;
        unit = token == 'bath' ? 'บาท' : '%';
      }
      return PromotionConditionDraft(discount: numericPart, discountUnit: unit);
    }

    if (promoId == 2003 ||
        promoId == 2004 ||
        promoId == 1002 ||
        promoId == 1003) {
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
        conditionUnit: (promoId == 2003 || promoId == 1002)
            ? 'ชิ้น'
            : ((promoId == 2004 || promoId == 1003)
                  ? 'บาท'
                  : (thresholdUnitToken == 'bath' ? 'บาท' : 'ชิ้น')),
      );
    }

    if (promoId == 1004) {
      final parts = text.split(':');
      if (parts.length != 3) return null;
      final nth = int.tryParse(parts[0].trim());
      final discount = double.tryParse(parts[1].trim());
      final unitToken = parts[2].trim().toLowerCase();
      if (nth == null || nth <= 1) return null;
      if (discount == null || discount < 0) return null;
      if (unitToken != 'bath' && unitToken != 'pct') return null;
      if (unitToken == 'pct' && discount > 100) return null;
      return PromotionConditionDraft(
        stepUp: nth.toString(),
        discount: parts[1].trim(),
        discountUnit: unitToken == 'bath' ? 'บาท' : '%',
      );
    }

    if (promoId == 2002) {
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

    if (promoId == 3003) {
      final parts = text.split(':');
      if (parts.length != 3) return null;
      final freeQtyRaw = parts[0].trim();
      final thresholdRaw = parts[1].trim();
      final unitToken = parts[2].trim().toLowerCase();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) {
        return null;
      }
      if (threshold == null || threshold <= 0) return null;
      if (unitToken != 'bath') return null;

      return PromotionConditionDraft(
        discount: freeQtyRaw,
        condition: thresholdRaw,
        conditionUnit: unitToken == 'bath' ? 'บาท' : 'ชิ้น',
      );
    }

    if (promoId == 4001) {
      final amount = double.tryParse(text);
      if (amount == null || amount <= 0) return null;
      return PromotionConditionDraft(discount: text);
    }

    if (promoId == 4002) {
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
      return PromotionConditionDraft(discount: parts[0].trim(), maxCap: maxCap);
    }

    if (promoId == 4003 || promoId == 4004) {
      final parts = text.split(':');
      if (parts.length != 4 && parts.length != 5) return null;
      final discount = double.tryParse(parts[0].trim());
      final discountUnit = parts[1].trim().toLowerCase();
      final threshold = double.tryParse(parts[2].trim());
      final thresholdUnit = parts[3].trim().toLowerCase();
      if (discount == null || discount <= 0) return null;
      if (threshold == null || threshold <= 0) return null;
      if (discountUnit != 'bath' && discountUnit != 'pct') return null;
      final requiredThresholdUnit = promoId == 4003 ? 'bath' : 'unit';
      if (thresholdUnit != requiredThresholdUnit) return null;
      if (discountUnit == 'pct' && discount > 100) return null;

      String? maxCap;
      if (discountUnit == 'pct') {
        if (parts.length != 5) return null;
        final maxCapRaw = parts[4].trim();
        final parsed = double.tryParse(maxCapRaw);
        if (parsed == null || parsed <= 0) return null;
        maxCap = maxCapRaw;
      }
      return PromotionConditionDraft(
        discount: parts[0].trim(),
        discountUnit: discountUnit == 'bath' ? 'บาท' : '%',
        condition: parts[2].trim(),
        conditionUnit: promoId == 4003 ? 'บาท' : 'ชิ้น',
        maxCap: maxCap,
      );
    }

    return null;
  }

  static String? encode({
    required int promoId,
    required PromotionConditionDraft draft,
  }) {
    if (promoId == 2001) {
      final raw = (draft.discount ?? '').trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      return raw;
    }
    if (promoId == 1001) {
      final raw = (draft.discount ?? '').trim();
      final value = double.tryParse(raw);
      if (value == null || value <= 0) return null;
      final unitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      if (unitToken == 'pct' && value > 100) return null;
      return '$raw:$unitToken';
    }
    if (promoId == 1002) {
      final discountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final discountValue = double.tryParse(discountRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (discountValue == null || discountValue <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      final discountUnitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      return '$discountRaw:$discountUnitToken:$thresholdRaw:unit';
    }
    if (promoId == 1003) {
      final discountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final discountValue = double.tryParse(discountRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (discountValue == null || discountValue <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      final discountUnitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      return '$discountRaw:$discountUnitToken:$thresholdRaw:bath';
    }
    if (promoId == 2003) {
      final targetPriceRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:unit';
    }
    if (promoId == 2004) {
      final targetPriceRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final targetPrice = double.tryParse(targetPriceRaw);
      final thresholdValue = double.tryParse(thresholdRaw);
      if (targetPrice == null || targetPrice <= 0) return null;
      if (thresholdValue == null || thresholdValue <= 0) return null;
      return '$targetPriceRaw:bath:$thresholdRaw:bath';
    }
    if (promoId == 1004) {
      final nthRaw = (draft.stepUp ?? '').trim();
      final discountRaw = (draft.discount ?? '').trim();
      final nth = int.tryParse(nthRaw);
      final discount = double.tryParse(discountRaw);
      if (nth == null || nth <= 1) return null;
      if (discount == null || discount < 0) return null;
      final unitToken = draft.discountUnit == '%' ? 'pct' : 'bath';
      if (unitToken == 'pct' && discount > 100) return null;
      return '$nthRaw:$discountRaw:$unitToken';
    }

    if (promoId == 2002) {
      final nthRaw = (draft.stepUp ?? '').trim();
      final specialPriceRaw = (draft.discount ?? '').trim();
      final nth = int.tryParse(nthRaw);
      final specialPrice = double.tryParse(specialPriceRaw);
      if (nth == null || nth <= 1) return null;
      if (specialPrice == null || specialPrice < 0) return null;
      return '$nthRaw:$specialPriceRaw';
    }
    if (promoId == 3002) {
      final buyQty = int.tryParse((draft.buy ?? '').trim());
      final freeQty = int.tryParse((draft.free ?? '').trim());
      if (buyQty == null || freeQty == null) return null;
      if (buyQty <= 0 || freeQty <= 0) return null;
      return '$buyQty:$freeQty';
    }
    if (promoId == 3003) {
      final freeQtyRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final freeQty = freeQtyRaw.isEmpty ? null : int.tryParse(freeQtyRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (freeQtyRaw.isNotEmpty && (freeQty == null || freeQty <= 0)) {
        return null;
      }
      if (threshold == null || threshold <= 0) return null;
      final thresholdUnitToken = 'bath';
      return '$freeQtyRaw:$thresholdRaw:$thresholdUnitToken';
    }
    if (promoId == 4001) {
      final amountRaw = (draft.discount ?? '').trim();
      final amount = double.tryParse(amountRaw);
      if (amount == null || amount <= 0) return null;
      return amountRaw;
    }
    if (promoId == 4002) {
      final percentRaw = (draft.discount ?? '').trim();
      final maxCapRaw = (draft.maxCap ?? '').trim();
      final percent = double.tryParse(percentRaw);
      if (percent == null || percent <= 0 || percent > 100) return null;
      if (maxCapRaw.isEmpty) return percentRaw;
      final maxCap = double.tryParse(maxCapRaw);
      if (maxCap == null || maxCap <= 0) return null;
      return '$percentRaw:$maxCapRaw';
    }
    if (promoId == 4003 || promoId == 4004) {
      final discountRaw = (draft.discount ?? '').trim();
      final thresholdRaw = (draft.condition ?? '').trim();
      final maxCapRaw = (draft.maxCap ?? '').trim();
      final discount = double.tryParse(discountRaw);
      final threshold = double.tryParse(thresholdRaw);
      if (discount == null || discount <= 0) return null;
      if (threshold == null || threshold <= 0) return null;

      final discountUnitToken = draft.discountUnit == 'บาท' ? 'bath' : 'pct';
      if (discountUnitToken == 'pct' && discount > 100) return null;
      final thresholdUnitToken = promoId == 4003 ? 'bath' : 'unit';

      if (discountUnitToken == 'pct') {
        final maxCap = double.tryParse(maxCapRaw);
        if (maxCap == null || maxCap <= 0) return null;
        return '$discountRaw:$discountUnitToken:$thresholdRaw:$thresholdUnitToken:$maxCapRaw';
      }
      return '$discountRaw:$discountUnitToken:$thresholdRaw:$thresholdUnitToken';
    }
    return '';
  }
}
