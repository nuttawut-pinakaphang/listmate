import 'package:flutter/material.dart';
import 'package:listmate/theme/listmate_palette.dart';
import 'package:google_fonts/google_fonts.dart';

class PromotionSummaryCard extends StatelessWidget {
  final int totalItemCount;
  final double totalBeforeDiscount; //ทั้งหมดก่อนลด
  final double totalDiscount; //ส่วนลดทั้งหมด
  final List<Map<String, dynamic>> promoItemDetails;

  const PromotionSummaryCard({
    super.key,
    required this.totalItemCount,
    required this.totalBeforeDiscount,
    required this.totalDiscount,
    required this.promoItemDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: ListmatePalette.surfaceHighlight,
        borderRadius: BorderRadius.circular(0),
        border: Border.all(color: ListmatePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'รวมสินค้า: $totalItemCount ชิ้น',
                style: GoogleFonts.kanit(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF333333),
                ),
              ),
              Text(
                'ราคา: ${totalBeforeDiscount.toStringAsFixed(2)}',
                style: GoogleFonts.kanit(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF333333),
                ),
              ),
            ],
          ),

          const Divider(height: 24, thickness: 1),
          Text(
            'ส่วนลดโปรโมชัน :',
            style: GoogleFonts.kanit(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: const Color.fromARGB(255, 0, 0, 0),
            ),
          ),
          const SizedBox(height: 8),
          ...promoItemDetails.map((detail) {
            final name = detail['name'] ?? 'N/A';
            final discount = (detail['discount'] as num?)?.toDouble() ?? 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '     $name',
                      style: GoogleFonts.kanit(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '-${discount.toStringAsFixed(2)}',
                    style: GoogleFonts.kanit(fontSize: 14, color: Colors.red),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
