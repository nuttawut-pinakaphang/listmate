import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:listmate/services/promotion_search_service.dart';

class PromotionImageParserService {
  static const _model = 'gemini-3.1-flash-lite';
  static const _prompt = '''You are a Thai supermarket promotion image parser.

Analyze the promotion image and return a JSON array of ALL promotions found.
If the same deal has multiple prices (e.g. regular price and ALL/member price), return each as a separate entry.

Each item must have exactly these fields:
- "promoId": integer (see table below)
- "promoTypeId": integer (see table below)
- "label": Thai label string
- "condition": structured string (see format per promoId)

--- PROMO TYPES ---

promoTypeId 1 — ส่วนลด (Discount)

  promoId 1001 — ลด % หรือ ลด บาท (ไม่มีเงื่อนไข)
    label:     "ลด 20%" หรือ "ลด 50 บาท"
    condition: "20:pct"  หรือ  "50:bath"

  promoId 1002 — ซื้อครบ N ชิ้น หรือ N บาท ลด M
    label:     "ซื้อครบ 3 ชิ้น ลด 20%"  หรือ  "ซื้อครบ 500 บาท ลด 20%"
    condition: "3|20|pct|unit"  หรือ  "500|20|pct|bath"  หรือ  "3|50|bath|unit"

  promoId 1004 — ชิ้นที่ N ลด M
    label:     "ชิ้นที่ 2 ลด 50%"
    condition: "2|50|pct"  หรือ  "2|50|bath"

  promoId 1005 — ซื้อครบเซต ลด M บาท หรือ M%
    label:     "ซื้อครบเซต ลด 40 บาท" หรือ "ซื้อครบเซต ลด 20%"
    condition: "40|bath"  หรือ  "20|pct"

promoTypeId 2 — ราคาพิเศษ (Special Price)

  promoId 2001 — ลดเหลือ / ราคาพิเศษ / แลกซื้อ (ไม่มีเงื่อนไขจำนวน)
    label:     "ลดเหลือ 99 บาท" หรือ "ราคาพิเศษ 99 บาท"
    condition: "99"

  promoId 2002 — ชิ้นที่ N ราคา M บาท
    label:     "ชิ้นที่ 2 ราคา 99 บาท"
    condition: "2|99"

  promoId 2003 — ซื้อครบ N ชิ้น หรือ N บาท ราคา M บาท
    label:     "ซื้อครบ 2 ชิ้น ราคา 29 บาท"
    condition: "2|29|unit"  หรือ  "500|450|bath"

  promoId 2005 — N ชิ้น M บาท / เซต / จับคู่
    label:     "2 ชิ้น 59 บาท" หรือ "เซต 99 บาท" หรือ "จับคู่ 49 บาท"
    condition: "2|59"  หรือ  "99"

promoTypeId 3 — แถม (Free Gift / BOGO)

  promoId 3001 — ซื้อ 1 แถม 1
    label:     "ซื้อ 1 แถม 1"
    condition: ""

  promoId 3002 — ซื้อ N แถม M
    label:     "ซื้อ 3 แถม 1 ชิ้น"
    condition: "3|1"

  promoId 3003 — ซื้อครบ N บาท แถม M ชิ้น
    label:     "ซื้อครบ 500 บาท แถม 1 ชิ้น"
    condition: "500|1"

promoTypeId 4 — ลดบิล (Bill Discount)

  promoId 4001 — ลดบิล N บาท (ไม่มีเงื่อนไข)
    label:     "ลดบิล 50 บาท"
    condition: "50"

  promoId 4002 — ลดบิล N% (ไม่มีเงื่อนไข)
    label:     "ลดบิล 20%"
    condition: "20"

  promoId 4003 — ซื้อครบ N บาท ลดบิล M
    label:     "ซื้อครบ 500 บาท ลดบิล 20%"
    condition: "500|20|pct"  หรือ  "500|50|bath"

  promoId 4004 — ซื้อครบ N ชิ้น ลดบิล M
    label:     "ซื้อครบ 3 ชิ้น ลดบิล 20%"
    condition: "3|20|pct"  หรือ  "3|50|bath"

--- DISAMBIGUATION ---
When multiple promoIds could match the same text, use visual context to decide:

"ลด N%" or "ลด N บาท":
  - promoId 4004  if paired with a quantity threshold ("ซื้อครบ N ชิ้น")
  - promoId 4003  if paired with a spend threshold ("ซื้อครบ N บาท")
  - promoId 4002  if it applies to the whole bill with no threshold
  - promoId 1005  if tied to buying a specific set of items together
  - promoId 1001  otherwise (plain per-item discount)

"N ชิ้น" with a discount:
  - promoId 1004  if N refers to item position ("ชิ้นที่ N" — the Nth item is discounted)
  - promoId 1002  if N refers to minimum purchase quantity ("ซื้อครบ N ชิ้น")

"ลด N" with a spend threshold (ซื้อครบ M บาท):
  - promoId 4003  if the discount reduces the whole bill
  - promoId 1002  if the discount reduces only the qualifying items

--- RULES ---
- Ignore normal/original prices (ปกติ, ราคาเต็ม) — only extract promotional prices.
- Return ONLY a valid JSON array. No explanation, no markdown.
- If no promotion found, return [].''';

  Future<List<ParsedPromoResult>> scanImage({
    required List<int> imageBytes,
    required String mimeType,
    required String apiKey,
  }) async {
    final base64Image = base64Encode(imageBytes);

    final response = await http.post(
      Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$apiKey',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Image,
                }
              },
              {'text': _prompt},
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0,
          'response_mime_type': 'application/json',
        },
      }),
    );

    debugPrint('Gemini API response: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Gemini API error: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '[]';
    final List<dynamic> items = jsonDecode(text);
    return items
        .map((e) => ParsedPromoResult(
              promoId: e['promoId'] as int,
              promoTypeId: e['promoTypeId'] as int,
              displayLabel: e['label'] as String,
              conditionValue: e['condition'] as String,
            ))
        .toList();
  }
}
