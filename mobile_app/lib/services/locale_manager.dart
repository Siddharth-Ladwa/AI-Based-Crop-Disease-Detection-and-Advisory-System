import 'package:flutter/material.dart';
import 'web_storage.dart';

/// Central singleton manager for application locale & onboarding state.
/// Persists preference in web localStorage (and in-memory fallback on mobile).
class LocaleManager {
  static final LocaleManager instance = LocaleManager._internal();
  static const String _langKey = 'krishiraksha_lang';
  static const String _onboardedKey = 'krishiraksha_onboarded';

  late final ValueNotifier<Locale> localeNotifier;

  LocaleManager._internal() {
    final saved = storageRead(_langKey);
    final initial = (saved == 'en') ? const Locale('en', 'US') : const Locale('kn', 'IN');
    localeNotifier = ValueNotifier<Locale>(initial);
  }

  Locale get currentLocale => localeNotifier.value;
  bool get isKannada => localeNotifier.value.languageCode.toLowerCase().startsWith('kn');
  String get languageCode => isKannada ? 'kn' : 'en';
  bool get hasSelectedLanguage => storageRead(_onboardedKey) == '1';

  void setLocale(Locale newLocale, {bool markOnboarded = true}) {
    final normalized = newLocale.languageCode.toLowerCase().startsWith('kn')
        ? const Locale('kn', 'IN')
        : const Locale('en', 'US');
    storageWrite(_langKey, normalized.languageCode);
    if (markOnboarded) {
      storageWrite(_onboardedKey, '1');
    }
    if (localeNotifier.value != normalized) {
      localeNotifier.value = normalized;
    }
  }

  void toggleLocale() {
    if (isKannada) {
      setLocale(const Locale('en', 'US'));
    } else {
      setLocale(const Locale('kn', 'IN'));
    }
  }
}
