import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_language.dart';
import '../../core/theme/nmb_colors.dart';
import '../../core/theme/nmb_typography.dart';
import '../../core/widgets/nmb_card.dart';
import '../../core/widgets/responsive_scaffold_body.dart';
import '../../models/app_user.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../services/auth_service.dart';
import '../../services/school_services_service.dart';

enum SchoolServiceSection { feedback, social, shiva }

class SchoolServicesScreen extends ConsumerStatefulWidget {
  const SchoolServicesScreen({
    super.key,
    this.section = SchoolServiceSection.feedback,
  });

  final SchoolServiceSection section;

  @override
  ConsumerState<SchoolServicesScreen> createState() =>
      _SchoolServicesScreenState();
}

class _SchoolServicesScreenState extends ConsumerState<SchoolServicesScreen> {
  final TextEditingController _feedback = TextEditingController();
  String _category = 'General';
  int _rating = 5;
  bool _sending = false;

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? NmbColors.danger : NmbColors.success,
    ));
  }

  Future<void> _sendFeedback() async {
    final AppUser? user = ref.read(myProfileProvider).valueOrNull;
    final AuthSession? session = ref.read(currentSessionProvider);
    final String message = _feedback.text.trim();
    if (message.isEmpty || user == null || session == null) {
      _message('Please write feedback first.', error: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(schoolServicesServiceProvider).submitFeedback(
            uid: session.uid,
            name: user.fullName,
            message: message,
            rating: _rating,
            category: _category,
          );
      _feedback.clear();
      _message('Feedback sent to the school. Thank you!');
    } catch (error) {
      _message('Feedback could not be sent: $error', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openLink(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      _message('This link is not configured yet.', error: true);
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _message('Could not open this link.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = switch (widget.section) {
      SchoolServiceSection.feedback => tr('Feedback', 'फीडबैक'),
      SchoolServiceSection.social => tr('Social Links', 'सोशल लिंक'),
      SchoolServiceSection.shiva => tr('Shivling', 'शिवलिंग'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      // Each section already owns a ListView. The default ResponsiveBody
      // scroll wrapper would nest it inside a SingleChildScrollView and leave
      // it with unbounded height on Android.
      body: ResponsiveBody(
        scrollable: false,
        child: switch (widget.section) {
          SchoolServiceSection.feedback => _feedbackBody(),
          SchoolServiceSection.social => _linksBody(isShiva: false),
          SchoolServiceSection.shiva => _shivlingBody(),
        },
      ),
    );
  }

  Widget _feedbackBody() => ListView(
        children: <Widget>[
          Text(tr('Share your experience', 'अपना अनुभव साझा करें'),
              style: NmbTypography.screenTitle),
          const SizedBox(height: 5),
          Text(tr('Your feedback goes directly to the school team.',
              'आपका फीडबैक सीधे स्कूल टीम तक जाएगा।'),
              style: NmbTypography.bodySecondary),
          const SizedBox(height: 16),
          NmbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const <String>[
                    'General',
                    'Teaching',
                    'Transport',
                    'Library',
                    'App'
                  ]
                      .map((String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ))
                      .toList(),
                  onChanged: (String? value) =>
                      setState(() => _category = value ?? 'General'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _feedback,
                  minLines: 5,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Your feedback',
                    hintText: 'Tell the school what can be improved…',
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: <Widget>[
                  const Text('Rating'),
                  const SizedBox(width: 8),
                  for (int i = 1; i <= 5; i++)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _rating = i),
                      icon: Icon(i <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded),
                      color: Colors.amber.shade700,
                    ),
                ]),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _sending ? null : _sendFeedback,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(_sending ? 'Sending…' : 'Send Feedback'),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _linksBody({required bool isShiva}) => StreamBuilder<List<Map<String, dynamic>>>(
        stream: ref.read(schoolServicesServiceProvider).watchSocialLinks(),
        builder: (BuildContext context,
            AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          final List<Map<String, dynamic>> defaults = isShiva
              ? SchoolServicesService.demoShivaLinks
              : SchoolServicesService.demoSocialLinks;
          final List<Map<String, dynamic>> links = snapshot.hasError ||
                  (snapshot.connectionState == ConnectionState.active &&
                      (snapshot.data?.isEmpty ?? true))
              ? defaults
              : (snapshot.data ?? defaults)
                  .where((Map<String, dynamic> item) => isShiva
                      ? '${item['platform']}'.toLowerCase() == 'shivling'
                      : '${item['platform']}'.toLowerCase() != 'shivling')
                  .toList();
          return ListView(
            children: <Widget>[
              NmbCard(
                child: Text(
                  isShiva
                      ? 'This is a separate Shivling devotional space, not a social-media link.'
                      : 'Official SRBS links verified from the school website. Tap a colorful card to open it.',
                  style: NmbTypography.bodySecondary,
                ),
              ),
              const SizedBox(height: 12),
              for (final Map<String, dynamic> link in links)
                _brandTile(link),
            ],
          );
        },
      );

  Widget _shivlingBody() => ListView(
        children: <Widget>[
          NmbCard(
            color: const Color(0xFFFFF1DC),
            child: Column(
              children: <Widget>[
                const Icon(Icons.self_improvement_rounded,
                    size: 70, color: Color(0xFFE17720)),
                const SizedBox(height: 10),
                Text(tr('Shivling', 'शिवलिंग'), style: NmbTypography.screenTitle),
                const SizedBox(height: 6),
                Text(
                  tr('A peaceful devotional space for the school community.',
                      'स्कूल समुदाय के लिए शांत और आध्यात्मिक स्थान।'),
                  textAlign: TextAlign.center,
                  style: NmbTypography.bodySecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NmbCard(
            child: Text(
              tr('School-admin content can be added here later, such as prayer timings, festival notices or school temple guidelines.',
                  'यहां स्कूल एडमिन प्रार्थना समय, त्योहार सूचना या स्कूल मंदिर के नियम जोड़ सकते हैं।'),
              style: NmbTypography.bodySecondary,
            ),
          ),
        ],
      );

  Widget _brandTile(Map<String, dynamic> link) {
    final String platform = '${link['platform']}'.toLowerCase();
    final String url = '${link['url'] ?? ''}';
    final Color color = switch (platform) {
      'youtube' => const Color(0xFFFF0033),
      'instagram' => const Color(0xFFE1306C),
      'facebook' => const Color(0xFF1877F2),
      'x' => Colors.black,
      'shivling' => const Color(0xFFFF7A00),
      _ => NmbColors.primary,
    };
    final String badge = switch (platform) {
      'youtube' => '▶',
      'instagram' => '◎',
      'facebook' => 'f',
      'x' => 'X',
      'shivling' => 'ॐ',
      _ => 'S',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NmbCard(
        onTap: url.isEmpty ? null : () => _openLink(url),
        child: Row(
          children: <Widget>[
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[color, color.withOpacity(0.58)],
                ),
                borderRadius: BorderRadius.circular(17),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: color.withOpacity(0.28), blurRadius: 10)
                ],
              ),
              child: Text(badge,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('${link['title']}', style: NmbTypography.cardTitle),
                  const SizedBox(height: 3),
                  Text(
                    url.isEmpty ? 'Not configured yet' : url,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: NmbTypography.bodySecondary,
                  ),
                ],
              ),
            ),
            Icon(url.isEmpty ? Icons.lock_outline : Icons.open_in_new_rounded,
                color: color),
          ],
        ),
      ),
    );
  }
}
