# How to Apply Localization to ALL Screens

## 🎯 Goal
Make **every screen** in the app respond to the user's selected language (English, Telugu, Hindi), including translating database content.

## ✅ What's Already Done

1. **Infrastructure Created:**
   - ✅ `LocalizedWidgetMixin` - Auto-rebuilds screens on language change
   - ✅ `ContentTranslationService` - Translates database content
   - ✅ `AppLocalizations` - Contains all UI translations
   - ✅ Affirmations page fully localized (example)

2. **Home Screen:**
   - ✅ Added `LocalizedWidgetMixin` to `_HomeScreenState`
   - ⚠️ Already uses `AppLocalizations` in many places
   - ⚠️ Needs mixin added to other State classes in the file

## 📋 Step-by-Step Process for Each Screen

### For ANY Screen File:

1. **Add imports at the top:**
```dart
import '../l10n/app_localizations.dart';
import '../widgets/localized_widget_mixin.dart';
// If screen displays database content:
import '../services/content_translation_service.dart';
```

2. **Add mixin to State class:**
```dart
// Before:
class _MyScreenState extends State<MyScreen> {

// After:
class _MyScreenState extends State<MyScreen> with LocalizedWidgetMixin {
```

3. **Get localization in build() method:**
```dart
@override
Widget build(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  // ... rest of build method
}
```

4. **Replace hardcoded strings:**
```dart
// Find all instances of:
Text('Some Text')
'Some String'

// Replace with:
Text(l10n?.someKey ?? 'Some Text')
l10n?.someKey ?? 'Some String'
```

5. **For database content, add translation service:**
```dart
class _MyScreenState extends State<MyScreen> with LocalizedWidgetMixin {
  final ContentTranslationService _translationService = ContentTranslationService.instance;
  
  // In build() or wherever you display DB content:
  final translatedText = _translationService.translateText(dbContent, context);
  Text(translatedText)
}
```

## 📝 Screen-by-Screen Checklist

### ✅ Completed
- [x] Affirmations Page
- [x] Settings Page  
- [x] Login Screen
- [x] Register Screen
- [x] Home Screen (partially - main state has mixin)

### 🔄 To Do (Apply pattern above)
- [ ] Home Screen (other State classes: `_DashboardPageState`, `_ChatWithCounsellorPageState`, `_ProfilePageState`)
- [ ] Assessment Page
- [ ] Breathing Page
- [ ] Meditation Page
- [ ] Music Page
- [ ] Journal Page
- [ ] Wellness Journal Page
- [ ] Wellness Plan Page
- [ ] Support Groups Page
- [ ] Expert Connect Page
- [ ] Professional Guidance Page
- [ ] Schedule Session Page
- [ ] Upcoming Sessions Page
- [ ] History Center Page
- [ ] Insights Reports Page
- [ ] MindCare Booster Page
- [ ] Advanced Care Support Page
- [ ] Guidelines Page
- [ ] Doctor Profiles Page
- [ ] Wallet Page
- [ ] Video Call Screen
- [ ] Audio Call Screen
- [ ] Chat History Viewer
- [ ] Call Details Viewer
- [ ] Forgot Password Screen
- [ ] Splash Screen

## 🔍 Finding Strings to Translate

### Method 1: Search for hardcoded strings
```bash
# In each screen file, look for:
Text('...')
'...'
"..."
```

### Method 2: Common patterns to find:
- AppBar titles
- Button labels
- Error messages
- Placeholder text
- Dialog titles and content
- SnackBar messages

## 📚 Adding Missing Translations

When you find a string that needs translation:

1. **Add to `lib/l10n/app_localizations.dart`:**

```dart
// In 'en' map:
'en': {
  'my_new_string': 'My New String',
  // ...
},

// In 'te' map:
'te': {
  'my_new_string': 'నా కొత్త స్ట్రింగ్',
  // ...
},

// In 'hi' map:
'hi': {
  'my_new_string': 'मेरी नई स्ट्रिंग',
  // ...
},
```

2. **Add getter:**
```dart
String get myNewString => translate('my_new_string');
```

3. **Use in screen:**
```dart
Text(l10n?.myNewString ?? 'My New String')
```

## 🎨 Complete Example

**Before:**
```dart
class MyScreen extends StatefulWidget {
  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  String? _dbContent;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('My Screen')),
      body: Column(
        children: [
          Text('Welcome'),
          if (_dbContent != null) Text(_dbContent!),
          ElevatedButton(
            onPressed: () {},
            child: Text('Save'),
          ),
        ],
      ),
    );
  }
}
```

**After:**
```dart
import '../l10n/app_localizations.dart';
import '../widgets/localized_widget_mixin.dart';
import '../services/content_translation_service.dart';

class MyScreen extends StatefulWidget {
  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> with LocalizedWidgetMixin {
  final ContentTranslationService _translationService = ContentTranslationService.instance;
  String? _dbContent;
  
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final translatedContent = _dbContent != null
        ? _translationService.translateText(_dbContent!, context)
        : null;
    
    return Scaffold(
      appBar: AppBar(title: Text(l10n?.myScreen ?? 'My Screen')),
      body: Column(
        children: [
          Text(l10n?.welcome ?? 'Welcome'),
          if (translatedContent != null) Text(translatedContent),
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

## 🚀 Quick Script to Find All Screens

Run this to see all screen files:
```bash
cd apps/app_user
find lib/screens -name "*.dart" -type f
```

## ⚡ Priority Order

1. **High Priority** (Most used):
   - Home Screen (complete)
   - All main navigation screens

2. **Medium Priority**:
   - Feature screens (Meditation, Breathing, etc.)
   - Settings and Profile

3. **Lower Priority**:
   - Utility screens (Splash, etc.)

## 📖 Testing

After localizing each screen:

1. Run the app
2. Go to Settings → Change language
3. Navigate to the screen
4. Verify all text updates
5. Test with all 3 languages

## 💡 Tips

- Use `l10n?.key ?? 'Fallback'` pattern for safety
- Database content should use `ContentTranslationService`
- UI strings should use `AppLocalizations`
- The mixin handles automatic rebuilds - you don't need to manually listen
- Add translations as you go - don't try to translate everything at once

## 🎯 Success Criteria

A screen is fully localized when:
- ✅ Mixin is added
- ✅ All hardcoded strings use `l10n?.key`
- ✅ Database content uses `ContentTranslationService`
- ✅ Screen updates immediately when language changes
- ✅ Works correctly in all 3 languages

