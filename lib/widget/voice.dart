import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechWrapper {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isInitialized = false;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  Future<void> initializeIfNeeded({
    required void Function() onListeningStatusChange,
  }) async {
    if (_isInitialized) return;

    _isInitialized = await _speech.initialize(
      onStatus: (status) async {
        if (status == 'done' || status == 'notListening') {
          if (_isListening) {
            _isListening = false;
            onListeningStatusChange();
          }
        }
      },
      onError: (error) {
        print("[ERROR]: ${error.errorMsg}");
        _isListening = false;
        onListeningStatusChange();
      },
    );
  }

  Future<void> startListening({
    required void Function() onListeningStatusChange,
    required void Function(Map<String, String>) onResult,
  }) async {
    if (_isListening || !_isInitialized) return;

    _isListening = true;
    onListeningStatusChange();

    await _speech.listen(
      listenFor: const Duration(minutes: 5),
      partialResults: false,
      listenMode: stt.ListenMode.dictation,
      localeId: 'th_TH',
      onResult: (result) {
        if (result.finalResult) {
          final text = result.recognizedWords;

          //รูปแบบ Regex
          final nameRegex = RegExp(r'^(.*?)\s?(?:ราคา|จำนวน|บาท|สตางค์)',caseSensitive: false);
          final qtyRegex = RegExp(r'จำนวน\s?([0-9\.]+)', caseSensitive: false);
          final promoRegex = RegExp(r'1\s?แถม\s?1', caseSensitive: false);

          //รูปแบบการรับราคาทศนิยม
          String itemPrice = '0';
          // รูปแบบที่ 1: พูดบาทหรือสตางค์
          final bahtSatangRegex = RegExp(
            r'([0-9]+)\s*บาท(?:\s*([0-9]{1,2})\s*สตางค์)?',
            caseSensitive: false,
          );
          final bahtSatangMatch = bahtSatangRegex.firstMatch(text);

          if (bahtSatangMatch != null) {
            // ถ้ามีสตางค์ ให้เติม 0 ข้างหน้าหากเป็นเลขหลักเดียว (เช่น 5 สตางค์ -> .05)
            final baht = bahtSatangMatch.group(1) ?? '0';
            final satang = bahtSatangMatch.group(2)?.padLeft(2, '0') ?? '00';
            itemPrice = '$baht.$satang';
          } else {
            // รูปแบบที่ 2: ถ้าไม่เจอบาทให้ลองหาสตางค์อย่างเดียว
            final satangOnlyRegex = RegExp(
              r'([0-9]{1,2})\s*สตางค์',
              caseSensitive: false,
            );
            final satangOnlyMatch = satangOnlyRegex.firstMatch(text);

            if (satangOnlyMatch != null) {
              final satang = satangOnlyMatch.group(1)?.padLeft(2, '0') ?? '00';
              itemPrice = '0.$satang';
            } else {
              // รูปแบบที่ 3: ถ้าไม่เจอทั้งบาทและสตางค์ ให้หาตัวเลขหลังคำว่าราคา
              final simplePriceRegex = RegExp(
                r'ราคา\s?([0-9\.]+)',
                caseSensitive: false,
              );
              final simplePriceMatch = simplePriceRegex.firstMatch(text);
              if (simplePriceMatch != null) {
                itemPrice =
                    simplePriceMatch.group(1)?.replaceAll(',', '') ?? '0';
              }
            }
          }

          final nameMatch = nameRegex.firstMatch(text);
          final qtyMatch = qtyRegex.firstMatch(text);
          final itemName = nameMatch?.group(1)?.trim() ?? text;
          String itemQty = qtyMatch?.group(1)?.replaceAll(',', '') ?? '1';

          if (itemQty.isEmpty || double.tryParse(itemQty) == 0) {
            itemQty = '1';
          }
          final promotion = promoRegex.hasMatch(text) ? '1' : '0';

          final parsedResult = {
            'name': itemName.trim(),
            'price': itemPrice,
            'quantity': itemQty,
            'promotion': promotion,
          };

          onResult(parsedResult);
        }
      },
    );
  }

  Future<void> stopListening({
    //หยุดฟัง
    required void Function() onListeningStatusChange,
  }) async {
    if (_isListening) {
      try {
        await _speech.stop();
      } catch (e) {
        print("[WARN] stop error: $e");
      }
      _isListening = false;
      onListeningStatusChange();
    }
  }

  Future<void> cancelListening({
    //ยกเลิก
    required void Function() onListeningStatusChange,
  }) async {
    if (_isListening) {
      try {
        await _speech.cancel();
      } catch (e) {
        print("[WARN] cancel error: $e");
      }
      _isListening = false;
      onListeningStatusChange();
    }
  }

}
