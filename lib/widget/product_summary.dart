import 'package:flutter/material.dart';
import 'package:listmate/theme/listmate_palette.dart';
import 'package:google_fonts/google_fonts.dart';

class PromotionSummaryCard extends StatelessWidget {
  final int totalItemCount;
  final double totalBeforeDiscount;
  final double totalDiscount;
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
    final hasPromo = promoItemDetails.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: ListmatePalette.surfaceMuted,
        border: Border(
          top: BorderSide(color: ListmatePalette.border),
          bottom: BorderSide(color: ListmatePalette.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'รวมสินค้า $totalItemCount ชิ้น',
                style: GoogleFonts.kanit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF333333),
                ),
              ),
              Text(
                'ราคา ${totalBeforeDiscount.toStringAsFixed(2)} บาท',
                style: GoogleFonts.kanit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF333333),
                ),
              ),
            ],
          ),
          if (hasPromo) ...[
            const Divider(height: 24, thickness: 1, color: ListmatePalette.borderStrong),
            Text(
              'ส่วนลดโปรโมชัน',
              style: GoogleFonts.kanit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ListmatePalette.accent,
              ),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 100),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: () {
                    final Map<String, List<Map<String, dynamic>>> grouped = {};
                    for (final detail in promoItemDetails) {
                      final displayName = (detail['display_name'] as String?)?.trim() ?? '';
                      final promotionName = (detail['promotion_name'] as String?)?.trim() ?? '';
                      final key = '$displayName|$promotionName';
                      grouped.putIfAbsent(key, () => []).add(detail);
                    }
                    return grouped.entries.map((entry) {
                      final items = entry.value;
                      final displayName = (items.first['display_name'] as String?)?.trim() ?? '';
                      final promotionName = (items.first['promotion_name'] as String?)?.trim() ?? '';
                      final promoLabel = displayName.isNotEmpty && promotionName.isNotEmpty
                          ? '$displayName ($promotionName)'
                          : displayName.isNotEmpty ? displayName : promotionName;
                      final showInHeader = items.isNotEmpty && items.first['show_in_header'] == true;
                      final headerDiscount = showInHeader
                          ? items.fold<double>(0.0, (sum, d) => sum + ((d['discount'] as num?)?.toDouble() ?? 0.0))
                          : 0.0;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (promoLabel.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 2),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.discount_outlined,
                                        size: 13,
                                        color: ListmatePalette.accent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        promoLabel,
                                        style: GoogleFonts.kanit(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: ListmatePalette.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (showInHeader && headerDiscount > 0)
                                    Text(
                                      '-${headerDiscount.toStringAsFixed(2)}',
                                      style: GoogleFonts.kanit(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFE05A7A),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          if (!showInHeader)
                            ...items.map((detail) {
                              final name = detail['name'] ?? 'N/A';
                              final discount = (detail['discount'] as num?)?.toDouble() ?? 0.0;
                              final noBullet = detail['no_bullet'] == true;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 2, left: 16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          if (!noBullet) ...[
                                            Text(
                                              '-',
                                              style: GoogleFonts.kanit(
                                                fontSize: 13,
                                                color: const Color(0xFF555555),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Expanded(
                                            child: Text(
                                              name,
                                              style: GoogleFonts.kanit(
                                                fontSize: 13,
                                                color: const Color(0xFF555555),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (discount > 0)
                                      Text(
                                        '-${discount.toStringAsFixed(2)}',
                                        style: GoogleFonts.kanit(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFFE05A7A),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      );
                    }).toList();
                  }(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
