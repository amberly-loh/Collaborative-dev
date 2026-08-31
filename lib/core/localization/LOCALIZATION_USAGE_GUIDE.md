/// Localization Usage Examples
/// Shows how to use translations in Collaborative Planning Views
///
/// ============================================================================
/// EXAMPLE 1: Static Text Translation (CollabMessages)
/// ============================================================================
///
/// CollabMessages already contains all verbatim strings:
///
/// ✓ No translation needed - strings are language-agnostic constants:
///
///   notify(CollabMessages.planCreatedSuccess, Colors.green);
///   // Output: "New travel plan created successfully! "
///
///   showDialog(
///     content: Text(CollabMessages.deletePlanConfirmation('My Plan')),
///     // Output: 'Are you sure you want to delete "My Plan"?...'
///   );
///
/// ============================================================================
/// EXAMPLE 2: Dynamic Place Name Translation
/// ============================================================================
///
/// When displaying heritage place information in different languages:
///
/// BAD ✗:
///   Text(place.name)  // Shows English place name regardless of user language
///
/// GOOD ✓:
///   FutureBuilder<String>(
///     future: LocalizationProvider.instance.translate(place.name),
///     builder: (context, snapshot) {
///       return Text(snapshot.data ?? place.name);
///     },
///   );
///
/// BETTER ✓ (With caching):
///   LocalizationBuilder(
///     builder: (context, localization) {
///       if (localization.currentLanguage == TranslationLanguage.english) {
///         return Text(place.name);  // No translation needed
///       }
///       // Use ListView to pre-translate all place names at once
///       return FutureBuilder<String>(
///         future: localization.translate(place.name),
///         builder: (context, snapshot) =>
///             Text(snapshot.data ?? place.name),
///       );
///     },
///   );
///
/// ============================================================================
/// EXAMPLE 3: Batch Translation (Multiple Locations)
/// ============================================================================
///
/// When displaying many places (search results, bookmarks, recommendations):
///
/// INEFFICIENT ✗:
///   for (final place in places) {
///     final translated = await localization.translate(place.name);
///     // One request per place - slow!
///   }
///
/// EFFICIENT ✓:
///   final placeNames = places.map((p) => p.name).toList();
///   final translations = await LocalizationProvider.instance
///       .translateBatch(placeNames);
///   
///   ListView.builder(
///     itemBuilder: (context, index) {
///       final translated = translations[placeNames[index]] ?? placeNames[index];
///       return Text(translated);
///     },
///   );
///
/// ============================================================================
/// EXAMPLE 4: Language-Specific Activity Cards
/// ============================================================================
///
/// class ActivityCardWithTranslation extends StatelessWidget {
///   final ActivityItem activity;
///
///   @override
///   Widget build(BuildContext context) {
///     return ListenableBuilder(
///       listenable: LocalizationProvider.instance,
///       builder: (context, _) {
///         return Card(
///           child: ListTile(
///             title: FutureBuilder<String>(
///               future: context.translate(activity.title),
///               builder: (_, snapshot) =>
///                   Text(snapshot.data ?? activity.title),
///             ),
///             subtitle: FutureBuilder<String>(
///               future: context.translate(activity.location),
///               builder: (_, snapshot) =>
///                   Text(snapshot.data ?? activity.location),
///             ),
///           ),
///         );
///       },
///     );
///   }
/// }
///
/// ============================================================================
/// EXAMPLE 5: Language Selection Integration
/// ============================================================================
///
/// In Profile or Settings View:
///
/// ListTile(
///   title: const Text('Language'),
///   subtitle: LocalizationBuilder(
///     builder: (context, localization) =>
///         Text(localization.currentLanguageName),
///   ),
///   onTap: () async {
///     final result = await showDialog<bool>(
///       context: context,
///       builder: (_) => const LanguageSettingsDialog(),
///     );
///     if (result == true && mounted) {
///       // UI automatically rebuilds due to ListenableBuilder
///       ScaffoldMessenger.of(context).showSnackBar(
///         const SnackBar(content: Text('Language changed')),
///       );
///     }
///   },
/// );
///
/// ============================================================================
/// EXAMPLE 6: Route Display with Localized Place Names
/// ============================================================================
///
/// // A10.4: System displays route with translated location names
///
/// class RouteDisplayView extends StatelessWidget {
///   final RouteData routeData;
///   final List<ActivityItem> activities;  // Contains place names
///
///   @override
///   Widget build(BuildContext context) {
///     return LocalizationBuilder(
///       builder: (context, localization) {
///         return ListView.builder(
///           itemCount: activities.length,
///           itemBuilder: (context, index) {
///             final activity = activities[index];
///
///             return ListTile(
///               // Translate place title
///               title: FutureBuilder<String>(
///                 future: localization.translate(activity.title),
///                 builder: (_, snapshot) =>
///                     Text(snapshot.data ?? activity.title),
///               ),
///               // Translate location
///               subtitle: FutureBuilder<String>(
///                 future: localization.translate(activity.location),
///                 builder: (_, snapshot) =>
///                     Text(snapshot.data ?? activity.location),
///               ),
///             );
///           },
///         );
///       },
///     );
///   }
/// }
///
/// ============================================================================
/// EXAMPLE 7: Searching with Translation
/// ============================================================================
///
/// // User searches for "Penang" in English
/// // App searches for "Penang", "槟城" (Chinese), "Pulau Pinang" (Malay), etc.
///
/// Future<void> searchLocations(String query) async {
///   // 1. Search in current language
///   var results = await repository.searchLocations(query);
///
///   // 2. Optionally translate location names to current language
///   final currentLanguage = LocalizationProvider.instance.currentLanguage;
///   if (currentLanguage != TranslationLanguage.english) {
///     for (final result in results) {
///       final translated = await LocalizationProvider.instance
///           .translate(result.name);
///       result.name = translated;  // Update UI with translated name
///     }
///   }
///
///   // 3. Display results
///   // ListView shows translated place names
/// }
///
/// ============================================================================
/// EXAMPLE 8: ViewModel Integration
/// ============================================================================
///
/// // In CollaborativePlanningViewModel:
///
/// Future<List<HeritagePlace>> getLocalizedPlaces(
///     List<HeritagePlace> places) async {
///   final localization = LocalizationProvider.instance;
///   final currentLang = localization.currentLanguage;
///
///   if (currentLang == TranslationLanguage.english) {
///     return places;  // No translation needed
///   }
///
///   // Batch translate all place names
///   final names = places.map((p) => p.name).toList();
///   final descriptions = places.map((p) => p.description).toList();
///
///   final translatedNames = await localization.translateBatch(names);
///   final translatedDesc = await localization.translateBatch(descriptions);
///
///   return [
///     for (int i = 0; i < places.length; i++)
///       places[i]
///         ..name = translatedNames[names[i]] ?? places[i].name
///         ..description = translatedDesc[descriptions[i]] ?? places[i].description,
///   ];
/// }
///
/// ============================================================================
/// INITIALIZATION IN main.dart
/// ============================================================================
///
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///
///   // Initialize Localization
///   LocalizationProvider.initialize(
///     googleTranslateApiKey: 'YOUR_GOOGLE_TRANSLATE_API_KEY',
///   );
///
///   // Initialize other services...
///   await SupabaseService.initialize(...);
///   GoogleTranslateService.initialize(apiKey: '...');
///
///   runApp(const MyApp());
/// }
///
/// ============================================================================
/// KEY PRINCIPLES
/// ============================================================================
///
/// 1. CollabMessages = System messages (no translation)
///    • All UC401 & UC402 messages already in CollabMessages
///    • Use verbatim strings, no tracking IDs
///    • No translation needed - same for all users
///
/// 2. Place Names & Descriptions = User-facing content (translate)
///    • Heritage place names: Translate if user language ≠ English
///    • Activity titles/locations: Translate based on user selection
///    • Descriptions & notes: Translate for better UX
///
/// 3. Performance Optimization
///    • Use FutureBuilder or LocalizationBuilder for async translation
///    • Batch translate multiple strings at once
///    • Cache translations in LocalizationProvider
///    • Return original text if translation fails
///
/// 4. Language Switching
///    • User selects language in settings
///    • LocalizationProvider.setLanguage() notifies all listeners
///    • Widgets using LocalizationBuilder automatically rebuild
///    • Cache persists (optional: save to SharedPreferences)
///
/// 5. Accessibility
///    • Always show original text as fallback
///    • Don't break UI if translation is slow
///    • Handle network errors gracefully
///    • Provide language selection in settings
///
/// ============================================================================
