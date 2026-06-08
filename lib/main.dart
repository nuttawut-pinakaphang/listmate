import 'package:flutter/material.dart';
import 'package:listmate/theme/listmate_palette.dart';
import 'package:listmate/views/main_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:listmate/views/user_guide.dart';
import 'package:listmate/views/history_page.dart';

//ส่วนที่เพิ่มเข้ามาใหม่
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // --- ส่วนการตั้งค่า Database Factory  ---
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // หมายเหตุ: สำหรับ Android/iOS (Emulator) ระบบจะใช้ factory มาตรฐานโดยอัตโนมัติ

  await initializeDateFormatting('th_TH', null);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'ListMate',
      debugShowCheckedModeBanner: false,
      home: Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  late TabController _tabController;
  late final ValueNotifier<int> _historyRefreshTick;
  late final ValueNotifier<int?> _loadFromHistoryNotifier;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _historyRefreshTick = ValueNotifier<int>(0);
    _loadFromHistoryNotifier = ValueNotifier<int?>(null);
  }

  @override
  void dispose() {
    _historyRefreshTick.dispose();
    _loadFromHistoryNotifier.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        backgroundColor: ListmatePalette.primary,
        centerTitle: true,
        title: Text(
          'ListMate',
          style: GoogleFonts.kanit(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          //userguide
          IconButton(
            icon: const Icon(
              Icons.help_outline,
              color: Colors.white,
            ), // 1. กำหนด icon ที่นี่
            onPressed: () {
              // 2. กำหนดสิ่งที่จะทำเมื่อกดปุ่ม
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserGuide(),
                ), // ไปยังหน้า UserGuide
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFD8B4FE),
          labelStyle: GoogleFonts.kanit(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.kanit(
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          tabs: [
            Tab(
              icon: Image.asset(
                'assets/images/scanner.png',
                width: 24,
                height: 24,
              ),
              text: 'Scan to Add',
            ),
            const Tab(icon: Icon(Icons.history, size: 28), text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        //
        controller: _tabController,
        children: [
          MainPage(
            tabController: _tabController,
            onHistoryDataChanged: () => _historyRefreshTick.value++,
            loadFromHistoryNotifier: _loadFromHistoryNotifier,
          ),
          HistoryPage(
            historyRefreshTick: _historyRefreshTick,
            onLoadToMain: (historyId) {
              _loadFromHistoryNotifier.value = historyId;
              _tabController.animateTo(0);
            },
          ),
        ],
      ),
    );
  }
}
