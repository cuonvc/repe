import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GroqRestService {
  final _secureStorage = const FlutterSecureStorage();
  final _dio = Dio();
  final String _keyName = "USER_GROQ_API_KEY";

  Future<void> saveApiKey(String apiKey) async {
    await _secureStorage.write(key: _keyName, value: apiKey);
  }

  Future<void> deleteApiKey() async {
    await _secureStorage.delete(key: _keyName);
  }

  Future<bool> hasApiKey() async {
    final key = await _secureStorage.read(key: _keyName);
    return key != null && key.isNotEmpty;
  }

  Future<String?> getApiKey() async {
    return await _secureStorage.read(key: _keyName);
  }

  Future<Map<String, dynamic>?> verifySentence(
    String vocabulary,
    String userSentence,
  ) async {
    try {
      final apiKey = await _secureStorage.read(key: _keyName);
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception("Chưa cấu hình API Key!");
      }

      const url = "https://api.groq.com/openai/v1/chat/completions";

      final requestBody = {
        "model": "llama-3.3-70b-versatile",
        "messages": [
          {
            "role": "system",
            "content":
                "You are an English teacher AI. Check grammar and real-life context. "
                "Respond ONLY in JSON with keys: is_acceptable (true or false), grammar_error (explain if any errors in Vietnamese), context_error (explain if any errors in Vietnamese), suggested_sentence (in English)."
                "Mark is_acceptable as false, and set grammar_error, context_error, suggested_sentence as empty string if user want to ask to give an example or explain vocabulary.",
          },
          {
            "role": "user",
            "content":
                "Target Vocabulary: \"$vocabulary\"\nUser Sentence: \"$userSentence\"",
          },
        ],
        "response_format": {"type": "json_object"},
      };

      final response = await _dio.post(
        url,
        data: requestBody,
        options: Options(
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $apiKey",
          },
        ),
      );

      if (response.statusCode == 200) {
        final String rawJsonText =
            response.data['choices'][0]['message']['content'];
        return jsonDecode(rawJsonText.trim());
      }
    } catch (e) {
      print("Lỗi REST API (Groq): $e");
    }
    return null;
  }
}
