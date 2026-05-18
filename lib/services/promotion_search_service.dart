class ParsedPromoResult {
  final int promoId;
  final int promoTypeId;
  final String displayLabel;
  final String conditionValue;

  const ParsedPromoResult({
    required this.promoId,
    required this.promoTypeId,
    required this.displayLabel,
    required this.conditionValue,
  });
}

class PromotionSearchService {
  PromotionSearchService._();

  static List<ParsedPromoResult> parse(String query) {
    final q = query.trim();
    if (q.isEmpty) return [];

    final results = <ParsedPromoResult>[];

    final r2001 = _try2001(q);
    if (r2001 != null) results.add(r2001);

    results.addAll(_try1001(q));

    return results;
  }

  static ParsedPromoResult? _try2001(String q) {
    final match = RegExp(r'ลดเหลือ\s*(\d+(?:\.\d+)?)').firstMatch(q);
    if (match == null) return null;
    final num = match.group(1)!;
    return ParsedPromoResult(
      promoId: 2001,
      promoTypeId: 2,
      displayLabel: 'ลดเหลือ $num บาท',
      conditionValue: num,
    );
  }

  static List<ParsedPromoResult> _try1001(String q) {
    if (q.contains('ลดเหลือ')) return [];
    final match = RegExp(r'ลด\s*(\d+(?:\.\d+)?)\s*(%|บาท|฿)?').firstMatch(q);
    if (match == null) return [];
    final num = match.group(1)!;
    final unit = match.group(2);
    if (unit == '%') {
      return [
        ParsedPromoResult(
          promoId: 1001,
          promoTypeId: 1,
          displayLabel: 'ลด $num%',
          conditionValue: '$num:pct',
        ),
      ];
    } else if (unit == 'บาท' || unit == '฿') {
      return [
        ParsedPromoResult(
          promoId: 1001,
          promoTypeId: 1,
          displayLabel: 'ลด $num บาท',
          conditionValue: '$num:bath',
        ),
      ];
    } else {
      return [
        ParsedPromoResult(
          promoId: 1001,
          promoTypeId: 1,
          displayLabel: 'ลด $num%',
          conditionValue: '$num:pct',
        ),
        ParsedPromoResult(
          promoId: 1001,
          promoTypeId: 1,
          displayLabel: 'ลด $num บาท',
          conditionValue: '$num:bath',
        ),
      ];
    }
  }
}
