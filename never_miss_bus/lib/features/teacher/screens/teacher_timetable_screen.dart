import 'package:flutter/material.dart';

import '../../../core/constants/app_language.dart';
import '../../../core/widgets/state_views.dart';

class TeacherTimetableScreen extends StatelessWidget {
  const TeacherTimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Teacher timetable', 'शिक्षक टाइमटेबल'))),
      body: EmptyState(
        icon: Icons.schedule_rounded,
        title: tr('Timetable is not published yet', 'टाइमटेबल अभी प्रकाशित नहीं है'),
        message: tr(
          'The school administrator will publish your periods here.',
          'स्कूल प्रशासक आपके पीरियड यहां प्रकाशित करेंगे।',
        ),
      ),
    );
  }
}
