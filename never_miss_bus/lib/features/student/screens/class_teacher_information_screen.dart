import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_language.dart';
import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../models/app_user.dart';
import '../../../providers/data_providers.dart';

class ClassTeacherInformationScreen extends ConsumerWidget {
  const ClassTeacherInformationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUser? student = ref.watch(myProfileProvider).valueOrNull;
    final List<AppUser> teachers = ref.watch(allTeachersProvider).valueOrNull ??
        const <AppUser>[];
    final List<AppUser> matches = student?.classSection == null
        ? const <AppUser>[]
        : teachers
            .where((AppUser teacher) =>
                teacher.classSection == student!.classSection)
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Class Teacher Information', 'क्लास टीचर जानकारी')),
      ),
      body: matches.isEmpty
          ? EmptyState(
              icon: Icons.person_search_rounded,
              title: tr('Teacher information not available', 'टीचर की जानकारी उपलब्ध नहीं'),
              message: tr('The school administrator will add the class teacher details.',
                  'स्कूल एडमिन क्लास टीचर की जानकारी जोड़ेंगे।'),
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: <Widget>[
                Text(
                  '${tr('Class', 'क्लास')} ${student?.classSection ?? '—'}',
                  style: NmbTypography.screenTitle,
                ),
                const SizedBox(height: 14),
                for (final AppUser teacher in matches) ...<Widget>[
                  NmbCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _TeacherPhoto(user: teacher),
                        const SizedBox(height: 14),
                        Text(teacher.fullName, style: NmbTypography.screenTitle),
                        const SizedBox(height: 6),
                        Text(tr('Class Teacher', 'क्लास टीचर'),
                            style: NmbTypography.bodySecondary),
                        if (teacher.phone != null && teacher.phone!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: FilledButton.icon(
                              onPressed: () => launchUrl(
                                  Uri.parse('tel:${teacher.phone}')),
                              icon: const Icon(Icons.call_rounded),
                              label: Text(teacher.phone!),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _TeacherPhoto extends StatelessWidget {
  const _TeacherPhoto({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final String? encoded = user.photoB64;
    final ImageProvider? image = encoded == null || encoded.isEmpty
        ? null
        : MemoryImage(base64Decode(encoded));
    return AspectRatio(
      aspectRatio: 1.28,
      child: Container(
        decoration: BoxDecoration(
          color: NmbColors.primarySoft,
          borderRadius: BorderRadius.circular(18),
          image: image == null
              ? null
              : DecorationImage(image: image, fit: BoxFit.contain),
        ),
        child: image == null
            ? Icon(Icons.person_rounded, size: 86, color: NmbColors.primary)
            : null,
      ),
    );
  }
}
