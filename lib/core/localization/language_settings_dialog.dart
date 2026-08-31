/// Language Settings Dialog
/// Allows users to select language from app settings
/// Integrated with LocalizationProvider for global language switching
library;

import 'package:flutter/material.dart';

import '../../data_layer/Service Managers/Remote Services/google_translate_service.dart';
import 'localization_provider.dart';

class LanguageSettingsDialog extends StatefulWidget {
  const LanguageSettingsDialog({super.key});

  @override
  State<LanguageSettingsDialog> createState() => _LanguageSettingsDialogState();
}

class _LanguageSettingsDialogState extends State<LanguageSettingsDialog> {
  late TranslationLanguage _selectedLanguage;

  @override
  void initState() {
    super.initState();
    _selectedLanguage = LocalizationProvider.instance.currentLanguage;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Language'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: LocalizationProvider.instance.supportedLanguages.length,
          itemBuilder: (context, index) {
            final language =
                LocalizationProvider.instance.supportedLanguages[index];
            final isSelected = language == _selectedLanguage;

            return ListTile(
              title: Text(language.displayName),
              subtitle: Text('(${language.code})'),
              trailing: isSelected
                  ? const Icon(Icons.check, color: Colors.blue)
                  : null,
              selected: isSelected,
              onTap: () {
                setState(() {
                  _selectedLanguage = language;
                });
              },
            );
          },
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            final success = await LocalizationProvider.instance
                .setLanguage(_selectedLanguage);
            if (mounted) {
              Navigator.pop(context, success);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Language changed to ${_selectedLanguage.displayName}',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            }
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

/// Language Settings Section for Settings Page
class LanguageSettingsSection extends StatelessWidget {
  const LanguageSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationProvider.instance,
      builder: (context, child) => Column(
        children: <Widget>[
          ListTile(
            title: const Text('Language'),
            subtitle: Text(
              LocalizationProvider.instance.currentLanguageName,
            ),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => _showLanguageSelection(context),
          ),
        ],
      ),
    );
  }

  void _showLanguageSelection(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (context) => const LanguageSettingsDialog(),
    );
  }
}
