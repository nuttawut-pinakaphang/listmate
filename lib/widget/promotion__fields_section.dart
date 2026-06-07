import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/theme/listmate_palette.dart';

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
  final bool showRequiredValidation;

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
    this.showRequiredValidation = false,
    this.onMicPressed,
    this.isListening = false,
  });

  bool get _isDiscount => promoId == 1001; //ลดราคา 
  bool get _isDiscountWhenQtyThreshold => promoId == 1002; //ลดราคาเมื่อซื้อครบเงื่อนไข
  bool get _isSpecialPrice => promoId == 2001; //ราคาพิเศษ
  bool get _isNextItemDiscount => promoId == 1004; //ชิ้นที่ถัดไปลดราคา
  bool get _isDiscountWhenSetComplete => promoId == 1005; //ลดราคาเมื่อซื้อครบเซต
  bool get _isNextItemSpecialPrice => promoId == 2002; //ชิ้นที่ถัดไปราคาพิเศษ
  bool get _isPriceTagWhenThresholdMet => promoId == 2003;
  bool get _isSpecialSetPrice => promoId == 2005; //ซื้อเป็นเซตราคาพิเศษ
  bool get _isBuyOneGetOne => promoId == 3001; //ซื้อ 1 แถม 1
  bool get _isBuyGetFree => promoId == 3002; //ซื้อครบจำนวนแถมสินค้า
  bool get _isBuyGetFreeAmount => promoId == 3003; //ซื้อครบมูลค่าแถมสินค้า
  bool get _isBillAmountDiscount => promoId == 4001; //ลดทั้งบิล (บาท)
  bool get _isBillPercentDiscount => promoId == 4002; //ลดทั้งบิล (%)
  bool get _isBillFlexibleWhenAmountThreshold => promoId == 4003; //ลดทั้งบิลเมื่อซื้อครบมูลค่า
  bool get _isBillFlexibleWhenQtyThreshold => promoId == 4004; //ลดทั้งบิลเมื่อซื้อครบจำนวน
  bool get _isSpendThresholdFreeGift => promoId == 3005;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_shouldShowDiscount()) _discountFields(),
        if (_isBuyGetFree) _pairFields(),
        if (_isNextItemDiscount) _stepUpDiscountFields(),
        if (_isNextItemSpecialPrice) _stepUpPriceFields(),

        if (!_isBuyOneGetOne && !_isSpendThresholdFreeGift && promoId != 3004) ...[
          const SizedBox(height: 12),
          _bottomSection(),
        ],
      ],
    );
  }

  // เช็คว่าต้องแสดงช่องกรอก "ส่วนลด" หรือไม่
  bool _shouldShowDiscount() {
    return _isSpecialPrice ||
        _isDiscount ||
        _isDiscountWhenSetComplete ||
        _isPriceTagWhenThresholdMet ||
        _isDiscountWhenQtyThreshold ||
        _isSpecialSetPrice ||
        _isBillAmountDiscount ||
        _isBillPercentDiscount ||
        _isBillFlexibleWhenAmountThreshold ||
        _isBillFlexibleWhenQtyThreshold ||
        _isBuyGetFreeAmount ||
        _isNextItemSpecialPrice ||
        _isSpendThresholdFreeGift;
  }

  Widget _discountFields() {
    if (_isDiscount || _isDiscountWhenSetComplete) {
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
          Expanded(
            child: _dropdownPercentAndBath(
              value: discountUnitValue,
              onChanged: onDiscountUnitChanged,
            ),
          ),
        ],
      );
    }

    if (_isSpecialPrice || _isSpecialSetPrice) {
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

    if (_isDiscountWhenQtyThreshold) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "ซื้อครบ",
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ลดราคา",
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
        ],
      );
    }

    if (_isPriceTagWhenThresholdMet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "ซื้อครบ",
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ลดเหลือ",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
        ],
      );
    }

    if (_isBillAmountDiscount) {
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

    if (_isBillPercentDiscount) {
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
                  required: false,
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("บาท"),
            ],
          ),
        ],
      );
    }

    if (_isBillFlexibleWhenAmountThreshold || _isBillFlexibleWhenQtyThreshold) {
      final isQtyThreshold = _isBillFlexibleWhenQtyThreshold;
      final isPercent = discountUnitValue == '%';
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "ซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox(isQtyThreshold ? "ชิ้น" : "บาท"),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "ลดราคา",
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
          if (isPercent) ...[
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
        ],
      );
    }

    if (_isBuyGetFreeAmount) {
      final isAmountThresholdPromo = promoId == 3003;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const SizedBox(height: 10),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "ซื้อครบ",
                ),
              ),
              const SizedBox(width: 8),
              if (isAmountThresholdPromo)
                _suffixBox("บาท")
              else
                Expanded(
                  child: _dropdownChinAndBath(
                    value: conditionUnitValue,
                    onChanged: onConditionUnitChanged,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: discountController,
                  label: "รับฟรีจำนวน",
                  required: false,
                ),
              ),
              const SizedBox(width: 8),
              _suffixBox("ชิ้น"),
            ],
          ),
        ],
      );
    }

    if (_isSpendThresholdFreeGift) {
      return Row(
        children: [
          Expanded(
            child: _numberField(controller: conditionController, label: "ซื้อครบ"),
          ),
          const SizedBox(width: 8),
          _suffixBox("บาท"),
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

  Widget _stepUpDiscountFields() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: _numberField(controller: stepUpController, label: "ชิ้นที่"),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _numberField(controller: discountController, label: "ลดราคา"),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _dropdownPercentAndBath(
            value: discountUnitValue,
            onChanged: onDiscountUnitChanged,
          ),
        ),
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

  InputDecoration _fieldDecoration(String labelText) {
    const double r = 10;
    final OutlineInputBorder normal = OutlineInputBorder(
      borderRadius: BorderRadius.circular(r),
      borderSide: const BorderSide(color: ListmatePalette.borderAccent, width: 1),
    );
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(color: Colors.grey[500]),
      floatingLabelStyle: const TextStyle(color: ListmatePalette.borderAccent),
      filled: true,
      fillColor: ListmatePalette.surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: normal,
      enabledBorder: normal,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: const BorderSide(color: ListmatePalette.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: ListmatePalette.primaryDark),
      validator: (_) {
        if (!showRequiredValidation || !required) {
          return null;
        }
        if (controller.text.trim().isEmpty) {
          return 'กรุณากรอกข้อมูล';
        }
        return null;
      },
      decoration: _fieldDecoration(label),
    );
  }

  // Dropdown % และ บาท
  Widget _dropdownPercentAndBath({
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      style: const TextStyle(color: ListmatePalette.primaryDark),
      dropdownColor: ListmatePalette.surfaceSoft,
      iconEnabledColor: ListmatePalette.primaryDark,
      iconDisabledColor: Colors.grey,
      decoration: _fieldDecoration('เลือก'),
      items: ['บาท', '%']
          .map((e) => DropdownMenuItem(
                value: e,
                child: Text(e, style: const TextStyle(color: ListmatePalette.primaryDark)),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }

  // Dropdown ชิ้น และ บาท
  Widget _dropdownChinAndBath({
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      style: const TextStyle(color: ListmatePalette.primaryDark),
      dropdownColor: ListmatePalette.surfaceSoft,
      iconEnabledColor: ListmatePalette.primaryDark,
      iconDisabledColor: Colors.grey,
      decoration: _fieldDecoration('เลือก'),
      items: ['ชิ้น', 'บาท']
          .map((e) => DropdownMenuItem(
                value: e,
                child: Text(e, style: const TextStyle(color: ListmatePalette.primaryDark)),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _suffixBox(String text) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 16),
      width: 100,
      decoration: BoxDecoration(
        color: ListmatePalette.surfaceSoft,
        border: Border.all(color: ListmatePalette.borderAccent),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: ListmatePalette.primaryDark)),
    );
  }

  Widget _speechHint() {
    String hintText = '';
    switch (promoId) {
      case 2001:
        hintText = '1. ลดเหลือ 35 บาท\n2. ราคา 35 บาท';
        break;
      case 1001:
        hintText = '1. ลด 20 บาท\n2. ลด 10 เปอร์เซ็นต์\n3. ลดราคา 20 บาท\n4. ลดราคา 10 เปอร์เซ็นต์';
        break;
      case 1002:
        hintText = '1. ซื้อครบ 5 ชิ้น ลด 20 บาท\n2. ซื้อครบ 5 ชิ้น ลด 10 เปอร์เซ็นต์\n3. ซื้อครบ 500 บาท ลด 20 บาท\n4. ซื้อครบ 500 บาท ลด 10 เปอร์เซ็นต์';
        break;
      case 2003:
        hintText = '1. ซื้อครบ 2 ชิ้น ลดเหลือ 80 บาท\n2. ซื้อครบ 500 บาท ลดเหลือ 80 บาท\n*สามารถพูดทีละส่วนได้';
        break;
      case 3002:
        hintText = 'ซื้อ 2 แถม 1';
        break;
      case 2005:
        hintText = 'ราคา 299 บาท';
        break;
      case 1004:
        hintText = '1. ชิ้นที่ 2 ลด 10 บาท\n2. ชิ้นที่ 2 ลด 10 เปอร์เซ็นต์\n*สามารถพูดทีละส่วนได้';
        break;
      case 1005:
        hintText = '1. ลด 20 บาท\n2. ลด 10 เปอร์เซ็นต์';
        break;
      case 2002:
        hintText = 'ชิ้นที่ 2 ในราคา 1 บาท\n*สามารถพูดทีละส่วนได้';
        break;
      case 3003:
        hintText = 'ซื้อครบ 500 บาท รับฟรี 2 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 4001:
        hintText = '1. ลดราคา 100 บาท\n2. ลด 100 บาท';
        break;
      case 4002:
        hintText = '1. ลดราคา 10 เปอร์เซ็นต์ ลดสูงสุด 100 บาท\n2. ลด 10% สูงสุด 100 บาท';
        break;
      case 4003:
        hintText = '1. ซื้อครบ 1000 บาท ลด 100 บาท\n2. ซื้อครบ 1000 บาท ลด 10 เปอร์เซ็นต์ ลดสูงสุด 100 บาท';
        break;
      case 4004:
        hintText = '1. ซื้อครบ 10 ชิ้น ลด 100 บาท\n2. ซื้อครบ 10 ชิ้น ลด 10 เปอร์เซ็นต์ ลดสูงสุด 100 บาท';
        break;
      default:
        hintText = '';
        break;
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
              text: 'ตัวอย่างการพูด\n',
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
