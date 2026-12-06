import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_language.dart';
import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';
import '../../../core/widgets/responsive_scaffold_body.dart';

class StudentModulesScreen extends StatefulWidget {
  const StudentModulesScreen({super.key});

  @override
  State<StudentModulesScreen> createState() => _StudentModulesScreenState();
}

class _StudentModulesScreenState extends State<StudentModulesScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  static const List<_ModuleGroup> _groups = <_ModuleGroup>[
    _ModuleGroup('Academics', Icons.school_rounded, <_ModuleItem>[
      _ModuleItem('Exam & Result', 'Marks, grades and percentage',
          Icons.assessment_rounded, '/student/home/results'),
      _ModuleItem('Timetable', 'Weekly class periods', Icons.schedule_rounded,
          '/student/home/timetable'),
      _ModuleItem('Notice Board', 'School and class announcements',
          Icons.campaign_rounded, '/student/home/notices'),
      _ModuleItem('Fee receipts', 'Paid, due and payment history',
          Icons.receipt_long_rounded, '/student/home/fees'),
      _ModuleItem('Attendance', 'View your attendance',
          Icons.fact_check_rounded, '/student/home/attendance'),
    ]),
    _ModuleGroup('Learning Hub', Icons.auto_stories_rounded, <_ModuleItem>[
      _ModuleItem('Library', 'Legal books and audio learning',
          Icons.local_library_rounded, '/student/home/library'),
      _ModuleItem('Homework', 'Daily class work', Icons.menu_book_rounded,
          '/student/home/homework'),
      _ModuleItem('Class Teacher Information', 'Name, photo and phone number',
          Icons.co_present_rounded, '/student/home/class-teacher'),
      _ModuleItem('My Progress', 'Attendance, results and growth',
          Icons.insights_rounded, '/student/home/progress'),
      _ModuleItem('Daily diary', 'Teacher diary and notes',
          Icons.edit_note_rounded, '/student/home/homework'),
      _ModuleItem('Class remarks', 'Homework and achievement notes',
          Icons.star_rounded, '/student/profile'),
    ]),
    _ModuleGroup('Bus & Safety', Icons.directions_bus_rounded, <_ModuleItem>[
      _ModuleItem('Track my bus', 'Live location and ETA', Icons.map_rounded,
          '/student/map'),
      _ModuleItem('My stop', 'Route and stop details', Icons.pin_drop_rounded,
          '/student/home/stops'),
      _ModuleItem('Bus schedule', 'Stops and timings', Icons.schedule_rounded,
          '/student/home/bus'),
      _ModuleItem('School contacts', 'Call or email the school',
          Icons.contacts_rounded, '/student/profile'),
    ]),
    _ModuleGroup('School Connect', Icons.forum_rounded, <_ModuleItem>[
      _ModuleItem('Feedback', 'Send feedback to school', Icons.feedback_rounded,
          '/student/home/feedback'),
      _ModuleItem('Social Links', 'Website and official social pages',
          Icons.public_rounded, '/student/home/social-links'),
      _ModuleItem('Shivling', 'School devotional space',
          Icons.self_improvement_rounded, '/student/home/shivling'),
      _ModuleItem('Ask SRBS AI', 'Ask questions and clear your doubts',
          Icons.auto_awesome_rounded, '/student/home/ai-doubt'),
      _ModuleItem('Notifications', 'Announcements and alerts',
          Icons.notifications_rounded, '/student/alerts'),
      _ModuleItem('Leave application', 'Apply and track leave',
          Icons.event_available_rounded, '/student/home/leave'),
      _ModuleItem('My profile', 'Personal and parent details',
          Icons.person_rounded, '/student/profile'),
      _ModuleItem('Customize home', 'Show, hide and reorder cards',
          Icons.tune_rounded, '/student/home/customize'),
    ]),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    final List<_ModuleGroup> visible = _groups
        .map((_ModuleGroup group) => _ModuleGroup(
              group.title,
              group.icon,
              group.items
                  .where((_ModuleItem item) =>
                      q.isEmpty ||
                      item.title.toLowerCase().contains(q) ||
                      item.subtitle.toLowerCase().contains(q))
                  .toList(),
            ))
        .where((_ModuleGroup group) => group.items.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Modules', 'मॉड्यूल्स')),
        actions: <Widget>[
          IconButton(
            tooltip: tr('Customize home', 'होम कस्टमाइज़'),
            onPressed: () => context.go('/student/home/customize'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: ResponsiveBody(
        scrollable: false,
        child: ListView(
          children: <Widget>[
            Text(
              tr('Everything for your school day', 'स्कूल के सभी ज़रूरी फीचर'),
              style: NmbTypography.screenTitle,
            ),
            const SizedBox(height: 4),
            Text(
              tr('Search a feature or choose a category below.',
                  'फीचर खोजें या नीचे category चुनें।'),
              style: NmbTypography.bodySecondary,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _search,
              onChanged: (String value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: tr('Search modules', 'मॉड्यूल खोजें'),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => context.go('/student/home/ai-doubt'),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFF0B6B47), Color(0xFF18A66D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFF0B6B47).withOpacity(.2),
                        blurRadius: 14,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 54,
                        height: 54,
                        padding: const EdgeInsets.all(7),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/school_logo_transparent.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.auto_awesome_rounded,
                              color: Color(0xFF0B6B47),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tr('Ask SRBS AI', 'SRBS AI से पूछें'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr('Your school learning companion',
                                  'आपका school learning companion'),
                              style: TextStyle(
                                color: Colors.white.withOpacity(.86),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            for (final _ModuleGroup group in visible) ...<Widget>[
              Row(
                children: <Widget>[
                  Icon(group.icon, color: NmbColors.primary),
                  const SizedBox(width: 8),
                  Text(group.title, style: NmbTypography.sectionTitle),
                ],
              ),
              const SizedBox(height: 10),
              NmbCard(
                padding: const EdgeInsets.all(12),
                child: GridView.builder(
                  itemCount: group.items.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.45,
                  ),
                  itemBuilder: (BuildContext _, int index) {
                    final _ModuleItem item = group.items[index];
                    final List<Color> colors = <Color>[
                      const Color(0xFFE5F7ED),
                      const Color(0xFFEAF3FF),
                      const Color(0xFFFFF0DD),
                      const Color(0xFFF4EAFF),
                      const Color(0xFFFFE9EC),
                    ];
                    final Color tileColor = colors[index % colors.length];
                    return InkWell(
                      onTap: () => context.go(item.path),
                      borderRadius: BorderRadius.circular(16),
                      child: Ink(
                        decoration: BoxDecoration(
                          color: tileColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: NmbColors.divider),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(item.icon,
                                color: NmbColors.primaryDark, size: 28),
                            const Spacer(),
                            Text(item.title, style: NmbTypography.cardTitle),
                            Text(item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NmbTypography.caption),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (visible.isEmpty)
              NmbCard(
                child: Center(
                  child: Text(tr('No module found', 'कोई मॉड्यूल नहीं मिला')),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModuleGroup {
  const _ModuleGroup(this.title, this.icon, this.items);
  final String title;
  final IconData icon;
  final List<_ModuleItem> items;
}

class _ModuleItem {
  const _ModuleItem(this.title, this.subtitle, this.icon, this.path);
  final String title;
  final String subtitle;
  final IconData icon;
  final String path;
}
