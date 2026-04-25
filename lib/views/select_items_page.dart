import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SelectExistingItemsPage extends StatefulWidget {
  const SelectExistingItemsPage({
    super.key,
    required this.selectableItems,
    required this.initiallySelectedIds,
  });

  final List<Map<String, dynamic>> selectableItems;
  final Set<dynamic> initiallySelectedIds;

  @override
  State<SelectExistingItemsPage> createState() => _SelectExistingItemsPageState();
}

class _SelectExistingItemsPageState extends State<SelectExistingItemsPage> {
  late final Set<dynamic> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = {...widget.initiallySelectedIds};
  }

  int _safeQtyForBadge(Map<String, dynamic> item) {
    final raw = item['quantity'];
    if (raw is int && raw > 0) return raw;
    if (raw is num && raw > 0) return raw.toInt();
    if (raw is String) {
      final parsed = int.tryParse(raw.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return 1;
  }

  void _toggleItem(dynamic itemId) {
    setState(() {
      if (_selectedIds.contains(itemId)) {
        _selectedIds.remove(itemId);
      } else {
        _selectedIds.add(itemId);
      }
    });
  }

  void _saveSelection() {
    final picked = widget.selectableItems
        .where((item) => _selectedIds.contains(item['item_id']))
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    Navigator.of(context).pop(picked);
  }

  Widget _buildSheetHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF65558F),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Center(
        child: Container(
          width: 50,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      color: const Color(0xFF65558F),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(null),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5A5F),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.cancel),
                label: Text(
                  'ยกเลิก',
                  style: GoogleFonts.kanit(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _saveSelection,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF54B924),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.save),
                label: Text(
                  'บันทึก',
                  style: GoogleFonts.kanit(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.9,
            color: const Color(0xFFF3F3F6),
            child: Column(
              children: [
                _buildSheetHeader(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'เลือกสินค้า',
                    style: GoogleFonts.kanit(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: widget.selectableItems.isEmpty
                      ? Center(
                          child: Text(
                            'ยังไม่มีสินค้าให้เลือก',
                            style: GoogleFonts.kanit(
                              color: Colors.grey[700],
                              fontSize: 18,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: widget.selectableItems.length,
                          itemBuilder: (context, index) {
                            final item = widget.selectableItems[index];
                            final itemId = item['item_id'];
                            final name = (item['name'] ?? 'ไม่มีชื่อ').toString();
                            final price =
                                (item['price'] as num?)?.toDouble() ?? 0.0;
                            final qty = _safeQtyForBadge(item);
                            final isChecked = _selectedIds.contains(itemId);

                            return InkWell(
                              onTap: () => _toggleItem(itemId),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: isChecked,
                                      onChanged: (_) => _toggleItem(itemId),
                                    ),
                                    // Container(
                                    //   padding: const EdgeInsets.symmetric(
                                    //     horizontal: 8,
                                    //     vertical: 3,
                                    //   ),
                                    //   decoration: BoxDecoration(
                                    //     color: const Color(0xFF85B6FF),
                                    //     borderRadius: BorderRadius.circular(999),
                                    //   ),
                                    //   child: Text(
                                    //     'x$qty',
                                    //     style: GoogleFonts.kanit(
                                    //       color: const Color(0xFF0D47A1),
                                    //       fontSize: 16,
                                    //       fontWeight: FontWeight.bold,
                                    //     ),
                                    //   ),
                                    // ),
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: const Color(0xFFBEE1FF),
                                      child: Text(
                                        'x$qty',
                                        style: GoogleFonts.kanit(
                                          color: Colors.indigo,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: GoogleFonts.kanit(
                                          fontSize: 17,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      price.toStringAsFixed(2),
                                      style: GoogleFonts.kanit(
                                        fontSize: 17,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomSheet: _buildBottomActions(),
    );
  }
}
