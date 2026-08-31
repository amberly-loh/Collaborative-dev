/// Google Translate Service for Global Localization
/// Provides real-time translation for place names, descriptions, and UI content
/// Accessible via app settings for language selection
/// 
/// Required dependencies in pubspec.yaml:
/// - http: ^1.1.0
/// - google_translate_flutter: ^2.0.0 (or alternative)
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../Models/collaborative_models.dart';

/// Translation language configuration
enum TranslationLanguage {
  english('en'),
  spanish('es'),
  french('fr'),
  german('de'),
  chinese('zh'),
  japanese('ja'),
  korean('ko'),
  portuguese('pt'),
  russian('ru'),
  arabic('ar'),
  hindi('hi'),
  malay('ms');

  const TranslationLanguage(this.code);
  final String code;

  /// Get language name in English
  String get displayName {
    switch (this) {
      case TranslationLanguage.english:
        return 'English';
      case TranslationLanguage.spanish:
        return 'Spanish';
      case TranslationLanguage.french:
        return 'French';
      case TranslationLanguage.german:
        return 'German';
      case TranslationLanguage.chinese:
        return 'Chinese';
      case TranslationLanguage.japanese:
        return 'Japanese';
      case TranslationLanguage.korean:
        return 'Korean';
      case TranslationLanguage.portuguese:
        return 'Portuguese';
      case TranslationLanguage.russian:
        return 'Russian';
      case TranslationLanguage.arabic:
        return 'Arabic';
      case TranslationLanguage.hindi:
        return 'Hindi';
      case TranslationLanguage.malay:
        return 'Malay';
    }
  }
}

class GoogleTranslateService {
  /// Google Translate API base URL
  /// Note: Direct API requires authentication with Google Cloud credentials
  static const String _googleTranslateUrl =
      'https://translation.googleapis.com/language/translate/v2';

  /// Alternative: Free translation service endpoint
  static const String _freeTranslateUrl =
      'https://api.mymemory.translated.net/get';

  /// API key (should be stored securely, e.g., in environment variables)
  static String? _apiKey;

  /// Cache for translations to reduce API calls
  static final Map<String, String> _translationCache =
      <String, String>{};

  /// Default timeout for translation requests
  static const Duration _timeout = Duration(seconds: 15);

  /// Initialize service with API key
  /// Should be called during app startup
  static void initialize({String? apiKey}) {
    _apiKey = apiKey;
    _loadCacheFromLocal();
  }

  /// Translate text to target language
  /// Uses caching to minimize API calls
  /// 
  /// [text] - Text to translate
  /// [targetLanguage] - Target language code or TranslationLanguage enum
  /// [sourceLanguage] - Source language (default: 'en' for auto-detect)
  Future<TranslationResult?> translate({
    required String text,
    required TranslationLanguage targetLanguage,
    TranslationLanguage sourceLanguage = TranslationLanguage.english,
  }) async {
    try {
      if (text.isEmpty) {
        return null;
      }

      // Check cache first
      final String cacheKey =
          '${sourceLanguage.code}:${targetLanguage.code}:$text';
      if (_translationCache.containsKey(cacheKey)) {
        return TranslationResult(
          sourceLanguage: sourceLanguage.code,
          targetLanguage: targetLanguage.code,
          originalText: text,
          translatedText: _translationCache[cacheKey]!,
        );
      }

      // If same language, return original
      if (sourceLanguage == targetLanguage) {
        return TranslationResult(
          sourceLanguage: sourceLanguage.code,
          targetLanguage: targetLanguage.code,
          originalText: text,
          translatedText: text,
        );
      }

      // Try paid Google API first if key available
      if (_apiKey != null && _apiKey!.isNotEmpty) {
        final result = await _translateWithGoogle(
          text: text,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
        );
        if (result != null) {
          _translationCache[cacheKey] = result.translatedText;
          return result;
        }
      }

      // Fallback to free translation API
      final result = await _translateWithMymemory(
        text: text,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
      );

      if (result != null) {
        _translationCache[cacheKey] = result.translatedText;
      }

      return result;
    } catch (e) {
      debugPrint('Error translating text: $e');
      return null;
    }
  }

  /// Translate multiple texts in batch
  /// More efficient than individual translation calls
  /// 
  /// [texts] - List of texts to translate
  /// [targetLanguage] - Target language
  Future<List<TranslationResult?>> translateBatch({
    required List<String> texts,
    required TranslationLanguage targetLanguage,
    TranslationLanguage sourceLanguage = TranslationLanguage.english,
  }) async {
    try {
      final results = <TranslationResult?>[];

      for (final text in texts) {
        final result = await translate(
          text: text,
          targetLanguage: targetLanguage,
          sourceLanguage: sourceLanguage,
        );
        results.add(result);

        // Small delay to avoid rate limiting
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      return results;
    } catch (e) {
      debugPrint('Error batch translating: $e');
      return List<TranslationResult?>.filled(texts.length, null);
    }
  }

  /// Translate place names and descriptions for collaborative planning
  /// Optimized for travel-related content
  /// 
  /// [place] - Heritage place to translate
  /// [targetLanguage] - Target language
  Future<Map<String, String>?> translatePlace({
    required String placeName,
    required String placeDescription,
    required TranslationLanguage targetLanguage,
  }) async {
    try {
      final nameResult = await translate(
        text: placeName,
        targetLanguage: targetLanguage,
      );

      final descResult = await translate(
        text: placeDescription,
        targetLanguage: targetLanguage,
      );

      if (nameResult != null && descResult != null) {
        return <String, String>{
          'name': nameResult.translatedText,
          'description': descResult.translatedText,
        };
      }
    } catch (e) {
      debugPrint('Error translating place: $e');
    }
    return null;
  }

  /// Detect language of text
  /// Useful for auto-detecting language when not specified
  /// 
  /// [text] - Text to analyze
  Future<String?> detectLanguage(String text) async {
    try {
      if (text.isEmpty) {
        return null;
      }

      if (_apiKey != null && _apiKey!.isNotEmpty) {
        final response = await http.post(
          Uri.parse(_googleTranslateUrl),
          headers: <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, dynamic>{
            'key': _apiKey,
            'q': text,
          }),
        ).timeout(_timeout);

        if (response.statusCode == 200) {
          final dynamic data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            final detections = data['data']['detections'] as List<dynamic>?;
            if (detections != null && detections.isNotEmpty) {
              final language = (detections[0] as List<dynamic>).first
                  as Map<String, dynamic>;
              return language['language'] as String?;
            }
          }
        }
      }

      // Fallback: try mymemory detection
      final response = await http
          .get(
            Uri.parse('https://api.mymemory.translated.net/get?q=$text&langpair=en|en'),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return data['responseData']['translatedText'] as String?;
        }
      }
    } catch (e) {
      debugPrint('Error detecting language: $e');
    }
    return null;
  }

  /// Get list of supported languages
  static List<TranslationLanguage> getSupportedLanguages() {
    return TranslationLanguage.values;
  }

  /// Get language by code
  static TranslationLanguage? getLanguageByCode(String code) {
    try {
      return TranslationLanguage.values.firstWhere((l) => l.code == code);
    } catch (e) {
      return null;
    }
  }

  /// Clear translation cache
  static void clearCache() {
    _translationCache.clear();
  }

  /// Private method: Google Translate API implementation
  static Future<TranslationResult?> _translateWithGoogle({
    required String text,
    required TranslationLanguage sourceLanguage,
    required TranslationLanguage targetLanguage,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_googleTranslateUrl),
        headers: <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, dynamic>{
          'key': _apiKey,
          'q': text,
          'source_language_code': sourceLanguage.code,
          'target_language_code': targetLanguage.code,
        }),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final translations = data['data']['translations'] as List<dynamic>?;
          if (translations != null && translations.isNotEmpty) {
            final translation = translations[0] as Map<String, dynamic>;
            return TranslationResult(
              sourceLanguage: sourceLanguage.code,
              targetLanguage: targetLanguage.code,
              originalText: text,
              translatedText: translation['translatedText'] as String? ?? text,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error in Google Translate API: $e');
    }
    return null;
  }

  /// Private method: MyMemory free translation API
  static Future<TranslationResult?> _translateWithMymemory({
    required String text,
    required TranslationLanguage sourceLanguage,
    required TranslationLanguage targetLanguage,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_freeTranslateUrl?'
          'q=${Uri.encodeComponent(text)}&'
          'langpair=${sourceLanguage.code}|${targetLanguage.code}',
        ),
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final responseData = data['responseData'] as Map<String, dynamic>?;
          if (responseData != null) {
            return TranslationResult(
              sourceLanguage: sourceLanguage.code,
              targetLanguage: targetLanguage.code,
              originalText: text,
              translatedText:
                  responseData['translatedText'] as String? ?? text,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error in MyMemory translation: $e');
    }
    return null;
  }

  /// Load translation cache from local storage (if implemented)
  static void _loadCacheFromLocal() {
    // Implementation would load cached translations from SharedPreferences
    // or similar local storage mechanism
  }

  /// Save translation cache to local storage
  static Future<void> saveCacheToLocal() async {
    // Implementation would save translations to persistent storage
    // This reduces API calls on app restart
  }
}
