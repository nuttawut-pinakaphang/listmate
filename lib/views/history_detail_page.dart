import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/services/barcode_service.dart';
import 'package:listmate/view_models/history_detail_view_model.dart';
import 'package:listmate/views/add_item_page.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:listmate/widget/product_summary.dart';
import 'package:listmate/views/quick_scan_add_page.dart';
import 'package:listmate/views/quick_scan_subtract_page.dart';
import 'package:listmate/views/promotion_list_page.dart';
import 'package:listmate/views/promotion_group_editor_page.dart';
import 'package:listmate/theme/listmate_palette.dart';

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

  static const int _maxItemQuantity = 9999;

  Future<void> _adjustItemQuantity({
    required int itemId,
    required int current,
    required int delta,
  }) async {
    final int next = current + delta;
    if (next < 1) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'จำนวนขั้นต่ำ 1 ชิ้น (ใช้เมนูลบถ้าต้องการเอารายการออก)',
            style: GoogleFonts.kanit(),
          ),
        ),
      );
      return;
    }
    if (next > _maxItemQuantity) return;

    try {
      await _viewModel.updateItemQuantity(itemId: itemId, newQuantity: next);
      if (mounted) setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'อัปเดตจำนวนไม่สำเร็จ',
            style: GoogleFonts.kanit(),
          ),
        ),
      );
    }
  }

  Widget _buildQuantityStepper({
    required int itemId,
    required int quantity,
    required bool enabled,
  }) {
    final theme = Theme.of(context);
    final qty = quantity;
    return Container(
      decoration: BoxDecoration(
        color: enabled ? ListmatePalette.surfaceMuted : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: enabled
              ? ListmatePalette.borderStrong
              : Colors.grey.shade400,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'ลดจำนวน',
            icon: const Icon(Icons.remove, size: 15),
            color: ListmatePalette.primary,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: !enabled || qty <= 1
                ? null
                : () => _adjustItemQuantity(
                      itemId: itemId,
                      current: qty,
                      delta: -1,
                    ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: GoogleFonts.kanit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: enabled
                    ? ListmatePalette.primaryDark
                    : Colors.grey.shade600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'เพิ่มจำนวน',
            icon: const Icon(Icons.add, size: 15),
            color: theme.colorScheme.primary,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: !enabled || qty >= _maxItemQuantity
                ? null
                : () => _adjustItemQuantity(
                      itemId: itemId,
                      current: qty,
                      delta: 1,
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItemCard(Map<String, dynamic> item) {
    final int quantity = (item['quantity'] as num?)?.toInt() ?? 0;
    final double unitPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
    final double lineSubtotal = unitPrice * quantity;
    final bool hasPromo = item['promotion'] == 1;
    final int itemId = item['item_id'] as int;
    final String promoGroupName = item['promo_group_name'] ?? 'โปรโมชัน';
    final String groupDisplay =
        (item['promo_group_display_name'] as String?)?.trim() ?? '';
    final String promoLabel =
        groupDisplay.isNotEmpty
            ? groupDisplay
            : ((item['promo_type'] as String?)?.trim().isNotEmpty == true
                  ? (item['promo_type'] as String).trim()
                  : 'โปรโมชัน');
    final bool isCheckedOut = (item['is_checked_out'] as int?) == 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: Material(
        color: isCheckedOut ? Colors.grey.shade100 : Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isCheckedOut
                ? Colors.grey.shade300
                : ListmatePalette.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
        ExpansionTile(
          showTrailingIcon: false,
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          tilePadding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          childrenPadding: EdgeInsets.zero,
          title: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: Checkbox(
                    value: isCheckedOut,
                    side: BorderSide(color: ListmatePalette.primaryDark, width: 1.5),
                    activeColor: Colors.grey[400],
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (bool? newValue) {
                      _toggleCheckout(itemId, isCheckedOut);
                    },
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item['name']?.toString() ?? 'ไม่มีชื่อสินค้า',
                        style: GoogleFonts.kanit(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          decoration: isCheckedOut
                              ? TextDecoration.lineThrough
                              : null,
                          color: isCheckedOut
                              ? Colors.grey[700]
                              : const Color(0xFF1A1A1A),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${unitPrice.toStringAsFixed(2)} บาท/ชิ้น'
                        '${quantity > 1 ? ' · ×$quantity' : ''}',
                        style: GoogleFonts.kanit(
                          fontSize: 13,
                          height: 1.25,
                          color: Colors.black87,
                          decoration: isCheckedOut
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (hasPromo)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isCheckedOut
                                  ? Colors.grey.shade200
                                  : ListmatePalette.surfaceHighlight,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isCheckedOut
                                    ? Colors.grey.shade400
                                    : ListmatePalette.border,
                              ),
                            ),
                            child: Text(
                              '$promoLabel ($promoGroupName)',
                              style: GoogleFonts.kanit(
                                fontSize: 12,
                                height: 1.2,
                                fontWeight: FontWeight.w500,
                                color: isCheckedOut
                                    ? Colors.grey[600]
                                    : ListmatePalette.accent,
                                decoration: isCheckedOut
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, right: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${lineSubtotal.toStringAsFixed(2)} บาท',
                          style: GoogleFonts.kanit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: isCheckedOut
                                ? Colors.grey[700]
                                : ListmatePalette.primary,
                            decoration: isCheckedOut
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (!isCheckedOut)
                          _buildQuantityStepper(
                            itemId: itemId,
                            quantity: quantity,
                            enabled: true,
                          )
                        else
                          Text(
                            'จำนวน $quantity ชิ้น',
                            style: GoogleFonts.kanit(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (!isCheckedOut) ...[
                  const SizedBox(width: 2),
                  Center(
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert, size: 22, color: ListmatePalette.primary),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          _editItem(item);
                        } else if (value == 'delete') {
                          _deleteItem(itemId, item['name'] as String);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('แก้ไขสินค้า'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('ลบสินค้า'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          children: [
            if (hasPromo)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _viewModel.getPromoGroupItems(
                    promoGroupId: item['promo_group_id'],
                    historyId: widget.historyId,
                    excludeItemId: itemId,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }

                    if (snapshot.hasError ||
                        !snapshot.hasData ||
                        snapshot.data!.isEmpty) {
                      return Text(
                        '(สินค้าบาร์โค้ดเดียวกัน)',
                        style: GoogleFonts.kanit(color: Colors.grey),
                      );
                    }

                    final freeItems = snapshot.data!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'สินค้าร่วมโปรโมชัน',
                            style: GoogleFonts.kanit(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        ...freeItems.map((freeItem) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '· ',
                                  style: GoogleFonts.kanit(
                                    fontSize: 14,
                                    color: Colors.black54,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    freeItem['name'] as String,
                                    style: GoogleFonts.kanit(
                                      fontSize: 14,
                                      color: Colors.black54,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 12,
                color: isCheckedOut
                    ? Colors.grey.shade400
                    : ListmatePalette.primary,
              ),
            ),
          ],
        ),
      ),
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
        backgroundColor: ListmatePalette.primary,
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
              style: GoogleFonts.kanit(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1A1A1A),
              ),
              cursorColor: ListmatePalette.primary,
              decoration: InputDecoration(
                hintText: 'ค้นหาสินค้า...',
                hintStyle: GoogleFonts.kanit(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF9E9E9E),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: ListmatePalette.primary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: ListmatePalette.border,
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: ListmatePalette.border,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: ListmatePalette.primary,
                    width: 2,
                  ),
                ),
                filled: true,
                fillColor: ListmatePalette.surfaceSoft,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 14,
                ),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            color: ListmatePalette.primary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                        : null,
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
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
                      padding: const EdgeInsets.only(
                        bottom: 80,
                        top: 10,
                        left: 8,
                        right: 8,
                      ),
                      itemCount: _filteredItems.length,
                      itemBuilder: (context, index) {
                        return _buildHistoryItemCard(_filteredItems[index]);
                      },
                    ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: Row(
                    children: [
                      FloatingActionButton(
                        heroTag: 'quick_scan_minus_history',
                        onPressed: _openQuickScanSubtractPage,
                        backgroundColor: ListmatePalette.primaryDark,
                        foregroundColor: Colors.white,
                        mini: true,
                        child: Image.asset(
                          'assets/images/scan_minus.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      FloatingActionButton(
                        heroTag: 'quick_scan_add_history',
                        onPressed: _openQuickScanAddPage,
                        backgroundColor: ListmatePalette.primaryDark,
                        foregroundColor: Colors.white,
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
                        backgroundColor: ListmatePalette.primary,
                        foregroundColor: Colors.white,
                        activeBackgroundColor: Colors.white,
                        activeForegroundColor: ListmatePalette.primary,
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
                              color: ListmatePalette.primary,
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: ListmatePalette.primary,
                            foregroundColor: Colors.white,
                            onTap: () async {
                              final result = await showModalBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (context) => AddItemPage(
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
                              color: ListmatePalette.primary,
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: ListmatePalette.primary,
                            foregroundColor: Colors.white,
                            onTap: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PromotionListPage(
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
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PromotionSummaryCard(
            totalItemCount: totalItemCount,
            totalBeforeDiscount: _totalBeforeDiscount,
            totalDiscount: _totalDiscount,
            promoItemDetails: _viewModel.promoItemDetails,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            color: ListmatePalette.primary,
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
                    disabledBackgroundColor: Colors.grey.shade400,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: _items.isEmpty ? null : _confirmAndSaveChanges,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
