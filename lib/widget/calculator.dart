import 'dart:math';
import 'dart:convert';
import 'package:collection/collection.dart';

class CartItem {
  //สินค้า
  final String name;
  final int quantity;
  final double price;
  CartItem({required this.name, required this.quantity, required this.price});
}

class DiscountDetail {
  //รายละเอียดส่วนลด
  final String name;
  final double discountAmount;
  final bool noBullet;
  final bool showInHeader;
  DiscountDetail({required this.name, required this.discountAmount, this.noBullet = false, this.showInHeader = false});
}

class PromotionResult {
  final double totalBeforeDiscount; //ยอดรวมก่อนลด
  final double totalDiscount;
  final double netTotal; //ยอดสุทธิ
  final List<DiscountDetail> discountDetails;
  PromotionResult({
    required this.totalBeforeDiscount,
    required this.totalDiscount,
    required this.netTotal,
    required this.discountDetails,
  });
}

PromotionResult _calculatePromotionByPromoId(
  int? promoId,
  List<CartItem> items,
  String? conditionValue,
) {
  //Mapping promoId กับฟังก์ชันการคำนวณ
  switch (promoId) {
    case 2001:
      return _calculatePriceTagDiscount(items, conditionValue: conditionValue);
    case 1001:
      return _calculateFlexibleDiscount(items, conditionValue: conditionValue);
    case 1002:
      return _calculateConditionalThresholdDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 2003:
      return _calculatePriceWhenThresholdMet(
        items,
        conditionValue: conditionValue,
      );
    case 3001:
      return _calculateBogoForPromotion(items);
    case 3002:
      return _calculateBuyXGetYForPromotion(items, conditionValue: conditionValue);
    case 1005:
      return _calculateDiscountWhenSetComplete(
        items,
        conditionValue: conditionValue,
      );
    case 2005:
      return _calculateSpecialSetPrice(items, conditionValue: conditionValue);
    case 1004:
      return _calculateNextItemDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 2002:
      return _calculateNextItemSpecialPrice(
        items,
        conditionValue: conditionValue,
      );
    case 3003:
      return _calculateTradeInFreeWhenThresholdWithRequiredUnit(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'bath',
      );
    case 3004:
      return _calculateFreeGiftWhenSetBought(
        items,
        conditionValue: conditionValue,
      );
    case 3005:
      return _calculateFreeGiftWhenSpendThreshold(
        items,
        conditionValue: conditionValue,
      );
    case 4001:
      return _calculateBillAmountDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 4002:
      return _calculateBillPercentDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 4003:
      return _calculateBillFlexibleDiscountWhenThreshold(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'bath',
      );
    case 4004:
      return _calculateBillFlexibleDiscountWhenThreshold(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'unit',
      );
    default:
      return _noDiscountResultFromCart(items);
  }
}

class BuyGetCondition {
  final int buyQty;
  final int freeQty;
  const BuyGetCondition({required this.buyQty, required this.freeQty});
}

BuyGetCondition? _parseBuyGetCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;

  final parts = raw.split(':');
  if (parts.length != 2) return null;

  final buyQty = int.tryParse(parts[0].trim());
  final freeQty = int.tryParse(parts[1].trim());
  if (buyQty == null || freeQty == null) return null;
  if (buyQty <= 0 || freeQty <= 0) return null;

  return BuyGetCondition(buyQty: buyQty, freeQty: freeQty);
}

class TypedDiscountCondition {
  final double value;
  final String unit;
  const TypedDiscountCondition({required this.value, required this.unit});
}

class ThresholdDiscountCondition {
  final double discountValue;
  final String discountUnit;
  final double thresholdValue;
  final String thresholdUnit;
  const ThresholdDiscountCondition({
    required this.discountValue,
    required this.discountUnit,
    required this.thresholdValue,
    required this.thresholdUnit,
  });
}

class NextItemSpecialPriceCondition {
  final int nthItem;
  final double specialPrice;
  const NextItemSpecialPriceCondition({
    required this.nthItem,
    required this.specialPrice,
  });
}

class NextItemDiscountCondition {
  final int nthItem;
  final double discountValue;
  final String discountUnit;
  const NextItemDiscountCondition({
    required this.nthItem,
    required this.discountValue,
    required this.discountUnit,
  });
}

class TradeInFreeWhenThresholdCondition {
  final int? freeQty;
  final double thresholdValue;
  final String thresholdUnit;
  const TradeInFreeWhenThresholdCondition({
    required this.freeQty,
    required this.thresholdValue,
    required this.thresholdUnit,
  });
}

class BillPercentDiscountCondition {
  final double percent;
  final double? maxDiscount;
  const BillPercentDiscountCondition({
    required this.percent,
    required this.maxDiscount,
  });
}

class SpecialSetCondition {
  final double setPrice;
  final Map<String, int> requiredQtyByName;
  const SpecialSetCondition({
    required this.setPrice,
    required this.requiredQtyByName,
  });
}

double? _parsePositiveNumber(String? rawValue) {
  final value = double.tryParse((rawValue ?? '').trim());
  if (value == null || value <= 0) return null;
  return value;
}

SpecialSetCondition? _parseSpecialSetCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;

  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    final setPriceRaw = decoded['setPrice'];
    final setPrice = setPriceRaw is num
        ? setPriceRaw.toDouble()
        : double.tryParse(setPriceRaw?.toString() ?? '');
    if (setPrice == null || setPrice <= 0) return null;

    final reqRaw = decoded['requirements'];
    if (reqRaw is! Map || reqRaw.isEmpty) return null;

    final requirements = <String, int>{};
    reqRaw.forEach((key, value) {
      final name = key.toString().trim();
      final qty = value is num
          ? value.toInt()
          : int.tryParse(value?.toString() ?? '');
      if (name.isNotEmpty && qty != null && qty > 0) {
        requirements[name] = qty;
      }
    });
    if (requirements.isEmpty) return null;

    return SpecialSetCondition(
      setPrice: setPrice,
      requiredQtyByName: requirements,
    );
  } catch (_) {
    // fallback for legacy "299" / "299:bath"
    final legacySetPrice = _parsePositiveNumber(raw.split(':').first.trim());
    if (legacySetPrice == null) return null;
    return SpecialSetCondition(
      setPrice: legacySetPrice,
      requiredQtyByName: const <String, int>{},
    );
  }
}

TypedDiscountCondition? _parseTypedDiscountCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;
  final value = double.tryParse(parts[0].trim());
  final unit = parts[1].trim().toLowerCase();
  if (value == null || value <= 0 || unit.isEmpty) return null;
  return TypedDiscountCondition(value: value, unit: unit);
}

ThresholdDiscountCondition? _parseThresholdDiscountCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 4) return null;

  final discountValue = double.tryParse(parts[0].trim());
  final discountUnit = parts[1].trim().toLowerCase();
  final thresholdValue = double.tryParse(parts[2].trim());
  final thresholdUnit = parts[3].trim().toLowerCase();

  if (discountValue == null || discountValue <= 0) return null;
  if (thresholdValue == null || thresholdValue <= 0) return null;
  if (discountUnit != 'pct' && discountUnit != 'bath') return null;
  if (thresholdUnit != 'unit' && thresholdUnit != 'bath') return null;
  if (discountUnit == 'pct' && discountValue > 100) return null;

  return ThresholdDiscountCondition(
    discountValue: discountValue,
    discountUnit: discountUnit,
    thresholdValue: thresholdValue,
    thresholdUnit: thresholdUnit,
  );
}

NextItemSpecialPriceCondition? _parseNextItemSpecialPriceCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;

  final nthItem = int.tryParse(parts[0].trim());
  final specialPrice = double.tryParse(parts[1].trim());
  if (nthItem == null || nthItem <= 1) return null;
  if (specialPrice == null || specialPrice < 0) return null;

  return NextItemSpecialPriceCondition(
    nthItem: nthItem,
    specialPrice: specialPrice,
  );
}

TradeInFreeWhenThresholdCondition? _parseTradeInFreeWhenThresholdCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 3) return null;

  final freeQtyRaw = parts[0].trim();
  final thresholdValue = double.tryParse(parts[1].trim());
  final thresholdUnit = parts[2].trim().toLowerCase();
  if (freeQtyRaw.isNotEmpty) {
    final freeQty = int.tryParse(freeQtyRaw);
    if (freeQty == null || freeQty <= 0) return null;
  }
  if (thresholdValue == null || thresholdValue <= 0) return null;
  if (thresholdUnit != 'unit' && thresholdUnit != 'bath') return null;

  return TradeInFreeWhenThresholdCondition(
    freeQty: freeQtyRaw.isEmpty ? null : int.parse(freeQtyRaw),
    thresholdValue: thresholdValue,
    thresholdUnit: thresholdUnit,
  );
}

BillPercentDiscountCondition? _parseBillPercentDiscountCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 1 && parts.length != 2) return null;

  final percent = double.tryParse(parts[0].trim());
  if (percent == null || percent <= 0 || percent > 100) return null;

  double? maxDiscount;
  if (parts.length == 2) {
    final maxRaw = parts[1].trim();
    if (maxRaw.isNotEmpty) {
      maxDiscount = double.tryParse(maxRaw);
      if (maxDiscount == null || maxDiscount <= 0) return null;
    }
  }

  return BillPercentDiscountCondition(
    percent: percent,
    maxDiscount: maxDiscount,
  );
}

PromotionResult _calculatePerItemDiscount(
  List<CartItem> items, {
  required double Function(CartItem item) discountForItem,
}) {
  double totalBeforeDiscount = 0;
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    final discountAmount = discountForItem(item);
    if (discountAmount <= 0) continue;
    totalDiscount += discountAmount;
    discountDetails.add(
      DiscountDetail(name: item.name, discountAmount: discountAmount),
    );
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 2001 ลดตามป้าย/ราคาพิเศษ
PromotionResult _calculatePriceTagDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final targetPrice = _parsePositiveNumber(conditionValue);
  if (targetPrice == null) return _noDiscountResultFromCart(items);

  return _calculatePerItemDiscount(
    items,
    discountForItem: (item) {
      final discountPerUnit = max<double>(0.0, item.price - targetPrice);
      return discountPerUnit * item.quantity;
    },
  );
}

//1001 ลดราคา (%/บาท)
PromotionResult _calculateFlexibleDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final parsed = _parseTypedDiscountCondition(conditionValue);
  if (parsed == null) return _noDiscountResultFromCart(items);
  if (parsed.unit != 'pct' && parsed.unit != 'bath') {
    return _noDiscountResultFromCart(items);
  }
  if (parsed.unit == 'pct' && parsed.value > 100) {
    return _noDiscountResultFromCart(items);
  }

  return _calculatePerItemDiscount(
    items,
    discountForItem: (item) {
      if (parsed.unit == 'pct') {
        return item.price * item.quantity * (parsed.value / 100);
      }
      final discountPerUnit = min<double>(parsed.value, item.price);
      return discountPerUnit * item.quantity;
    },
  );
}

PromotionResult _calculateConditionalThresholdDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }

  final thresholdMetric = condition.thresholdUnit == 'bath'
      ? totalBeforeDiscount
      : totalQuantity.toDouble();
  final thresholdHits = (thresholdMetric / condition.thresholdValue).floor();
  if (thresholdHits <= 0) return _noDiscountResultFromCart(items);

  final rawDiscount = condition.discountUnit == 'pct'
      ? totalBeforeDiscount * (condition.discountValue / 100) * thresholdHits
      : condition.discountValue * thresholdHits;
  final totalDiscount = min<double>(rawDiscount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? () {
            double allocated = 0;
            final details = <DiscountDetail>[];
            for (int i = 0; i < items.length; i++) {
              final isLast = i == items.length - 1;
              final itemTotal = items[i].quantity * items[i].price;
              final share = isLast
                  ? totalDiscount - allocated
                  : double.parse(
                      (totalDiscount * (itemTotal / totalBeforeDiscount))
                          .toStringAsFixed(2),
                    );
              allocated += share;
              details.add(DiscountDetail(name: items[i].name, discountAmount: share));
            }
            return details;
          }()
        : [],
  );
}


//2003 ซื้อครบจำนวนชิ้น ลดเหลือ
PromotionResult _calculatePriceWhenThresholdMet(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.discountUnit != 'bath') return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit == 'unit') {
    return _calculatePackPriceDiscount(items, condition: condition);
  }
  if (condition.thresholdUnit == 'bath') {
    if (condition.thresholdValue <= 0) return _noDiscountResultFromCart(items);
    double totalBeforeDiscount = 0;
    for (final item in items) {
      totalBeforeDiscount += item.quantity * item.price;
    }
    final hitCount = (totalBeforeDiscount / condition.thresholdValue).floor();
    if (hitCount <= 0) return _noDiscountResultFromCart(items);
    final normalQualifiedTotal = condition.thresholdValue * hitCount;
    final promoQualifiedTotal = condition.discountValue * hitCount;
    final rawDiscount = normalQualifiedTotal - promoQualifiedTotal;
    final totalDiscount = min<double>(
      max<double>(0.0, rawDiscount),
      totalBeforeDiscount,
    );
    return PromotionResult(
      totalBeforeDiscount: totalBeforeDiscount,
      totalDiscount: totalDiscount,
      netTotal: totalBeforeDiscount - totalDiscount,
      discountDetails: totalDiscount > 0
          ? [DiscountDetail(name: 'ส่วนลดโปรโมชัน', discountAmount: totalDiscount)]
          : [],
    );
  }
  return _noDiscountResultFromCart(items);
}

//2005 ราคาพิเศษเมื่อเป็นเซต
// 1005 ลดราคาเมื่อซื้อครบเซต (บาท/%)
({double discountValue, String discountUnit, Map<String, int> requirements})?
    _parseDiscountSetCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    final dvRaw = decoded['discountValue'];
    final discountValue = dvRaw is num
        ? dvRaw.toDouble()
        : double.tryParse(dvRaw?.toString() ?? '');
    if (discountValue == null || discountValue <= 0) return null;

    final discountUnit = (decoded['discountUnit'] as String?)?.trim() ?? 'bath';
    if (discountUnit != 'bath' && discountUnit != 'pct') return null;
    if (discountUnit == 'pct' && discountValue > 100) return null;

    final reqRaw = decoded['requirements'];
    final requirements = <String, int>{};
    if (reqRaw is Map) {
      reqRaw.forEach((key, value) {
        final name = key.toString().trim();
        final qty = value is num
            ? value.toInt()
            : int.tryParse(value?.toString() ?? '');
        if (name.isNotEmpty && qty != null && qty > 0) {
          requirements[name] = qty;
        }
      });
    }
    if (requirements.isEmpty) return null;

    return (
      discountValue: discountValue,
      discountUnit: discountUnit,
      requirements: requirements,
    );
  } catch (_) {
    return null;
  }
}

({Map<String, int> buyRequirements, Map<String, int> freeItems})?
    _parseFreeGiftSetCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    Map<String, int> parseMap(dynamic raw) {
      final result = <String, int>{};
      if (raw is! Map) return result;
      raw.forEach((key, value) {
        final name = key.toString().trim();
        final qty = value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
        if (name.isNotEmpty && qty != null && qty > 0) result[name] = qty;
      });
      return result;
    }

    final buyReq = parseMap(decoded['buyRequirements']);
    final freeItems = parseMap(decoded['freeItems']);
    if (buyReq.isEmpty || freeItems.isEmpty) return null;
    return (buyRequirements: buyReq, freeItems: freeItems);
  } catch (_) {
    return null;
  }
}

PromotionResult _calculateFreeGiftWhenSetBought(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseFreeGiftSetCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (items.isEmpty) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  int? validSetCount;
  for (final entry in condition.buyRequirements.entries) {
    final item = items.firstWhereOrNull((i) => i.name == entry.key);
    if (item == null) return _noDiscountResultFromCart(items);
    final possibleSets = item.quantity ~/ entry.value;
    validSetCount = validSetCount == null ? possibleSets : min<int>(validSetCount, possibleSets);
  }
  if (validSetCount == null || validSetCount <= 0) return _noDiscountResultFromCart(items);

  double totalDiscount = 0;
  final discountDetails3004 = <DiscountDetail>[];
  for (final entry in condition.freeItems.entries) {
    final item = items.firstWhereOrNull((i) => i.name == entry.key);
    if (item == null || item.price <= 0) continue;
    final freeQty = min<int>(entry.value * validSetCount, item.quantity);
    final discount = item.price * freeQty;
    totalDiscount += discount;
    if (discount > 0) discountDetails3004.add(DiscountDetail(name: entry.key, discountAmount: discount));
  }
  if (totalDiscount <= 0) return _noDiscountResultFromCart(items);
  totalDiscount = min<double>(totalDiscount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails3004,
  );
}

({double spendThreshold, Map<String, int> freeItems})?
    _parseSpendThresholdFreeGiftCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    final thresholdRaw = decoded['spendThreshold'];
    final threshold = thresholdRaw is num
        ? thresholdRaw.toDouble()
        : double.tryParse(thresholdRaw?.toString() ?? '');
    if (threshold == null || threshold <= 0) return null;

    Map<String, int> parseMap(dynamic raw) {
      final result = <String, int>{};
      if (raw is! Map) return result;
      raw.forEach((key, value) {
        final name = key.toString().trim();
        final qty = value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
        if (name.isNotEmpty && qty != null && qty > 0) result[name] = qty;
      });
      return result;
    }

    final freeItems = parseMap(decoded['freeItems']);
    if (freeItems.isEmpty) return null;
    return (spendThreshold: threshold, freeItems: freeItems);
  } catch (_) {
    return null;
  }
}

PromotionResult _calculateFreeGiftWhenSpendThreshold(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseSpendThresholdFreeGiftCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (items.isEmpty) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  double buyTotal = 0;
  for (final item in items) {
    final subtotal = item.quantity * item.price;
    totalBeforeDiscount += subtotal;
    if (!condition.freeItems.containsKey(item.name)) {
      buyTotal += subtotal;
    }
  }

  final validSetCount = (buyTotal / condition.spendThreshold).floor();
  if (validSetCount <= 0) return _noDiscountResultFromCart(items);

  double totalDiscount = 0;
  final discountDetails3005 = <DiscountDetail>[];
  for (final entry in condition.freeItems.entries) {
    final item = items.firstWhereOrNull((i) => i.name == entry.key);
    if (item == null || item.price <= 0) continue;
    final freeQty = min<int>(entry.value * validSetCount, item.quantity);
    final discount = item.price * freeQty;
    totalDiscount += discount;
    if (discount > 0) discountDetails3005.add(DiscountDetail(name: entry.key, discountAmount: discount));
  }
  if (totalDiscount <= 0) return _noDiscountResultFromCart(items);
  totalDiscount = min<double>(totalDiscount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails3005,
  );
}

PromotionResult _calculateDiscountWhenSetComplete(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseDiscountSetCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (items.isEmpty) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  if (totalBeforeDiscount <= 0) return _noDiscountResultFromCart(items);

  int? setCount;
  double normalSetPrice = 0;

  for (final item in items) {
    final requiredQty = condition.requirements[item.name] ?? 1;
    if (requiredQty <= 0) return _noDiscountResultFromCart(items);
    final possibleSets = item.quantity ~/ requiredQty;
    setCount = setCount == null ? possibleSets : min<int>(setCount, possibleSets);
    normalSetPrice += item.price * requiredQty;
  }

  final validSetCount = setCount ?? 0;
  if (validSetCount <= 0) return _noDiscountResultFromCart(items);

  final discountPerSet = condition.discountUnit == 'pct'
      ? normalSetPrice * (condition.discountValue / 100)
      : min<double>(condition.discountValue, normalSetPrice);
  if (discountPerSet <= 0) return _noDiscountResultFromCart(items);

  final totalDiscount = min<double>(
    discountPerSet * validSetCount,
    totalBeforeDiscount,
  );

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: [
      ...items.map((item) => DiscountDetail(name: item.name, discountAmount: 0)),
      DiscountDetail(name: 'ส่วนลดซื้อครบเซต ×$validSetCount', discountAmount: totalDiscount, noBullet: true),
    ],
  );
}

PromotionResult _calculateSpecialSetPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseSpecialSetCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (items.isEmpty) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  if (totalBeforeDiscount <= 0) return _noDiscountResultFromCart(items);

  int? setCount;
  double normalSetPrice = 0;

  for (final item in items) {
    final requiredQty = condition.requiredQtyByName[item.name] ?? 1;
    if (requiredQty <= 0) return _noDiscountResultFromCart(items);

    final possibleSetsFromItem = item.quantity ~/ requiredQty;
    setCount = setCount == null
        ? possibleSetsFromItem
        : min<int>(setCount, possibleSetsFromItem);
    normalSetPrice += item.price * requiredQty;
  }

  final validSetCount = setCount ?? 0;
  if (validSetCount <= 0) return _noDiscountResultFromCart(items);

  final discountPerSet = normalSetPrice - condition.setPrice;
  if (discountPerSet <= 0) return _noDiscountResultFromCart(items);

  final totalDiscount = min<double>(
    discountPerSet * validSetCount,
    totalBeforeDiscount,
  );
  if (totalDiscount <= 0) return _noDiscountResultFromCart(items);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: [
      ...items.map((item) => DiscountDetail(name: item.name, discountAmount: 0)),
      DiscountDetail(name: 'ราคาพิเศษซื้อครบเซต ×$validSetCount', discountAmount: totalDiscount, noBullet: true),
    ],
  );
}

//2003 คำนวณส่วนลดแบบแพ็กราคา
PromotionResult _calculatePackPriceDiscount(
  List<CartItem> items, {
  required ThresholdDiscountCondition condition,
}) {
  final packSize = condition.thresholdValue;
  final packSizeInt = packSize.toInt();
  if (packSizeInt <= 0 || packSizeInt.toDouble() != packSize) {
    return _noDiscountResultFromCart(items);
  }

  final allUnits = <({String name, double price})>[];
  for (final item in items) {
    for (int i = 0; i < item.quantity; i++) {
      allUnits.add((name: item.name, price: item.price));
    }
  }

  final totalBeforeDiscount = allUnits.fold<double>(0.0, (sum, u) => sum + u.price);
  final hitCount = allUnits.length ~/ packSizeInt;
  if (hitCount <= 0) return _noDiscountResultFromCart(items);

  allUnits.sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย
  // allUnits.sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  final qualifiedUnitCount = hitCount * packSizeInt;
  final qualifiedUnits = allUnits.take(qualifiedUnitCount).toList();

  final normalTotalForQualifiedPacks = qualifiedUnits.fold<double>(0.0, (sum, u) => sum + u.price);
  final promoTotalForQualifiedPacks = condition.discountValue * hitCount;
  final rawDiscount = normalTotalForQualifiedPacks - promoTotalForQualifiedPacks;
  final totalDiscount = min<double>(max<double>(0.0, rawDiscount), totalBeforeDiscount);

  if (totalDiscount <= 0) return _noDiscountResultFromCart(items);

  final discountByName = <String, double>{};
  double allocated = 0;
  for (int i = 0; i < qualifiedUnits.length; i++) {
    final unit = qualifiedUnits[i];
    final isLast = i == qualifiedUnits.length - 1;
    final share = isLast
        ? totalDiscount - allocated
        : double.parse((totalDiscount * (unit.price / normalTotalForQualifiedPacks)).toStringAsFixed(2));
    allocated += share;
    discountByName[unit.name] = (discountByName[unit.name] ?? 0) + share;
  }

  final discountDetails = discountByName.entries
      .where((e) => e.value > 0)
      .map((e) => DiscountDetail(name: e.key, discountAmount: e.value))
      .toList();

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 2002 ชิ้นที่ n ในราคาพิเศษ
PromotionResult _calculateNextItemSpecialPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseNextItemSpecialPriceCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }

  final eligibleCount = totalQuantity ~/ condition.nthItem;
  if (eligibleCount <= 0) return _noDiscountResultFromCart(items);

  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  // ..sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย

  int remainingEligible = eligibleCount;
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  for (final item in sortedItems) {
    if (remainingEligible <= 0) break;
    final applyCount = min(remainingEligible, item.quantity);
    final discountPerUnit = max<double>(
      0.0,
      item.price - condition.specialPrice,
    );
    final discountAmount = discountPerUnit * applyCount;
    if (discountAmount > 0) {
      totalDiscount += discountAmount;
      discountDetails.add(
        DiscountDetail(name: item.name, discountAmount: discountAmount),
      );
    }
    remainingEligible -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 1004 ชิ้นที่ n ลดราคา (บาท/%)
NextItemDiscountCondition? _parseNextItemDiscountCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 3) return null;

  final nthItem = int.tryParse(parts[0].trim());
  final discountValue = double.tryParse(parts[1].trim());
  final unitToken = parts[2].trim().toLowerCase();
  if (nthItem == null || nthItem <= 1) return null;
  if (discountValue == null || discountValue < 0) return null;
  if (unitToken != 'bath' && unitToken != 'pct') return null;

  return NextItemDiscountCondition(
    nthItem: nthItem,
    discountValue: discountValue,
    discountUnit: unitToken,
  );
}

PromotionResult _calculateNextItemDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseNextItemDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  final allUnits = <({String name, double price})>[];
  for (final item in items) {
    for (int i = 0; i < item.quantity; i++) {
      allUnits.add((name: item.name, price: item.price));
    }
  }
  allUnits.sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  // allUnits.sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย

  final eligibleCount = allUnits.length ~/ condition.nthItem;
  final discountByItem = <String, double>{};
  for (int i = 0; i < eligibleCount; i++) {
    final unit = allUnits[i];
    final discountPerUnit = condition.discountUnit == 'pct'
        ? unit.price * (condition.discountValue / 100)
        : min(condition.discountValue, unit.price);
    discountByItem[unit.name] = (discountByItem[unit.name] ?? 0) + discountPerUnit;
  }

  if (discountByItem.isEmpty) return _noDiscountResultFromCart(items);

  final discountDetails = discountByItem.entries
      .where((e) => e.value > 0)
      .map((e) => DiscountDetail(name: e.key, discountAmount: e.value))
      .toList();
  final totalDiscount = discountDetails.fold(0.0, (sum, d) => sum + d.discountAmount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 3003 รับฟรีเมื่อซื้อครบ
PromotionResult _calculateTradeInFreeWhenThresholdWithRequiredUnit(
  List<CartItem> items, {
  required String? conditionValue,
  required String requiredThresholdUnit,
}) {
  final condition = _parseTradeInFreeWhenThresholdCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit != requiredThresholdUnit) {
    return _noDiscountResultFromCart(items);
  }

  double totalBeforeDiscount = 0;
  final unitItems = <({String name, double price})>[];
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    for (var i = 0; i < item.quantity; i++) {
      unitItems.add((name: item.name, price: item.price));
    }
  }
  if (unitItems.isEmpty) return _noDiscountResultFromCart(items);
  if (totalBeforeDiscount < condition.thresholdValue) {
    return _noDiscountResultFromCart(items);
  }

  final maxFreeBudget = totalBeforeDiscount - condition.thresholdValue;
  if (maxFreeBudget <= 0) return _noDiscountResultFromCart(items);

  final multiplier = condition.thresholdValue > 0
      ? (totalBeforeDiscount ~/ condition.thresholdValue)
      : 1;
  final targetFreeQty = condition.freeQty == null
      ? unitItems.length
      : min(condition.freeQty! * multiplier, unitItems.length);
  if (targetFreeQty <= 0) return _noDiscountResultFromCart(items);

  unitItems.sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  // unitItems.sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย
  var freeCount = 0;
  var totalDiscount = 0.0;
  final discountByName = <String, double>{};
  for (final unit in unitItems) {
    if (freeCount >= targetFreeQty) break;
    if (totalDiscount + unit.price > maxFreeBudget) break;
    totalDiscount += unit.price;
    freeCount++;
    discountByName[unit.name] = (discountByName[unit.name] ?? 0) + unit.price;
  }

  if (totalDiscount <= 0) return _noDiscountResultFromCart(items);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountByName.entries
        .map((e) => DiscountDetail(name: e.key, discountAmount: e.value))
        .toList(),
  );
}

// 3001 ซื้อ 1 แถม 1
PromotionResult _calculateBogoForPromotion(List<CartItem> items) {
  double totalBeforeDiscount = 0;
  int totalQuantity = 0; //จำนวนสินค้าทั้งหมด
  for (var item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }

  // ถ้ามีสินค้าน้อยกว่า 2 ชิ้น (สินค้าในกลุ่มโปร มีสินค้า 1 ชิ้น = ไม่เข้าเงื่อนไขที่จะลด)
  if (totalQuantity < 2) {
    return PromotionResult(
      totalBeforeDiscount: totalBeforeDiscount,
      totalDiscount: 0,
      netTotal: totalBeforeDiscount,
      discountDetails: [],
    );
  }

  // 2. คำนวณจำนวนชิ้นที่จะได้แถม
  int remainingFreeItems = totalQuantity ~/ 2; // ใช้สำหรับการหารเอาเลขจำนวนเต็ม
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  // 3. เรียงลำดับสินค้าจาก "ราคาถูกที่สุด" ไป "แพงที่สุด"
  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  // ..sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย

  // 4. วนลูปจากสินค้าที่ถูกที่สุด เพื่อคำนวณส่วนลด
  for (var item in sortedItems) {
    if (remainingFreeItems <= 0) {
      break; // ถ้าของแถมหมดแล้ว ก็หยุดวนลูป
    }

    // จำนวนที่จะใช้เป็นส่วนลดสำหรับสินค้านี้ คือ จำนวนที่น้อยกว่าระหว่าง "จำนวนของแถมที่เหลือ" กับ "จำนวนสินค้าชิ้นนี้"
    int freeCountForItem = min(remainingFreeItems, item.quantity);

    // คำนวณส่วนลดสำหรับสินค้านี้
    double discountAmount = freeCountForItem * item.price;
    totalDiscount += discountAmount;

    // เพิ่มรายละเอียดส่วนลด
    discountDetails.add(
      DiscountDetail(name: item.name, discountAmount: discountAmount),
    );

    // ลดจำนวนของแถมที่เหลือลง
    remainingFreeItems -= freeCountForItem;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

//3002 ซื้อ x แถม y
PromotionResult _calculateBuyXGetYForPromotion(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseBuyGetCondition(conditionValue);
  if (condition == null) {
    return _noDiscountResultFromCart(items);
  }

  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (var item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }

  final bundleSize = condition.buyQty + condition.freeQty;
  if (bundleSize <= 0 || totalQuantity < bundleSize) {
    return PromotionResult(
      totalBeforeDiscount: totalBeforeDiscount,
      totalDiscount: 0,
      netTotal: totalBeforeDiscount,
      discountDetails: [],
    );
  }

  int remainingFreeItems = (totalQuantity ~/ bundleSize) * condition.freeQty;
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price)); // น้อยไปมาก
  // ..sort((a, b) => b.price.compareTo(a.price)); // มากไปน้อย

  for (var item in sortedItems) {
    if (remainingFreeItems <= 0) break;

    int freeCountForItem = min(remainingFreeItems, item.quantity);
    double discountAmount = freeCountForItem * item.price;
    totalDiscount += discountAmount;

    discountDetails.add(
      DiscountDetail(name: item.name, discountAmount: discountAmount),
    );

    remainingFreeItems -= freeCountForItem;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

//4001 ลดทั้งบิลเป็นจำนวนเงิน 
PromotionResult _calculateBillAmountDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final amount = _parsePositiveNumber(conditionValue);
  if (amount == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  final totalDiscount = min<double>(amount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
              showInHeader: true,
            ),
          ]
        : [],
  );
}

// 4002 ลดทั้งบิลเป็นเปอร์เซ็นต์ (มีสูงสุด)
PromotionResult _calculateBillPercentDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseBillPercentDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  double totalDiscount = totalBeforeDiscount * (condition.percent / 100);
  if (condition.maxDiscount != null) {
    totalDiscount = min<double>(totalDiscount, condition.maxDiscount!);
  }
  totalDiscount = min<double>(totalDiscount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
              showInHeader: true,
            ),
          ]
        : [],
  );
}

// 4003/4004 ลดทั้งบิลเมื่อซื้อครบ 
PromotionResult _calculateBillFlexibleDiscountWhenThreshold(
  List<CartItem> items, {
  required String? conditionValue,
  required String requiredThresholdUnit,
}) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return _noDiscountResultFromCart(items);
  final parts = raw.split(':');
  if (parts.length != 4 && parts.length != 5) {
    return _noDiscountResultFromCart(items);
  }

  final discountValue = double.tryParse(parts[0].trim());
  final discountUnit = parts[1].trim().toLowerCase();
  final thresholdValue = double.tryParse(parts[2].trim());
  final thresholdUnit = parts[3].trim().toLowerCase();
  if (discountValue == null || discountValue <= 0) {
    return _noDiscountResultFromCart(items);
  }
  if (thresholdValue == null || thresholdValue <= 0) {
    return _noDiscountResultFromCart(items);
  }
  if (thresholdUnit != requiredThresholdUnit) {
    return _noDiscountResultFromCart(items);
  }
  if (discountUnit != 'bath' && discountUnit != 'pct') {
    return _noDiscountResultFromCart(items);
  }
  if (discountUnit == 'pct' && discountValue > 100) {
    return _noDiscountResultFromCart(items);
  }

  double? maxCap;
  if (discountUnit == 'pct') {
    if (parts.length != 5) return _noDiscountResultFromCart(items);
    maxCap = double.tryParse(parts[4].trim());
    if (maxCap == null || maxCap <= 0) return _noDiscountResultFromCart(items);
  } else if (parts.length != 4) {
    return _noDiscountResultFromCart(items);
  }

  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }

  final metric = requiredThresholdUnit == 'bath'
      ? totalBeforeDiscount
      : totalQuantity.toDouble();
  if (metric < thresholdValue) return _noDiscountResultFromCart(items);

  double totalDiscount = discountUnit == 'pct'
      ? totalBeforeDiscount * (discountValue / 100)
      : discountValue;
  if (maxCap != null) {
    totalDiscount = min<double>(totalDiscount, maxCap);
  }
  totalDiscount = min<double>(totalDiscount, totalBeforeDiscount);

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
              showInHeader: true,
            ),
          ]
        : [],
  );
}

PromotionResult _noDiscountResultFromCart(List<CartItem> items) {
  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: 0,
    netTotal: totalBeforeDiscount,
    discountDetails: [],
  );
}

double _calculateBillLevelDiscountByPromoId(
  int? promoId, {
  required double currentSubtotal,
  required int currentTotalQuantity,
  required String? conditionValue,
}) {
  if (currentSubtotal <= 0) return 0;

  switch (promoId) {
    //4001 ลดทั้งบิลเป็นจำนวนเงิน
    case 4001:
      final amount = _parsePositiveNumber(conditionValue);
      if (amount == null) return 0;
      return min<double>(amount, currentSubtotal);
    //4002 ลดทั้งบิลเป็น %
    case 4002:
      final condition = _parseBillPercentDiscountCondition(conditionValue);
      if (condition == null) return 0;
      var discount = currentSubtotal * (condition.percent / 100);
      if (condition.maxDiscount != null) {
        discount = min<double>(discount, condition.maxDiscount!);
      }
      return min<double>(discount, currentSubtotal);
    // 4003: ลดทั้งบิลเมื่อถึงยอดขั้นต่ำ 
    case 4003:
      final parsedAmountThresholdDiscount =
          _parseBillFlexibleWhenThresholdCondition(
            conditionValue,
            requiredThresholdUnit: 'bath',
          );
      if (parsedAmountThresholdDiscount == null) return 0;
      if (currentSubtotal < parsedAmountThresholdDiscount.threshold) return 0;
      var discount = parsedAmountThresholdDiscount.unit == 'pct'
          ? currentSubtotal * (parsedAmountThresholdDiscount.discount / 100)
          : parsedAmountThresholdDiscount.discount;
      if (parsedAmountThresholdDiscount.maxCap != null) {
        discount = min<double>(discount, parsedAmountThresholdDiscount.maxCap!);
      }
      return min<double>(discount, currentSubtotal);
    // 4004: ลดทั้งบิลเมื่อถึงจำนวนขั้นต่ำ
    case 4004:
      final parsedQuantityThresholdDiscount =
          _parseBillFlexibleWhenThresholdCondition(
            conditionValue,
            requiredThresholdUnit: 'unit',
          );
      if (parsedQuantityThresholdDiscount == null) return 0;
      if (currentTotalQuantity < parsedQuantityThresholdDiscount.threshold) {
        return 0;
      }
      var discount = parsedQuantityThresholdDiscount.unit == 'pct'
          ? currentSubtotal * (parsedQuantityThresholdDiscount.discount / 100)
          : parsedQuantityThresholdDiscount.discount;
      if (parsedQuantityThresholdDiscount.maxCap != null) {
        discount = min<double>(
          discount,
          parsedQuantityThresholdDiscount.maxCap!,
        );
      }
      return min<double>(discount, currentSubtotal);
    default:
      return 0;
  }
}

({double discount, String unit, double threshold, double? maxCap})?
_parseBillFlexibleWhenThresholdCondition(
  String? conditionValue, {
  required String requiredThresholdUnit,
}) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 4 && parts.length != 5) return null;

  final discount = double.tryParse(parts[0].trim());
  final unit = parts[1].trim().toLowerCase();
  final threshold = double.tryParse(parts[2].trim());
  final thresholdUnit = parts[3].trim().toLowerCase();
  if (discount == null || discount <= 0) return null;
  if (threshold == null || threshold <= 0) return null;
  if (unit != 'bath' && unit != 'pct') return null;
  if (thresholdUnit != requiredThresholdUnit) return null;
  if (unit == 'pct' && discount > 100) return null;

  double? maxCap;
  if (unit == 'pct') {
    if (parts.length != 5) return null;
    maxCap = double.tryParse(parts[4].trim());
    if (maxCap == null || maxCap <= 0) return null;
  } else if (parts.length != 4) {
    return null;
  }
  return (discount: discount, unit: unit, threshold: threshold, maxCap: maxCap);
}

Map<String, dynamic> calculateTotals(
  List<Map<String, dynamic>> allItems,
  List<Map<String, dynamic>> allPromotions,
) {
  double totalBeforeDiscount = 0;
  double totalDiscount = 0;
  final List<Map<String, dynamic>> itemLevelPromoDetails =
      []; //เก็บชื่อสินค้าที่ลด

  final Map<String, Map<String, dynamic>> promoDetailsMap = {};
  final Map<String, int?> promoIdByPromotionId = {};
  final Map<String, String?> conditionValueByPromotionId = {};
  for (var promotion in allPromotions) {
    final String promotionId = promotion['promotion_id'].toString();
    final String promotionName =
        promotion['promotion_name'] ?? promotion['name'] ?? 'ส่วนลดโปรโมชัน';
    promoDetailsMap[promotionId] = {'name': promotionName, 'display_name': promotion['display_name'] ?? '', 'discount': 0.0};
    promoIdByPromotionId[promotionId] = promotion['promo_id'] as int?;
    final rawCondition = promotion['condition_value'];
    conditionValueByPromotionId[promotionId] = rawCondition?.toString();
  }

  final itemsByPromotion = groupBy(allItems, (item) {
    final promotionKey = item['promotion_id']?.toString();
    final isPromo = item['promotion'] == 1;
    if (isPromo && promotionKey != null && promotionKey.isNotEmpty) {
      return promotionKey;
    }
    return 'single_item_${item['item_id']}_${Random().nextDouble()}';
  });

  itemsByPromotion.forEach((promotionId, itemsInPromotion) {
    final isPromotion = itemsInPromotion.any((item) => item['promotion'] == 1);

    if (isPromotion) {
      // สินค้าโปรโมชัน
      final cartItems = itemsInPromotion
          .map(
            (item) => CartItem(
              name: item['name'] as String,
              quantity: (item['quantity'] as int?) ?? 1,
              price: (item['price'] as num?)?.toDouble() ?? 0.0,
            ),
          )
          .toList();

      final promoResult = _calculatePromotionByPromoId(
        promoIdByPromotionId[promotionId],
        cartItems,
        conditionValueByPromotionId[promotionId],
      );

      totalBeforeDiscount += promoResult.totalBeforeDiscount;
      totalDiscount += promoResult.totalDiscount;

      for (var detail in promoResult.discountDetails) {
        itemLevelPromoDetails.add({
          'name': detail.name,
          'display_name': promoDetailsMap[promotionId]?['display_name'] ?? '',
          'promotion_name': promoDetailsMap[promotionId]?['name'] ?? '',
          'discount': detail.discountAmount,
          'no_bullet': detail.noBullet,
          'show_in_header': detail.showInHeader,
        });
      }

      if (promoDetailsMap.containsKey(promotionId)) {
        promoDetailsMap[promotionId]!['discount'] = promoResult.totalDiscount;
      }
    } else {
      for (final item in itemsInPromotion) {
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (item['quantity'] as int?) ?? 1;
        totalBeforeDiscount += price * qty;
      }
    }
  });

  // 4001–4004 เปรลดทั้งบิล คิดหลังรวมยอดโปรอื่น
  for (final promotion in allPromotions) {
    final promotionId = promotion['promotion_id']?.toString();
    if (promotionId == null || promotionId.isEmpty) continue;

    final promoId = promoIdByPromotionId[promotionId];
    if (promoId != 4001 &&
        promoId != 4002 &&
        promoId != 4003 &&
        promoId != 4004) {
      continue;
    }

    final currentSubtotal = totalBeforeDiscount - totalDiscount;
    final currentTotalQuantity = allItems.fold<int>(
      0,
      (sum, item) => sum + ((item['quantity'] as int?) ?? 0),
    );
    final billLevelDiscount = _calculateBillLevelDiscountByPromoId(
      promoId,
      currentSubtotal: currentSubtotal,
      currentTotalQuantity: currentTotalQuantity,
      conditionValue: conditionValueByPromotionId[promotionId],
    );
    if (billLevelDiscount <= 0) continue;

    totalDiscount += billLevelDiscount;
    itemLevelPromoDetails.add({
      'name': promoDetailsMap[promotionId]?['name'] ?? 'ส่วนลดทั้งบิล',
      'display_name': promoDetailsMap[promotionId]?['display_name'] ?? '',
      'promotion_name': promoDetailsMap[promotionId]?['name'] ?? '',
      'discount': billLevelDiscount,
      'no_bullet': false,
      'show_in_header': true,
    });
    if (promoDetailsMap.containsKey(promotionId)) {
      promoDetailsMap[promotionId]!['discount'] = billLevelDiscount;
    }
  }

  final double netTotal = totalBeforeDiscount - totalDiscount;

  return {
    'total': totalBeforeDiscount,
    'discount': totalDiscount,
    'netTotal': netTotal,
    'promoDetails': itemLevelPromoDetails,
  };
}
