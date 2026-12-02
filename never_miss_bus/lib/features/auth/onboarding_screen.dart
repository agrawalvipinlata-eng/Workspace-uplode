import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_language.dart';
import '../../core/constants/nmb_constants.dart';
import '../../core/theme/nmb_colors.dart';
import '../../core/theme/nmb_typography.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _index = 0;

  static const List<_OnboardingSlide> _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      image: 'assets/images/onboarding_learning.png',
      icon: Icons.auto_awesome_rounded,
      titleEn: 'Our guiding vision',
      titleHi: 'हमारा मार्गदर्शक विचार',
      bodyEn:
          'A school built on guidance, values and a clear vision for every child.',
      bodyHi:
          'हर बच्चे के मार्गदर्शन, संस्कार और उज्ज्वल भविष्य के लिए समर्पित विद्यालय।',
      color: Color(0xFFEAF3FF),
    ),
    _OnboardingSlide(
      image: 'assets/images/onboarding_connected_school.png',
      icon: Icons.groups_rounded,
      titleEn: 'Our students, our strength',
      titleHi: 'हमारे विद्यार्थी, हमारी शक्ति',
      bodyEn:
          'We learn together, grow together and respect every student’s unique potential.',
      bodyHi:
          'हम साथ सीखते हैं, साथ बढ़ते हैं और हर विद्यार्थी की विशेष क्षमता का सम्मान करते हैं।',
      color: Color(0xFFE5F7ED),
    ),
    _OnboardingSlide(
      image: 'assets/images/onboarding_bus_tracking.png',
      icon: Icons.directions_bus_rounded,
      titleEn: 'Safer journeys every day',
      titleHi: 'हर दिन सुरक्षित यात्रा',
      bodyEn:
          'Track school transport, follow route updates and stay connected with every journey.',
      bodyHi:
          'स्कूल ट्रांसपोर्ट ट्रैक करें, रूट अपडेट देखें और हर यात्रा से जुड़े रहें।',
      color: Color(0xFFFFF0DD),
    ),
    _OnboardingSlide(
      image: 'assets/images/onboarding_learning.png',
      icon: Icons.menu_book_rounded,
      titleEn: 'Learning beyond the classroom',
      titleHi: 'कक्षा से आगे सीखना',
      bodyEn:
          'Keep timetables, homework, results, attendance and the school library in one place.',
      bodyHi:
          'टाइमटेबल, होमवर्क, रिज़ल्ट, अटेंडेंस और स्कूल लाइब्रेरी एक ही जगह पर रखें।',
      color: Color(0xFFF4EAFF),
    ),
    _OnboardingSlide(
      image: 'assets/images/onboarding_connected_school.png',
      icon: Icons.school_rounded,
      titleEn: 'One connected school community',
      titleHi: 'एक जुड़ा हुआ स्कूल समुदाय',
      bodyEn:
          'SRBS International School exists to help students learn confidently, travel safely and grow with strong values.',
      bodyHi:
          'SRBS International School का उद्देश्य विद्यार्थियों को आत्मविश्वास से सीखने, सुरक्षित यात्रा करने और अच्छे संस्कारों के साथ आगे बढ़ने में मदद करना है।',
      color: Color(0xFFFFE9EC),
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('srbs_onboarding_seen_v2', true);
    if (!mounted) return;
    context.go('/language');
  }

  void _next() {
    if (_index == _slides.length - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final _OnboardingSlide slide = _slides[_index];
    return Scaffold(
      backgroundColor: slide.color,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 4),
              child: Row(
                children: <Widget>[
                  Image.asset('assets/images/school_logo_transparent.png',
                      width: 34, height: 34, fit: BoxFit.contain),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(NmbConstants.schoolName,
                        style: NmbTypography.cardTitle),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (int value) => setState(() => _index = value),
                itemBuilder: (BuildContext context, int index) {
                  final _OnboardingSlide item = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          height: MediaQuery.sizeOf(context).height * 0.42,
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x2417233B),
                                blurRadius: 24,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Image.asset(item.image, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 22),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: Icon(item.icon,
                              color: NmbColors.primary, size: 28),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tr(item.titleEn, item.titleHi),
                          textAlign: TextAlign.center,
                          style: NmbTypography.screenTitle.copyWith(
                            color: NmbColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr(item.bodyEn, item.bodyHi),
                          textAlign: TextAlign.center,
                          style: NmbTypography.bodySecondary,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          color: slide.color,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 8,
                      width: i == _index ? 25 : 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? NmbColors.primary
                            : NmbColors.primary.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: _next,
                  icon: Icon(
                    _index == _slides.length - 1
                        ? Icons.login_rounded
                        : Icons.arrow_forward_rounded,
                    size: 24,
                  ),
                  label: Text(
                    _index == _slides.length - 1
                        ? tr('LOGIN  •  लॉगिन', 'लॉगिन  •  LOGIN')
                        : tr('NEXT  •  आगे', 'आगे  •  NEXT'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.image,
    required this.icon,
    required this.titleEn,
    required this.titleHi,
    required this.bodyEn,
    required this.bodyHi,
    required this.color,
  });

  final String image;
  final IconData icon;
  final String titleEn;
  final String titleHi;
  final String bodyEn;
  final String bodyHi;
  final Color color;
}
