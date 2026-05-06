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

  bool get _isDiscountPrice => promoId == 102; //ลดราคาจากราคาตามป้าย
  bool get _isSingleFlexibleDiscount => promoId == 1101; //ลดราคา เลือกได้ บาท/%
  bool get _isPriceTagWhenThresholdMet => promoId == 106; //ลดตามป้ายเมื่อซื้อครบเงื่อนไข
  bool get _isSingleDiscountWhenQtyThreshold => promoId == 1102; // เมื่อซื้อครบจำนวน ลดราคา
  bool get _isSingleDiscountWhenAmountThreshold => promoId == 1103; // เมื่อซื้อครบมูลค่า ลดราคา
  bool get _isGroupDiscountWhenQtyThreshold => promoId == 2101; // กลุ่ม เมื่อซื้อครบจำนวน ลดราคา
  bool get _isGroupDiscountWhenAmountThreshold => promoId == 2102; // กลุ่ม เมื่อซื้อครบมูลค่า ลดราคา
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
        _isSingleFlexibleDiscount ||
        _isPriceTagWhenThresholdMet ||
        _isSingleDiscountWhenQtyThreshold ||
        _isSingleDiscountWhenAmountThreshold ||
        _isGroupDiscountWhenQtyThreshold ||
        _isGroupDiscountWhenAmountThreshold ||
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
    // ลดราคาแบบเลือกหน่วยได้ (บาท/%)
    if (_isSingleFlexibleDiscount) {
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
          const Center(child: Text("ไม่ต้องระบุหากไม่จำกัดจำนวน")),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _numberField(
                  controller: conditionController,
                  label: "จำนวน",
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
          const Center(child: Text("ไม่ต้องระบุหากไม่จำกัดจำนวน")),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  controller: conditionController,
                  label: "จำนวน",
                  required: false,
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
    if (_isSingleDiscountWhenQtyThreshold ||
        _isSingleDiscountWhenAmountThreshold ||
        _isGroupDiscountWhenQtyThreshold ||
        _isGroupDiscountWhenAmountThreshold) {
      final isQtyThreshold = _isSingleDiscountWhenQtyThreshold ||
          _isGroupDiscountWhenQtyThreshold;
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
        ],
      );
    }

    //ลดราคาเมื่อซื้อครบจำนวน(ชิ้น และ ราคา)
    if (_isPriceTagWhenThresholdMet) {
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
          const Center(child: Text("ไม่ต้องระบุหากไม่จำกัดจำนวน")),
          SizedBox(height: 10),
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
    } else if (_isTradeInFreeWhenThreshold) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const SizedBox(height: 10),
          const Center(child: Text("ไม่ต้องระบุหากไม่จำกัดจำนวน")),
          SizedBox(height: 10),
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
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      validator: (_) {
        if (!showRequiredValidation || !required) {
          return null;
        }
        if (controller.text.trim().isEmpty) {
          return 'กรุณากรอกข้อมูล';
        }
        return null;
      },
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
        'บาท',
        '%',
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
    String hintText = '';
    switch (promoId) {
      case 102:
        hintText = '1. ลดเหลือ 35 บาท\n2. ราคา 35 บาท';
        break;
      case 1101:
        hintText = '1. ลด 20 บาท\n2. ลด 10 เปอร์เซ็นต์\n3. ลดราคา 20 บาท\n4. ลดราคา 10 เปอร์เซ็นต์';
        break;
      case 1102:
      case 2101:
        hintText = '1. ซื้อครบ 5 ชิ้น ลด 20 บาท\n2. ซื้อครบ 5 ชิ้น ลด 10 เปอร์เซ็นต์';
        break;
      case 1103:
      case 2102:
        hintText = '1. ซื้อครบ 500 บาท ลด 20 บาท\n2. ซื้อครบ 500 บาท ลด 10 เปอร์เซ็นต์';
        break;
      case 106:
        hintText = '1. ลดเหลือ 80 บาท + เมื่อซื้อครบ 2 ชิ้น\n2. ราคา 80 บาท + เมื่อซื้อครบ 2 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 201:
        hintText = 'ซื้อ 2 แถม 1';
        break;
      case 202:
        hintText = '1. ซื้อคู่ 180 บาท\n2. ราคา 180 บาท\n3. ลดเหลือ 180 บาท';
        break;
      case 203:
        hintText = 'ราคา 250 บาท เมื่อซื้อครบ 3 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 204:
        hintText = 'ราคา 299 บาท';
        break;
      case 205:
        hintText = 'ชิ้นที่ 2 ในราคา 1 บาท\n*สามารถพูดทีละส่วนได้';
        break;
      case 301:
        hintText = '1. ราคา 99 บาท\n2. ราคา 99 บาท + จำนวน 1 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 302:
        hintText = '1. รับฟรี 2 ชิ้น\n2. รับฟรีจำนวน 2 ชิ้น';
        break;
      case 303:
        hintText = '1. รับฟรี 2 ชิ้น + เมื่อซื้อครบ 500 บาท\n2. รับฟรี 2 ชิ้น + เมื่อซื้อครบ 5 ชิ้น\n3. รับฟรีจำนวน 2 ชิ้น + เมื่อซื้อครบ 500 บาท\n4. รับฟรีจำนวน 2 ชิ้น + เมื่อซื้อครบ 5 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 401:
        hintText = '1. ราคา 99 บาท\n2. ราคา 99 บาท จำนวน 1 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 402:
        hintText = '1. ลด 99 บาท\n2. ราคา 10 เปอร์เซ็นต์\n3. ลดราคา 99 บาท + จำนวน 1 ชิ้น\n4. ลดราคา 10 เปอร์เซ็นต์ + จำนวน 1 ชิ้น\n*สามารถพูดทีละส่วนได้';
        break;
      case 501:
        hintText = '1. ลด 100 บาท \n2. ลดราคา 100 บาท';
        break;
      case 502:
        hintText = '1. ลด 10 + เปอร์เซ็นต์ + สูงสุด 100 บาท\n2. ลด 10 + เปอร์เซ็นต์ + ลดสูงสุด 100 บาท\n3. ลดราคา 10 + เปอร์เซ็นต์ + สูงสุด 100 บาท\n4. ลดราคา 10 + เปอร์เซ็นต์ + ลดสูงสุด 100 บาท\n*สามารถพูดทีละส่วนได้';
        break;
      case 503:
        hintText = '1. ลด 100 บาท + เมื่อซื้อครบ 100 บาท\n2. ลดราคา 100 บาท + เมื่อซื้อครบ 100 บาท\n*สามารถพูดทีละส่วนได้';
        break;
      case 504:
        hintText = '1. ลด 10 เปอร์เซ็นต์ + เมื่อซื้อครบ 1000 บาท + ลดสูงสุด 100 บาท\n2. ลด 10 เปอร์เซ็นต์ + เมื่อซื้อครบ 1000 บาท + ลดสูงสุด 100 บาท\n3. ลดราคา 10 เปอร์เซ็นต์ + เมื่อซื้อครบ 1000 บาท + ลดสูงสุด 100 บาท\n4. ลดราคา 10 เปอร์เซ็นต์ + เมื่อซื้อครบ 1000 บาท + ลดสูงสุด 100 บาท\n*สามารถพูดทีละส่วนได้';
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
