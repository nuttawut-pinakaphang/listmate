import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:listmate/widget/place_selection_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:listmate/views/add_item_page.dart';
import 'package:listmate/widget/product_summary.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:listmate/services/google_places_service.dart';
import 'package:listmate/models/place.dart';
import 'package:listmate/view_models/main_view_model.dart';
import 'package:listmate/config/app_config.dart';
import 'package:listmate/widget/duplicate_title_handler.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:listmate/views/quick_scan_add_page.dart';
import 'package:listmate/views/quick_scan_subtract_page.dart';
import 'package:listmate/views/promotion_list_page.dart';
import 'package:listmate/services/active_list_prefs.dart';
import 'package:listmate/theme/listmate_palette.dart';

class MainPage extends StatefulWidget {
  final TabController tabController;
  final VoidCallback? onHistoryDataChanged;
  final ValueNotifier<int?>? loadFromHistoryNotifier;

  const MainPage({
    super.key,
    required this.tabController,
    this.onHistoryDataChanged,
    this.loadFromHistoryNotifier,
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
  List<Map<String, dynamic>> _promotions = [];
  double _total = 0.0;
  bool _isLoading = false;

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
    widget.loadFromHistoryNotifier?.addListener(_onLoadFromHistory);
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
      _promotions = [];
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

  void _onLoadFromHistory() async {
    final historyId = widget.loadFromHistoryNotifier?.value;
    if (historyId == null) return;
    widget.loadFromHistoryNotifier?.value = null;

    if (_currentListId != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: ListmatePalette.dialogSurface,
          title: Center(
            child: Text(
              'โหลดรายการ',
              style: GoogleFonts.kanit(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          content: Text(
            'มีรายการปัจจุบันอยู่แล้ว ต้องการโหลดรายการนี้แทนที่หรือไม่?\nรายการเดิมจะยังคงอยู่ในประวัติ',
            style: GoogleFonts.kanit(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('ยกเลิก', style: GoogleFonts.kanit(fontSize: 18)),
            ),
            TextButton(
              style: ElevatedButton.styleFrom(backgroundColor: ListmatePalette.primary),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('โหลด', style: GoogleFonts.kanit(fontSize: 18, color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      _pendingHistorySyncTimer?.cancel();
      await _viewModel.syncPendingHistorySnapshot(
        titleId: _currentListId!,
        titleText: _listNameController.text,
        totalBefore: _totalBefore,
        totalDiscount: _totalDiscount,
        promoItemDetails: _promoItemDetails,
      );
      await _viewModel.finalizePendingHistory(_currentListId!);
      await _activeListPrefs.setActiveTitleId(null);
      setState(() {
        _currentListId = null;
      });
    }

    final result = await _viewModel.loadHistoryToActiveTitle(historyId);
    if (!mounted) return;
    final newTitleId = result['title_id'] as int;
    final newTitle = result['title'] as String;
    await _activeListPrefs.setActiveTitleId(newTitleId);
    setState(() {
      _currentListId = newTitleId;
      _isTitleManuallyEdited = true;
      _listNameController.text = newTitle;
    });
    await _refreshItems();
  }

  @override
  void dispose() {
    widget.loadFromHistoryNotifier?.removeListener(_onLoadFromHistory);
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
    _pendingHistorySyncTimer = Timer(const Duration(milliseconds: 500), () async {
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
      promotions: _promotions,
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

  Future<void> _openQuickScanAddPage(String listName) async {
    await _ensureListExists();
    if (!mounted) return;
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
    if (!mounted) return;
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
        _promotions = [];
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
    final List<Map<String, dynamic>> promotionsData =
        dataBundle['promotions'] as List<Map<String, dynamic>>;

    if (!mounted) return;

    setState(() {
      _items = [
        for (final row in data) Map<String, dynamic>.from(row),
      ];
      _promotions = [
        for (final row in promotionsData) Map<String, dynamic>.from(row),
      ];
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

  static const int _maxItemQuantity = 9999;

  Future<void> _adjustItemQuantity({
    required int itemId,
    required TextEditingController quantityController,
    required int delta,
  }) async {
    final current = int.tryParse(quantityController.text) ?? 0;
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

    final previousText = quantityController.text;
    quantityController.text = next.toString();

    _pendingHistorySyncTimer?.cancel();

    try {
      await _viewModel.updateItemQuantity(itemId: itemId, newQuantity: next);
      final idx = _items.indexWhere((m) => m['item_id'] == itemId);
      if (idx >= 0) {
        final updated = Map<String, dynamic>.from(_items[idx]);
        updated['quantity'] = next;
        _items = [
          for (var i = 0; i < _items.length; i++)
            i == idx ? updated : Map<String, dynamic>.from(_items[i]),
        ];
      }
      _schedulePendingHistorySync();
    } catch (e) {
      quantityController.text = previousText;
      if (mounted) {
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
  }

  Widget _buildQuantityStepper({
    required int itemId,
    required TextEditingController quantityController,
    required bool enabled,
  }) {
    final qty = int.tryParse(quantityController.text) ?? 0;
    return Container(
      decoration: BoxDecoration(
        color: enabled ? ListmatePalette.surfaceMuted : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(5),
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
            icon: const Icon(Icons.remove, size: 13),
            color: ListmatePalette.primary,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
            onPressed: !enabled || qty <= 1
                ? null
                : () => _adjustItemQuantity(
                      itemId: itemId,
                      quantityController: quantityController,
                      delta: -1,
                    ),
          ),
          SizedBox(
            width: 24,
            child: TextField(
              controller: quantityController,
              enabled: enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              style: GoogleFonts.kanit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: enabled ? ListmatePalette.primaryDark : Colors.grey.shade600,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
              onSubmitted: (value) {
                final parsed = int.tryParse(value);
                if (parsed == null || parsed < 1) {
                  quantityController.text = qty.toString();
                  return;
                }
                if (parsed > _maxItemQuantity) {
                  quantityController.text = _maxItemQuantity.toString();
                  return;
                }
                _adjustItemQuantity(
                  itemId: itemId,
                  quantityController: quantityController,
                  delta: parsed - qty,
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'เพิ่มจำนวน',
            icon: const Icon(Icons.add, size: 15),
            color: ListmatePalette.primary,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: !enabled || qty >= _maxItemQuantity
                ? null
                : () => _adjustItemQuantity(
                      itemId: itemId,
                      quantityController: quantityController,
                      delta: 1,
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToListPage() async {
    await _ensureListExists();
    if (_currentListId == null || !mounted) return;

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
    if (!mounted) return;

    return await showModalBottomSheet(
      context: this.context,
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
      if (!AppConfig.hasGoogleApiKey) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ยังไม่ได้ตั้งค่า GOOGLE_API_KEY'),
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
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final List<Place> nearbyPlaces = await _placesService.findNearbyPlaces(
        lat: position.latitude,
        lon: position.longitude,
        radius: 500,
        apiKey: AppConfig.googleApiKey,
      );

      debugPrint('Found ${nearbyPlaces.length} places from Google Places API.');
      for (var place in nearbyPlaces) {
        debugPrint('- ${place.name}');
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

          //debugPrint('ชื่อสถานที่: ${place.name}');
          debugPrint('ตำบล: ${place.subLocality}');

          setState(() {
            _listNameController.text = locationName.isNotEmpty
                ? locationName
                : "ไม่ระบุตําแหน่ง";
          });
        }
      }
    } catch (e) {
      debugPrint('Error from Google Places API: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
    }
  }

  Widget _buildItemCard(Map<String, dynamic> item, int index) {
    final controller = _quantityControllers[index];
    final int quantity = int.tryParse(controller.text) ?? 0;
    final double unitPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
    final double lineSubtotal = unitPrice * quantity;
    final bool hasPromo = item['promotion'] == 1;
    final int itemId = item['item_id'] as int;
    final String promotionName = item['promotion_name'] ?? 'โปรโมชัน';
    final String promotionDisplay =
        (item['promotion_display_name'] as String?)?.trim() ?? '';
    final String promoLabel =
        promotionDisplay.isNotEmpty
            ? promotionDisplay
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
                        //item['name'] as String,
                        (item['name'] as String).length > 15 ? '${(item['name'] as String).substring(0, 15)}...': item['name'] as String,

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
                              //'${promoLabel.length > 15 ? '${promoLabel.substring(0, 15)}...' : promoLabel} (${promotionName.length > 15 ? '${promotionName.substring(0, 15)}...' : promotionName})',
                              '$promoLabel ($promotionName)',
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
                            quantityController: controller,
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
                      icon: const Icon(Icons.more_vert, size: 22,color: ListmatePalette.primary),
                      onSelected: (value) async {
                    if (value == 'edit') {
                      final editItemPayload = Map<String, dynamic>.from(item);
                      final liveQty =
                          int.tryParse(controller.text) ??
                          ((item['quantity'] as num?)?.toInt() ?? 1);
                      editItemPayload['quantity'] = liveQty;
                      final result = await _showNormalForm(
                        context,
                        editItem: editItemPayload,
                        isEditing: true,
                      );
                      if (result == true) _refreshItems();
                    } else if (value == 'delete') {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          backgroundColor: ListmatePalette.dialogSurface,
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
                                style: GoogleFonts.kanit(fontSize: 18),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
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
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text('แก้ไขสินค้า', style: GoogleFonts.kanit()),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          const SizedBox(width: 8),
                          Text('ลบสินค้า', style: GoogleFonts.kanit(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ],
            ],
          ),
          ),
          children: const [],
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
    super.build(context);
    int totalItemCount = 0;
    for (var i = 0; i < _quantityControllers.length; i++) {
      totalItemCount += int.tryParse(_quantityControllers[i].text) ?? 0;
    }

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.playlist_add_check_rounded,
                      size: 18,
                      color: ListmatePalette.primary.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'ชื่อรายการ',
                      style: GoogleFonts.kanit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: ListmatePalette.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _listNameController,
                  textCapitalization: TextCapitalization.sentences,
                  onTap: () {
                    setState(() {
                      _isTitleManuallyEdited = true;
                    });
                  },
                  style: GoogleFonts.kanit(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1A1A1A),
                  ),
                  cursorColor: ListmatePalette.primary,
                  decoration: InputDecoration(
                    isDense: false,
                    filled: true,
                    fillColor: ListmatePalette.surfaceSoft,
                    hintText: 'ตั้งชื่อรายการสินค้า',
                    hintStyle: GoogleFonts.kanit(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF9E9E9E),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 14,
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 4),
                      child: Icon(
                        Icons.edit_note_rounded,
                        color: ListmatePalette.primary,
                        size: 26,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 48,
                    ),
                    suffixIcon: Material(
                      color: Colors.transparent,
                      child: IconButton(
                        tooltip: 'ใช้ชื่อจากตำแหน่ง',
                        style: IconButton.styleFrom(
                          foregroundColor: ListmatePalette.primary,
                          hoverColor: ListmatePalette.primary.withValues(
                            alpha: 0.08,
                          ),
                        ),
                        icon: const Icon(Icons.location_on_outlined, size: 24),
                        onPressed: _fetchLocationAndSetTitle,
                      ),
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
                  ),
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
                            Icon(Icons.add_shopping_cart_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 12),
                            Text(
                              'ยังไม่มีสินค้าในรายการ',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.kanit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'กดปุ่ม + เพื่อเพิ่มสินค้า',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.kanit(
                                fontSize: 14,
                                color: Colors.grey[400],
                              ),
                            ),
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
                        backgroundColor: ListmatePalette.primaryDark,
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
                        backgroundColor: ListmatePalette.primaryDark,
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
                            label: "เพิ่มสินค้าใหม่",
                            labelStyle: GoogleFonts.kanit(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: ListmatePalette.primary,
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: ListmatePalette.primary,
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
                              color: ListmatePalette.primary,
                            ),
                            labelBackgroundColor: Colors.white,
                            backgroundColor: ListmatePalette.primary,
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
            color: ListmatePalette.primary,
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
                    "เสร็จสิ้น",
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
