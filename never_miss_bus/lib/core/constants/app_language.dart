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

/// Languages available in the SRBS app. English is the safe fallback for
/// legacy copy that has not yet been added to the translation catalog.
const List<SupportedLanguage> supportedLanguages = <SupportedLanguage>[
  // International languages
  SupportedLanguage(
      code: 'en', englishName: 'English', nativeName: 'English', flag: '🇬🇧'),
  SupportedLanguage(
      code: 'hi', englishName: 'Hindi', nativeName: 'हिंदी', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'mr', englishName: 'Marathi', nativeName: 'मराठी', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'ml', englishName: 'Malayalam', nativeName: 'മലയാളം', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'pa', englishName: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'or', englishName: 'Odia', nativeName: 'ଓଡ଼ିଆ', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'as', englishName: 'Assamese', nativeName: 'অসমীয়া', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'ur', englishName: 'Urdu', nativeName: 'اردو', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'sa', englishName: 'Sanskrit', nativeName: 'संस्कृतम्', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'mai', englishName: 'Maithili', nativeName: 'मैथिली', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'kok', englishName: 'Konkani', nativeName: 'कोंकणी', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'ks', englishName: 'Kashmiri', nativeName: 'कॉशुर', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'sd', englishName: 'Sindhi', nativeName: 'सिन्धी', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'sat', englishName: 'Santali', nativeName: 'ᱥᱟᱱᱛᱟᱲᱤ', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'doi', englishName: 'Dogri', nativeName: 'डोगरी', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'mni', englishName: 'Manipuri', nativeName: 'মৈতৈলোন্', flag: '🇮🇳'),
  SupportedLanguage(
      code: 'ne', englishName: 'Nepali', nativeName: 'नेपाली', flag: '🇳🇵'),
  SupportedLanguage(
      code: 'fr', englishName: 'French', nativeName: 'Français', flag: '🇫🇷'),
  SupportedLanguage(
      code: 'es', englishName: 'Spanish', nativeName: 'Español', flag: '🇪🇸'),
  SupportedLanguage(
      code: 'ar', englishName: 'Arabic', nativeName: 'العربية', flag: '🇸🇦'),
  SupportedLanguage(
      code: 'de', englishName: 'German', nativeName: 'Deutsch', flag: '🇩🇪'),
  SupportedLanguage(
      code: 'pt', englishName: 'Portuguese', nativeName: 'Português', flag: '🇵🇹'),
  SupportedLanguage(
      code: 'it', englishName: 'Italian', nativeName: 'Italiano', flag: '🇮🇹'),
  SupportedLanguage(
      code: 'ru', englishName: 'Russian', nativeName: 'Русский', flag: '🇷🇺'),
  SupportedLanguage(
      code: 'ja', englishName: 'Japanese', nativeName: '日本語', flag: '🇯🇵'),
  SupportedLanguage(
      code: 'ko', englishName: 'Korean', nativeName: '한국어', flag: '🇰🇷'),
  SupportedLanguage(
      code: 'zh', englishName: 'Chinese', nativeName: '中文', flag: '🇨🇳'),
  SupportedLanguage(
      code: 'tr', englishName: 'Turkish', nativeName: 'Türkçe', flag: '🇹🇷'),
  SupportedLanguage(
      code: 'fa', englishName: 'Persian', nativeName: 'فارسی', flag: '🇮🇷'),
];

final ValueNotifier<String> appLanguage = ValueNotifier<String>('en');

SupportedLanguage languageFor(String code) => supportedLanguages.firstWhere(
      (SupportedLanguage language) => language.code == code,
      orElse: () => supportedLanguages.first,
    );

String languageName(String code) => languageFor(code).nativeName;

// Core labels used before the rest of a screen is migrated to full ARB
// localization. These keep the language picker, role login and onboarding
// usable in every published language instead of silently showing Hindi/English.
const Map<String, Map<String, String>> _extendedCatalog =
    <String, Map<String, String>>{
  'ne': <String, String>{
    'Choose your language': 'आफ्नो भाषा छान्नुहोस्',
    'Who are you?': 'तपाईं को हुनुहुन्छ?',
    'Student': 'विद्यार्थी',
    'Teacher': 'शिक्षक',
    'Admin': 'व्यवस्थापक',
    'Driver': 'चालक',
    'Next': 'अर्को',
    'Continue': 'जारी राख्नुहोस्',
    'Forgot password?': 'पासवर्ड बिर्सनुभयो?',
  },
  'kn': <String, String>{
    'Choose your language': 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
    'Who are you?': 'ನೀವು ಯಾರು?',
    'Student': 'ವಿದ್ಯಾರ್ಥಿ',
    'Teacher': 'ಶಿಕ್ಷಕ',
    'Admin': 'ನಿರ್ವಾಹಕ',
    'Driver': 'ಚಾಲಕ',
    'Next': 'ಮುಂದೆ',
    'Continue': 'ಮುಂದುವರಿಸಿ',
    'Forgot password?': 'ಪಾಸ್‌ವರ್ಡ್ ಮರೆತಿರಾ?',
  },
  'ml': <String, String>{
    'Choose your language': 'നിങ്ങളുടെ ഭാഷ തിരഞ്ഞെടുക്കുക',
    'Who are you?': 'നിങ്ങൾ ആരാണ്?',
    'Student': 'വിദ്യാർത്ഥി',
    'Teacher': 'അധ്യാപകൻ',
    'Admin': 'അഡ്മിൻ',
    'Driver': 'ഡ്രൈവർ',
    'Next': 'അടുത്തത്',
    'Continue': 'തുടരുക',
    'Forgot password?': 'പാസ്‌വേഡ് മറന്നോ?',
  },
  'pa': <String, String>{
    'Choose your language': 'ਆਪਣੀ ਭਾਸ਼ਾ ਚੁਣੋ',
    'Who are you?': 'ਤੁਸੀਂ ਕੌਣ ਹੋ?',
    'Student': 'ਵਿਦਿਆਰਥੀ',
    'Teacher': 'ਅਧਿਆਪਕ',
    'Admin': 'ਪ੍ਰਬੰਧਕ',
    'Driver': 'ਡਰਾਈਵਰ',
    'Next': 'ਅੱਗੇ',
    'Continue': 'ਜਾਰੀ ਰੱਖੋ',
    'Forgot password?': 'ਪਾਸਵਰਡ ਭੁੱਲ ਗਏ?',
  },
  'or': <String, String>{
    'Choose your language': 'ଆପଣଙ୍କ ଭାଷା ବାଛନ୍ତୁ',
    'Who are you?': 'ଆପଣ କିଏ?',
    'Student': 'ଛାତ୍ର',
    'Teacher': 'ଶିକ୍ଷକ',
    'Admin': 'ପ୍ରଶାସକ',
    'Driver': 'ଚାଳକ',
    'Next': 'ପରବର୍ତ୍ତୀ',
    'Continue': 'ଜାରି ରଖନ୍ତୁ',
    'Forgot password?': 'ପାସୱାର୍ଡ ଭୁଲିଗଲେ?',
  },
  'as': <String, String>{
    'Choose your language': 'আপোনাৰ ভাষা বাছক',
    'Who are you?': 'আপুনি কোন?',
    'Student': 'ছাত্ৰ',
    'Teacher': 'শিক্ষক',
    'Admin': 'প্ৰশাসক',
    'Driver': 'চালক',
    'Next': 'পৰৱৰ্তী',
    'Continue': 'আগবাঢ়ক',
    'Forgot password?': 'পাছৱৰ্ড পাহৰিলে?',
  },
  'ur': <String, String>{
    'Choose your language': 'اپنی زبان منتخب کریں',
    'Who are you?': 'آپ کون ہیں؟',
    'Student': 'طالب علم',
    'Teacher': 'استاد',
    'Admin': 'منتظم',
    'Driver': 'ڈرائیور',
    'Next': 'اگلا',
    'Continue': 'جاری رکھیں',
    'Forgot password?': 'پاس ورڈ بھول گئے؟',
  },
  'pt': <String, String>{
    'Choose your language': 'Escolha o seu idioma',
    'Who are you?': 'Quem é você?',
    'Student': 'Aluno',
    'Teacher': 'Professor',
    'Admin': 'Administrador',
    'Driver': 'Motorista',
    'Next': 'Próximo',
    'Continue': 'Continuar',
    'Forgot password?': 'Esqueceu a senha?',
  },
  'it': <String, String>{
    'Choose your language': 'Scegli la lingua',
    'Who are you?': 'Chi sei?',
    'Student': 'Studente',
    'Teacher': 'Insegnante',
    'Admin': 'Amministratore',
    'Driver': 'Autista',
    'Next': 'Avanti',
    'Continue': 'Continua',
    'Forgot password?': 'Password dimenticata?',
  },
  'ru': <String, String>{
    'Choose your language': 'Выберите язык',
    'Who are you?': 'Кто вы?',
    'Student': 'Ученик',
    'Teacher': 'Учитель',
    'Admin': 'Администратор',
    'Driver': 'Водитель',
    'Next': 'Далее',
    'Continue': 'Продолжить',
    'Forgot password?': 'Забыли пароль?',
  },
  'ja': <String, String>{
    'Choose your language': '言語を選択',
    'Who are you?': 'あなたは誰ですか？',
    'Student': '生徒',
    'Teacher': '教師',
    'Admin': '管理者',
    'Driver': '運転手',
    'Next': '次へ',
    'Continue': '続ける',
    'Forgot password?': 'パスワードをお忘れですか？',
  },
  'ko': <String, String>{
    'Choose your language': '언어 선택',
    'Who are you?': '당신은 누구입니까?',
    'Student': '학생',
    'Teacher': '교사',
    'Admin': '관리자',
    'Driver': '운전기사',
    'Next': '다음',
    'Continue': '계속',
    'Forgot password?': '비밀번호를 잊으셨나요?',
  },
  'zh': <String, String>{
    'Choose your language': '选择语言',
    'Who are you?': '您是谁？',
    'Student': '学生',
    'Teacher': '教师',
    'Admin': '管理员',
    'Driver': '司机',
    'Next': '下一步',
    'Continue': '继续',
    'Forgot password?': '忘记密码？',
  },
  'tr': <String, String>{
    'Choose your language': 'Dilinizi seçin',
    'Who are you?': 'Kimsiniz?',
    'Student': 'Öğrenci',
    'Teacher': 'Öğretmen',
    'Admin': 'Yönetici',
    'Driver': 'Sürücü',
    'Next': 'İleri',
    'Continue': 'Devam et',
    'Forgot password?': 'Şifrenizi mi unuttunuz?',
  },
  'fa': <String, String>{
    'Choose your language': 'زبان خود را انتخاب کنید',
    'Who are you?': 'شما چه کسی هستید؟',
    'Student': 'دانش‌آموز',
    'Teacher': 'معلم',
    'Admin': 'مدیر',
    'Driver': 'راننده',
    'Next': 'بعدی',
    'Continue': 'ادامه',
    'Forgot password?': 'رمز عبور را فراموش کرده‌اید؟',
  },
};

/// Translation catalog for high-traffic navigation/auth copy. All screens
/// must use this helper (or the app's localized data fields); a missing key
/// intentionally falls back to English instead of showing a fake translation.
const Map<String, Map<String, String>> _catalog = <String, Map<String, String>>{
  'bn': <String, String>{
    'Choose your language': 'আপনার ভাষা বেছে নিন',
    'Who are you?': 'আপনি কে?',
    'Student': 'শিক্ষার্থী',
    'Teacher': 'শিক্ষক',
    'Admin': 'অ্যাডমিন',
    'Driver': 'ড্রাইভার',
    'Next': 'পরবর্তী',
    'Continue': 'চালিয়ে যান',
    'Forgot password?': 'পাসওয়ার্ড ভুলে গেছেন?',
  },
  'te': <String, String>{
    'Choose your language': 'మీ భాషను ఎంచుకోండి',
    'Who are you?': 'మీరు ఎవరు?',
    'Student': 'విద్యార్థి',
    'Teacher': 'ఉపాధ్యాయుడు',
    'Admin': 'అడ్మిన్',
    'Driver': 'డ్రైవర్',
    'Next': 'తదుపరి',
    'Continue': 'కొనసాగించండి',
    'Forgot password?': 'పాస్‌వర్డ్ మర్చిపోయారా?',
  },
  'mr': <String, String>{
    'Choose your language': 'तुमची भाषा निवडा',
    'Who are you?': 'तुम्ही कोण आहात?',
    'Student': 'विद्यार्थी',
    'Teacher': 'शिक्षक',
    'Admin': 'प्रशासक',
    'Driver': 'चालक',
    'Next': 'पुढे',
    'Continue': 'सुरू ठेवा',
    'Forgot password?': 'पासवर्ड विसरलात?',
  },
  'ta': <String, String>{
    'Choose your language': 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்',
    'Who are you?': 'நீங்கள் யார்?',
    'Student': 'மாணவர்',
    'Teacher': 'ஆசிரியர்',
    'Admin': 'நிர்வாகி',
    'Driver': 'ஓட்டுநர்',
    'Next': 'அடுத்து',
    'Continue': 'தொடரவும்',
    'Forgot password?': 'கடவுச்சொல்லை மறந்துவிட்டீர்களா?',
  },
  'gu': <String, String>{
    'Choose your language': 'તમારી ભાષા પસંદ કરો',
    'Who are you?': 'તમે કોણ છો?',
    'Student': 'વિદ્યાર્થી',
    'Teacher': 'શિક્ષક',
    'Admin': 'એડમિન',
    'Driver': 'ડ્રાઇવર',
    'Next': 'આગળ',
    'Continue': 'ચાલુ રાખો',
    'Forgot password?': 'પાસવર્ડ ભૂલી ગયા?',
  },
  'fr': <String, String>{
    'Choose your language': 'Choisissez votre langue',
    'Who are you?': 'Qui êtes-vous ?',
    'Student': 'Élève',
    'Teacher': 'Enseignant',
    'Admin': 'Administrateur',
    'Driver': 'Conducteur',
    'Next': 'Suivant',
    'Continue': 'Continuer',
    'Forgot password?': 'Mot de passe oublié ?',
  },
  'es': <String, String>{
    'Choose your language': 'Elige tu idioma',
    'Who are you?': '¿Quién eres?',
    'Student': 'Estudiante',
    'Teacher': 'Profesor',
    'Admin': 'Administrador',
    'Driver': 'Conductor',
    'Next': 'Siguiente',
    'Continue': 'Continuar',
    'Forgot password?': '¿Olvidaste tu contraseña?',
  },
  'de': <String, String>{
    'Choose your language': 'Sprache auswählen',
    'Who are you?': 'Wer bist du?',
    'Student': 'Schüler',
    'Teacher': 'Lehrer',
    'Admin': 'Administrator',
    'Driver': 'Fahrer',
    'Next': 'Weiter',
    'Continue': 'Fortfahren',
    'Forgot password?': 'Passwort vergessen?',
  },
  'ar': <String, String>{
    'Choose your language': 'اختر لغتك',
    'Who are you?': 'من أنت؟',
    'Student': 'طالب',
    'Teacher': 'معلم',
    'Admin': 'مسؤول',
    'Driver': 'سائق',
    'Next': 'التالي',
    'Continue': 'متابعة',
    'Forgot password?': 'هل نسيت كلمة المرور؟',
  },
};

String tr(String en, String hi) {
  final String code = appLanguage.value;
  if (code == 'hi') return hi;
  if (code == 'en') return en;
  return _extendedCatalog[code]?[en] ?? _catalog[code]?[en] ?? en;
}

/// Use Flutter's date/Material locale when it is available. For languages
/// without SDK MaterialLocalizations, use one consistent English fallback
/// instead of mixing Hindi and English labels on the same screen.
Locale localeForLanguage(String code) {
  const Set<String> materialCodes = <String>{
    'en', 'hi', 'bn', 'ta', 'te', 'mr', 'gu', 'kn', 'ml', 'pa', 'ur',
    'fr', 'es', 'de', 'it', 'pt', 'ar', 'ru', 'ja', 'ko', 'zh',
  };
  return Locale(materialCodes.contains(code) ? code : 'en');
}

const List<Locale> supportedMaterialLocales = <Locale>[
  Locale('en'),
  Locale('hi'),
  Locale('bn'),
  Locale('ta'),
  Locale('te'),
  Locale('mr'),
  Locale('gu'),
  Locale('kn'),
  Locale('ml'),
  Locale('pa'),
  Locale('ur'),
  Locale('fr'),
  Locale('es'),
  Locale('de'),
  Locale('it'),
  Locale('pt'),
  Locale('ar'),
  Locale('ru'),
  Locale('ja'),
  Locale('ko'),
  Locale('zh'),
];
