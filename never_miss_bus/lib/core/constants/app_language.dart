import 'dart:ui';

import 'package:flutter/foundation.dart';

class SupportedLanguage {
  const SupportedLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.flag,
  });

  final String code;
  final String englishName;
  final String nativeName;
  final String flag;
}

/// SRBS app languages: intentionally limited to the two supported languages.
const List<SupportedLanguage> supportedLanguages = <SupportedLanguage>[
  SupportedLanguage(
    code: 'en',
    englishName: 'English',
    nativeName: 'English',
    flag: '🇬🇧',
  ),
  SupportedLanguage(
    code: 'hi',
    englishName: 'Hindi',
    nativeName: 'हिंदी',
    flag: '🇮🇳',
  ),
];

final ValueNotifier<String> appLanguage = ValueNotifier<String>('en');

/// Prevents the asynchronous app bootstrap read from overwriting a language
/// that the user has just selected on the current run.
bool languageChosenThisRun = false;

void setAppLanguage(String code, {bool userSelected = true}) {
  final String normalized = code == 'hi' ? 'hi' : 'en';
  if (userSelected) languageChosenThisRun = true;
  if (appLanguage.value != normalized) appLanguage.value = normalized;
}

SupportedLanguage languageFor(String code) => supportedLanguages.firstWhere(
      (SupportedLanguage language) => language.code == code,
      orElse: () => supportedLanguages.first,
    );

String languageName(String code) => languageFor(code).nativeName;

/// Two-language translation helper used by migrated screens.
/// English is the safe fallback for legacy copy that is not yet migrated.
String tr(String en, String hi) => appLanguage.value == 'hi' ? hi : en;

Locale localeForLanguage(String code) => Locale(code == 'hi' ? 'hi' : 'en');

const List<Locale> supportedMaterialLocales = <Locale>[
  Locale('en'),
  Locale('hi'),
];
