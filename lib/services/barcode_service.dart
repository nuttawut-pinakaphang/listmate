import 'package:flutter/material.dart';
import 'package:listmate/services/database_helper.dart';
import 'package:listmate/views/add_item_page.dart';
import 'package:listmate/models/scan_mode.dart';
import 'package:listmate/views/barcode_scanner_page.dart';

class BarcodeService {
  final DBHelper _dbHelper = DBHelper();

  Future<bool> scanAndProcessBarcode(
    BuildContext context,
    String listName, {
    required int titleId,
    int? historyId,
  }) async {
    try {
      final res = await BarcodeScannerPage.scan(context);

      if (res == null || res == '-1' || !context.mounted) {
        //สแกนไม่สําเร็จได้ค่าเป็น -1 / null
        return false;
      }

      final String barcodeScanRes = res; //เก็บชุดเลขไปค้นหาในdb

      Map<String, dynamic>? itemInList;

      if (historyId != null) {
        //ตรวจสอบในรายการปัจจุบัน หรือค้นหาในฝั่งหน้าประวัติว่าพบบาร์โค้ดนี้มั้ย
        itemInList = await _dbHelper.getItemByBarcodeAndHistoryId(
          barcodeScanRes,
          historyId,
        );
      } else {
        itemInList = await _dbHelper.getItemByBarcodeAndTitleId(
          barcodeScanRes,
          titleId,
        );
      }

      if (itemInList != null) {
        // เจอสินค้า
        final int currentQuantity = itemInList['quantity'] as int? ?? 0;
        final int newQuantity = currentQuantity + 1; 

        await _dbHelper.updateItemQuantity(
          // อัปเดตจำนวนสินค้าใหม่
          itemInList['item_id'],
          newQuantity,
        );
        return true; 
      } else {
        //กรณีไม่เจอสินค้าในรายการ
        if (!context.mounted) return false;
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder:
                (ctx) => AddItemPage(
                  titleText: listName,
                  titleId: titleId,
                  initialData: {'barcode': barcodeScanRes},
                  historyId: historyId,
                ),
          ),
        );
        return result ?? false; 
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาดในการสแกน: $e')));
      }
      return false;
    }
  }

  Future<Map<String, dynamic>> processQuickScanQuantity(//สแกนออโต้
    String barcode,
    ScanMode mode,
    int listId,
    int? historyId,
  ) async {
    try {
      final item =
          historyId != null
              ? await _dbHelper.getItemByBarcodeAndHistoryId(barcode, historyId)
              : await _dbHelper.getItemByBarcodeAndTitleId(barcode, listId);

      if (item == null) {
        return {'status': 'not_found', 'barcode': barcode};//ไม่เจอที่สแกนจากหน้าหลัก
      }

      final int itemId = item['item_id'];
      final int currentQuantity = (item['quantity'] as num).toInt();
      int newQuantity = currentQuantity;

      //เจอสินค้า และเลือกโหมด
      if (mode == ScanMode.add) {
        newQuantity = currentQuantity + 1;
        await _dbHelper.updateItemQuantity(itemId, newQuantity);//เพิ่มแล้วอัปเดตทัน
      } else if (mode == ScanMode.subtract) {
        newQuantity = currentQuantity - 1;//ลดจํานวนและอัปเดตทันที
        if (newQuantity <= 0) {
          await _dbHelper.deleteItem(itemId);//เหลือ 0 = ลบสินค้าออก
          newQuantity = 0;
        } else {
          await _dbHelper.updateItemQuantity(itemId, newQuantity);
        }
      }

      return {
        'status': 'updated',
        'success': true,
        'name': item['name'],
        'newQuantity': newQuantity,
      };
    } catch (e) {
      return {'status': 'error', 'success': false, 'message': e.toString()};
    }
  }
}
