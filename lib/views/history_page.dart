import 'package:flutter/material.dart';
import 'package:listmate/views/history_detail_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:listmate/view_models/history_view_model.dart';
import 'package:listmate/theme/listmate_palette.dart';
import 'package:listmate/widget/date_range_picker_sheet.dart';

class HistoryPage extends StatefulWidget {
  final ValueNotifier<int>? historyRefreshTick;
  final void Function(int titleId)? onLoadToMain;

  const HistoryPage({super.key, this.historyRefreshTick, this.onLoadToMain});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final HistoryViewModel _viewModel = HistoryViewModel();
  final TextEditingController _searchController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  void _onHistoryRefreshTick() {
    _viewModel.loadHistory();
  }

  @override
  void initState() {
    super.initState();
    widget.historyRefreshTick?.addListener(_onHistoryRefreshTick);
    _searchController.addListener(() {
      _viewModel.setSearchQuery(_searchController.text);
    });
    _viewModel.loadHistory();
  }

  @override
  void dispose() {
    widget.historyRefreshTick?.removeListener(_onHistoryRefreshTick);
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    await _viewModel.loadHistory();
  }

  void _editHistoryTitle(int historyId, String currentTitle) async {
    final controller = TextEditingController(text: currentTitle);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ListmatePalette.dialogSurface,
        title: Center(
          child: Text(
            'แก้ไขชื่อรายการ',
            style: GoogleFonts.kanit(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          cursorColor: ListmatePalette.primary,
          style: GoogleFonts.kanit(fontSize: 16),
          decoration: InputDecoration(
            hintText: 'ชื่อรายการ',
            hintStyle: GoogleFonts.kanit(color: Colors.grey),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: ListmatePalette.primary, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 16)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ListmatePalette.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text('บันทึก', style: GoogleFonts.kanit(fontSize: 16, color: Colors.white)),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty && result != currentTitle && mounted) {
      await _viewModel.updateHistoryTitle(historyId: historyId, newTitle: result);
    }
  }

  void _duplicateHistory(int historyId) async {
    await _viewModel.duplicateHistory(historyId);
  }

  void _loadToMain(int historyId) {
    widget.onLoadToMain?.call(historyId);
  }

  void _deleteHistory(int historyId, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: ListmatePalette.dialogSurface,
            title: Center(
              child: Text(
                "ลบรายการสินค้า",
                style: GoogleFonts.kanit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            content: Text(
              "คุณต้องการลบ \"$title\" ใช่หรือไม่?",
              style: GoogleFonts.kanit(fontSize: 16),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
              ),
              TextButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'ลบ',
                  style: GoogleFonts.kanit(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      await _viewModel.deleteHistory(historyId);
    }
  }

  void _navigateToDetail(Map<String, dynamic> item) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => HistoryDetailPage(
              historyId: item['history_id'],
              titleId: item['title_id'] as int,
              titleText: item['title'],
            ),
      ),
    );

    if (result == true && mounted) {
      _loadHistory();
    }
  }

  Future<void> _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (status) => debugPrint('onStatus: $status'),
        onError: (error) => debugPrint('onError: $error'),
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          localeId: "th_TH",
          onResult: (val) {
            setState(() {
              _searchController.text = val.recognizedWords;
            });
            _viewModel.setSearchQuery(val.recognizedWords);
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  Future<void> _openDateRangePicker() async {
    final range = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DateRangePickerSheet(initialRange: _viewModel.dateRange),
    );
    if (range != null) _viewModel.setDateRange(range);
  }

  String _formatDateRange(DateTimeRange range) {
    String fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
    return '${fmt(range.start)} - ${fmt(range.end)}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final displayList = _viewModel.displayList;
        final dateRange = _viewModel.dateRange;
        final sortOption = _viewModel.sortOption;
        return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: TextField(
              controller: _searchController,
              cursorColor: ListmatePalette.primary,
              style: GoogleFonts.kanit(),
              decoration: InputDecoration(
                hintText: 'ค้นหา',
                hintStyle: GoogleFonts.kanit(color: Colors.grey.shade600),
                prefixIcon: Icon(
                  Icons.search,
                  color: ListmatePalette.primary,
                ), //ค้นหาชื่อรายการ
                suffixIcon: IconButton(
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: ListmatePalette.primary,
                  ), //พูด
                  onPressed: _listen,
                ),
                filled: true,
                fillColor: ListmatePalette.surfaceSoft,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: const BorderSide(
                    color: ListmatePalette.border,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: const BorderSide(
                    color: ListmatePalette.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ListmatePalette.surfaceSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ListmatePalette.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: sortOption,
                      isDense: true,
                      icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: ListmatePalette.primary),
                      style: GoogleFonts.kanit(fontSize: 13, color: Colors.black87),
                      items: HistoryViewModel.sortOptions.map((option) {
                        return DropdownMenuItem(
                          value: option,
                          child: Text(option, style: GoogleFonts.kanit(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) _viewModel.setSortOption(value);
                      },
                    ),
                  ),
                ),
                const Spacer(),
                if (dateRange != null)
                  GestureDetector(
                    onTap: _openDateRangePicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: ListmatePalette.surfaceHighlight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ListmatePalette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.date_range, size: 14, color: ListmatePalette.accent),
                          const SizedBox(width: 4),
                          Text(
                            _formatDateRange(dateRange),
                            style: GoogleFonts.kanit(fontSize: 12, color: ListmatePalette.accent, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _viewModel.setDateRange(null),
                            child: const Icon(Icons.close, size: 14, color: ListmatePalette.accent),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _openDateRangePicker,
                    icon: const Icon(Icons.calendar_month_outlined, size: 15),
                    label: Text('ช่วงวันที่', style: GoogleFonts.kanit(fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ListmatePalette.primary,
                      side: const BorderSide(color: ListmatePalette.border),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
              ],
            ),
          ),

          // History List
          Expanded(
            child:
                _viewModel.isLoading
                    ? Center(
                      child: CircularProgressIndicator(
                        color: ListmatePalette.primary,
                      ),
                    )
                    : displayList.isEmpty
                    ? Center(
                      child: Text(
                        "ไม่พบรายการ",
                        style: GoogleFonts.kanit(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                    )
                    : RefreshIndicator(
                      color: ListmatePalette.primary,
                      onRefresh: _loadHistory,
                      child: ListView.builder(
                        itemCount: displayList.length,
                        itemBuilder: (context, index) {
                          final item = displayList[index];
                          if (item is String) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
                              child: Text(
                                item,
                                style: GoogleFonts.kanit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: ListmatePalette.primaryDark,
                                ),
                              ),
                            );
                          }
                          // print(item['title']);

                          if (item is Map<String, dynamic>) {
                            final DateTime dateTime = DateTime.parse(
                              item['datetime'],
                            );
                            final thaiDate = DateFormat(
                              "HH:mm - d/M/yyyy",
                              "th_TH",
                            ).format(dateTime);

                            final totalBefore =
                                item['total_before_discount'] ?? 0.0;
                            final discount = item['total_discount'] ?? 0.0;
                            final netTotal = totalBefore - discount;
                            final formattedTotal = NumberFormat(
                              '#,##0.00',
                              'en_US',
                            ).format(netTotal);

                            final isPending = (item['is_pending'] ?? 0) == 1;
                            final itemCount = (item['item_count'] as num?)?.toInt() ?? 0;
                            final stripeColor = isPending
                                ? ListmatePalette.accent
                                : ListmatePalette.primary;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Material(
                                color: Colors.white,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(
                                    color: ListmatePalette.border,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  children: [
                                    InkWell(
                                      onTap: () => _navigateToDetail(item),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(24, 12, 4, 12),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item['title'] ?? 'ไม่มีชื่อรายการ',
                                                    style: GoogleFonts.kanit(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w600,
                                                      color: Colors.black87,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: [
                                                      Text(
                                                        thaiDate,
                                                        style: GoogleFonts.kanit(
                                                          fontSize: 13,
                                                          color: ListmatePalette.primaryDark
                                                              .withValues(alpha: 0.72),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Icon(
                                                        Icons.shopping_cart_outlined,
                                                        size: 13,
                                                        color: ListmatePalette.primaryDark
                                                            .withValues(alpha: 0.55),
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        '$itemCount ชิ้น',
                                                        style: GoogleFonts.kanit(
                                                          fontSize: 13,
                                                          color: ListmatePalette.primaryDark
                                                              .withValues(alpha: 0.55),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  if (isPending) ...[
                                                    const SizedBox(height: 4),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: ListmatePalette.surfaceHighlight,
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        'รายการปัจจุบัน',
                                                        style: GoogleFonts.kanit(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w600,
                                                          color: ListmatePalette.accent,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              '฿$formattedTotal',
                                              style: GoogleFonts.kanit(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: ListmatePalette.primaryDark,
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(
                                                Icons.more_vert,
                                                color: ListmatePalette.primary,
                                              ),
                                              onSelected: (value) {
                                                if (value == 'edit') {
                                                  _editHistoryTitle(
                                                    item['history_id'],
                                                    item['title'] ?? '',
                                                  );
                                                } else if (value == 'duplicate') {
                                                  _duplicateHistory(item['history_id']);
                                                } else if (value == 'load') {
                                                  _loadToMain(item['history_id']);
                                                } else if (value == 'delete') {
                                                  _deleteHistory(
                                                    item['history_id'],
                                                    item['title'],
                                                  );
                                                }
                                              },
                                              itemBuilder: (context) => [
                                                PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.edit_outlined, size: 18),
                                                      const SizedBox(width: 8),
                                                      Text('แก้ไขชื่อรายการ', style: GoogleFonts.kanit()),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem(
                                                  value: 'duplicate',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.copy_outlined, size: 18),
                                                      const SizedBox(width: 8),
                                                      Text('ทำซ้ำ', style: GoogleFonts.kanit()),
                                                    ],
                                                  ),
                                                ),
                                                if (!isPending)
                                                PopupMenuItem(
                                                  value: 'load',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.upload_outlined, size: 18),
                                                      const SizedBox(width: 8),
                                                      Text('โหลดไปยัง Scan to Add', style: GoogleFonts.kanit()),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                                      const SizedBox(width: 8),
                                                      Text('ลบ', style: GoogleFonts.kanit(color: Colors.red)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 10,
                                        color: stripeColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
      },
    );
  }
}
