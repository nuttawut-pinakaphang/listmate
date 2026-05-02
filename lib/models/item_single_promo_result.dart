/// โปรโมชันระดับสินค้า — บันทึก DB แค่ [promoId] + [conditionValue]
/// [catalogPromoName] ใช้ช่วยข้อความบนแท็กเท่านั้น ไม่ลง DB
class ItemSinglePromoResult {
  final int promoId;
  final String conditionValue;
  final String? catalogPromoName;

  const ItemSinglePromoResult({
    required this.promoId,
    required this.conditionValue,
    this.catalogPromoName,
  });
}
