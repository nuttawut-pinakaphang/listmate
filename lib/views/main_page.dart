import 'dart:async';
import 'package:flutter/material.dart';
import 'package:listmate/views/promotion_group_editor_page.dart';
import 'package:listmate/widget/place_selection_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:listmate/views/add_item_page.dart';
import 'package:listmate/widget/product_summary.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:listmate/services/google_places_service.dart';
import 'package:listmate/models/place.dart';
import 'package:listmate/services/barcode_service.dart';
import 'package:listmate/view_models/main_view_model.dart';
import 'package:listmate/config/app_config.dart';
import 'package:listmate/widget/duplicate_title_handler.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:listmate/views/quick_scan_add_page.dart';
import 'package:listmate/views/quick_scan_subtract_page.dart';
import 'package:listmate/views/promotion_list_page.dart';
import 'package:listmate/services/active_list_prefs.dart';

class MainPage extends StatefulWidget {
  final TabController tabController;
  final VoidCallback? onHistoryDataChanged;

  const MainPage({
    super.key,
    required this.tabController,
    this.onHistoryDataChanged,
  });

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with AutomaticKeepAliveClientMixin {
  final MainViewModel _viewModel = MainViewModel();
  final GooglePlacesService _placesService = GooglePlacesService();
  final ActiveListPrefs _activeListPrefs = ActiveListPrefs();

  final TextEditingController _listNameController = TextEditingController();
  final List<TextEditingController> _quantityControllers = [];
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _promoItemDetails = [];
  List<Map<String, dynamic>> _promotionGroups = [];
  double _total = 0.0;
  bool _isLoading = false;
  final BarcodeService _barcodeService = BarcodeService();

  double _totalBefore = 0;
  double _totalDiscount = 0;

  Timer? _timer;
  Timer? _debounce;
  Timer? _pendingHistorySyncTimer;
  bool _isTitleManuallyEdited = false;
  bool _prefsRestoreComplete = false;

  int? _currentListId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('th_TH', null);
    _setDefaultListTitle();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _prefsRestoreComplete && !_isTitleManuallyEdited) {
        _setDefaultListTitle();
      }
    });
    _listNameController.addListener(_onTitleChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _restoreActiveList();
      if (mounted) {
        setState(() => _prefsRestoreComplete = true);
      }
    });
    widget.tabController.addListener(_onMainTabVisibilityChanged);
  }

  void _onMainTabVisibilityChanged() {
    if (widget.tabController.indexIsChanging) return;
    if (widget.tabController.index != 0) return;
    _validateActiveListStillExists();
  }

  Future<void> _validateActiveListStillExists() async {
    final id = _currentListId;
    if (id == null) return;
    final row = await _viewModel.getTitleById(id);
    if (!mounted) return;
    if (row != null) return;

    await _activeListPrefs.setActiveTitleId(null);
    for (var controller in _quantityControllers) {
      controller.dispose();
    }
    _quantityControllers.clear();
    final clearedState = _viewModel.clearedListState();
    setState(() {
      _currentListId = null;
      _items = clearedState['items'] as List<Map<String, dynamic>>;
      _isLoading = clearedState['isLoading'] as bool;
      _promoItemDetails =
          clearedState['promoItemDetails'] as List<Map<String, dynamic>>;
      _promotionGroups = [];
    });
    _setDefaultListTitle(force: true);
    _updateTotals();
  }

  Future<void> _restoreActiveList() async {
    final id = await _activeListPrefs.getActiveTitleId();
    if (!mounted || id == null) return;
    final row = await _viewModel.getTitleById(id);
    if (!mounted) return;
    if (row == null) {
      await _activeListPrefs.setActiveTitleId(null);
      return;
    }
    setState(() {
      _currentListId = id;
      _isTitleManuallyEdited = true;
      final t = row['title'];
      _listNameController.text =
          t != null && t.toString().trim().isNotEmpty ? t.toString() : '';
    });
    await _refreshItems();
  }

  @override
  void dispose() {
    widget.tabController.removeListener(_onMainTabVisibilityChanged);
    _listNameController.removeListener(_onTitleChanged);
    _listNameController.dispose();
    _timer?.cancel();
    _debounce?.cancel();
    _pendingHistorySyncTimer?.cancel();
    for (var controller in _quantityControllers) {
      controller.dispose();
    }
    _viewModel.dispose();
    super.dispose();
  }

  void _setDefaultListTitle({bool force = false}) {
    final defaultTitle = _viewModel.generateDefaultListTitle();

    if (force) {
      _isTitleManuallyEdited = false;
      _listNameController.text = defaultTitle;
    } else if (_listNameController.text.isEmpty || !_isTitleManuallyEdited) {
      _listNameController.text = defaultTitle;
    }
  }

  void _onTitleChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _schedulePendingHistorySync();
    });
  }

  void _schedulePendingHistorySync() {
    _pendingHistorySyncTimer?.cancel();
    _pendingHistorySyncTimer = Timer(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      final id = _currentListId;
      if (id == null) return;
      try {
        await _viewModel.syncPendingHistorySnapshot(
          titleId: id,
          titleText: _listNameController.text.trim(),
          totalBefore: _totalBefore,
          totalDiscount: _totalDiscount,
          promoItemDetails: _promoItemDetails,
        );
        if (mounted) widget.onHistoryDataChanged?.call();
      } catch (_) {}
    });
  }

  void _updateTotals() {
    final summary = _viewModel.calculateSummary(
      items: _items,
      quantities: _quantityControllers
          .map((c) => int.tryParse(c.text) ?? 0)
          .toList(),
      promotionGroups: _promotionGroups,
    );
    if (!mounted) return;
    setState(() {
      _totalBefore = summary['totalBefore'] as double;
      _totalDiscount = summary['totalDiscount'] as double;
      _total = summary['netTotal'] as double;
      _promoItemDetails =
          summary['promoItemDetails'] as List<Map<String, dynamic>>;
    });
    _schedulePendingHistorySync();
  }

  Future<void> _ensureListExists() async {
    _currentListId = await _viewModel.ensureListExists(
      currentListId: _currentListId,
      titleText: _listNameController.text,
    );
    if (_currentListId != null) {
      await _activeListPrefs.setActiveTitleId(_currentListId);
    }
  }

  Future<void> _onScanBarcodePressed() async {
    final listName = _listNameController.text.trim();
    await _ensureListExists();
    final bool listWasModified = await _barcodeService.scanAndProcessBarcode(
      context,
      listName,
      titleId: _currentListId!,
    );

    if (listWasModified && mounted) {
      _refreshItems();
    }
  }

  Future<void> _openQuickScanAddPage(String listName) async {
    await _ensureListExists();
    if (_currentListId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'เกิดข้อผิดพลาด: ไม่สามารถสร้างหรือหารายการปัจจุบันได้',
          ),
        ),
      );
      return;
    }
    // เรียกหน้าสแกนเพิ่ม
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            QuickScanAddPage(listId: _currentListId!, listName: listName),
      ),
    );
    if (mounted) {
      _refreshItems();
    }
  }

  Future<void> _openQuickScanSubtractPage(String listName) async {
    await _ensureListExists();
    if (_currentListId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'เกิดข้อผิดพลาด: ไม่สามารถสร้างหรือหารายการปัจจุบันได้',
          ),
        ),
      );
      return;
    }
    // เรียกหน้าสแกนลบ
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            QuickScanSubtractPage(listId: _currentListId!, listName: listName),
      ),
    );
    if (mounted) {
      _refreshItems();
    }
  }

  Future<void> _refreshItems() async {
    if (!mounted) return;
    if (_currentListId == null) {
      setState(() {
        _items = [];
        _promotionGroups = [];
        _isLoading = false;
      });
      _updateTotals();
      return;
    }
    setState(() => _isLoading = true);

    for (var controller in _quantityControllers) {
      controller.dispose();
    }
    _quantityControllers.clear();
    final dataBundle = await _viewModel.loadListData(listId: _currentListId!);
    final List<Map<String, dynamic>> data =
        dataBundle['items'] as List<Map<String, dynamic>>;
    final List<Map<String, dynamic>> groupsData =
        dataBundle['groups'] as List<Map<String, dynamic>>;

    if (!mounted) return;

    setState(() {
      _items = data;
      _promotionGroups = groupsData;
      for (var item in _items) {
        final controller = TextEditingController(
          text: item['quantity'].toString(),
        );
        controller.addListener(_updateTotals);
        _quantityControllers.add(controller);
      }
      _isLoading = false;
    });
    _updateTotals();
  }

  Future<void> _toggleCheckout(int itemId, bool isCheckedOut) async {
    await _viewModel.toggleCheckout(itemId: itemId, isCheckedOut: isCheckedOut);
    _refreshItems();
  }

  Future<void> _navigateToListPage() async {
    await _ensureListExists();
    if (_currentListId == null) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromotionListPage(
          listId: _currentListId!,
          listName: _listNameController.text,
          historyId: null,
        ),
      ),
    );

    if (result == true && mounted) {
      _refreshItems();
    }
  }

  Future<dynamic> _showNormalForm(
    //เรียกเปิดหน้าฟอร์ม add items
    BuildContext context, {
    Map<String, dynamic>? initialData,
    String? initialBarcode,
    Map<String, dynamic>? editItem,
    bool isEditing = false,
  }) async {
    setState(() {
      _isTitleManuallyEdited = true;
    });

    final titleText = _listNameController.text.trim();
    if (titleText.isEmpty) {
      _setDefaultListTitle(force: true);
    }
    await _ensureListExists();

    return await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddItemPage(
        titleId: _currentListId!,
        initialData: initialData,
        initialBarcode: initialBarcode,
        editItem: editItem,
        isEditing: isEditing,
      ),
    );
  }

  Future<void> _navigateToPromoEditor(Map<String, dynamic> item) async {
    await _ensureListExists();
    if (_currentListId == null) return;

    final String? groupId = item['promo_group_id'];
    final String? groupName = item['promo_group_name'];
    final String? groupType = item['promo_type'];
    // ignore: unused_local_variable
    final int? itemIdToEdit = item['item_id'];

    if (groupId == null || itemIdToEdit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เกิดข้อผิดพลาด: ไม่พบรหัสกลุ่มโปรโมชันของสินค้านี้'),
        ),
      );
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromotionGroupEditorPage(
          listId: _currentListId!,
          listName: _listNameController.text,
          isEditing: true,
          editGroupId: groupId,
          editGroupName: groupName,
          editGroupType: groupType,
          itemIdToAutoEdit: itemIdToEdit,
        ),
      ),
    );

    if (result == true && mounted) {
      _refreshItems();
    }
  }

  void _clearAndResetList() async {
    if (!mounted) return;
    await _activeListPrefs.setActiveTitleId(null);
    _currentListId = null;
    _listNameController.clear();
    for (var controller in _quantityControllers) {
      controller.dispose();
    }
    _quantityControllers.clear();
    final clearedState = _viewModel.clearedListState();
    setState(() {
      _items = clearedState['items'] as List<Map<String, dynamic>>;
      _isLoading = clearedState['isLoading'] as bool;
      _promoItemDetails =
          clearedState['promoItemDetails'] as List<Map<String, dynamic>>;
    });

    _setDefaultListTitle(force: true);
    _updateTotals();
  }

  void _saveList() async {
    if (!_viewModel.canSaveList(_currentListId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเพิ่มสินค้าอย่างน้อย 1 รายการ')),
      );
      return;
    }

    final resolvedTitle = await _viewModel.resolveFinalTitle(
      currentTitle: _listNameController.text,
      onDuplicateTitle: (title) => DuplicateTitleHandler.handle(
        context,
        title,
        _viewModel.findNextAvailableTitle,
      ),
    );
    if (resolvedTitle == null) return;
    final finalTitle = resolvedTitle;
    _listNameController.text = finalTitle;

    try {
      await _viewModel.persistHistorySnapshot(
        titleId: _currentListId!,
        titleText: finalTitle,
        totalBefore: _totalBefore,
        totalDiscount: _totalDiscount,
        promoItemDetails: _promoItemDetails,
      );

      widget.tabController.animateTo(1);
      _clearAndResetList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
      }
    }
  }

  Future<void> _fetchLocationAndSetTitle() async {
    //จัดการรับชื่อสถานที่
    setState(() {
      _isTitleManuallyEdited = true;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('กำลังค้นหาตําแหน่ง'),
        duration: Duration(seconds: 15),
      ),
    );

    try {
      if (!AppConfig.hasGooglePlacesApiKey) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ยังไม่ได้ตั้งค่า GOOGLE_PLACES_API_KEY'),
          ),
        );
        return;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('กรุณาเปิดบริการตำแหน่ง(GPS)')),
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ไม่สามารถเข้าถึงตำแหน่งได้')),
          );
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final List<Place> nearbyPlaces = await _placesService.findNearbyPlaces(
        lat: position.latitude,
        lon: position.longitude,
        radius: 500,
        apiKey: AppConfig.googlePlacesApiKey,
      );

      print('Found ${nearbyPlaces.length} places from Google Places API.');
      for (var place in nearbyPlaces) {
        print('- ${place.name}');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (nearbyPlaces.isNotEmpty) {
        final selectedPlace = await showDialog<Place>(
          context: context,
          builder: (context) => PlaceSelectionDialog(places: nearbyPlaces),
        );

        if (selectedPlace != null) {
          setState(() {
            _listNameController.text = selectedPlace.name;
          });
        }
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('พบตําแหน่ง')));

        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );

        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final locationName = [
            place.name,
            place.subLocality,
            place.locality,
          ].where((s) => s != null && s.isNotEmpty).join(' ');

          //print('ชื่อสถานที่: ${place.name}');
          print('ตำบล: ${place.subLocality}');

          setState(() {
            _listNameController.text = locationName.isNotEmpty
                ? locationName
                : "ไม่ระบุตําแหน่ง";
          });
        }
      }
    } catch (e) {
      print('Error from Google Places API: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
    }
  }

  Widget _buildItemCard(Map<String, dynamic> item, int index) {
    final controller = _quantityControllers[index];
    final int quantity = int.tryParse(controller.text) ?? 0;
    final double price = (item['price'] as num?)?.toDouble() ?? 0.0;
    //final double originalItemTotal = price * quantity;//ราคาหลังรายการ
    final double originalItemTotal = price;
    final bool hasPromo = item['promotion'] == 1;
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
    final bool isCheckedOut = (item['is_checked_out'] as int?) == 1;

    return ExpansionTile(
      backgroundColor: isCheckedOut
          ? Colors.grey[100]
          : null, //กด check out สินค้า = disable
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
            backgroundColor: isCheckedOut
                ? Colors.grey[300]
                : const Color(0xFFBEE1FF),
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
                  item['name'],
                  style: GoogleFonts.kanit(
                    fontSize: 17,
                    decoration: isCheckedOut
                        ? TextDecoration.lineThrough
                        : null,
                    color: isCheckedOut ? Colors.grey[700] : Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (hasPromo)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      //ข้อความโปรโมชันกลุ่ม
                      '$promoLabel ($promo_group_name)',
                      style: GoogleFonts.kanit(
                        fontSize: 13,
                        color: isCheckedOut ? Colors.grey[600] : const Color.fromRGBO(140,82,255,1),
                        decoration: isCheckedOut
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            originalItemTotal.toStringAsFixed(2),
            style: GoogleFonts.kanit(
              fontSize: 16,
              color: isCheckedOut ? Colors.grey[700] : Colors.black87,
              decoration: isCheckedOut ? TextDecoration.lineThrough : null,
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
      trailing: isCheckedOut
          ? const SizedBox.shrink()
          : PopupMenuButton<String>(
              icon: Icon(Icons.more_vert),
              onSelected: (value) async {
                if (value == 'edit') {
                  final bool isPromo = item['promotion'] == 1;
                  // ignore: unused_local_variable
                  dynamic result;

                  if (isPromo) {
                    _navigateToPromoEditor(item);
                  } else {
                    // ถ้าเป็นสินค้าปกติ ให้ไปที่หน้าแก้ไขปกติ
                    final result = await _showNormalForm(
                      context,
                      editItem: item,
                      isEditing: true,
                    );
                    if (result == true) _refreshItems();
                  }
                } else if (value == 'delete') {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFFE6E6FA),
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
                        'คุณต้องการลบ "${item['name']}"?',
                        style: GoogleFonts.kanit(fontSize: 16),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(
                            'ยกเลิก',
                            style: GoogleFonts.kanit(
                              fontSize: 18,
                              //fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: Text(
                            'ลบ',
                            style: GoogleFonts.kanit(
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await _viewModel.deleteItem(itemId: itemId);
                    _refreshItems();
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('แก้ไขสินค้า')),
                const PopupMenuItem(value: 'delete', child: Text('ลบสินค้า')),
              ],
            ),
      children: [
        if (hasPromo)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: (item['promo_group_id'] != null)
                  ? _viewModel.getPromoGroupItems(
                      promoGroupId: item['promo_group_id'],
                      excludeItemId: itemId,
                    )
                  : Future.value([]),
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
                    '(สินค้าบาร์โค้ดเดียวกัน)',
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
                            TextSpan(text: '    มีสินค้าร่วมกันดังนี้:'),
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
                                '      - ${freeItem['name']}',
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
    super.build(context);
    int totalItemCount = _items.fold(0, (previousValue, item) {
      final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
      return previousValue + quantity;
    });

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text("Title :", style: GoogleFonts.kanit(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _listNameController,
                    onTap: () {
                      setState(() {
                        _isTitleManuallyEdited = true;
                      });
                    },
                    decoration: const InputDecoration(
                      hintText: "ตั้งชื่อรายการสินค้า",
                      hintStyle: TextStyle(
                        color: Color.fromARGB(255, 131, 130, 130),
                      ),
                      isDense: true,
                    ),
                    style: GoogleFonts.kanit(fontSize: 16),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.location_pin, color: Colors.black87),
                  onPressed: _fetchLocationAndSetTitle,
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'การเพิ่มสินค้าในรายการ',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.kanit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              'กดปุ่ม [+] เลือกประเภทสินค้าที่ต้องการเพิ่ม',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.kanit(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                            /*Text(
                            '2. กดปุ่มสแกนบาร์โค้ด',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.kanit(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),*/
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          bottom: 80,
                          top: 10,
                          left: 8,
                          right: 8,
                        ),
                        itemCount: _items.length,
                        itemBuilder: (context, index) =>
                            _buildItemCard(_items[index], index),
                      ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      FloatingActionButton(
                        heroTag: 'scan_minus',
                        onPressed: () => _openQuickScanSubtractPage(
                          _listNameController.text,
                        ),
                        backgroundColor: const Color(0xFF2A1EAA),
                        foregroundColor: Colors.white,
                        mini: true, // ทำให้เป็นปุ่มเล็ก
                        child: Image.asset(
                          'assets/images/scan_minus.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      FloatingActionButton(
                        heroTag: 'scan_add',
                        onPressed: () =>
                            _openQuickScanAddPage(_listNameController.text),
                        backgroundColor: const Color(0xFF2A1EAA),
                        foregroundColor: Colors.white,
                        mini: true, // ทำให้เป็นปุ่มเล็ก
                        child: Image.asset(
                          'assets/images/scan_add.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SpeedDial(
                        heroTag: 'add_button_speed_dial',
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
                            label: "เพิ่มสินค้าใหม่",
                            labelStyle: GoogleFonts.kanit(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF65558F),
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: const Color(0xFF65558F),
                            foregroundColor: Colors.white,
                            onTap: () async {
                              final result = await _showNormalForm(context);
                              if (result == true) {
                                _refreshItems();
                              }
                            },
                          ),
                          SpeedDialChild(
                            child: const Icon(Icons.discount),
                            label: "โปรโมชัน",
                            labelStyle: GoogleFonts.kanit(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF65558F),
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: const Color(0xFF65558F),
                            foregroundColor: Colors.white,
                            onTap: _navigateToListPage,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PromotionSummaryCard(
            totalItemCount: totalItemCount,
            totalBeforeDiscount: _totalBefore,
            totalDiscount: _totalDiscount,
            promoItemDetails: _promoItemDetails,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            color: const Color(0xFF65558F),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ยอดสุทธิ : ${_total.toStringAsFixed(2)} บาท',
                  style: GoogleFonts.kanit(
                    fontSize: 19,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _items.isEmpty ? null : _saveList,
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
