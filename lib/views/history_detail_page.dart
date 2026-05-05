import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/services/barcode_service.dart';
import 'package:listmate/view_models/history_detail_view_model.dart';
import 'package:listmate/views/add_item_page.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:listmate/models/discount_model.dart';
import 'package:listmate/widget/product_summary.dart';
import 'package:listmate/views/quick_scan_add_page.dart';
import 'package:listmate/views/quick_scan_subtract_page.dart';
import 'package:listmate/views/promotion_list_page.dart';
import 'package:listmate/views/promotion_group_editor_page.dart';
import 'package:listmate/services/promotion_display_name_service.dart';

class HistoryDetailPage extends StatefulWidget {
  final int historyId;
  final int? titleId;
  final String titleText;

  const HistoryDetailPage({
    super.key,
    required this.historyId,
    required this.titleId,
    required this.titleText,
  });

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  final HistoryDetailViewModel _viewModel = HistoryDetailViewModel();
  List<Discount> get _discounts => _viewModel.discounts;
  List<Map<String, dynamic>> get _items => _viewModel.items;
  bool get _isLoading => _viewModel.isLoading;
  double get _totalBeforeDiscount => _viewModel.totalBeforeDiscount;
  double get _totalDiscount => _viewModel.totalDiscount;
  final BarcodeService _barcodeService = BarcodeService();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> get _filteredItems => _viewModel.filteredItems;
  List<Map<String, dynamic>> get _promotionGroups => _viewModel.promotionGroups;

  @override
  void initState() {
    super.initState();
    _refreshItems();
    _searchController.addListener(_filterItems);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterItems);
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _filterItems() {
    setState(() {
      _viewModel.applySearch(_searchController.text);
    });
  }

  Future<void> _refreshItems() async {
    if (!mounted) return;
    setState(() => _viewModel.isLoading = true);
    await _viewModel.refresh(
      historyId: widget.historyId,
      titleId: widget.titleId,
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteItem(int itemId, String itemName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Center(
              child: Text(
                'ลบสินค้า',
                style: GoogleFonts.kanit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: Text(
              'คุณต้องการลบ "$itemName" ?',
              style: GoogleFonts.kanit(fontSize: 16),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'ลบ',
                  style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await _viewModel.deleteItem(
        itemId: itemId,
        historyId: widget.historyId,
        titleId: widget.titleId,
      );
      if (mounted) setState(() {});
    }
  }

  Future<void> _editItem(Map<String, dynamic> item) async {
    final bool isPromo = (item['promotion'] as int?) == 1;
    dynamic result;

    if (isPromo) {
      final String? groupId = item['promo_group_id'];
      final String? groupName = item['promo_group_name'];
      final String? groupType = item['promo_type'];
      final int? itemIdToEdit = item['item_id'];

      if (widget.titleId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'เกิดข้อผิดพลาด: ไม่พบ ID ของรายการ (titleId is null)',
            ),
          ),
        );
        return;
      }
      if (groupId == null || itemIdToEdit == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('เกิดข้อผิดพลาด: ไม่พบรหัสกลุ่มหรือรหัสสินค้า'),
          ),
        );
        return;
      }

      result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (context) => PromotionGroupEditorPage(
                listId: widget.titleId!,
                listName: widget.titleText,
                isEditing: true,
                editGroupId: groupId,
                editGroupName: groupName,
                editGroupType: groupType,
                itemIdToAutoEdit: itemIdToEdit,
                historyId: widget.historyId,
              ),
        ),
      );
    } else {
      result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder:
            (context) => AddItemPage(
              titleText: widget.titleText,
              titleId: widget.titleId,
              editItem: item,
              isEditing: true,
              historyId: widget.historyId,
            ),
      );
    }

    if (result == true && mounted) {
      _refreshItems();
    }
  }

  Future<void> _confirmAndSaveChanges() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Center(
              child: Text(
                'ยืนยันการแก้ไข',
                style: GoogleFonts.kanit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: Text(
              'คุณต้องการบันทึกการเปลี่ยนแปลงในประวัติรายการสินค้าใช่หรือไม่?',
              style: GoogleFonts.kanit(fontSize: 16),
            ),
            actions: [
              TextButton(
                child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Text(
                  'บันทึก',
                  style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      _recalculateAndSaveAll();
    }
  }

  Future<void> _recalculateAndSaveAll() async {
    await _viewModel.recalculateAndSave(
      historyId: widget.historyId,
    );

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  void _recalculateTotalsAndDiscounts() {
    setState(() {
      _viewModel.recalculateTotals();
    });
  }

  Future<void> _openQuickScanAddPage() async {
    if (widget.titleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เกิดข้อผิดพลาด: ไม่พบ ID ของรายการ (titleId is null)'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => QuickScanAddPage(
              listId: widget.titleId!,
              listName: widget.titleText,
              historyId: widget.historyId,
            ),
      ),
    );
    if (mounted) {
      _refreshItems();
    }
  }

  Future<void> _openQuickScanSubtractPage() async {
    if (widget.titleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เกิดข้อผิดพลาด: ไม่พบ ID ของรายการ (titleId is null)'),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => QuickScanSubtractPage(
              listId: widget.titleId!,
              listName: widget.titleText,
              historyId: widget.historyId,
            ),
      ),
    );
    if (mounted) {
      _refreshItems();
    }
  }

  Future<void> _toggleCheckout(int itemId, bool isCheckedOut) async {
    await _viewModel.toggleCheckout(
      itemId: itemId,
      isCheckedOut: isCheckedOut,
      historyId: widget.historyId,
      titleId: widget.titleId,
    );
    if (mounted) setState(() {});
  }

  String? _singleItemPromoSubtitle(Map<String, dynamic> item) {
    final pr = item['promotion'];
    final int promoFlag = pr is int
        ? pr
        : pr is num
            ? pr.toInt()
            : int.tryParse(pr?.toString() ?? '') ?? 0;
    if (promoFlag == 1) return null;

    final raw = item['item_promo_id'] ?? item['promo_id'];
    if (raw == null) return null;
    final int? pid = raw is int
        ? (raw > 0 ? raw : null)
        : raw is num
            ? (raw.toInt() > 0 ? raw.toInt() : null)
            : int.tryParse(raw.toString());
    if (pid == null || pid <= 0) return null;

    final stored = (item['item_promo_display_name'] ?? item['promo_display_name'])
            ?.toString()
            .trim() ??
        '';
    if (stored.isNotEmpty) return stored;

    final cv =
        (item['item_condition_value'] ?? item['condition_value'])?.toString() ??
            '';
    return PromotionDisplayNameService.forPromoLine(
      promoId: pid,
      conditionValue: cv,
      catalogPromoName: null,
    );
  }

  Widget _buildHistoryItemCard(Map<String, dynamic> item) {
    final name = item['name'] ?? "ไม่มีชื่อสินค้า";
    final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
    final price = (item['price'] as num?)?.toDouble() ?? 0.0;
    final total = price * quantity;
    final hasPromo = (item['promotion'] as int?) == 1;
    final int itemId = item['item_id'];
    final String promo_group_name = item['promo_group_name'] ?? 'โปรโมชัน';
    final String groupDisplay =
        (item['promo_group_display_name'] as String?)?.trim() ?? '';
    final String promoLabel =
        groupDisplay.isNotEmpty
            ? groupDisplay
            : ((item['promo_type'] as String?)?.trim().isNotEmpty == true
                ? (item['promo_type'] as String).trim()
                : 'โปรโมชัน');
    final String? singlePromoLine = _singleItemPromoSubtitle(item);
    final bool isCheckedOut = (item['is_checked_out'] as int?) == 1;

    return ExpansionTile(
      backgroundColor: isCheckedOut ? Colors.grey[100] : null,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Row(
        children: [
          Checkbox(
            value: isCheckedOut,
            activeColor: Colors.grey[300],
            onChanged: (bool? newValue) {
              _toggleCheckout(itemId, isCheckedOut);
            },
          ),
          CircleAvatar(
            radius: 22,
            backgroundColor:
                isCheckedOut ? Colors.grey[300] : const Color(0xFFBEE1FF),
            child: Text(
              'x$quantity',
              style: GoogleFonts.kanit(
                fontSize: 16,
                color: isCheckedOut ? Colors.grey[700] : Colors.indigo,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: GoogleFonts.kanit(
                    fontSize: 17,
                    decoration:
                        isCheckedOut ? TextDecoration.lineThrough : null,
                    color: isCheckedOut ? Colors.grey[700] : Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (hasPromo)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '$promoLabel ($promo_group_name)',
                      style: GoogleFonts.kanit(
                        fontSize: 13,
                        color: isCheckedOut ? Colors.grey[600] : const Color.fromRGBO(140,82,255,1),
                        decoration:
                            isCheckedOut ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                if (!hasPromo && singlePromoLine != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      singlePromoLine,
                      style: GoogleFonts.kanit(
                        fontSize: 13,
                        color: isCheckedOut ? Colors.grey[600] : const Color.fromRGBO(140,82,255,1),
                        decoration:
                            isCheckedOut ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            total.toStringAsFixed(2),
            style: GoogleFonts.kanit(
              fontSize: 16,
              color: isCheckedOut ? Colors.grey[700] : Colors.black87,
              decoration: isCheckedOut ? TextDecoration.lineThrough : null,
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
      trailing:
          isCheckedOut
              ? const SizedBox.shrink()
              : PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editItem(item);
                  } else if (value == 'delete') {
                    _deleteItem(item['item_id'], item['name']);
                  }
                },
                itemBuilder:
                    (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('แก้ไขสินค้า')),
                      PopupMenuItem(value: 'delete', child: Text('ลบสินค้า')),
                    ],
              ),
      children: [
        if (hasPromo)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _viewModel.getPromoGroupItems(
                promoGroupId: item['promo_group_id'],
                historyId: widget.historyId,
                excludeItemId: itemId,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }

                if (snapshot.hasError ||
                    !snapshot.hasData ||
                    snapshot.data!.isEmpty) {
                  return Text(
                    '(สินค้าบาร์โค้ดเดียวกันจากกลุ่ม $promo_group_name)',
                    style: GoogleFonts.kanit(color: Colors.grey),
                  );
                }

                final freeItems = snapshot.data!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 30.0, bottom: 4.0),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.kanit(
                            color: Colors.black54,
                            fontSize: 16,
                          ),
                          children: <TextSpan>[
                            //const TextSpan(text: 'สินค้าจากกลุ่ม '),
                            /*TextSpan(
                              text: promo_group_name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),*/
                            const TextSpan(text: ' มีสินค้าร่วมกันดังนี้:'),
                          ],
                        ),
                      ),
                    ),
                    ...freeItems.map((freeItem) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: Row(
                          children: [
                            const SizedBox(width: 30),
                            Expanded(
                              flex: 4,
                              child: Text(
                                '   - ${freeItem['name']}',
                                style: GoogleFonts.kanit(
                                  color: Colors.black54,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalItemCount = _items.fold(0, (sum, item) {
      final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
      return sum + quantity;
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titleText, style: GoogleFonts.kanit()),
        backgroundColor: const Color(0xFF65558F),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ค้นหาสินค้า...',
                prefixIcon: const Icon(Icons.search), //ค้นหาสินค้าในรายการ
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                        : null,
              ),
            ),
          ),
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredItems.isEmpty
                    ? Center(
                      child: Text(
                        _items.isEmpty
                            ? 'ไม่มีสินค้าในรายการ'
                            : 'ไม่พบสินค้าที่ค้นหา',
                        style: GoogleFonts.kanit(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.only(top: 10, bottom: 220),
                      itemCount: _filteredItems.length,
                      itemBuilder: (context, index) {
                        return _buildHistoryItemCard(_filteredItems[index]);
                      },
                    ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: PromotionSummaryCard(
              totalItemCount: totalItemCount,
              totalBeforeDiscount: _totalBeforeDiscount,
              totalDiscount: _totalDiscount,
              promoItemDetails:
                  _discounts.map((d) {
                    return {'name': d.description, 'discount': d.amount};
                  }).toList(),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            color: const Color(0xFF65558F),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ยอดสุทธิ : ${(_totalBeforeDiscount - _totalDiscount).toStringAsFixed(2)} บาท',
                  style: GoogleFonts.kanit(
                    fontSize: 19,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save, color: Colors.white),
                  label: Text(
                    "บันทึก",
                    style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: _items.isEmpty ? null : _confirmAndSaveChanges,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'quick_scan_minus_history',
            onPressed: _openQuickScanSubtractPage,
            backgroundColor: const Color(0xFF2A1EAA),
            mini: true,
            child: Image.asset(
              'assets/images/scan_minus.png',
              width: 24,
              height: 24,
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            heroTag: 'quick_scan_add_history',
            onPressed: _openQuickScanAddPage,
            backgroundColor: const Color(0xFF2A1EAA),
            mini: true,
            child: Image.asset(
              'assets/images/scan_add.png',
              width: 24,
              height: 24,
            ),
          ),
          const SizedBox(width: 8),

          SpeedDial(
            heroTag: 'history_speed_dial',
            icon: Icons.add,
            activeIcon: Icons.close,
            backgroundColor: const Color(0xFF65558F),
            foregroundColor: Colors.white,
            activeBackgroundColor: Colors.grey,
            buttonSize: const Size(56.0, 56.0),
            overlayColor: Colors.black,
            overlayOpacity: 0.4,
            spacing: 8,
            children: [
              SpeedDialChild(
                child: const Icon(Icons.add),
                label: 'เพิ่มสินค้าใหม่',
                labelStyle: GoogleFonts.kanit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF65558F),
                ),
                labelBackgroundColor: Colors.white,
                backgroundColor: const Color(0xFF65558F),
                foregroundColor: Colors.white,
                onTap: () async {
                  final result = await showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder:
                        (context) => AddItemPage(
                          titleText: widget.titleText,
                          titleId: widget.titleId,
                          historyId: widget.historyId,
                        ),
                  );
                  if (result == true) _refreshItems();
                },
              ),
              SpeedDialChild(
                child: const Icon(Icons.discount),
                label: 'โปรโมชัน',
                labelStyle: GoogleFonts.kanit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF65558F),
                ),
                labelBackgroundColor: Colors.white,
                backgroundColor: const Color(0xFF65558F),
                foregroundColor: Colors.white,
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) => PromotionListPage(
                            listId: widget.titleId!,
                            listName: widget.titleText,
                            historyId: widget.historyId,
                          ),
                    ),
                  );
                  if (result == true) _refreshItems();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
