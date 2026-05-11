import 'package:flutter/material.dart';
import 'package:listmate/views/history_detail_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:listmate/view_models/history_view_model.dart';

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
            backgroundColor: Color(0xFFE6E6FA),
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
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.kanit(),
              decoration: InputDecoration(
                hintText: 'ค้นหา',
                hintStyle: GoogleFonts.kanit(color: Colors.grey.shade600),
                prefixIcon: const Icon(Icons.search), //ค้นหาชื่อรายการ
                suffixIcon: IconButton(
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none), //พูด
                  onPressed: _listen,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide(
                    color: const Color(0xFF7A61BA),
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
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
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
                    ? const Center(child: CircularProgressIndicator())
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
                                  color: const Color(0xFF333333),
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
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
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
                                                        color: const Color(
                                                          0xFFE8F5E9,
                                                        ),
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
                                                          color: const Color(
                                                            0xFF2E7D32,
                                                          ),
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
                                                  color: Colors.black54,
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
                                            color: const Color.fromARGB(
                                              255,
                                              3,
                                              4,
                                              70,
                                            ),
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
