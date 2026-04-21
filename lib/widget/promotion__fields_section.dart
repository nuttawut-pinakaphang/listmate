import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PromotionFieldsSection extends StatelessWidget {
  final int? promoId;
  final TextEditingController discountController;
  final TextEditingController buyController;
  final TextEditingController freeController;
  final VoidCallback? onMicPressed;
  final bool isListening;

  const PromotionFieldsSection({
    super.key,
    required this.promoId,
    required this.discountController,
    required this.buyController,
    required this.freeController,
    this.onMicPressed,
    this.isListening = false,
  });

  bool get _isDiscountPrice => promoId == 102;
  bool get _isBuyFree => promoId == 201;

  @override
  Widget build(BuildContext context) {
    if (!_isDiscountPrice && !_isBuyFree) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          if (_isDiscountPrice) _discountFields(),
          if (_isBuyFree) _pairFields(),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 3, child: _speechHint()),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: Center(
                  child: ElevatedButton(
                    onPressed: onMicPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isListening
                          ? const Color.fromARGB(255, 150, 150, 150)
                          : Colors.red,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(18),
                    ),
                    child: Icon(isListening ? Icons.stop : Icons.mic, size: 28),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _discountFields() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: discountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'ลดเหลือ',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: InputDecorator(
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            child: Text('บาท', textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }

  Widget _pairFields() {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: buyController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'ซื้อ',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            controller: freeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'แถม',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _speechHint() {
    final String detail = _isDiscountPrice
        ? '1. ลดราคา + ราคา\n2. ลด + ราคา'
        : '1. ซื้อ + จำนวน + แถม + จำนวน\n2. จำนวน + แถม + จำนวน';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF322F35),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'รูปแบบการพูด\n',
              style: GoogleFonts.kanit(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: detail,
              style: GoogleFonts.kanit(
                color: Colors.white70,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
