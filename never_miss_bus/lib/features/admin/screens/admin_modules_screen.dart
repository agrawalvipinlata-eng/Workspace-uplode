import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';

class AdminModulesScreen extends StatelessWidget {
  const AdminModulesScreen({super.key});

  static const List<_AdminGroup> _groups = <_AdminGroup>[
    _AdminGroup('People & Admissions', Icons.groups_rounded, <_AdminModule>[
      _AdminModule('Students', 'Add and manage students', Icons.school_rounded,
          '/admin/students'),
      _AdminModule('Teachers', 'Class teachers and staff',
          Icons.co_present_rounded, '/admin/teachers'),
      _AdminModule('Admission Documents', 'Review submitted documents',
          Icons.fact_check_rounded, '/admin/admission-documents'),
      _AdminModule('Documents', 'Student document vault',
          Icons.folder_copy_rounded, '/admin/documents'),
      _AdminModule('Bulk Actions', 'Manage many accounts together',
          Icons.checklist_rounded, '/admin/bulk-actions'),
    ]),
    _AdminGroup('Academics', Icons.auto_stories_rounded, <_AdminModule>[
      _AdminModule('Timetable', 'Teacher and class schedules',
          Icons.schedule_rounded, '/admin/timetable'),
      _AdminModule('Exam Results', 'Publish results and grades',
          Icons.assessment_rounded, '/admin/results'),
      _AdminModule('Notice Board', 'School announcements',
          Icons.campaign_rounded, '/admin/notices'),
      _AdminModule('Library', 'Manage learning resources',
          Icons.local_library_rounded, '/admin/library'),
      _AdminModule('Attendance', 'Review class attendance',
          Icons.fact_check_rounded, '/admin/attendance'),
    ]),
    _AdminGroup(
        'Transport & Safety', Icons.directions_bus_rounded, <_AdminModule>[
      _AdminModule('Buses', 'Vehicles and assignments',
          Icons.directions_bus_rounded, '/admin/buses'),
      _AdminModule('Routes & Stops', 'Manage school routes',
          Icons.route_rounded, '/admin/routes'),
      _AdminModule('Live Monitoring', 'Watch active trips', Icons.radar_rounded,
          '/admin/monitoring'),
      _AdminModule('Trip History', 'Review completed journeys',
          Icons.history_rounded, '/admin/trips'),
    ]),
    _AdminGroup('School Connect', Icons.forum_rounded, <_AdminModule>[
      _AdminModule('Feedback', 'Review student feedback',
          Icons.feedback_rounded, '/admin/feedback'),
      _AdminModule('Social Links', 'Official school links',
          Icons.public_rounded, '/admin/social-links'),
      _AdminModule('Shivling', 'Devotional school space',
          Icons.self_improvement_rounded, '/admin/shivling'),
      _AdminModule('Notifications', 'Send school alerts',
          Icons.notifications_rounded, '/admin/notifications'),
      _AdminModule('Error Reports', 'Review reported app issues',
          Icons.bug_report_rounded, '/admin/errors'),
      _AdminModule('Activity Logs', 'Review admin activity',
          Icons.receipt_long_rounded, '/admin/audit'),
      _AdminModule('Settings', 'School configuration', Icons.settings_rounded,
          '/admin/settings'),
    ]),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admin Modules')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          children: <Widget>[
            NmbCard(
              color: const Color(0xFFE5F7ED),
              child: Row(
                children: <Widget>[
                  Icon(Icons.dashboard_customize_rounded,
                      color: NmbColors.primary, size: 34),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('One place to access every school operation',
                        style: NmbTypography.cardTitle),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final _AdminGroup group in _groups) ...<Widget>[
              Row(
                children: <Widget>[
                  Icon(group.icon, color: NmbColors.primary),
                  const SizedBox(width: 8),
                  Text(group.title, style: NmbTypography.sectionTitle),
                ],
              ),
              const SizedBox(height: 10),
              NmbCard(
                padding: const EdgeInsets.all(10),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: group.items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.35,
                  ),
                  itemBuilder: (_, int index) {
                    final _AdminModule item = group.items[index];
                    final List<Color> palette = <Color>[
                      const Color(0xFFEAF3FF),
                      const Color(0xFFFFF0DD),
                      const Color(0xFFF4EAFF),
                      const Color(0xFFFFE9EC),
                    ];
                    return InkWell(
                      onTap: () => context.go(item.path),
                      borderRadius: BorderRadius.circular(16),
                      child: Ink(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: palette[index % palette.length],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(item.icon,
                                color: NmbColors.primaryDark, size: 27),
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
              const SizedBox(height: 18),
            ],
          ],
        ),
      );
}

class _AdminGroup {
  const _AdminGroup(this.title, this.icon, this.items);
  final String title;
  final IconData icon;
  final List<_AdminModule> items;
}

class _AdminModule {
  const _AdminModule(this.title, this.subtitle, this.icon, this.path);
  final String title;
  final String subtitle;
  final IconData icon;
  final String path;
}
