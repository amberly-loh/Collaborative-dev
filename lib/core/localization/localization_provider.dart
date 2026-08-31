/// Localization Settings Provider
/// Manages app-wide language selection and provides translation services
/// Integrates Google Translate for dynamic localization
/// 
/// Usage:
///   final localizationProvider = LocalizationProvider.instance;
///   await localizationProvider.setLanguage(TranslationLanguage.spanish);
///   final translated = await localizationProvider.translate(text);
library;

import 'package:flutter/material.dart';

import '../../data_layer/Service Managers/Remote Services/google_translate_service.dart';

/// Global localization provider (Singleton pattern)
class LocalizationProvider extends ChangeNotifier {
  static LocalizationProvider? _instance;

  TranslationLanguage _currentLanguage = TranslationLanguage.english;
  final GoogleTranslateService _translateService = GoogleTranslateService();

  // Cache for translated strings to improve performance
  final Map<String, String> _translationCache = <String, String>{};

  factory LocalizationProvider() {
    _instance ??= LocalizationProvider._internal();
    return _instance!;
  }

  LocalizationProvider._internal();

  static LocalizationProvider get instance {
    _instance ??= LocalizationProvider._internal();
    return _instance!;
  }

  // ============================================================================
  // GETTERS
  // ============================================================================

  TranslationLanguage get currentLanguage => _currentLanguage;

  String get currentLanguageCode => _currentLanguage.code;

  String get currentLanguageName => _currentLanguage.displayName;

  List<TranslationLanguage> get supportedLanguages =>
      GoogleTranslateService.getSupportedLanguages();

  // ============================================================================
  // LANGUAGE MANAGEMENT
  // ============================================================================

  /// Change app language and notify all listeners
  Future<bool> setLanguage(TranslationLanguage language) async {
    if (language == _currentLanguage) return true;

    try {
      _currentLanguage = language;
      
      // Clear cache when language changes (could be optimized with namespacing)
      // For now, keep cache to maintain performance if user switches back
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error setting language: $e');
      return false;
    }
  }

  /// Get language by code
  TranslationLanguage? getLanguageByCode(String code) {
    return GoogleTranslateService.getLanguageByCode(code);
  }

  // ============================================================================
  // TRANSLATION OPERATIONS
  // ============================================================================

  /// Translate text to current language
  /// Returns translated text or original if translation fails
  Future<String> translate(String text) async {
    if (text.isEmpty) return text;

    // If already in English, return as-is
    if (_currentLanguage == TranslationLanguage.english) {
      return text;
    }

    // Check cache
    if (_translationCache.containsKey(text)) {
      return _translationCache[text]!;
    }

    try {
      final result = await _translateService.translate(
        text: text,
        targetLanguage: _currentLanguage,
        sourceLanguage: TranslationLanguage.english,
      );

      if (result != null && result.translatedText.isNotEmpty) {
        _translationCache[text] = result.translatedText;
        return result.translatedText;
      }
    } catch (e) {
      debugPrint('Translation error for "$text": $e');
    }

    // Return original text if translation fails
    return text;
  }

  /// Translate multiple texts in batch (more efficient)
  Future<Map<String, String>> translateBatch(List<String> texts) async {
    if (texts.isEmpty || _currentLanguage == TranslationLanguage.english) {
      return {for (final text in texts) text: text};
    }

    try {
      final results = await _translateService.translateBatch(
        texts: texts,
        targetLanguage: _currentLanguage,
      );

      final translations = <String, String>{};
      for (int i = 0; i < texts.length; i++) {
        final text = texts[i];
        final result = results[i];
        final translated = result?.translatedText ?? text;
        translations[text] = translated;
        _translationCache[text] = translated;
      }

      return translations;
    } catch (e) {
      debugPrint('Batch translation error: $e');
      return {for (final text in texts) text: text};
    }
  }

  /// Translate place information (name + description)
  Future<Map<String, String>?> translatePlace({
    required String placeName,
    required String placeDescription,
  }) async {
    if (_currentLanguage == TranslationLanguage.english) {
      return {
        'name': placeName,
        'description': placeDescription,
      };
    }

    try {
      return await _translateService.translatePlace(
        placeName: placeName,
        placeDescription: placeDescription,
        targetLanguage: _currentLanguage,
      );
    } catch (e) {
      debugPrint('Error translating place: $e');
      return null;
    }
  }

  // ============================================================================
  // CACHE MANAGEMENT
  // ============================================================================

  /// Clear translation cache
  void clearCache() {
    _translationCache.clear();
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'cached_entries': _translationCache.length,
      'current_language': _currentLanguage.code,
      'cache_size': _translationCache.values.fold<int>(
        0,
        (sum, text) => sum + text.length,
      ),
    };
  }

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  /// Initialize localization provider with API key (if needed)
  static void initialize({String? googleTranslateApiKey}) {
    GoogleTranslateService.initialize(apiKey: googleTranslateApiKey);
  }

  /// Reset to English language
  Future<bool> resetLanguage() async {
    return await setLanguage(TranslationLanguage.english);
  }
}

// ============================================================================
// WIDGET FOR APP-WIDE INTEGRATION
// ============================================================================

/// LocalizationBuilder widget - rebuilds child when language changes
class LocalizationBuilder extends StatelessWidget {
  const LocalizationBuilder({
    super.key,
    required this.builder,
  });

  final Widget Function(BuildContext, LocalizationProvider) builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationProvider.instance,
      builder: (context, child) =>
          builder(context, LocalizationProvider.instance),
    );
  }
}

// ============================================================================
// EXTENSION FOR EASY TRANSLATION IN WIDGETS
// ============================================================================

extension TranslationExtension on BuildContext {
  /// Translate text in widget context
  Future<String> translate(String text) async {
    return await LocalizationProvider.instance.translate(text);
  }

  /// Get current language
  TranslationLanguage get currentLanguage =>
      LocalizationProvider.instance.currentLanguage;
}
