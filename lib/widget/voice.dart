import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechWrapper {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isInitialized = false;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  String? _extractPrice(String text) {
    final bahtSatangRegex = RegExp(
      r'([0-9]+)\s*บาท(?:\s*([0-9]{1,2})\s*สตางค์)?',
      caseSensitive: false,
    );
    final bahtSatangMatch = bahtSatangRegex.firstMatch(text);
    if (bahtSatangMatch != null) {
      final baht = bahtSatangMatch.group(1) ?? '0';
      final satang = bahtSatangMatch.group(2)?.padLeft(2, '0') ?? '00';
      return '$baht.$satang';
    }

    final satangOnlyRegex = RegExp(r'([0-9]{1,2})\s*สตางค์', caseSensitive: false);
    final satangOnlyMatch = satangOnlyRegex.firstMatch(text);
    if (satangOnlyMatch != null) {
      final satang = satangOnlyMatch.group(1)?.padLeft(2, '0') ?? '00';
      return '0.$satang';
    }

    final simplePriceRegex = RegExp(r'ราคา\s?([0-9\.]+)', caseSensitive: false);
    final simplePriceMatch = simplePriceRegex.firstMatch(text);
    if (simplePriceMatch != null) {
      return simplePriceMatch.group(1)?.replaceAll(',', '');
    }

    return null;
  }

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
        debugPrint("[ERROR]: ${error.errorMsg}");
        _isListening = false;
        onListeningStatusChange();
      },
    );
  }

  Future<void> startListening({
    required void Function() onListeningStatusChange,
    required void Function(Map<String, String>) onResult,
    void Function(String)? onRawText,
    //Duration listenFor = const Duration(seconds: 10),//
  }) async {
    if (_isListening || !_isInitialized) return;

    _isListening = true;
    onListeningStatusChange();

    await _speech.listen(
      listenFor: const Duration(seconds: 10),
      //listenFor: listenFor,
      localeId: 'th_TH',
      listenOptions: stt.SpeechListenOptions(
        partialResults: false,
        listenMode: stt.ListenMode.dictation,
      ),
      onResult: (result) {
        if (result.finalResult) {
          final text = result.recognizedWords.trim();
          if (text.isEmpty) return;
          onRawText?.call(text);

          //รูปแบบ Regex
          final nameRegex = RegExp(
            r'^(.*?)\s?(?:ราคา|จำนวน|บาท|สตางค์)',
            caseSensitive: false,
          );
          final namedFieldRegex = RegExp(
            r'ชื่อ(?:สินค้า)?\s+(.+)$',
            caseSensitive: false,
          );
          final qtyRegex = RegExp(r'จำนวน\s?([0-9\.]+)', caseSensitive: false);
          final promoRegex = RegExp(r'1\s?แถม\s?1', caseSensitive: false);
          final hasPriceKeyword = RegExp(r'ราคา|บาท|สตางค์', caseSensitive: false)
              .hasMatch(text);
          final hasQtyKeyword = RegExp(r'จำนวน', caseSensitive: false).hasMatch(text);

          final parsedResult = <String, String>{};

          final explicitName = namedFieldRegex.firstMatch(text)?.group(1)?.trim();
          if (explicitName != null && explicitName.isNotEmpty) {
            parsedResult['name'] = explicitName;
          } else {
            final nameMatch = nameRegex.firstMatch(text);
            final guessedName = nameMatch?.group(1)?.trim();
            if (guessedName != null && guessedName.isNotEmpty) {
              parsedResult['name'] = guessedName;
            } else if (!hasPriceKeyword && !hasQtyKeyword) {
              parsedResult['name'] = text;
            }
          }

          final price = _extractPrice(text);
          if (price != null && price.isNotEmpty) {
            parsedResult['price'] = price;
          }

          final qty = qtyRegex.firstMatch(text)?.group(1)?.replaceAll(',', '');
          if (qty != null && qty.isNotEmpty) {
            final qtyValue = double.tryParse(qty);
            if (qtyValue != null && qtyValue > 0) {
              parsedResult['quantity'] = qty;
            }
          }

          if (promoRegex.hasMatch(text)) {
            parsedResult['promotion'] = '1';
          }

          if (parsedResult.isNotEmpty) {
            onResult(parsedResult);
          }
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
        debugPrint("[WARN] stop error: $e");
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
        debugPrint("[WARN] cancel error: $e");
      }
      _isListening = false;
      onListeningStatusChange();
    }
  }

}
