import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_language.dart';
import '../../core/theme/nmb_colors.dart';
import '../../core/theme/nmb_typography.dart';

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});

  Future<void> _choose(BuildContext context, String language) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('nmb_lang', language);
    appLanguage.value = language;
    if (context.mounted) context.go('/role-select');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFEAF3FF),
        appBar: AppBar(
          title: Text(tr('Choose your language', 'अपनी भाषा चुनें')),
          backgroundColor: Colors.transparent,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x2417233B),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    Image.asset('assets/images/school_logo_transparent.png',
                        width: 58, height: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        tr('Choose the language for your school experience.',
                            'अपने स्कूल अनुभव के लिए भाषा चुनें।'),
                        style: NmbTypography.bodySecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(tr('Indian languages', 'भारतीय भाषाएं'),
                  style: NmbTypography.sectionTitle),
              const SizedBox(height: 10),
              _LanguageGrid(
                languages: supportedLanguages
                    .where((SupportedLanguage l) => l.code != 'en' &&
                        l.code != 'ne' &&
                        <String>{
                          'hi',
                          'bn',
                          'te',
                          'mr',
                          'ta',
                          'gu',
                          'kn',
                          'ml',
                          'pa',
                          'or',
                          'as',
                          'ur',
                          'sa',
                          'mai',
                          'kok',
                          'ks',
                          'sd',
                          'sat',
                          'doi',
                          'mni',
                        }.contains(l.code))
                    .toList(),
                onChoose: (SupportedLanguage language) =>
                    _choose(context, language.code),
              ),
              const SizedBox(height: 22),
              Text(
                  tr('International and other languages',
                      'अंतरराष्ट्रीय और अन्य भाषाएं'),
                  style: NmbTypography.sectionTitle),
              const SizedBox(height: 10),
              _LanguageGrid(
                languages: supportedLanguages
                    .where((SupportedLanguage l) =>
                        !<String>{
                          'hi',
                          'bn',
                          'te',
                          'mr',
                          'ta',
                          'gu',
                          'kn',
                          'ml',
                          'pa',
                          'or',
                          'as',
                          'ur',
                          'sa',
                          'mai',
                          'kok',
                          'ks',
                          'sd',
                          'sat',
                          'doi',
                          'mni',
                        }.contains(l.code))
                    .toList(),
                onChoose: (SupportedLanguage language) =>
                    _choose(context, language.code),
              ),
            ],
          ),
        ),
      );
}

class _LanguageGrid extends StatelessWidget {
  const _LanguageGrid({required this.languages, required this.onChoose});
  final List<SupportedLanguage> languages;
  final ValueChanged<SupportedLanguage> onChoose;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: languages.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.35,
        ),
        itemBuilder: (_, int index) {
          final SupportedLanguage language = languages[index];
          return ValueListenableBuilder<String>(
            valueListenable: appLanguage,
            builder: (_, String current, __) => InkWell(
              onTap: () => onChoose(language),
              borderRadius: BorderRadius.circular(15),
              child: Ink(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: current == language.code
                      ? NmbColors.primarySoft
                      : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: current == language.code
                        ? NmbColors.primary
                        : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Text(language.flag, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(language.nativeName,
                              overflow: TextOverflow.ellipsis,
                              style: NmbTypography.cardTitle),
                          Text(language.englishName,
                              overflow: TextOverflow.ellipsis,
                              style: NmbTypography.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
