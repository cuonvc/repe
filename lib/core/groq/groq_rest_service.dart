import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GroqRestService {
  static const String _chatCompletionsUrl =
      "https://api.groq.com/openai/v1/chat/completions";
  static const List<String> _chatModels = [
    "openai/gpt-oss-120b",
    "openai/gpt-oss-20b",
    "qwen/qwen3.8-27b",
  ];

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

  Future<Map<String, dynamic>?> _postJsonChatCompletion(
    List<Map<String, String>> messages, {
    required String actionName,
  }) async {
    final apiKey = await _secureStorage.read(key: _keyName);
    if (apiKey == null || apiKey.isEmpty) {
      print("Lỗi REST API (Groq) - $actionName: Chưa cấu hình API Key!");
      return null;
    }

    for (final model in _chatModels) {
      try {
        final response = await _dio.post(
          _chatCompletionsUrl,
          data: {
            "model": model,
            "messages": messages,
            "response_format": {"type": "json_object"},
          },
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
          return jsonDecode(rawJsonText.trim()) as Map<String, dynamic>;
        }
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        print(
          "Lỗi REST API (Groq) - $actionName (model=$model, status=$status): ${e.response?.data ?? e.message}",
        );
        // Retry with fallback model if this model was deprecated/not found
        if (status == 404) {
          continue;
        }
        return null;
      } catch (e) {
        print("Lỗi REST API (Groq) - $actionName (model=$model): $e");
        return null;
      }
    }
    return null;
  }

  /// Generates a Vietnamese sentence using the given vocabulary items (key=EN, value=VI),
  /// then the client translates it to English. This method generates a question sentence.
  Future<Map<String, dynamic>?> generateVietnameseSentence(
    List<Map<String, String>> vocabItems,
  ) async {
    final vocabList = vocabItems
        .map((v) => '"${v['key']}" (${v['value']})')
        .join(', ');

    return _postJsonChatCompletion(
      [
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
          "content":
              "Vocabulary: $vocabList\n\nGenerate a Vietnamese sentence using one or more of these words.",
        },
      ],
      actionName: 'generateVietnameseSentence',
    );
  }

  /// Checks if the user's English translation of a Vietnamese sentence is correct.
  Future<Map<String, dynamic>?> checkSentenceTranslation(
    String vietnameseSentence,
    String correctEnglishAnswer,
    String userTranslation,
  ) async {
    return _postJsonChatCompletion(
      [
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
      actionName: 'checkSentenceTranslation',
    );
  }

  Future<Map<String, dynamic>?> verifySentence(
    String vocabulary,
    String userSentence,
  ) async {
    return _postJsonChatCompletion(
      [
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
      actionName: 'verifySentence',
    );
  }
}
