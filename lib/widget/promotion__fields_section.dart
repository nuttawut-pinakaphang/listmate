import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PromotionFieldsSection extends StatelessWidget {
  final int? promoId;
  final TextEditingController discountController;
  final TextEditingController conditionController;
  final TextEditingController maxCapController;
  final TextEditingController buyController;
  final TextEditingController freeController;
  final TextEditingController stepUpController;
  final String? discountUnitValue;
  final String? conditionUnitValue;
  final ValueChanged<String?>? onDiscountUnitChanged;
  final ValueChanged<String?>? onConditionUnitChanged;

  final VoidCallback? onMicPressed;
  final bool isListening;

  const PromotionFieldsSection({
    super.key,
    required this.promoId,
    required this.discountController,
    required this.conditionController,
    required this.maxCapController,
    required this.buyController,
    required this.freeController,
    required this.stepUpController,
    this.discountUnitValue,
    this.conditionUnitValue,
    this.onDiscountUnitChanged,
    this.onConditionUnitChanged,
    this.onMicPressed,
    this.isListening = false,
  });

  bool get _isDiscountPrice => promoId == 102; //ลดราคาจากราคาตามป้าย
  bool get _isDiscountPercent => promoId == 103; //ลดราคาเป็นเปอร์เซ็นต์
  bool get _isDiscountAmount => promoId == 104; //ลดราคาเป็นจำนวนเงิน
  bool get _isDiscountWhenThresholdMet => promoId == 105; //ลดราคาสินค้าเมื่อซื้อครบเงื่อนไข
  bool get _isPriceTagWhenThresholdMet => promoId == 106; //ลดตามป้ายเมื่อซื้อครบเงื่อนไข
  bool get _isBuyGetFree => promoId == 201; //ซื้อแถม
  bool get _isBundleDiscount => promoId == 202; //ซื้อคู่ถูกกว่า
  bool get _isMultiBundleDiscount => promoId == 203; //ราคาพิเศษเมื่อซื้อหลายชิ้น
  bool get _isSpecialSetPrice => promoId == 204; //ราคาพิเศษเมื่อเป็นเซต Demo
  bool get _isNextItemSpecialPrice => promoId == 205; //ชิ้นถัดไปในราคาพิเศษ
  bool get _isTradeInSpecialPrice => promoId == 301; //สิทธิ์แลกซื้อสินค้าในราคาพิเศษ
  bool get _isTradeInFreeNoCondition => promoId == 302; //แลกซื้อฟรีแบบไม่มีเงื่อนไข
  bool get _isTradeInFreeWhenThreshold => promoId == 303; //แลกซื้อฟรีเมื่อซื้อครบเงื่อนไข
  bool get _isMemberSpecial => promoId == 401; //ราคาพิเศษสำหรับสมาชิก
  bool get _isMemberDiscount => promoId == 402; //ลดราคาสินค้าสำหรับสมาชิก
  bool get _isGroupAmountDiscount => promoId == 501; //ลดราคาเป็นจำนวนเงิน
  bool get _isGroupPercentDiscount => promoId == 502; //ลดราคาเป็นเปอร์เซ็นต์
  bool get _isGroupAmountDiscountWhenThresholdMet => promoId == 503; //ลดราคาเป็นจำนวนเงินเมื่อซื้อครบเงื่อนไข
  bool get _isGroupPercentDiscountWhenThresholdMet => promoId == 504; //ลดราคาเป็นเปอร์เซ็นต์เมื่อซื้อครบเงื่อนไข
  bool get _shouldHideMicForPromo => promoId == 101 || promoId == 200;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_shouldShowDiscount()) _discountFields(),
        if (_isBuyGetFree) _pairFields(),
        if (_isNextItemSpecialPrice) _stepUpPriceFields(),

        if (!_shouldHideMicForPromo) ...[
          const SizedBox(height: 12),
          _bottomSection(),
        ],
      ],
    );
  }

  // เช็คว่าต้องแสดงช่องกรอก "ส่วนลด" หรือไม่
  bool _shouldShowDiscount() {
    return _isDiscountPrice ||
        _isDiscountPercent ||
        _isDiscountAmount ||
        _isDiscountWhenThresholdMet ||
        _isPriceTagWhenThresholdMet ||
        _isBundleDiscount ||
        _isSpecialSetPrice ||
        _isTradeInSpecialPrice ||
        _isMemberSpecial ||
        _isMemberDiscount ||
        _isGroupAmountDiscount ||
        _isGroupPercentDiscount ||
        _isGroupAmountDiscountWhenThresholdMet ||
        _isGroupPercentDiscountWhenThresholdMet ||
        _isMultiBundleDiscount ||
        _isTradeInFreeNoCondition ||
        _isTradeInFreeWhenThreshold ||
        _isNextItemSpecialPrice;
  }

  Widget _discountFields() {
    // ลดราคาเป็นเปอร์เซ็นต์ (ล็อกหน่วยเป็น %)
    if (_isDiscountPercent) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: _numberField(
              controller: discountController,
              label: "ลดราคา",
            ),
          ),
          const SizedBox(width: 8),
          _suffixBox("%"),
        ],
      );
    }

    // ลดราคาเป็นจำนวนเงิน (ล็อกหน่วยเป็น บาท)
    if (_isDiscountAmount) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: _numberField(
              controller: discountController,
              label: "ลดราคา",
            ),
          ),
          const SizedBox(width: 8),
          _suffixBox("บาท"),
        ],
      );
    }

    // แบบมี (% / บาท) ที่ยังให้เลือกเอง
    if (_isGroupAmountDiscountWhenThresholdMet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: discountController,
                  label: "ลดราคา",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "เมื่อซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
        ],
      );
    }

    if (_isMemberDiscount) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: discountController,
                  label: "สมาชิคลดราคา",
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dropdownPercentAndBath(
                  value: discountUnitValue,
                  onChanged: onDiscountUnitChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text("ไม่ต้องระบุหากไม่จำกัดจำนวน"),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "จำนวน",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("ชิ้น"),
            ],
          ),
        ],
      );
    }

    //หน่วยเป็นบาท ชิ้น
    if (_isTradeInSpecialPrice || _isMemberSpecial) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ราคา",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
          const SizedBox(height: 12),
          const Text("ไม่ต้องระบุหากไม่จำกัดจำนวน"),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "จำนวน",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("ชิ้น"),
            ],
          ),
        ],
      );
    } else if (_isDiscountPrice || _isSpecialSetPrice || _isBundleDiscount) {
      return Row(
        children: [
          Expanded(
            child: _numberField(controller: discountController, label: "ราคา"),
          ),
          const SizedBox(width: 8),
          _suffixBox("บาท"),
        ],
      );
    }

    //ลดราคาเมื่อซื้อครบจำนวน(ชิ้น และ ราคา)
    if (_isDiscountWhenThresholdMet ||
        _isPriceTagWhenThresholdMet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: _isPriceTagWhenThresholdMet ? "ลดเหลือ" : "ลดราคา",
                ),
              ),
              if (_isPriceTagWhenThresholdMet || _isGroupAmountDiscount) ...[
                const SizedBox(width: 8),
                _suffixBox("บาท"),
              ] else ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _dropdownPercentAndBath(
                    value: discountUnitValue,
                    onChanged: onDiscountUnitChanged,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "เมื่อซื้อครบ",
                ),
              ),
              if (_isPriceTagWhenThresholdMet) ...[
                const SizedBox(width: 8),
                _suffixBox("ชิ้น"),
              ] else ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _dropdownChinAndBath(
                    value: conditionUnitValue,
                    onChanged: onConditionUnitChanged,
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    if (_isGroupAmountDiscount) {
      return Row(
        children: [
          Expanded(
            child: _numberField(
              controller: discountController,
              label: "ลดราคา",
            ),
          ),
          const SizedBox(width: 8),
          _suffixBox("บาท"),
        ],
      );
    }

    if (_isGroupPercentDiscount) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ลดราคา",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("%"),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: maxCapController,
                  label: "ลดสูงสุด",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
        ],
      );
    }

    if (_isGroupPercentDiscountWhenThresholdMet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ลดราคา",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("%"),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "เมื่อซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "ลดสูงสุด",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
        ],
      );
    }

    if (_isMultiBundleDiscount) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: discountController,
                  label: "ราคา",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "เมื่อซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dropdownChinAndBath(
                  value: conditionUnitValue,
                  onChanged: onConditionUnitChanged,
                ),
              ),
            ],
          ),
        ],
      );
    }

    //แลกซื้อฟรีเมื่อซื้อครบจำนวนและราคา

    if (_isTradeInFreeNoCondition) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          const Text("ไม่ต้องระบุหากไม่จำกัดจำนวน"),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "รับฟรีจำนวน",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("ชิ้น"),
            ],
          ),
        ],
      );
    } else if (_isTradeInFreeWhenThreshold) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const SizedBox(height: 10),
          const Text("ไม่ต้องระบุหากไม่จำกัดจำนวน"),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "รับฟรีจำนวน",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("ชิ้น"),
            ],
          ),

          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "เมื่อซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dropdownChinAndBath(
                  value: conditionUnitValue,
                  onChanged: onConditionUnitChanged,
                ),
              ),
            ],
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _pairFields() {
    return Row(
      children: [
        Expanded(
          child: _numberField(controller: buyController, label: "ซื้อ"),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _numberField(controller: freeController, label: "แถม"),
        ),
      ],
    );
  }

  Widget _stepUpPriceFields() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: _numberField(controller: stepUpController, label: "ชิ้นที่"),
        ),
        const SizedBox(width: 8),

        Expanded(
          flex: 2,
          child: _numberField(controller: discountController, label: "ในราคา"),
        ),
        const SizedBox(width: 8),
        _suffixBox("บาท"),
      ],
    );
  }

  Widget _bottomSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 3, child: _speechHint()),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              ElevatedButton(
                onPressed: onMicPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isListening
                      ? const Color.fromARGB(255, 150, 150, 150)
                      : Colors.red,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(20),
                ),
                child: Icon(isListening ? Icons.stop : Icons.mic, size: 30),
              ),
              if (isListening)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'กำลังฟัง...',
                    style: GoogleFonts.kanit(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  // Dropdown % และ บาท
  Widget _dropdownPercentAndBath({
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: const InputDecoration(
        labelText: 'เลือก',
        border: OutlineInputBorder(),
      ),
      items: [
        '%',
        'บาท',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
    );
  }

  // Dropdown ชิ้น และ บาท
  Widget _dropdownChinAndBath({
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: const InputDecoration(
        labelText: 'เลือก',
        border: OutlineInputBorder(),
      ),
      items: [
        'ชิ้น',
        'บาท',
      ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
    );
  }

  Widget _suffixBox(String text) {
    return Container(
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(vertical: 16),
      width: 100,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(4),
      ),

      child: Text(text, textAlign: TextAlign.center),
    );
  }

  Widget _speechHint() {
    String hintText = 'พูดตัวเลขตามลำดับฟิลด์ที่แสดง';
    if (_isBuyGetFree) {
      hintText = 'เช่น ซื้อ 1 แถม 1';
    } else if (_isNextItemSpecialPrice) {
      hintText = 'เช่น ชิ้นที่ 2 ราคา 50 บาท';
    } else if (_isDiscountWhenThresholdMet ||
        _isPriceTagWhenThresholdMet ||
        _isMultiBundleDiscount ||
        _isTradeInSpecialPrice ||
        _isTradeInFreeWhenThreshold ||
        _isGroupAmountDiscountWhenThresholdMet ||
        _isGroupPercentDiscountWhenThresholdMet) {
      hintText = 'เช่น ลด 20 บาท เมื่อซื้อครบ 500 บาท';
    } else if (_isDiscountPercent || _isGroupPercentDiscount) {
      hintText = 'เช่น ลด 10 เปอร์เซ็นต์';
    } else if (_isDiscountPrice) {
      hintText = '1. ลดเหลือ + ราคา\n2. ราคา';
    } else if (_isDiscountAmount ||
        _isBundleDiscount ||
        _isSpecialSetPrice ||
        _isMemberSpecial ||
        _isMemberDiscount ||
        _isGroupAmountDiscount ||
        _isTradeInFreeNoCondition) {
      hintText = 'เช่น ลด 20 บาท';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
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
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(
              text: hintText,
              style: GoogleFonts.kanit(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
