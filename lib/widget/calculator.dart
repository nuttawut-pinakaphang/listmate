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
  DiscountDetail({required this.name, required this.discountAmount});
}

class PromotionResult {
  final double totalBeforeDiscount; //ยอดรวมทั้งหมดก่อนลด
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
  switch (promoId) {
    case 101: //ป้ายเหลือง/ป้ายแดง
      return _noDiscountResultFromCart(items);
    case 1201:
      return _calculatePriceTagDiscount(items, conditionValue: conditionValue);
    case 1101:
      return _calculateFlexibleDiscount(items, conditionValue: conditionValue);
    case 1102:
    case 2101:
      return _calculateConditionalThresholdDiscountWithRequiredUnit(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'unit',
      );
    case 1103:
    case 2102:
      return _calculateConditionalThresholdDiscountWithRequiredUnit(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'bath',
      );
    case 106:
      return _calculatePriceWhenThresholdMet(
        items,
        conditionValue: conditionValue,
      );
    case 200: // ซื้อ 1 แถม 1
      return _calculateBogoForGroup(items);
    case 201:
      return _calculateBuyXGetYForGroup(items, conditionValue: conditionValue);
    case 202:
      return _calculatePairSpecialPrice(items, conditionValue: conditionValue);
    case 203:
      return _calculateMultiBundleSpecialPrice(
        items,
        conditionValue: conditionValue,
      );
    case 204:
      return _calculateSpecialSetPrice(items, conditionValue: conditionValue);
    case 205:
      return _calculateNextItemSpecialPrice(
        items,
        conditionValue: conditionValue,
      );
    case 301:
      return _calculateTradeInSpecialPrice(
        items,
        conditionValue: conditionValue,
      );
    case 302:
      return _calculateTradeInFreeNoCondition(
        items,
        conditionValue: conditionValue,
      );
    case 303:
      return _calculateTradeInFreeWhenThreshold(
        items,
        conditionValue: conditionValue,
      );
    case 401:
      return _calculateMemberSpecialPrice(
        items,
        conditionValue: conditionValue,
      );
    case 402:
      return _calculateMemberDiscount(items, conditionValue: conditionValue);
    case 3401:
      return _calculateGroupAmountDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 3402:
      return _calculateGroupPercentDiscount(
        items,
        conditionValue: conditionValue,
      );
    case 3403:
      return _calculateBillFlexibleDiscountWhenThreshold(
        items,
        conditionValue: conditionValue,
        requiredThresholdUnit: 'bath',
      );
    case 3404:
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

class TradeInSpecialPriceCondition {
  final double specialPrice;
  final int? maxRedeemQty;
  const TradeInSpecialPriceCondition({
    required this.specialPrice,
    required this.maxRedeemQty,
  });
}

class MemberSpecialPriceCondition {
  final double specialPrice;
  final int? maxDiscountQty;
  const MemberSpecialPriceCondition({
    required this.specialPrice,
    required this.maxDiscountQty,
  });
}

class MemberDiscountCondition {
  final int? maxDiscountQty;
  final double discountValue;
  final String unit;
  const MemberDiscountCondition({
    required this.maxDiscountQty,
    required this.discountValue,
    required this.unit,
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

class GroupPercentDiscountCondition {
  final double percent;
  final double? maxDiscount;
  const GroupPercentDiscountCondition({
    required this.percent,
    required this.maxDiscount,
  });
}

class GroupAmountWhenThresholdCondition {
  final double amount;
  final double thresholdAmount;
  const GroupAmountWhenThresholdCondition({
    required this.amount,
    required this.thresholdAmount,
  });
}

class GroupPercentWhenThresholdCondition {
  final double percent;
  final double thresholdAmount;
  final double? maxDiscount;
  const GroupPercentWhenThresholdCondition({
    required this.percent,
    required this.thresholdAmount,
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

TradeInSpecialPriceCondition? _parseTradeInSpecialPriceCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;

  final specialPrice = double.tryParse(parts[0].trim());
  final maxRedeemQtyRaw = parts[1].trim();
  final maxRedeemQty = maxRedeemQtyRaw.isEmpty
      ? null
      : int.tryParse(maxRedeemQtyRaw);
  if (specialPrice == null || specialPrice < 0) return null;
  if (maxRedeemQty != null && maxRedeemQty <= 0) return null;

  return TradeInSpecialPriceCondition(
    specialPrice: specialPrice,
    maxRedeemQty: maxRedeemQty,
  );
}

MemberSpecialPriceCondition? _parseMemberSpecialPriceCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;

  final specialPrice = double.tryParse(parts[0].trim());
  final maxDiscountQtyRaw = parts[1].trim();
  final maxDiscountQty = maxDiscountQtyRaw.isEmpty
      ? null
      : int.tryParse(maxDiscountQtyRaw);
  if (specialPrice == null || specialPrice < 0) return null;
  if (maxDiscountQty != null && maxDiscountQty <= 0) return null;

  return MemberSpecialPriceCondition(
    specialPrice: specialPrice,
    maxDiscountQty: maxDiscountQty,
  );
}

MemberDiscountCondition? _parseMemberDiscountCondition(String? conditionValue) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 3) return null;

  final maxDiscountQtyRaw = parts[0].trim();
  final maxDiscountQty = maxDiscountQtyRaw.isEmpty
      ? null
      : int.tryParse(maxDiscountQtyRaw);
  final unit = parts[1].trim().toLowerCase();
  final discountValue = double.tryParse(parts[2].trim());
  if (maxDiscountQty != null && maxDiscountQty <= 0) return null;
  if (discountValue == null || discountValue <= 0) return null;
  if (unit != 'bath' && unit != 'pct') return null;
  if (unit == 'pct' && discountValue > 100) return null;

  return MemberDiscountCondition(
    maxDiscountQty: maxDiscountQty,
    discountValue: discountValue,
    unit: unit,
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

GroupPercentDiscountCondition? _parseGroupPercentDiscountCondition(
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

  return GroupPercentDiscountCondition(
    percent: percent,
    maxDiscount: maxDiscount,
  );
}

GroupAmountWhenThresholdCondition? _parseGroupAmountWhenThresholdCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;

  final amount = double.tryParse(parts[0].trim());
  final thresholdAmount = double.tryParse(parts[1].trim());
  if (amount == null || amount <= 0) return null;
  if (thresholdAmount == null || thresholdAmount <= 0) return null;

  return GroupAmountWhenThresholdCondition(
    amount: amount,
    thresholdAmount: thresholdAmount,
  );
}

GroupPercentWhenThresholdCondition? _parseGroupPercentWhenThresholdCondition(
  String? conditionValue,
) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2 && parts.length != 3) return null;

  final percent = double.tryParse(parts[0].trim());
  final thresholdAmount = double.tryParse(parts[1].trim());
  if (percent == null || percent <= 0 || percent > 100) return null;
  if (thresholdAmount == null || thresholdAmount <= 0) return null;

  double? maxDiscount;
  if (parts.length == 3) {
    final maxRaw = parts[2].trim();
    if (maxRaw.isNotEmpty) {
      maxDiscount = double.tryParse(maxRaw);
      if (maxDiscount == null || maxDiscount <= 0) return null;
    }
  }

  return GroupPercentWhenThresholdCondition(
    percent: percent,
    thresholdAmount: thresholdAmount,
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

// ลดตามป้าย/ราคาพิเศษ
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

//103 ลด%
PromotionResult _calculatePercentageDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final parsed = _parseTypedDiscountCondition(conditionValue);
  if (parsed == null) return _noDiscountResultFromCart(items);
  if (parsed.unit != 'pct' || parsed.value > 100) {
    return _noDiscountResultFromCart(items);
  }

  return _calculatePerItemDiscount(
    items,
    discountForItem: (item) =>
        item.price * item.quantity * (parsed.value / 100),
  );
}

//104 บาท
PromotionResult _calculateAmountDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final parsed = _parseTypedDiscountCondition(conditionValue);
  if (parsed == null) return _noDiscountResultFromCart(items);

  if (parsed.unit != 'bath') return _noDiscountResultFromCart(items);
  return _calculatePerItemDiscount(
    items,
    discountForItem: (item) {
      final discountPerUnit = min<double>(parsed.value, item.price);
      return discountPerUnit * item.quantity;
    },
  );
}

// 1101 ลดราคา (%/บาท)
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

// ลดราคาสินค้าเมื่อซื้อครบเงื่อนไขจำนวน/ราคา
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
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
            ),
          ]
        : [],
  );
}

PromotionResult _calculateConditionalThresholdDiscountWithRequiredUnit(
  List<CartItem> items, {
  required String? conditionValue,
  required String requiredThresholdUnit,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit != requiredThresholdUnit) {
    return _noDiscountResultFromCart(items);
  }
  return _calculateConditionalThresholdDiscount(
    items,
    conditionValue: conditionValue,
  );
}

// 106 ลดเหลือราคาเป้าหมาย เมื่อซื้อครบเงื่อนไขชิ้น/บาท
PromotionResult _calculatePriceWhenThresholdMet(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.discountUnit != 'bath') return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit != 'unit')
    return _noDiscountResultFromCart(items);

  return _calculatePackPriceDiscount(items, condition: condition);
}

// 202 ซื้อครบคู่ จ่ายราคาแพ็กที่กำหนด
PromotionResult _calculatePairSpecialPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.discountUnit != 'bath') return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit != 'unit')
    return _noDiscountResultFromCart(items);
  if (condition.thresholdValue != 2) return _noDiscountResultFromCart(items);
  return _calculatePackPriceDiscount(items, condition: condition);
}

// 203 ซื้อหลายชิ้นครบ N จ่ายราคาแพ็กที่กำหนด
PromotionResult _calculateMultiBundleSpecialPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseThresholdDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);
  if (condition.discountUnit != 'bath') return _noDiscountResultFromCart(items);
  if (condition.thresholdUnit != 'unit')
    return _noDiscountResultFromCart(items);
  return _calculatePackPriceDiscount(items, condition: condition);
}

// 204 ราคาพิเศษเมื่อเป็นเซต (สูตรหลายสินค้าในเซตเดียวกัน)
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
    final requiredQty =
        condition.requiredQtyByName[item.name] ??
        1; // legacy fallback when requirements not found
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
      DiscountDetail(name: 'ส่วนลดโปรโมชันเซต', discountAmount: totalDiscount),
    ],
  );
}

PromotionResult _calculatePackPriceDiscount(
  List<CartItem> items, {
  required ThresholdDiscountCondition condition,
}) {
  final packSize = condition.thresholdValue;
  final packSizeInt = packSize.toInt();
  if (packSizeInt <= 0 || packSizeInt.toDouble() != packSize) {
    return _noDiscountResultFromCart(items);
  }

  final unitPrices = _expandUnitPrices(items);
  final totalQuantity = unitPrices.length;
  final totalBeforeDiscount = unitPrices.fold<double>(0.0, (sum, p) => sum + p);
  final hitCount = totalQuantity ~/ packSizeInt;
  if (hitCount <= 0) return _noDiscountResultFromCart(items);

  unitPrices.sort((a, b) => b.compareTo(a));
  final qualifiedUnitCount = hitCount * packSizeInt;
  final normalTotalForQualifiedPacks = unitPrices
      .take(qualifiedUnitCount)
      .fold<double>(0.0, (sum, p) => sum + p);
  final promoTotalForQualifiedPacks = condition.discountValue * hitCount;
  final rawDiscount =
      normalTotalForQualifiedPacks - promoTotalForQualifiedPacks;
  final totalDiscount = min<double>(
    max<double>(0.0, rawDiscount),
    totalBeforeDiscount,
  );

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
            ),
          ]
        : [],
  );
}

// 205 ชิ้นที่ n ในราคาพิเศษ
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
    ..sort((a, b) => a.price.compareTo(b.price));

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

// 301 สิทธิ์แลกซื้อสินค้าในราคาพิเศษ (ราคา:จำนวนที่แลกได้)
PromotionResult _calculateTradeInSpecialPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseTradeInSpecialPriceCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price));

  int remainingRedeemQty =
      condition.maxRedeemQty ??
      items.fold<int>(0, (sum, item) => sum + item.quantity);
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  for (final item in sortedItems) {
    if (remainingRedeemQty <= 0) break;
    final applyCount = min(remainingRedeemQty, item.quantity);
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
    remainingRedeemQty -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 401 ราคาพิเศษสมาชิก (ราคา:จำนวนที่ลด)
PromotionResult _calculateMemberSpecialPrice(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseMemberSpecialPriceCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price));

  int remainingQty =
      condition.maxDiscountQty ??
      items.fold<int>(0, (sum, item) => sum + item.quantity);
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  for (final item in sortedItems) {
    if (remainingQty <= 0) break;
    final applyCount = min(remainingQty, item.quantity);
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
    remainingQty -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 402 ส่วนลดสมาชิก (จำนวนที่ลด:bath/pct:มูลค่าส่วนลด)
PromotionResult _calculateMemberDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseMemberDiscountCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }

  var sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price));

  int remainingQty =
      condition.maxDiscountQty ??
      items.fold<int>(0, (sum, item) => sum + item.quantity);
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];

  for (final item in sortedItems) {
    if (remainingQty <= 0) break;
    final applyCount = min(remainingQty, item.quantity);
    final discountPerUnit = condition.unit == 'pct'
        ? item.price * (condition.discountValue / 100)
        : min<double>(condition.discountValue, item.price);
    final discountAmount = discountPerUnit * applyCount;
    if (discountAmount > 0) {
      totalDiscount += discountAmount;
      discountDetails.add(
        DiscountDetail(name: item.name, discountAmount: discountAmount),
      );
    }
    remainingQty -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 302 รับฟรีแบบไม่มีเงื่อนไข (จำนวนที่รับฟรี, ว่าง=ไม่จำกัด)
PromotionResult _calculateTradeInFreeNoCondition(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }
  if (totalQuantity <= 0) return _noDiscountResultFromCart(items);

  final freeQtyRaw = (conditionValue ?? '').trim();
  final maxFreeQty = freeQtyRaw.isEmpty
      ? totalQuantity
      : int.tryParse(freeQtyRaw);
  if (maxFreeQty == null || maxFreeQty <= 0)
    return _noDiscountResultFromCart(items);

  int remainingFreeQty = min(maxFreeQty, totalQuantity);
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];
  final sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price));

  for (final item in sortedItems) {
    if (remainingFreeQty <= 0) break;
    final applyCount = min(remainingFreeQty, item.quantity);
    final discountAmount = item.price * applyCount;
    if (discountAmount > 0) {
      totalDiscount += discountAmount;
      discountDetails.add(
        DiscountDetail(name: item.name, discountAmount: discountAmount),
      );
    }
    remainingFreeQty -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

// 303 รับฟรีเมื่อซื้อครบเงื่อนไข (ฟรีQty(ว่างได้):threshold:unit/bath)
PromotionResult _calculateTradeInFreeWhenThreshold(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseTradeInFreeWhenThresholdCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  int totalQuantity = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
    totalQuantity += item.quantity;
  }
  if (totalQuantity <= 0) return _noDiscountResultFromCart(items);

  final metric = condition.thresholdUnit == 'bath'
      ? totalBeforeDiscount
      : totalQuantity.toDouble();
  if (metric < condition.thresholdValue)
    return _noDiscountResultFromCart(items);

  int remainingFreeQty = condition.freeQty == null
      ? totalQuantity
      : min(condition.freeQty!, totalQuantity);
  double totalDiscount = 0;
  final List<DiscountDetail> discountDetails = [];
  final sortedItems = List<CartItem>.from(items)
    ..sort((a, b) => a.price.compareTo(b.price));

  for (final item in sortedItems) {
    if (remainingFreeQty <= 0) break;
    final applyCount = min(remainingFreeQty, item.quantity);
    final discountAmount = item.price * applyCount;
    if (discountAmount > 0) {
      totalDiscount += discountAmount;
      discountDetails.add(
        DiscountDetail(name: item.name, discountAmount: discountAmount),
      );
    }
    remainingFreeQty -= applyCount;
  }

  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: discountDetails,
  );
}

List<double> _expandUnitPrices(List<CartItem> items) {
  final prices = <double>[];
  for (final item in items) {
    if (item.quantity <= 0) continue;
    for (var i = 0; i < item.quantity; i++) {
      prices.add(item.price);
    }
  }
  return prices;
}

//200 ซื้อ 1 แถม 1
PromotionResult _calculateBogoForGroup(List<CartItem> items) {
  double totalBeforeDiscount = 0;
  int totalQuantity = 0; //จํานวนสินค้าทั้งหมด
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
    ..sort((a, b) => a.price.compareTo(b.price));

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

// 201 ซื้อ x แถม y
PromotionResult _calculateBuyXGetYForGroup(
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
    ..sort((a, b) => a.price.compareTo(b.price));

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

// 501 ลดทั้งกลุ่มเป็นจำนวนเงิน (บาท)
PromotionResult _calculateGroupAmountDiscount(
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
            ),
          ]
        : [],
  );
}

// 502 ลดทั้งกลุ่มเป็นเปอร์เซ็นต์ (มีเพดานลดได้)
PromotionResult _calculateGroupPercentDiscount(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseGroupPercentDiscountCondition(conditionValue);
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
            ),
          ]
        : [],
  );
}

// 503 ลดทั้งกลุ่มเป็นจำนวนเงินเมื่อถึงยอดขั้นต่ำ
PromotionResult _calculateGroupAmountDiscountWhenThreshold(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseGroupAmountWhenThresholdCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  if (totalBeforeDiscount < condition.thresholdAmount) {
    return _noDiscountResultFromCart(items);
  }

  final totalDiscount = min<double>(condition.amount, totalBeforeDiscount);
  return PromotionResult(
    totalBeforeDiscount: totalBeforeDiscount,
    totalDiscount: totalDiscount,
    netTotal: totalBeforeDiscount - totalDiscount,
    discountDetails: totalDiscount > 0
        ? [
            DiscountDetail(
              name: 'ส่วนลดโปรโมชัน',
              discountAmount: totalDiscount,
            ),
          ]
        : [],
  );
}

// 504 ลดทั้งกลุ่มเป็นเปอร์เซ็นต์เมื่อถึงยอดขั้นต่ำ (มีเพดานลดได้)
PromotionResult _calculateGroupPercentDiscountWhenThreshold(
  List<CartItem> items, {
  required String? conditionValue,
}) {
  final condition = _parseGroupPercentWhenThresholdCondition(conditionValue);
  if (condition == null) return _noDiscountResultFromCart(items);

  double totalBeforeDiscount = 0;
  for (final item in items) {
    totalBeforeDiscount += item.quantity * item.price;
  }
  if (totalBeforeDiscount < condition.thresholdAmount) {
    return _noDiscountResultFromCart(items);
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
            ),
          ]
        : [],
  );
}

PromotionResult _calculateBillFlexibleDiscountWhenThreshold(
  List<CartItem> items, {
  required String? conditionValue,
  required String requiredThresholdUnit,
}) {
  final raw = conditionValue?.trim() ?? '';
  if (raw.isEmpty) return _noDiscountResultFromCart(items);
  final parts = raw.split(':');
  if (parts.length != 4 && parts.length != 5)
    return _noDiscountResultFromCart(items);

  final discountValue = double.tryParse(parts[0].trim());
  final discountUnit = parts[1].trim().toLowerCase();
  final thresholdValue = double.tryParse(parts[2].trim());
  final thresholdUnit = parts[3].trim().toLowerCase();
  if (discountValue == null || discountValue <= 0)
    return _noDiscountResultFromCart(items);
  if (thresholdValue == null || thresholdValue <= 0)
    return _noDiscountResultFromCart(items);
  if (thresholdUnit != requiredThresholdUnit)
    return _noDiscountResultFromCart(items);
  if (discountUnit != 'bath' && discountUnit != 'pct') {
    return _noDiscountResultFromCart(items);
  }
  if (discountUnit == 'pct' && discountValue > 100)
    return _noDiscountResultFromCart(items);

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
            ),
          ]
        : [],
  );
}

PromotionResult _calculatePlaceholderPromotion(
  List<CartItem> items, {
  required int? promoId,
}) {
  // TODO: Implement each promotion rule by promoId.
  // Keep as no discount for now so app behavior remains safe.
  return _noDiscountResultFromCart(items);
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
    case 3401:
      final amount = _parsePositiveNumber(conditionValue);
      if (amount == null) return 0;
      return min<double>(amount, currentSubtotal);
    case 3402:
      final condition = _parseGroupPercentDiscountCondition(conditionValue);
      if (condition == null) return 0;
      var discount = currentSubtotal * (condition.percent / 100);
      if (condition.maxDiscount != null) {
        discount = min<double>(discount, condition.maxDiscount!);
      }
      return min<double>(discount, currentSubtotal);
    case 3403:
      final parsed3403 = _parseBillFlexibleWhenThresholdCondition(
        conditionValue,
        requiredThresholdUnit: 'bath',
      );
      if (parsed3403 == null) return 0;
      if (currentSubtotal < parsed3403.threshold) return 0;
      var discount = parsed3403.unit == 'pct'
          ? currentSubtotal * (parsed3403.discount / 100)
          : parsed3403.discount;
      if (parsed3403.maxCap != null) {
        discount = min<double>(discount, parsed3403.maxCap!);
      }
      return min<double>(discount, currentSubtotal);
    case 3404:
      final parsed3404 = _parseBillFlexibleWhenThresholdCondition(
        conditionValue,
        requiredThresholdUnit: 'unit',
      );
      if (parsed3404 == null) return 0;
      if (currentTotalQuantity < parsed3404.threshold) return 0;
      var discount = parsed3404.unit == 'pct'
          ? currentSubtotal * (parsed3404.discount / 100)
          : parsed3404.discount;
      if (parsed3404.maxCap != null) {
        discount = min<double>(discount, parsed3404.maxCap!);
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

int? _itemRowPromoId(Map<String, dynamic> item) {
  final raw = item['item_promo_id'] ?? item['promo_id'];
  if (raw == null) return null;
  if (raw is int) return raw > 0 ? raw : null;
  if (raw is num) {
    final v = raw.toInt();
    return v > 0 ? v : null;
  }
  final p = int.tryParse(raw.toString());
  return (p != null && p > 0) ? p : null;
}

String? _itemRowConditionValue(Map<String, dynamic> item) {
  final raw = item['item_condition_value'] ?? item['condition_value'];
  if (raw == null) return null;
  final s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

Map<String, dynamic> calculateTotals(
  List<Map<String, dynamic>> allItems,
  List<Map<String, dynamic>> allGroups,
) {
  double totalBeforeDiscount = 0;
  double totalDiscount = 0;
  final List<Map<String, dynamic>> itemLevelPromoDetails =
      []; //เก็บชื่อสินค้าที่ลด

  final Map<String, Map<String, dynamic>> promoDetailsMap = {};
  final Map<String, int?> promoIdByGroupId = {};
  final Map<String, String?> conditionValueByGroupId = {};
  for (var group in allGroups) {
    final String groupId = group['promo_group_id'].toString();
    final String groupName =
        group['promo_group_name'] ?? group['name'] ?? 'ส่วนลดโปรโมชัน';
    promoDetailsMap[groupId] = {'name': groupName, 'discount': 0.0};
    promoIdByGroupId[groupId] = group['promo_id'] as int?;
    final rawCondition = group['condition_value'];
    conditionValueByGroupId[groupId] = rawCondition?.toString();
  }

  final groupedByPromo = groupBy(allItems, (item) {
    final group = item['promo_group_id']?.toString();
    final isPromo = item['promotion'] == 1;
    if (isPromo && group != null && group.isNotEmpty) {
      return group;
    }
    return 'single_item_${item['item_id']}_${Random().nextDouble()}';
  });

  groupedByPromo.forEach((groupId, itemsInGroup) {
    final isPromoGroup = itemsInGroup.any((item) => item['promotion'] == 1);

    if (isPromoGroup) {
      // สินค้าโปรโมชัน
      final cartItems = itemsInGroup
          .map(
            (item) => CartItem(
              name: item['name'] as String,
              quantity: (item['quantity'] as int?) ?? 1,
              price: (item['price'] as num?)?.toDouble() ?? 0.0,
            ),
          )
          .toList();

      final promoResult = _calculatePromotionByPromoId(
        promoIdByGroupId[groupId],
        cartItems,
        conditionValueByGroupId[groupId],
      );

      totalBeforeDiscount += promoResult.totalBeforeDiscount;
      totalDiscount += promoResult.totalDiscount;

      for (var detail in promoResult.discountDetails) {
        itemLevelPromoDetails.add({
          'name': detail.name,
          'discount': detail.discountAmount,
        });
      }

      if (promoDetailsMap.containsKey(groupId)) {
        promoDetailsMap[groupId]!['discount'] = promoResult.totalDiscount;
      }
    } else {
      for (final item in itemsInGroup) {
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (item['quantity'] as int?) ?? 1;
        final promoId = _itemRowPromoId(item);
        final conditionValue = _itemRowConditionValue(item);

        if (promoId != null) {
          final cartItem = CartItem(
            name: (item['name'] as String?) ?? '',
            quantity: qty,
            price: price,
          );
          final promoResult = _calculatePromotionByPromoId(promoId, [
            cartItem,
          ], conditionValue);
          totalBeforeDiscount += promoResult.totalBeforeDiscount;
          totalDiscount += promoResult.totalDiscount;
          for (final detail in promoResult.discountDetails) {
            itemLevelPromoDetails.add({
              'name': detail.name,
              'discount': detail.discountAmount,
            });
          }
        } else {
          totalBeforeDiscount += price * qty;
        }
      }
    }
  });

  // 3401-3404 เป็นโปรลดทั้งบิล: คิดหลังจากรวมยอดโปรรายกลุ่มแล้ว
  for (final group in allGroups) {
    final groupId = group['promo_group_id']?.toString();
    if (groupId == null || groupId.isEmpty) continue;

    final promoId = promoIdByGroupId[groupId];
    if (promoId != 3401 &&
        promoId != 3402 &&
        promoId != 3403 &&
        promoId != 3404) {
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
      conditionValue: conditionValueByGroupId[groupId],
    );
    if (billLevelDiscount <= 0) continue;

    totalDiscount += billLevelDiscount;
    itemLevelPromoDetails.add({
      'name': promoDetailsMap[groupId]?['name'] ?? 'ส่วนลดทั้งบิล',
      'discount': billLevelDiscount,
    });
    if (promoDetailsMap.containsKey(groupId)) {
      promoDetailsMap[groupId]!['discount'] = billLevelDiscount;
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
