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

class _PatternSpec {
  final String regex;
  final String Function(RegExpMatch m) buildLabel;
  final String Function(RegExpMatch m) buildCondition;
  final bool Function(String q)? excludeIf;

  _PatternSpec({
    required this.regex,
    required this.buildLabel,
    required this.buildCondition,
    this.excludeIf,
  });
}

class _PromoSpec {
  final int promoId;
  final int promoTypeId;
  final List<_PatternSpec> patterns;

  _PromoSpec({
    required this.promoId,
    required this.promoTypeId,
    required this.patterns,
  });
}

class PromotionSearchService {
  PromotionSearchService._();
  static final _specs = <_PromoSpec>[

    _PromoSpec(
      promoId: 1001,
      promoTypeId: 1,
      patterns: [
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ส่วนลด') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ') || q.contains('ชิ้นที่'),
          buildLabel: (m) => 'ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(1)}:pct',
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ส่วนลด') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ') || q.contains('ชิ้นที่'),
          buildLabel: (m) => 'ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}:bath',
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ส่วนลด') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ') || q.contains('ชิ้นที่'),
          buildLabel: (m) => 'ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(1)}:pct',
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ส่วนลด') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ') || q.contains('ชิ้นที่'),
          buildLabel: (m) => 'ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}:bath',
        ),
        _PatternSpec(
          regex: r'ส่วนลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) => q.contains('เมื่อซื้อครบ') || q.contains('ซื้อครบ') || q.contains('ยอดครบ'),
          buildLabel: (m) => 'ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(1)}:pct',
        ),
        _PatternSpec(
          regex: r'ส่วนลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) => q.contains('เมื่อซื้อครบ') || q.contains('ซื้อครบ') || q.contains('ยอดครบ'),
          buildLabel: (m) => 'ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}:bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 1002,
      promoTypeId: 1,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|unit',
        ),
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|unit',
        ),
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)\s*%[^0-9]*?(\d+)\s*ชิ้น',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} ชิ้น ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|pct|unit',
        ),
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|unit',
        ),
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)[^0-9]*?(\d+)\s*ชิ้น',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} ชิ้น ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ|ช้อปครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|bath',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ|ช้อปครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|bath',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ|ช้อปครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') || q.contains('แถม') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|bath',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ|ช้อปครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ราคา') || q.contains('แถม') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|bath',
        ),
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)[^0-9]*?ครบ\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath|bath',
        ),
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)\s*%[^0-9]*?ครบ\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|pct|bath',
        ),
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct|bath',
        ),
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath|bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 1004,
      promoTypeId: 1,
      patterns: [
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ลด\s*(\d+(?:\.\d+)?)\s*%',
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) => q.contains('%') || q.contains('บาท') || q.contains('฿') || q.contains('ราคา') || q.contains('ลดเหลือ'),
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ลด ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) => q.contains('%') || q.contains('บาท') || q.contains('฿') || q.contains('ราคา') || q.contains('ลดเหลือ'),
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ลด ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 1005,
      promoTypeId: 1,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อครบเซต|ครบเซต)\s*ลด\s*(\d+(?:\.\d+)?)\s*%',
          buildLabel: (m) => 'ซื้อครบเซต ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(1)}|pct',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบเซต|ครบเซต)\s*ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'ซื้อครบเซต ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}|bath',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบเซต|ครบเซต)\s*ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) => q.contains('%') || q.contains('บาท') || q.contains('฿'),
          buildLabel: (m) => 'ซื้อครบเซต ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}|bath',
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ชิ้นที่') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ'),
          buildLabel: (m) => 'ซื้อครบเซต ลด ${m.group(1)}%',
          buildCondition: (m) => '${m.group(1)}|pct',
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ชิ้นที่') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ'),
          buildLabel: (m) => 'ซื้อครบเซต ลด ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(1)}|bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 2001,
      promoTypeId: 2,
      patterns: [
        _PatternSpec(
          regex: r'ลดเหลือ\s*(\d+(?:\.\d+)?)',
          excludeIf: (q) => q.contains('ชิ้นที่') || q.contains('ซื้อครบ') || q.contains('ยอดครบ'),
          buildLabel: (m) => 'ลดเหลือ ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ราคาพิเศษ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ราคาพิเศษ ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'แลกซื้อ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'แลกซื้อ ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'แพ็ก\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'ราคาพิเศษ ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
      ],
    ),

    _PromoSpec(
      promoId: 2002,
      promoTypeId: 2,
      patterns: [
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ราคา\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        _PatternSpec(
          regex: r'ชิ้นที่\s*(\d+(?:\.\d+)?)\s*ลดเหลือ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ชิ้นที่ ${m.group(1)} ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 2003,
      promoTypeId: 2,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ราคา\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ซื้อ)\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลดเหลือ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|unit',
        ),
        // Flexible OCR: N ชิ้น ... ราคา/ลดเหลือ M
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น[^0-9]*?(?:ราคา|ลดเหลือ)\s*(\d+)',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|unit',
        ),
        // Flexible OCR: ราคา/ลดเหลือ M ... N ชิ้น
        _PatternSpec(
          regex: r'(?:ราคา|ลดเหลือ)\s*(\d+)[^0-9]*?(\d+)\s*ชิ้น',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} ชิ้น ราคา ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|unit',
        ),
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น.*?พิเศษ\s*(\d+)',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|unit',
        ),
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น.*?พิเศษ\s*\d+\D+(\d+)',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|unit',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ราคา\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลดเหลือ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        // Flexible OCR: ครบ N บาท ... ราคา/ลดเหลือ M
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?(?:ราคา|ลดเหลือ)\s*(\d+)',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ราคา ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        // Flexible OCR: ราคา/ลดเหลือ M ... ครบ N บาท
        _PatternSpec(
          regex: r'(?:ราคา|ลดเหลือ)\s*(\d+)[^0-9]*?ครบ\s*(\d+)',
          excludeIf: (q) => q.contains('แถม') || q.contains('ลด'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท ราคา ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 2005,
      promoTypeId: 2,
      patterns: [
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) => q.contains('ลด') || q.contains('แถม') || q.contains('ซื้อครบ') || q.contains('ซื้อ '),
          buildLabel: (m) => '${m.group(1)} ชิ้น ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        _PatternSpec(
          regex: r'เซต\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'เซต ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'(?:จับคู่|ซื้อคู่)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'จับคู่ ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'แพ็ก\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'เซต ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
      ],
    ),

    _PromoSpec(
      promoId: 3001,
      promoTypeId: 3,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อ\s*)?1\s*แถม\s*1',
          buildLabel: (m) => 'ซื้อ 1 แถม 1',
          buildCondition: (m) => '',
        ),
        _PatternSpec(
          regex: r'1\s*\+\s*1',
          buildLabel: (m) => 'ซื้อ 1 แถม 1',
          buildCondition: (m) => '',
        ),
        _PatternSpec(
          regex: r'ซื้อ\s*2\s*จ่าย\s*1',
          buildLabel: (m) => 'ซื้อ 1 แถม 1',
          buildCondition: (m) => '',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 3002,
      promoTypeId: 3,
      patterns: [
        _PatternSpec(
          regex: r'ซื้อ\s*(\d+)\s*(?:ชิ้น\s*)?แถม\s*(\d+)',
          excludeIf: (q) => RegExp(r'ซื้อ\s*1\s*(?:ชิ้น\s*)?แถม\s*1').hasMatch(q),
          buildLabel: (m) => 'ซื้อ ${m.group(1)} แถม ${m.group(2)} ชิ้น',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        _PatternSpec(
          regex: r'(\d+)\s*(?:ชิ้น\s*)?แถม\s*(\d+)',
          excludeIf: (q) => RegExp(r'1\s*(?:ชิ้น\s*)?แถม\s*1').hasMatch(q) || q.contains('ซื้อ'),
          buildLabel: (m) => 'ซื้อ ${m.group(1)} แถม ${m.group(2)} ชิ้น',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        _PatternSpec(
          regex: r'ซื้อ\s*(\d+)\s*จ่าย\s*(\d+)',
          excludeIf: (q) => RegExp(r'ซื้อ\s*2\s*จ่าย\s*1').hasMatch(q),
          buildLabel: (m) {
            final free = (int.tryParse(m.group(1) ?? '0') ?? 0) - (int.tryParse(m.group(2) ?? '0') ?? 0);
            return 'ซื้อ ${m.group(2)} แถม $free ชิ้น';
          },
          buildCondition: (m) {
            final free = (int.tryParse(m.group(1) ?? '0') ?? 0) - (int.tryParse(m.group(2) ?? '0') ?? 0);
            return '${m.group(2)}|$free';
          },
        ),
      ],
    ),

    _PromoSpec(
      promoId: 3003,
      promoTypeId: 3,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ|ช้อปครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*แถม\s*(\d+)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท แถม ${m.group(2)} ชิ้น',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        // Flexible OCR: ครบ [M] ... แถม [N]
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?แถม\s*(\d+)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท แถม ${m.group(2)} ชิ้น',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}',
        ),
        // Flexible OCR: แถม [N] ... ครบ [M]
        _PatternSpec(
          regex: r'แถม\s*(\d+)[^0-9]*?ครบ\s*(\d+)',
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท แถม ${m.group(1)} ชิ้น',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 4001,
      promoTypeId: 4,
      patterns: [
        _PatternSpec(
          regex: r'ลดบิล\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          buildLabel: (m) => 'ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ชิ้นที่') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ'),
          buildLabel: (m) => 'ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)$',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ชิ้นที่') ||
              q.contains('%') || q.contains('บาท') || q.contains('฿') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ'),
          buildLabel: (m) => 'ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ส่วนลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)',
          excludeIf: (q) => q.contains('เมื่อซื้อครบ') || q.contains('ซื้อครบ') || q.contains('ยอดครบ'),
          buildLabel: (m) => 'ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ลดทันที\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)?$',
          excludeIf: (q) => q.contains('เมื่อซื้อครบ') || q.contains('ซื้อครบ') || q.contains('ยอดครบ'),
          buildLabel: (m) => 'ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => m.group(1)!,
        ),
      ],
    ),

    _PromoSpec(
      promoId: 4002,
      promoTypeId: 4,
      patterns: [
        _PatternSpec(
          regex: r'ลดบิล\s*(\d+(?:\.\d+)?)\s*%',
          buildLabel: (m) => 'ลดบิล ${m.group(1)}%',
          buildCondition: (m) => m.group(1)!,
        ),
        _PatternSpec(
          regex: r'ลด\s*(\d+(?:\.\d+)?)\s*%',
          excludeIf: (q) =>
              q.contains('ลดเหลือ') || q.contains('ลดบิล') || q.contains('ชิ้นที่') ||
              q.contains('ซื้อครบ') || q.contains('ยอดครบ') || q.contains('ช้อปครบ'),
          buildLabel: (m) => 'ลดบิล ${m.group(1)}%',
          buildCondition: (m) => m.group(1)!,
        ),
      ],
    ),

    _PromoSpec(
      promoId: 4003,
      promoTypeId: 4,
      patterns: [
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลดบิล\s*(\d+(?:\.\d+)?)\s*%',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลดบิล ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        _PatternSpec(
          regex: r'(?:ซื้อครบ|ยอดครบ)\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*ลดบิล\s*(\d+(?:\.\d+)?)',
          excludeIf: (q) => q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลดบิล ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        _PatternSpec(
          regex: r'ลดทันที\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)?\s*เมื่อซื้อครบ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ลดทันที ${m.group(1)} บาท เมื่อซื้อครบ ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath',
        ),
        _PatternSpec(
          regex: r'ส่วนลด\s*(\d+(?:\.\d+)?)\s*(?:บาท|฿)\s*เมื่อซื้อครบ\s*(\d+(?:\.\d+)?)',
          buildLabel: (m) => 'ส่วนลด ${m.group(1)} บาท เมื่อซื้อครบ ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath',
        ),
        // Flexible OCR: ส่วนลด/ลด [N] ... ครบ [M] → ลดบิล
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)[^0-9]*?ครบ\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath',
        ),
        // Flexible OCR: ลด [N]% ... ครบ [M] → ลดบิล %
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)\s*%[^0-9]*?ครบ\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} บาท ลดบิล ${m.group(1)}%',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|pct',
        ),
        // Flexible OCR: ครบ [M] ... ลด [N]% → ลดบิล %
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลดบิล ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        // Flexible OCR: ครบ [M] ... ลด [N] → ลดบิล บาท
        _PatternSpec(
          regex: r'ครบ\s*(\d+)[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} บาท ลดบิล ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
      ],
    ),

    _PromoSpec(
      promoId: 4004,
      promoTypeId: 4,
      patterns: [
        _PatternSpec(
          regex: r'ซื้อครบ\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลดบิล\s*(\d+(?:\.\d+)?)\s*%',
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลดบิล ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        _PatternSpec(
          regex: r'ซื้อครบ\s*(\d+(?:\.\d+)?)\s*ชิ้น\s*ลดบิล\s*(\d+(?:\.\d+)?)',
          excludeIf: (q) => q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลดบิล ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        // Flexible OCR: N ชิ้น ... ลด M% → ลดบิล
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)\s*%',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลดบิล ${m.group(2)}%',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|pct',
        ),
        // Flexible OCR: ลด M% ... N ชิ้น → ลดบิล
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)\s*%[^0-9]*?(\d+)\s*ชิ้น',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} ชิ้น ลดบิล ${m.group(1)}%',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|pct',
        ),
        // Flexible OCR: N ชิ้น ... ลด M บาท → ลดบิล
        _PatternSpec(
          regex: r'(\d+)\s*ชิ้น[^0-9]*?(?:ส่วนลด|ลด)\s*(\d+)',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(1)} ชิ้น ลดบิล ${m.group(2)} บาท',
          buildCondition: (m) => '${m.group(1)}|${m.group(2)}|bath',
        ),
        // Flexible OCR: ลด M ... N ชิ้น → ลดบิล บาท
        _PatternSpec(
          regex: r'(?:ส่วนลด|ลด)\s*(\d+)[^0-9]*?(\d+)\s*ชิ้น',
          excludeIf: (q) => q.contains('ลดเหลือ') || q.contains('แถม') || q.contains('%'),
          buildLabel: (m) => 'ซื้อครบ ${m.group(2)} ชิ้น ลดบิล ${m.group(1)} บาท',
          buildCondition: (m) => '${m.group(2)}|${m.group(1)}|bath',
        ),
      ],
    ),
  ];

  static String normalize(String raw) {
    var s = raw.replaceAll('\n', ' ');
    // ลบ comma ในตัวเลข: 2,000 → 2000 (วนซ้ำรองรับ 1,000,000)
    String prev;
    do {
      prev = s;
      s = s.replaceAllMapped(RegExp(r'(\d),(\d)'), (m) => '${m.group(1)}${m.group(2)}');
    } while (s != prev);
    // ลบ .- หลังตัวเลข: 220.- → 220
    s = s.replaceAllMapped(RegExp(r'(\d+)\s*\.-'), (m) => m.group(1)!);
    // normalize whitespace
    return s.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }

  static List<ParsedPromoResult> parse(String query) {
    final q = normalize(query);
    if (q.isEmpty) return [];

    final results = <ParsedPromoResult>[];
    final seen = <String>{};
    for (final spec in _specs) {
      for (final pattern in spec.patterns) {
        if (pattern.excludeIf != null && pattern.excludeIf!(q)) continue;
        final match = RegExp(pattern.regex).firstMatch(q);
        if (match == null) continue;
        final label = pattern.buildLabel(match);
        if (!seen.add('${spec.promoId}:$label')) continue;
        results.add(ParsedPromoResult(
          promoId: spec.promoId,
          promoTypeId: spec.promoTypeId,
          displayLabel: label,
          conditionValue: pattern.buildCondition(match),
        ));
      }
    }
    return results;
  }
}
