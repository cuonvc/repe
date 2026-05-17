import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GeminiRestService {
  final _secureStorage = const FlutterSecureStorage();
  final _dio = Dio();
  final String _keyName = "USER_GEMINI_API_KEY";

  // Lưu API Key xuống máy
  Future<void> saveApiKey(String apiKey) async {
    await _secureStorage.write(key: _keyName, value: apiKey);
  }

  // Xóa API Key
  Future<void> deleteApiKey() async {
    await _secureStorage.delete(key: _keyName);
  }

  // Kiểm tra xem đã có API Key chưa
  Future<bool> hasApiKey() async {
    final key = await _secureStorage.read(key: _keyName);
    return key != null && key.isNotEmpty;
  }

  // Lấy API Key
  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: _keyName);
  }

  // Hàm gọi API trực tiếp qua REST endpoint của Google Gemini 2.5 Flash
  Future<Map<String, dynamic>?> verifySentence(
    String vocabulary,
    String userSentence,
  ) async {
    try {
      final apiKey = await _secureStorage.read(key: _keyName);
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception("Chưa cấu hình API Key!");
      }

      // Endpoint chính thức của Gemini 2.5 Flash
      final url =
          "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey";

      // Cấu hình Body theo đúng định dạng JSON mà Google yêu cầu
      final requestBody = {
        "contents": [
          {
            "role": "user",
            "parts": [
              {
                "text":
                    "Target Vocabulary: \"$vocabulary\"\nUser Sentence: \"$userSentence\"",
              },
            ],
          },
        ],
        "systemInstruction": {
          "parts": [
            {
              "text":
                  "You are an English teacher AI. Check grammar and real-life context. "
                  "Respond ONLY in JSON with keys: is_acceptable, grammar_error, context_error, suggested_sentence. "
                  "Explain errors in Vietnamese.",
            },
          ],
        },
        "generationConfig": {
          "responseMimeType": "application/json", // Ép kiểu đầu ra JSON
        },
      };

      // Gửi request POST lên máy chủ Google
      final response = await _dio.post(
        url,
        data: requestBody,
        options: Options(headers: {"Content-Type": "application/json"}),
      );

      if (response.statusCode == 200) {
        // Bóc tách dữ liệu văn bản từ cấu trúc phản hồi của Gemini
        String rawJsonText =
            response.data['candidates'][0]['content']['parts'][0]['text'];

        rawJsonText = rawJsonText.trim();
        if (rawJsonText.startsWith('```json')) {
          rawJsonText = rawJsonText.substring(7);
        } else if (rawJsonText.startsWith('```')) {
          rawJsonText = rawJsonText.substring(3);
        }
        if (rawJsonText.endsWith('```')) {
          rawJsonText = rawJsonText.substring(0, rawJsonText.length - 3);
        }
        rawJsonText = rawJsonText.trim();

        // Giải mã chuỗi JSON text thành Map dữ liệu
        return jsonDecode(rawJsonText);
      }
    } catch (e) {
      print("Lỗi REST API: $e");
    }
    return null;
  }
}
