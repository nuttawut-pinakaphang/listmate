class PromotionVoiceParserService {
  PromotionVoiceParserService._();

  static String normalizePromoVoiceText(String text) {
    return text
        .toLowerCase()
        .replaceAll(',', '')
        .replaceAll('เปอร์เซ็น', 'เปอร์เซ็นต์')
        .replaceAll('เปอเซ็นต์', 'เปอร์เซ็นต์')
        .replaceAll('เปอเซ็น', 'เปอร์เซ็นต์')
        .replaceAll('บาทถ้วน', 'บาท')
        .trim();
  }

  static List<String> extractNumbersFromPromoSpeech(String text) {
    final matches = RegExp(r'\d+(?:\.\d+)?').allMatches(text);
    return matches.map((match) => match.group(0)!).toList();
  }

  static String? extractPriceWithBahtSatang(String text) {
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

  static String? extractMaxDiscountCapFromSpeech(String normalizedText) {
    if (!(normalizedText.contains('ลดสูงสุด') ||
        normalizedText.contains('สูงสุด'))) {
      return null;
    }
    final capPart = normalizedText.split('สูงสุด').last.trim();
    return extractPriceWithBahtSatang(capPart);
  }

  static Map<String, String>? extractVoiceInputByPromo({
    required int promoId,
    required String normalizedText,
  }) {
    final numbers = extractNumbersFromPromoSpeech(normalizedText);
    String first() => numbers[0];
    String second() => numbers.length > 1 ? numbers[1] : '';

    switch (promoId) {
      case 1201:
        final specialPrice = _extractDiscountPriceFromSpeech(normalizedText);
        if (specialPrice == null) return null;
        return {'discount': specialPrice, 'discountUnit': 'บาท'};
      case 1101:
        final parsed1101 = _extractFlexibleDiscountFromSpeech(normalizedText);
        if (parsed1101 == null) return null;
        return parsed1101;
      case 1102:
      case 2101:
        return _extractConditionFirstThresholdDiscountFromSpeech(
          normalizedText,
          thresholdUnit: 'ชิ้น',
        );
      case 1103:
      case 2102:
        return _extractConditionFirstThresholdDiscountFromSpeech(
          normalizedText,
          thresholdUnit: 'บาท',
        );
      case 3404:
        return _extractConditionFirstThresholdDiscountFromSpeech(
          normalizedText,
          thresholdUnit: 'ชิ้น',
          requireMaxCapWhenPercent: true,
        );
      case 3403:
        return _extractConditionFirstThresholdDiscountFromSpeech(
          normalizedText,
          thresholdUnit: 'บาท',
          requireMaxCapWhenPercent: true,
        );
      case 1203:
      case 2202:
        final parsed1203 = _extractConditionFirstSpecialPriceFromSpeech(
          normalizedText,
          thresholdUnit: 'ชิ้น',
        );
        if (parsed1203 != null) return parsed1203;
        if (numbers.length < 2) return null;
        return {
          'condition': first(),
          'discount': second(),
          'discountUnit': 'บาท',
          'conditionUnit': 'ชิ้น',
        };
      case 1204:
      case 2203:
        final parsed1204 = _extractConditionFirstSpecialPriceFromSpeech(
          normalizedText,
          thresholdUnit: 'บาท',
        );
        if (parsed1204 != null) return parsed1204;
        if (numbers.length < 2) return null;
        return {
          'condition': first(),
          'discount': second(),
          'discountUnit': 'บาท',
          'conditionUnit': 'บาท',
        };
      case 1301:
      case 2301:
        if (numbers.length < 2) return null;
        return {'buy': first(), 'free': second()};
      case 202:
        final discount = _extractBundlePriceFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 2204:
        final discount = _extractSpecialSetPriceFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 3401:
        final discount = _extractGroupAmountDiscountFromSpeech(normalizedText);
        if (discount == null) return null;
        return {'discount': discount, 'discountUnit': 'บาท'};
      case 302:
        final freeQty = _extractFreeQuantityFromSpeech(normalizedText);
        if (freeQty == null) return null;
        return {'discount': freeQty};
      case 1202:
        final parsed205 = _extractNextItemSpecialPriceFromSpeech(
          normalizedText,
        );
        if (parsed205 == null) return null;
        return parsed205;
      case 2201:
        final parsed2201 = _extractNextItemSpecialPriceFromSpeech(
          normalizedText,
        );
        if (parsed2201 == null) return null;
        return parsed2201;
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
      case 1302:
      case 2302:
        final parsed1302 = _extractBuyFirstFreeWhenAmountThresholdFromSpeech(
          normalizedText,
        );
        if (parsed1302 == null) return null;
        return parsed1302;
      case 3402:
        final parsedBillPercentDiscount =
            _extractGroupPercentDiscountFromSpeech(normalizedText);
        if (parsedBillPercentDiscount == null) return null;
        return parsedBillPercentDiscount;
      default:
        if (numbers.isEmpty) return null;
        return {
          'discount': first(),
          if (numbers.length > 1) 'condition': second(),
        };
    }
  }

  static Map<String, String>? extractSingleFieldVoiceEdit({
    required int promoId,
    required String normalizedText,
  }) {
    final numbers = extractNumbersFromPromoSpeech(normalizedText);
    final amountFromSpeech = extractPriceWithBahtSatang(normalizedText);
    if (numbers.isEmpty && amountFromSpeech == null) return null;

    String pickValue() {
      if (amountFromSpeech != null &&
          (normalizedText.contains('บาท') ||
              normalizedText.contains('สตางค์'))) {
        return amountFromSpeech;
      }
      return numbers.first;
    }

    final wantsDiscount =
        normalizedText.contains('ลด ') ||
        ((promoId == 1203 ||
                promoId == 1204 ||
                promoId == 2202 ||
                promoId == 2203) &&
            normalizedText.contains('ราคา'));
    final hasThresholdKeyword =
        normalizedText.contains('เมื่อซื้อครบ') ||
        normalizedText.contains('ซื้อครบ');
    final isConditionFirstSpecialPricePromo =
        promoId == 1203 ||
        promoId == 1204 ||
        promoId == 2202 ||
        promoId == 2203;
    final wantsCondition = hasThresholdKeyword;
    final wantsBuy =
        (promoId == 1301 || promoId == 2301) &&
        normalizedText.contains('ซื้อ') &&
        !normalizedText.contains('แถม');
    final wantsFree =
        (promoId == 1301 || promoId == 2301) &&
        normalizedText.contains('แถม') &&
        !normalizedText.contains('ซื้อ');
    final wantsFreeQty303 =
        (promoId == 303 || promoId == 1302 || promoId == 2302) &&
        (normalizedText.contains('รับฟรี') || normalizedText.contains('รับฟร'));
    final wantsStepUp =
        (promoId == 1202 || promoId == 2201) &&
        normalizedText.contains('ชิ้นที่');
    final wantsStepUpPrice =
        (promoId == 1202 || promoId == 2201) &&
        normalizedText.contains('ในราคา');
    final wantsPrice = promoId == 301 && normalizedText.contains('ราคา');
    final hasPriceKeyword =
        normalizedText.contains('ราคา') ||
        normalizedText.contains('ลดเหลือ') ||
        normalizedText.contains('ลด ');
    final startsWithBuyThreshold = normalizedText.trim().startsWith('ซื้อครบ');
    if (isConditionFirstSpecialPricePromo &&
        hasThresholdKeyword &&
        hasPriceKeyword &&
        !startsWithBuyThreshold) {
      return null;
    }

    final wantsQuantity = promoId == 301 && normalizedText.contains('จำนวน');
    final wantsPrice401 = promoId == 401 && normalizedText.contains('ราคา');
    final wantsQuantity401 = promoId == 401 && normalizedText.contains('จำนวน');
    final wantsQuantity402 = promoId == 402 && normalizedText.contains('จำนวน');
    final wantsBillPercentDiscount =
        promoId == 3402 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsBillPercentMaxCap =
        promoId == 3402 &&
        (normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'));
    final wantsBillAmountThresholdDiscount =
        promoId == 3403 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsBillAmountThresholdCondition =
        promoId == 3403 &&
        (normalizedText.contains('เมื่อซื้อครบ') ||
            normalizedText.contains('ซื้อครบ'));
    final wantsBillAmountThresholdMaxCap =
        promoId == 3403 &&
        (normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'));
    final wantsBillQtyThresholdDiscount =
        promoId == 3404 &&
        (normalizedText.contains('ลด ') || normalizedText.contains('ลดราคา'));
    final wantsBillQtyThresholdCondition =
        promoId == 3404 &&
        (normalizedText.contains('เมื่อซื้อครบ') ||
            normalizedText.contains('ซื้อครบ'));
    final wantsBillQtyThresholdMaxCap =
        promoId == 3404 &&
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
        !wantsBillPercentDiscount &&
        !wantsBillPercentMaxCap &&
        !wantsBillAmountThresholdDiscount &&
        !wantsBillAmountThresholdCondition &&
        !wantsBillAmountThresholdMaxCap &&
        !wantsBillQtyThresholdDiscount &&
        !wantsBillQtyThresholdCondition &&
        !wantsBillQtyThresholdMaxCap) {
      return null;
    }

    final result = <String, String>{};

    if (wantsDiscount) {
      result['discount'] = pickValue();
      if (promoId == 1203 ||
          promoId == 1204 ||
          promoId == 2202 ||
          promoId == 2203) {
        result['discountUnit'] = 'บาท';
      } else if (normalizedText.contains('เปอร์เซ็นต์') ||
          normalizedText.contains('%')) {
        result['discountUnit'] = '%';
      } else if (normalizedText.contains('บาท') ||
          normalizedText.contains('สตางค์')) {
        result['discountUnit'] = 'บาท';
      }
    }

    if (wantsCondition) {
      String conditionPart = normalizedText;
      if (normalizedText.contains('เมื่อซื้อครบ')) {
        conditionPart = normalizedText.split('เมื่อซื้อครบ').last.trim();
      } else if (normalizedText.contains('ซื้อครบ')) {
        conditionPart = normalizedText.split('ซื้อครบ').last.trim();
      }
      String? conditionValue;
      if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
        conditionValue = extractPriceWithBahtSatang(conditionPart);
      } else {
        conditionValue = RegExp(
          r'\d+(?:\.\d+)?',
        ).firstMatch(conditionPart)?.group(0);
      }
      if (conditionValue != null) {
        result['condition'] = conditionValue;
      }
      if (promoId == 1203 || promoId == 2202) {
        result['conditionUnit'] = 'ชิ้น';
      } else if (promoId == 1204 || promoId == 2203) {
        result['conditionUnit'] = 'บาท';
      } else if (promoId == 1302 || promoId == 2302) {
        result['conditionUnit'] = 'บาท';
      } else if (normalizedText.contains('ชิ้น')) {
        result['conditionUnit'] = 'ชิ้น';
      } else if (normalizedText.contains('บาท') ||
          normalizedText.contains('สตางค์')) {
        result['conditionUnit'] = 'บาท';
      }
    }

    if (wantsBuy && (promoId == 1301 || promoId == 2301)) {
      result['buy'] = numbers.first;
    }

    if (wantsFree && (promoId == 1301 || promoId == 2301)) {
      result['free'] = numbers.first;
    }

    if (wantsFreeQty303 &&
        (promoId == 303 || promoId == 1302 || promoId == 2302)) {
      final freePart = normalizedText.contains('เมื่อซื้อครบ')
          ? normalizedText.split('เมื่อซื้อครบ').first.trim()
          : normalizedText;
      final freeQty = RegExp(r'\d+').firstMatch(freePart)?.group(0);
      if (freeQty != null) {
        result['discount'] = freeQty;
      }
    }

    if (wantsStepUp && (promoId == 1202 || promoId == 2201)) {
      result['stepUp'] = numbers.first;
    }

    if (wantsStepUpPrice && (promoId == 1202 || promoId == 2201)) {
      result['discount'] = pickValue();
      result['discountUnit'] = 'บาท';
    }

    if (wantsPrice && promoId == 301) {
      result['discount'] = pickValue();
      result['discountUnit'] = 'บาท';
    }

    if (wantsQuantity && promoId == 301) {
      result['condition'] = numbers.first;
    }

    if (wantsPrice401 && promoId == 401) {
      result['discount'] = pickValue();
      result['discountUnit'] = 'บาท';
    }

    if (wantsQuantity401 && promoId == 401) {
      result['condition'] = numbers.first;
    }

    if (wantsQuantity402 && promoId == 402) {
      result['condition'] = numbers.first;
    }

    if (wantsBillPercentDiscount && promoId == 3402) {
      final discountPart = normalizedText.contains('สูงสุด')
          ? normalizedText.split('สูงสุด').first.trim()
          : normalizedText;
      final discountValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(discountPart)?.group(0);
      if (discountValue != null) {
        result['discount'] = discountValue;
      }
      result['discountUnit'] = '%';
    }

    if (wantsBillPercentMaxCap && promoId == 3402) {
      final maxCap = extractMaxDiscountCapFromSpeech(normalizedText);
      if (maxCap != null) {
        result['maxCap'] = maxCap;
      }
    }

    if (wantsBillAmountThresholdDiscount && promoId == 3403) {
      final discountPart = normalizedText.contains('เมื่อซื้อครบ')
          ? normalizedText.split('เมื่อซื้อครบ').first.trim()
          : (normalizedText.contains('ซื้อครบ')
                ? normalizedText.split('ซื้อครบ').last.trim()
                : normalizedText);
      final discountValue = extractPriceWithBahtSatang(discountPart);
      if (discountValue != null) {
        result['discount'] = discountValue;
      }
      result['discountUnit'] =
          (discountPart.contains('%') || discountPart.contains('เปอร์เซ็นต์'))
          ? '%'
          : 'บาท';
    }

    if (wantsBillAmountThresholdCondition && promoId == 3403) {
      final conditionPart = normalizedText.contains('เมื่อซื้อครบ')
          ? normalizedText.split('เมื่อซื้อครบ').last.trim()
          : (normalizedText.contains('ซื้อครบ')
                ? normalizedText.split('ซื้อครบ').last.trim()
                : normalizedText);
      final conditionValue = promoId == 3404
          ? RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0)
          : extractPriceWithBahtSatang(conditionPart);
      if (conditionValue != null) {
        result['condition'] = conditionValue;
      }
      result['conditionUnit'] = promoId == 3404 ? 'ชิ้น' : 'บาท';
    }

    if (wantsBillAmountThresholdMaxCap && promoId == 3403) {
      final maxCap = extractMaxDiscountCapFromSpeech(normalizedText);
      if (maxCap != null) {
        result['maxCap'] = maxCap;
      }
    }

    if (wantsBillQtyThresholdDiscount && promoId == 3404) {
      final discountPart = normalizedText.contains('เมื่อซื้อครบ')
          ? normalizedText.split('เมื่อซื้อครบ').first.trim()
          : normalizedText;
      final discountValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(discountPart)?.group(0);
      if (discountValue != null) {
        result['discount'] = discountValue;
      }
      result['discountUnit'] =
          (discountPart.contains('%') || discountPart.contains('เปอร์เซ็นต์'))
          ? '%'
          : 'บาท';
    }

    if (wantsBillQtyThresholdCondition && promoId == 3404) {
      final conditionPart = normalizedText.contains('เมื่อซื้อครบ')
          ? normalizedText
                .split('เมื่อซื้อครบ')
                .last
                .split('สูงสุด')
                .first
                .trim()
          : (normalizedText.contains('ซื้อครบ')
                ? normalizedText
                      .split('ซื้อครบ')
                      .last
                      .split('สูงสุด')
                      .first
                      .trim()
                : normalizedText);
      final conditionValue = promoId == 3404
          ? RegExp(r'\d+(?:\.\d+)?').firstMatch(conditionPart)?.group(0)
          : extractPriceWithBahtSatang(conditionPart);
      if (conditionValue != null) {
        result['condition'] = conditionValue;
      }
      result['conditionUnit'] = promoId == 3404 ? 'ชิ้น' : 'บาท';
    }

    if (wantsBillQtyThresholdMaxCap && promoId == 3404) {
      final maxCap = extractMaxDiscountCapFromSpeech(normalizedText);
      if (maxCap != null) {
        result['maxCap'] = maxCap;
      }
    }

    return result;
  }

  static String? _extractDiscountPriceFromSpeech(String normalizedText) {
    final hasAllowedKeyword =
        normalizedText.contains('ลดเหลือ') || normalizedText.contains('ราคา');

    if (hasAllowedKeyword) {
      return extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    return extractPriceWithBahtSatang(normalizedText);
  }

  static String? _extractDiscountPercentFromSpeech(String normalizedText) {
    final hasAllowedShape =
        normalizedText.contains('ลด') ||
        normalizedText.contains('%') ||
        normalizedText.contains('เปอร์เซ็นต์') ||
        RegExp(r'^\s*\d+(?:\.\d+)?\s*$').hasMatch(normalizedText);
    if (!hasAllowedShape) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  static String? _extractDiscountAmountFromSpeech(String normalizedText) {
    final hasAllowedKeyword =
        normalizedText.contains('ลดราคา') ||
        normalizedText.contains('ลด') ||
        normalizedText.contains('บาท');
    if (hasAllowedKeyword) {
      return extractPriceWithBahtSatang(normalizedText);
    }
    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;
    return extractPriceWithBahtSatang(normalizedText);
  }

  static Map<String, String>? _extractFlexibleDiscountFromSpeech(
    String normalizedText,
  ) {
    final hasAllowedKeyword =
        normalizedText.contains('ลด') ||
        normalizedText.contains('ลดราคา') ||
        normalizedText.contains('%') ||
        normalizedText.contains('เปอร์เซ็นต์') ||
        normalizedText.contains('บาท') ||
        normalizedText.contains('สตางค์');
    if (!hasAllowedKeyword) return null;

    final discountValue =
        (normalizedText.contains('บาท') || normalizedText.contains('สตางค์'))
        ? extractPriceWithBahtSatang(normalizedText)
        : RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText)?.group(0);
    if (discountValue == null) return null;

    final discountUnit =
        (normalizedText.contains('%') || normalizedText.contains('เปอร์เซ็นต์'))
        ? '%'
        : 'บาท';
    return {'discount': discountValue, 'discountUnit': discountUnit};
  }

  static String? _extractBundlePriceFromSpeech(String normalizedText) {
    final hasAllowedKeyword =
        normalizedText.contains('ลดเหลือ') ||
        normalizedText.contains('ราคา') ||
        normalizedText.contains('ซื้อคู่');

    if (hasAllowedKeyword) {
      return extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(
      r'^\s*\d+(?:\.\d+)?\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  static Map<String, String>? _extractMultiBundlePriceFromSpeech(
    String normalizedText,
  ) {
    if (!normalizedText.contains('ราคา') ||
        !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final conditionPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    if (discountValue == null) return null;

    String? conditionValue;
    if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
      conditionValue = extractPriceWithBahtSatang(conditionPart);
    } else {
      conditionValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(conditionPart)?.group(0);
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

  static String? _extractSpecialSetPriceFromSpeech(String normalizedText) {
    if (normalizedText.contains('ราคา')) {
      return extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(
      r'^\s*\d+(?:\.\d+)?\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    final numberMatch = RegExp(r'\d+(?:\.\d+)?').firstMatch(normalizedText);
    return numberMatch?.group(0);
  }

  static Map<String, String>? _extractPriceWhenThresholdMetFromSpeech(
    String normalizedText, {
    required String requiredConditionUnit,
  }) {
    final hasWhenBuyKeyword = normalizedText.contains('เมื่อซื้อครบ');
    final hasBuyKeyword = normalizedText.contains('ซื้อครบ');
    if (!hasWhenBuyKeyword && !hasBuyKeyword) return null;
    final parts = hasWhenBuyKeyword
        ? normalizedText.split('เมื่อซื้อครบ')
        : normalizedText.split('ซื้อครบ');
    if (parts.length < 2) return null;

    final discountPart = parts.first.trim();
    final conditionPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    if (discountValue == null) return null;

    final conditionValue = RegExp(
      r'\d+(?:\.\d+)?',
    ).firstMatch(conditionPart)?.group(0);
    if (conditionValue == null) return null;
    if (requiredConditionUnit == 'ชิ้น' &&
        (conditionPart.contains('บาท') || conditionPart.contains('สตางค์'))) {
      return null;
    }
    if (requiredConditionUnit == 'บาท' &&
        !conditionPart.contains('บาท') &&
        !conditionPart.contains('สตางค์')) {
      return null;
    }

    return {
      'discount': discountValue,
      'condition': conditionValue,
      'discountUnit': 'บาท',
      'conditionUnit': requiredConditionUnit,
    };
  }

  static Map<String, String>? _extractConditionFirstSpecialPriceFromSpeech(
    String normalizedText, {
    required String thresholdUnit,
  }) {
    if (!normalizedText.trim().startsWith('ซื้อครบ')) return null;
    if (!normalizedText.contains('ลดเหลือ') && !normalizedText.contains('ลด '))
      return null;

    final parts = normalizedText.split('ลด');
    if (parts.length < 2) return null;

    final conditionPart = parts.first.trim();
    final pricePart = parts.sublist(1).join('ลด').trim();
    final conditionSource = conditionPart.split('ซื้อครบ').last.trim();

    String? conditionValue;
    if (thresholdUnit == 'บาท') {
      conditionValue = extractPriceWithBahtSatang(conditionSource);
    } else {
      conditionValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(conditionSource)?.group(0);
    }
    if (conditionValue == null) return null;

    final priceValue =
        extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);
    if (priceValue == null) return null;

    return {
      'condition': conditionValue,
      'discount': priceValue,
      'conditionUnit': thresholdUnit,
      'discountUnit': 'บาท',
    };
  }

  static Map<String, String>? _extractConditionFirstThresholdDiscountFromSpeech(
    String normalizedText, {
    required String thresholdUnit,
    bool requireMaxCapWhenPercent = false,
  }) {
    if (!normalizedText.contains('ซื้อครบ')) return null;
    final parts = normalizedText.split('ลด');
    if (parts.length < 2) return null;

    final conditionPart = parts.first.trim();
    final discountPart = parts.sublist(1).join('ลด').trim();
    if (!conditionPart.contains('ซื้อครบ')) return null;

    final conditionSource = conditionPart.split('ซื้อครบ').last.trim();
    String? conditionValue;
    if (thresholdUnit == 'บาท') {
      conditionValue = extractPriceWithBahtSatang(conditionSource);
    } else {
      conditionValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(conditionSource)?.group(0);
    }
    if (conditionValue == null) return null;

    final discountOnlyPart =
        (discountPart.contains('ลดสูงสุด') || discountPart.contains('สูงสุด'))
        ? discountPart.split(RegExp(r'ลดสูงสุด|สูงสุด')).first.trim()
        : discountPart;

    String? discountValue;
    if (discountOnlyPart.contains('บาท') ||
        discountOnlyPart.contains('สตางค์')) {
      discountValue = extractPriceWithBahtSatang(discountOnlyPart);
    } else {
      discountValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(discountOnlyPart)?.group(0);
    }
    if (discountValue == null) return null;

    final isPercent =
        discountOnlyPart.contains('%') ||
        discountOnlyPart.contains('เปอร์เซ็นต์');
    final discountUnit = isPercent ? '%' : 'บาท';
    String? maxCap;
    if (isPercent && requireMaxCapWhenPercent) {
      maxCap = extractMaxDiscountCapFromSpeech(normalizedText);
      if (maxCap == null || maxCap.trim().isEmpty) return null;
    }

    return {
      'condition': conditionValue,
      'discount': discountValue,
      'conditionUnit': thresholdUnit,
      'discountUnit': discountUnit,
      if (maxCap != null) 'maxCap': maxCap,
    };
  }

  static Map<String, String>? _extractNextItemSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    if (!normalizedText.contains('ชิ้นที่') ||
        !normalizedText.contains('ในราคา')) {
      return null;
    }

    final itemPart = normalizedText.split('ในราคา').first.trim();
    final pricePart = normalizedText
        .split('ในราคา')
        .sublist(1)
        .join(' ')
        .trim();

    final stepUp = RegExp(r'\d+(?:\.\d+)?').firstMatch(itemPart)?.group(0);
    final price =
        extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);

    if (stepUp == null || price == null) return null;

    return {'stepUp': stepUp, 'discount': price, 'discountUnit': 'บาท'};
  }

  static Map<String, String>? _extractTradeInSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    if (!normalizedText.contains('ราคา') || !normalizedText.contains('จำนวน')) {
      return null;
    }

    final parts = normalizedText.split('จำนวน');
    if (parts.length < 2) return null;
    final pricePart = parts.first.trim();
    final qtyPart = parts.sublist(1).join(' ').trim();

    final price =
        extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);
    final quantity = RegExp(r'\d+').firstMatch(qtyPart)?.group(0);

    if (price == null || quantity == null) return null;

    return {'discount': price, 'condition': quantity, 'discountUnit': 'บาท'};
  }

  static Map<String, String>? _extractMemberSpecialPriceFromSpeech(
    String normalizedText,
  ) {
    if (!normalizedText.contains('ราคา') || !normalizedText.contains('จำนวน')) {
      return null;
    }

    final parts = normalizedText.split('จำนวน');
    if (parts.length < 2) return null;
    final pricePart = parts.first.trim();
    final qtyPart = parts.sublist(1).join(' ').trim();

    final price =
        extractPriceWithBahtSatang(pricePart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(pricePart)?.group(0);
    final quantity = RegExp(r'\d+').firstMatch(qtyPart)?.group(0);
    if (price == null || quantity == null) return null;

    return {'discount': price, 'condition': quantity, 'discountUnit': 'บาท'};
  }

  static Map<String, String>? _extractMemberDiscountFromSpeech(
    String normalizedText,
  ) {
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
      discountValue = extractPriceWithBahtSatang(discountPart);
    } else {
      discountValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(discountPart)?.group(0);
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

  static Map<String, String>? _extractGroupPercentDiscountFromSpeech(
    String normalizedText,
  ) {
    if (!(normalizedText.contains('ลด') || normalizedText.contains('ลดราคา')) ||
        !(normalizedText.contains('ลดสูงสุด') ||
            normalizedText.contains('สูงสุด'))) {
      return null;
    }

    final parts = normalizedText.split('สูงสุด');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final capPart = parts.sublist(1).join(' ').trim();

    final discountValue = RegExp(
      r'\d+(?:\.\d+)?',
    ).firstMatch(discountPart)?.group(0);
    final maxCapValue = extractPriceWithBahtSatang(capPart);
    if (discountValue == null || maxCapValue == null) return null;

    return {
      'discount': discountValue,
      'maxCap': maxCapValue,
      'discountUnit': '%',
    };
  }

  static Map<String, String>?
  _extractGroupAmountDiscountWhenThresholdFromSpeech(String normalizedText) {
    if (!(normalizedText.contains('ลด') || normalizedText.contains('ลดราคา')) ||
        !normalizedText.contains('เมื่อซื้อครบ')) {
      return null;
    }

    final parts = normalizedText.split('เมื่อซื้อครบ');
    if (parts.length < 2) return null;
    final discountPart = parts.first.trim();
    final thresholdPart = parts.sublist(1).join(' ').trim();

    final discountValue =
        extractPriceWithBahtSatang(discountPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(discountPart)?.group(0);
    final thresholdValue =
        extractPriceWithBahtSatang(thresholdPart) ??
        RegExp(r'\d+(?:\.\d+)?').firstMatch(thresholdPart)?.group(0);
    if (discountValue == null || thresholdValue == null) return null;

    return {
      'discount': discountValue,
      'condition': thresholdValue,
      'discountUnit': 'บาท',
      'conditionUnit': 'บาท',
    };
  }

  static Map<String, String>?
  _extractGroupPercentDiscountWhenThresholdFromSpeech(String normalizedText) {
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
        : (extractPriceWithBahtSatang(thresholdRaw) ??
              RegExp(r'\d+(?:\.\d+)?').firstMatch(thresholdRaw)?.group(0));
    if (discountValue == null || thresholdValue == null) return null;

    String? maxCapValue;
    final maxCapRaw = maxCapMatch?.group(1);
    if (maxCapRaw != null && maxCapRaw.trim().isNotEmpty) {
      maxCapValue =
          extractPriceWithBahtSatang(maxCapRaw) ??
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

  static String? _extractGroupAmountDiscountFromSpeech(String normalizedText) {
    if (normalizedText.contains('ลดราคา') || normalizedText.contains('ลด ')) {
      return extractPriceWithBahtSatang(normalizedText);
    }

    final plainNumberOnly = RegExp(
      r'^\s*(?:\d+(?:\.\d+)?(?:\s*บาท(?:\s*\d{1,2}\s*สตางค์)?)?|\d{1,2}\s*สตางค์)\s*$',
    ).hasMatch(normalizedText);
    if (!plainNumberOnly) return null;

    return extractPriceWithBahtSatang(normalizedText);
  }

  static String? _extractFreeQuantityFromSpeech(String normalizedText) {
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

  static Map<String, String>? _extractTradeInFreeWhenThresholdFromSpeech(
    String normalizedText,
  ) {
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
        freeQtyFromKeyword ?? RegExp(r'\d+').firstMatch(freePart)?.group(0);
    if (freeQty == null) return null;

    String? conditionValue;
    String conditionUnit = 'ชิ้น';
    if (conditionPart.contains('บาท') || conditionPart.contains('สตางค์')) {
      conditionValue = extractPriceWithBahtSatang(conditionPart);
      conditionUnit = 'บาท';
    } else {
      conditionValue = RegExp(
        r'\d+(?:\.\d+)?',
      ).firstMatch(conditionPart)?.group(0);
      conditionUnit = 'ชิ้น';
    }
    if (conditionValue == null) return null;

    return {
      'discount': freeQty,
      'condition': conditionValue,
      'conditionUnit': conditionUnit,
    };
  }

  static Map<String, String>? _extractBuyFirstFreeWhenAmountThresholdFromSpeech(
    String normalizedText,
  ) {
    if (!normalizedText.contains('ซื้อครบ') ||
        !(normalizedText.contains('รับฟรี') ||
            normalizedText.contains('รับฟร'))) {
      return null;
    }
    final parts = normalizedText.split(RegExp(r'รับฟรี|รับฟร'));
    if (parts.length < 2) return null;
    final conditionPart = parts.first.trim();
    final freePart = parts.sublist(1).join(' ').trim();
    final conditionSource = conditionPart.split('ซื้อครบ').last.trim();
    final conditionValue = extractPriceWithBahtSatang(conditionSource);
    if (conditionValue == null) return null;
    final freeQty = RegExp(r'\d+').firstMatch(freePart)?.group(0);
    if (freeQty == null) return null;

    return {
      'discount': freeQty,
      'condition': conditionValue,
      'conditionUnit': 'บาท',
    };
  }
}
