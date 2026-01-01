// """
// Mixin for widgets that need to automatically rebuild when language changes.
// Use this mixin in State classes to make screens respond to language changes.
// """
import 'package:flutter/material.dart';
import '../services/language_service.dart';

mixin LocalizedWidgetMixin<T extends StatefulWidget> on State<T> {
  final LanguageService _languageService = LanguageService.instance;

  @override
  void initState() {
    super.initState();
    _languageService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    _languageService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {});
    }
  }
}

