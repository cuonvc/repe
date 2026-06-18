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

  /// Generates a Vietnamese sentence using the given vocabulary items (key=EN, value=VI),
  /// then the client translates it to English. This method generates a question sentence.
  Future<Map<String, dynamic>?> generateVietnameseSentence(
    List<Map<String, String>> vocabItems,
  ) async {
    try {
      final apiKey = await _secureStorage.read(key: _keyName);
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception("Chưa cấu hình API Key!");
      }

      const url = "https://api.groq.com/openai/v1/chat/completions";

      final vocabList = vocabItems
          .map((v) => '"${v['key']}" (${v['value']})')
          .join(', ');

      final requestBody = {
        "model": "llama-3.3-70b-versatile",
        "messages": [
          {
            "role": "system",
            "content":
                "You are a Vietnamese language teacher. Generate a natural, simple Vietnamese sentence that uses one or more of the provided vocabulary words (the Vietnamese meanings). "
                "Respond ONLY in JSON with keys: "
                "vietnamese_sentence (the Vietnamese sentence), "
                "used_vocab (array of English keys used in the sentence), "
                "english_answer (the correct English translation of the sentence).",
          },
          {
            "role": "user",
            "content": "Vocabulary: $vocabList\n\nGenerate a Vietnamese sentence using one or more of these words.",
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
      print("Lỗi REST API (Groq) - generateVietnameseSentence: $e");
    }
    return null;
  }

  /// Checks if the user's English translation of a Vietnamese sentence is correct.
  Future<Map<String, dynamic>?> checkSentenceTranslation(
    String vietnameseSentence,
    String correctEnglishAnswer,
    String userTranslation,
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
                "You are an English translation evaluator. The user translated a Vietnamese sentence into English. "
                "Check if the translation is correct in meaning (it doesn't have to be word-for-word exact, just semantically accurate and grammatically correct). "
                "Respond ONLY in JSON with keys: "
                "is_acceptable (true or false), "
                "translation_error (explain any meaning or grammar issues in Vietnamese, or empty string if correct), "
                "suggested_translation (a natural English translation, or empty string if user's answer is already perfect).",
          },
          {
            "role": "user",
            "content":
                "Vietnamese sentence: \"$vietnameseSentence\"\n"
                "Reference translation: \"$correctEnglishAnswer\"\n"
                "User's translation: \"$userTranslation\"",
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
      print("Lỗi REST API (Groq) - checkSentenceTranslation: $e");
    }
    return null;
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
