import 'dart:math';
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
) {
  switch (promoId) {
    case 101://ป้ายเหลือง/ป้ายแดง
      return _noDiscountResultFromCart(items);
    case 102:
      return _noDiscountResultFromCart(items);
    case 103:
      return _noDiscountResultFromCart(items);
    case 104:
      return _noDiscountResultFromCart(items);
    case 105:
      return _noDiscountResultFromCart(items);
    case 106:
      return _noDiscountResultFromCart(items);
    case 200:// ซื้อ 1 แถม 1
      return _calculateBogoForGroup(items);
    case 201:
      return _noDiscountResultFromCart(items);
    case 202:
      return _noDiscountResultFromCart(items);
    case 203:
      return _noDiscountResultFromCart(items);
    case 204:
      return _noDiscountResultFromCart(items);
    case 205:
      return _noDiscountResultFromCart(items);
    case 301:
      return _noDiscountResultFromCart(items);
    case 302:
      return _noDiscountResultFromCart(items);
    case 303:
      return _noDiscountResultFromCart(items);
    case 401:
      return _noDiscountResultFromCart(items);
    case 402:
      return _noDiscountResultFromCart(items);
    case 501:
      return _noDiscountResultFromCart(items);
    case 502:
      return _noDiscountResultFromCart(items); //สินค้าปกติ
    case 503:
      return _calculatePlaceholderPromotion(items, promoId: promoId);
    default:
      return _noDiscountResultFromCart(items);
  }
}

//200 ซื้อ 1 แถม 1
PromotionResult _calculateBogoForGroup(List<CartItem> items) {
  double totalBeforeDiscount = 0;
  int totalQuantity = 0;//จํานวนสินค้าทั้งหมด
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
  for (var group in allGroups) {
    final String groupId = group['promo_group_id'].toString();
    final String groupName =
        group['promo_group_name'] ?? group['name'] ?? 'ส่วนลดโปรโมชัน';
    promoDetailsMap[groupId] = {'name': groupName, 'discount': 0.0};
    promoIdByGroupId[groupId] = group['promo_id'] as int?;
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
      final cartItems =
          itemsInGroup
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
      //สำหรับสินค้าปกติ (ไม่มีโปรโมชัน)
      for (final item in itemsInGroup) {
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (item['quantity'] as int?) ?? 1;
        totalBeforeDiscount += price * qty;
      }
    }
  });

  final double netTotal = totalBeforeDiscount - totalDiscount;

  return {
    'total': totalBeforeDiscount,
    'discount': totalDiscount,
    'netTotal': netTotal,
    'promoDetails': itemLevelPromoDetails,
  };
}
