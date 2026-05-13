import 'package:flutter/material.dart';
import 'package:listmate/views/history_detail_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:listmate/view_models/history_view_model.dart';
import 'package:listmate/theme/listmate_palette.dart';

class HistoryPage extends StatefulWidget {
  final ValueNotifier<int>? historyRefreshTick;

  const HistoryPage({super.key, this.historyRefreshTick});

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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final displayList = _viewModel.displayList;
        final availableMonths = _viewModel.availableMonths;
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
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: MediaQuery.of(context).size.width * 0.45,
                  child: DropdownButtonFormField<String?>(
                    value: _viewModel.selectedMonth,
                    style: GoogleFonts.kanit(color: Colors.black87),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          "จัดเรียงตามเดือน",
                          style: GoogleFonts.kanit(fontWeight: FontWeight.w600),
                        ),
                      ),
                      ...availableMonths.map((month) {
                        return DropdownMenuItem<String?>(
                          value: month,
                          child: Text(month),
                        );
                      }).toList(),
                    ],
                    onChanged: (String? newValue) {
                      _viewModel.setSelectedMonth(newValue);
                    },
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: ListmatePalette.surfaceSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: ListmatePalette.border,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: ListmatePalette.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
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
                                child: InkWell(
                                  onTap: () => _navigateToDetail(item),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        //ชื่อรายการและวันที่
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      item['title'] ??
                                                          'ไม่มีชื่อรายการ',
                                                      style: GoogleFonts.kanit(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Colors.black87,
                                                      ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if ((item['is_pending'] ??
                                                          0) ==
                                                      1) ...[
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: ListmatePalette
                                                            .surfaceHighlight,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        'กำลังซื้อ',
                                                        style: GoogleFonts.kanit(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: ListmatePalette
                                                              .accent,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                thaiDate,
                                                style: GoogleFonts.kanit(
                                                  fontSize: 13,
                                                  color: ListmatePalette
                                                      .primaryDark
                                                      .withValues(alpha: 0.72),
                                                ),
                                              ),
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
                                        const SizedBox(width: 8),

                                        GestureDetector(
                                          //ลบประวัติ
                                          onTap:
                                              () => _deleteHistory(
                                                item['history_id'],
                                                item['title'],
                                              ),
                                          child: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                            size: 26,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
