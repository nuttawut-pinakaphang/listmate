import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:listmate/view_models/promotion_list_view_model.dart';
import 'package:listmate/views/promotion_editor_page.dart';
import 'package:listmate/theme/listmate_palette.dart';

class PromotionListPage extends StatefulWidget {
  final int listId;
  final String listName;
  final int? historyId;

  const PromotionListPage({
    super.key,
    required this.listId,
    required this.listName,
    this.historyId,
  });

  @override
  State<PromotionListPage> createState() => _PromotionListPageState();
}

class _PromotionListPageState extends State<PromotionListPage> {
  final PromotionListViewModel _viewModel = PromotionListViewModel();
  final TextEditingController _searchController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      _viewModel.setSearchQuery(_searchController.text);
    });
    _viewModel.loadPromotions(widget.listId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    if (!_isListening) {
      final bool available = await _speech.initialize(
        onStatus: (status) => debugPrint('onStatus: $status'),
        onError: (error) => debugPrint('onError: $error'),
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          localeId: 'th_TH',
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

  Future<void> _navigateToEditor(Map<String, dynamic>? promotionData) async {
    final bool isEditing = promotionData != null;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromotionEditorPage(
          listId: widget.listId,
          listName: widget.listName,
          isEditing: isEditing,
          editPromotionId: isEditing ? promotionData['promotion_id'] : null,
          editPromotionName: isEditing ? promotionData['name'] : null,
          editPromotionType: isEditing ? promotionData['type'] : null,
          historyId: widget.historyId,
        ),
      ),
    );

    if (result == true) {
      await _viewModel.reloadAfterEditor(widget.listId);
    }
  }

  Future<void> _deletePromotion(String promotionId, String promotionName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ListmatePalette.dialogSurface,
        title: Center(
          child: Text(
            'ลบโปรโมชัน',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        content: Text(
          'คุณต้องการลบโปรโมชัน "$promotionName" ใช่หรือไม่?\nสินค้าทั้งหมดในโปรโมชันนี้จะถูกลบไปด้วย',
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
              style: GoogleFonts.kanit(color: Colors.white, fontSize: 18),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _viewModel.deletePromotion(listId: widget.listId, promotionId: promotionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _viewModel.hasChanges);
      },
      child: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text(
              'โปรโมชัน',
              style: GoogleFonts.kanit(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            backgroundColor: ListmatePalette.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: _viewModel.isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: ListmatePalette.primary,
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                      child: TextField(
                        controller: _searchController,
                        cursorColor: ListmatePalette.primary,
                        style: GoogleFonts.kanit(),
                        decoration: InputDecoration(
                          hintText: 'ค้นหาชื่อโปรโมชัน',
                          hintStyle: GoogleFonts.kanit(
                            color: Colors.grey.shade600,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: ListmatePalette.primary,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              color: ListmatePalette.primary,
                            ),
                            onPressed: _listen,
                          ),
                          filled: true,
                          fillColor: ListmatePalette.surfaceSoft,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                          ),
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
                    Expanded(
                      child: _buildPromoListBody(),
                    ),
                  ],
                ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _navigateToEditor(null),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ListmatePalette.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                  ),
                  icon: const Icon(Icons.local_offer),
                  label: Text(
                    'เพิ่มโปรโมชัน',
                    style: GoogleFonts.kanit(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromoListBody() {
    if (_viewModel.promotions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_offer_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              'ไม่มีโปรโมชัน',
              style: GoogleFonts.kanit(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              'กดปุ่มเพิ่มโปรโมชัน',
              style: GoogleFonts.kanit(fontSize: 14, color: Colors.grey[400]),
            ),
          ],
        ),
      );
    }
    final display = _viewModel.displayPromotions;
    if (display.isEmpty) {
      return Center(
        child: Text(
          'ไม่พบโปรโมชันที่ค้นหา',
          textAlign: TextAlign.center,
          style: GoogleFonts.kanit(
            fontSize: 18,
            color: Colors.grey[600],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: display.length,
      itemBuilder: (context, index) {
        final promotion = display[index];
        final String promotionName = promotion['name'] ?? 'ไม่มีชื่อโปรโมชัน';
        final String promotionDisplayName = (promotion['display_name'] as String?)?.trim() ?? '';
        final int itemCount = (promotion['item_count'] as num?)?.toInt() ?? 0;
        final int? promoId = (promotion['promo_id'] as num?)?.toInt();
        final bool isCategoryFive =
            promoId == 4001 || promoId == 4002 || promoId == 4003 || promoId == 4004;
        final bool hasNoItems = itemCount == 0 && !isCategoryFive;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: Material(
            color: Colors.white,
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: ListmatePalette.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                ListTile(
              contentPadding: const EdgeInsets.only(left: 24, right: 4),
              onTap: () => _navigateToEditor(promotion),
              title: RichText(
                text: TextSpan(
                  style: GoogleFonts.kanit(
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    fontSize: 16,
                  ),
                  children: [
                    if (hasNoItems)
                      TextSpan(
                        text: '<ไม่มีสินค้า> ',
                        style: GoogleFonts.kanit(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.red,
                        ),
                      ),
                    TextSpan(text: promotionName),
                  ],
                ),
              ),
              subtitle: Text(
                'โปรโมชัน: $promotionDisplayName',
                style: GoogleFonts.kanit(
                  fontSize: 13,
                  color: ListmatePalette.primaryDark.withValues(alpha: 0.72),
                ),
              ),
              trailing: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.more_vert,
                  size: 22,
                  color: ListmatePalette.primary,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _navigateToEditor(promotion);
                  } else if (value == 'delete') {
                    _deletePromotion(promotion['promotion_id'], promotionName);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text('แก้ไข', style: GoogleFonts.kanit()),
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
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    color: ListmatePalette.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
