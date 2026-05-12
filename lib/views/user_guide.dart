import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:photo_view/photo_view.dart';
import 'package:listmate/theme/listmate_palette.dart';

class UserGuide extends StatefulWidget {
  const UserGuide({super.key});

  @override
  State<UserGuide> createState() => _UserGuideState();
}

class _UserGuideState extends State<UserGuide> {
  bool _isProductExpanded = false;
  bool _isHistoryExpanded = false;
  bool _isExampleExpanded = false;
  bool _isInfoExpanded = false;

  Widget _buildExpandableSection({
    required String title,
    required bool isExpanded,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(
                  isExpanded
                      ? Icons.remove_circle_outline
                      : Icons.add_circle_outline,
                ),
                onPressed: onTap,
                color: Colors.black54,
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB39DDB),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    title,
                    style: GoogleFonts.kanit(
                      color: Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Visibility(
            visible: isExpanded,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 8, 8),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoomableImage(
    String imagePath, {
    double? width,
    double? height,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => Scaffold(
                  backgroundColor: Colors.black,
                  appBar: AppBar(
                    backgroundColor: Colors.black,
                    iconTheme: const IconThemeData(color: Colors.white),
                  ),
                  body: PhotoView(
                    imageProvider: AssetImage(imagePath),
                    minScale: PhotoViewComputedScale.contained * 0.8,
                    maxScale: PhotoViewComputedScale.covered * 2,
                    enableRotation: false,
                  ),
                ),
          ),
        );
      },
      child: SizedBox(
        width: width,
        height: height,
        child: Image.asset(imagePath),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF7FF),
      appBar: AppBar(
        title: Text(
          'คู่มือการใช้งาน',
          style: GoogleFonts.kanit(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: ListmatePalette.primary,
        centerTitle: true,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildExpandableSection(
                title: 'การเพิ่มสินค้า',
                isExpanded: _isProductExpanded,
                onTap: () {
                  setState(() {
                    _isProductExpanded = !_isProductExpanded;
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: GoogleFonts.kanit(fontSize: 16),
                        children: [
                          const TextSpan(
                            text:
                                '1.	Title (ชื่อรายการสินค้า) สามารถทำได้ดังนี้\n'
                                '   1.1	ชื่อรายการสินค้าอัตโนมัติ มีวันที่และเวลา\n'
                                '   1.2	ตั้งชื่อรายการสินค้าเองได้\n'
                                '   1.3	ใช้ชื่อสถานที่มาเป็นชื่อรายการสินค้าโดยกดไอคอนปักหมุด จากนั้นจะมีรายชื่อสถานที่ใกล้เคียงรอบตัวผู้ใช้ภายในรัศมี 500 เมตร\n ',
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u1.png',
                              ),
                            ),
                          ),

                          const TextSpan(
                            text:
                                '\n2.	เพิ่มสินค้าในรายการ\n'
                                '   2.1 กดที่ปุ่มบวก (+) จะแสดงปุ่มย่อยให้เลือก\n',
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u2_1.png',
                              ),
                            ),
                          ),
                          const TextSpan(
                            text:
                                '\n\n        2.1.1 เพิ่มสินค้าใหม่(สินค้าไม่มีโปรโมชัน)',
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u2_2.png',
                              ),
                            ),
                          ),

                          const TextSpan(
                            text: '\n\n        2.1.2 Promotion\n',
                          ),

                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u2_3.png',
                              ),
                            ),
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u2_4.png',
                              ),
                            ),
                          ),

                          const TextSpan(
                            text:
                                ' \n\n3.	การคำนวณราคาอัตโนมัติจากสินค้าที่เพิ่มเข้ามา\n',
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u3.png',
                              ),
                            ),
                          ),
                          const TextSpan(
                            text:
                                ' \n\n4.	การสแกนบาร์โค้ดเพิ่ม - ลดจํานวนสินค้า\n',
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u4_1.png',
                              ),
                            ),
                          ),
                          WidgetSpan(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: _buildZoomableImage(
                                'assets/images/u4_2.png',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              _buildExpandableSection(
                title: 'หน้าประวัติ',
                isExpanded: _isHistoryExpanded,
                onTap: () {
                  setState(() {
                    _isHistoryExpanded = !_isHistoryExpanded;
                  });
                },
                child: Column(
                  children: [
                    Text(
                      'รวมรายการสินค้าที่ถูกบันทึกไว้ สามารถค้นหาชื่อรายการสินค้า หรือพูดชื่อรายการสินค้าด้วยเสียง และสามารถกดไปในรายการสินค้าเพื่อตรวจสอบ แก้ไขข้อมูล ค้นหาสินค้า ดังรูป',
                      style: GoogleFonts.kanit(fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    _buildZoomableImage('assets/images/u5.png'),

                    const SizedBox(height: 8),
                    _buildZoomableImage('assets/images/u6.png'),
                    const SizedBox(height: 12),
                  ],
                ),
              ),

              _buildExpandableSection(
                title: 'ตัวอย่างการใช้งาน',
                isExpanded: _isExampleExpanded,
                onTap: () {
                  setState(() {
                    _isExampleExpanded = !_isExampleExpanded;
                  });
                },
                child: Column(
                  children: [
                    Text(
                      'ตัวอย่างการใช้งานการคํานวณอัตโนมัติแบบสินค้าไม่มีโปรโมชัน และสินค้ามีโปรโมชัน 1แถม1 ดังรูป\n',
                      style: GoogleFonts.kanit(fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    _buildZoomableImage('assets/images/u7.png'),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
