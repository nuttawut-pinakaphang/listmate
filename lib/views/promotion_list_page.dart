import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/view_models/promotion_list_view_model.dart';
import 'package:listmate/views/promotion_group_editor_page.dart';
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

  @override
  void initState() {
    super.initState();
    _viewModel.loadGroups(widget.listId);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _loadGroups() async {
    await _viewModel.loadGroups(widget.listId);
  }

  Future<void> _navigateToEditor(Map<String, dynamic>? groupData) async {
    final bool isEditing = groupData != null;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromotionGroupEditorPage(
          listId: widget.listId,
          listName: widget.listName,
          isEditing: isEditing,
          editGroupId: isEditing ? groupData['promo_group_id'] : null,
          editGroupName: isEditing ? groupData['name'] : null,
          editGroupType: isEditing ? groupData['type'] : null,
          historyId: widget.historyId,
        ),
      ),
    );

    if (result == true) {
      await _viewModel.reloadAfterEditor(widget.listId);
    }
  }

  Future<void> _deleteGroup(String groupId, String groupName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Center(
          child: Text(
            'ลบโปรโมชัน',
            style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        content: Text(
          'คุณต้องการลบโปรโมชัน "$groupName" ใช่หรือไม่?\nสินค้าทั้งหมดในโปรโมชันนี้จะถูกลบไปด้วย',
          style: GoogleFonts.kanit(),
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
      await _viewModel.deleteGroup(listId: widget.listId, groupId: groupId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _viewModel.hasChanges);
        return false;
      },
      child: AnimatedBuilder(
        animation: _viewModel,
        builder: (context, _) => Scaffold(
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
          ),
          body: _viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : _viewModel.promotionGroups.isEmpty
              ? Center(
                  child: Text(
                    'ไม่มีโปรโมชัน\nกด [+] เพื่อเพิ่มโปรโมชันใหม่',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.kanit(fontSize: 18, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: _viewModel.promotionGroups.length,
                  itemBuilder: (context, index) {
                    final group = _viewModel.promotionGroups[index];
                    final String groupName = group['name'] ?? 'ไม่มีชื่อโปรโมชัน';
                    final String groupType = group['promo_name'] ?? 'N/A';
                    final int itemCount =
                        (group['item_count'] as num?)?.toInt() ?? 0;
                    final int? promoId = (group['promo_id'] as num?)?.toInt();
                    final bool isCategoryFive =
                        promoId == 4001 ||
                        promoId == 4002 ||
                        promoId == 4003 ||
                        promoId == 4004;
                    final bool hasNoItems = itemCount == 0 && !isCategoryFive;

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      child: ListTile(
                        title: RichText(
                          text: TextSpan(
                            style: GoogleFonts.kanit(
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              fontSize: 18,
                            ),
                            children: [
                              if (hasNoItems)
                                TextSpan(
                                  text: '<ไม่มีสินค้า> ',
                                  style: GoogleFonts.kanit(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Colors.red,
                                  ),
                                ),
                              TextSpan(text: groupName),
                            ],
                          ),
                        ),
                        subtitle: Text(
                          'ประเภท: $groupType',
                          style: GoogleFonts.kanit(),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.blueGrey,
                              ),
                              onPressed: () => _navigateToEditor(group),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteGroup(
                                group['promo_group_id'],
                                groupName,
                              ),
                            ),
                          ],
                        ),
                        onTap: () => _navigateToEditor(group),
                      ),
                    );
                  },
                ),
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 60.0), //ปรับความสูงปุ่ม
            child: FloatingActionButton(
              shape: CircleBorder(),
              heroTag: 'add_promo_group',
              backgroundColor: ListmatePalette.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
              onPressed: () => _navigateToEditor(null),
            ),
          ),
        ),
      ),
    );
  }
}
