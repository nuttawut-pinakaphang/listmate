/// โปรโมชันระดับสินค้า — บันทึก DB: [promoId], [conditionValue], และข้อความสั้นใน `promo_display_name`
/// [catalogPromoName] ช่วยคำนวณข้อความแสดง / `promo_display_name` และโหลดจาก DB เมื่อมีค่าเก็บไว้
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
