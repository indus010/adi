# Complete Localization Guide for All Screens

This guide explains how to make **every screen** in the app respond to the user's selected language, including translating database content.

## 🎯 Overview

The app supports three languages:
- **English** (en_US)
- **Telugu** (te_IN) - తెలుగు
- **Hindi** (hi_IN) - हिंदी

When a user changes language in Settings, **all screens** should automatically update to show content in the selected language.

## 📁 Key Files

1. **`lib/services/language_service.dart`** - Manages language state
2. **`lib/l10n/app_localizations.dart`** - Contains all UI string translations
3. **`lib/services/content_translation_service.dart`** - Translates database content
4. **`lib/widgets/localized_widget_mixin.dart`** - Mixin for automatic language change handling

## 🔧 How to Localize a Screen

### Step 1: Add the LocalizedWidgetMixin

```dart
import '../widgets/localized_widget_mixin.dart';

class MyScreen extends StatefulWidget {
  // ...
}

class _MyScreenState extends State<MyScreen> with LocalizedWidgetMixin {
  // This mixin automatically rebuilds the screen when language changes
  // ...
}
```

### Step 2: Import AppLocalizations

```dart
import '../l10n/app_localizations.dart';
```

### Step 3: Get Localization in build() method

```dart
@override
Widget build(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  
  return Scaffold(
    appBar: AppBar(
      title: Text(l10n?.myScreenTitle ?? 'My Screen'), // Use ?? for fallback
    ),
    // ...
  );
}
```

### Step 4: Replace Hardcoded Strings

**Before:**
```dart
Text('Welcome')
ElevatedButton(
  onPressed: () {},
  child: Text('Save'),
)
```

**After:**
```dart
Text(l10n?.welcome ?? 'Welcome')
ElevatedButton(
  onPressed: () {},
  child: Text(l10n?.save ?? 'Save'),
)
```

### Step 5: Translate Database Content

For content that comes from the database (like affirmations, articles, etc.):

```dart
import '../services/content_translation_service.dart';

class _MyScreenState extends State<MyScreen> with LocalizedWidgetMixin {
  final ContentTranslationService _translationService = ContentTranslationService.instance;
  
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dbText = "Some text from database";
    final translatedText = _translationService.translateText(dbText, context);
    
    return Text(translatedText);
  }
}
```

## 📝 Adding New Translations

### For UI Strings (Buttons, Labels, etc.)

1. Open `lib/l10n/app_localizations.dart`
2. Add the key to all three language maps (en, te, hi):

```dart
'en': {
  'my_new_string': 'My New String',
  // ...
},
'te': {
  'my_new_string': 'నా కొత్త స్ట్రింగ్',
  // ...
},
'hi': {
  'my_new_string': 'मेरी नई स्ट्रिंग',
  // ...
},
```

3. Add a getter method:

```dart
String get myNewString => translate('my_new_string');
```

4. Use it in your screen:

```dart
Text(l10n?.myNewString ?? 'My New String')
```

### For Database Content (Affirmations, etc.)

1. Open `lib/services/content_translation_service.dart`
2. Add translations to `_affirmationTranslations` map:

```dart
static const Map<String, Map<String, String>> _affirmationTranslations = {
  'te': {
    'english text from database': 'తెలుగు అనువాదం',
    // ...
  },
  'hi': {
    'english text from database': 'हिंदी अनुवाद',
    // ...
  },
};
```

## ✅ Checklist for Each Screen

- [ ] Add `LocalizedWidgetMixin` to State class
- [ ] Import `app_localizations.dart`
- [ ] Get `l10n` in `build()` method
- [ ] Replace all hardcoded strings with `l10n?.key ?? 'Fallback'`
- [ ] For database content, use `ContentTranslationService`
- [ ] Test language change in Settings
- [ ] Verify all text updates when language changes

## 🎨 Example: Complete Screen Localization

```dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/content_translation_service.dart';
import '../widgets/localized_widget_mixin.dart';

class ExampleScreen extends StatefulWidget {
  const ExampleScreen({super.key});

  @override
  State<ExampleScreen> createState() => _ExampleScreenState();
}

class _ExampleScreenState extends State<ExampleScreen> with LocalizedWidgetMixin {
  final ContentTranslationService _translationService = ContentTranslationService.instance;
  String? _dbContent; // Content from database

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final translatedContent = _dbContent != null
        ? _translationService.translateText(_dbContent!, context)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.exampleScreen ?? 'Example Screen'),
      ),
      body: Column(
        children: [
          Text(l10n?.welcome ?? 'Welcome'),
          if (translatedContent != null)
            Text(translatedContent),
          ElevatedButton(
            onPressed: () {},
            child: Text(l10n?.save ?? 'Save'),
          ),
        ],
      ),
    );
  }
}
```

## 🔄 How Language Changes Work

1. User selects language in Settings
2. `LanguageService` updates the locale
3. `LanguageService` notifies all listeners
4. Screens with `LocalizedWidgetMixin` automatically call `setState()`
5. `build()` method runs again with new locale
6. `AppLocalizations.of(context)` returns translations for new language
7. UI updates with translated strings

## 📚 Current Status

### ✅ Fully Localized Screens
- Settings Page
- Login Screen
- Register Screen
- Affirmations Page (with database content translation)

### 🔄 Needs Localization
- Home Screen
- All other screens (apply the pattern above)

## 🚀 Quick Start

To localize a new screen:

1. Add `with LocalizedWidgetMixin` to State class
2. Import `app_localizations.dart`
3. Get `l10n` in `build()`
4. Replace strings with `l10n?.key ?? 'Fallback'`
5. For database content, use `ContentTranslationService`

That's it! The screen will automatically update when the user changes language.

