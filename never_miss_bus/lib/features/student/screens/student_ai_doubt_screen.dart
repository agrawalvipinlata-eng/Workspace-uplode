import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/app_language.dart';
import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';

class StudentAiDoubtScreen extends StatefulWidget {
  const StudentAiDoubtScreen({super.key});

  @override
  State<StudentAiDoubtScreen> createState() => _StudentAiDoubtScreenState();
}

class _StudentAiDoubtScreenState extends State<StudentAiDoubtScreen> {
  static const String _endpoint = String.fromEnvironment('SRBS_AI_ENDPOINT');
  final TextEditingController _question = TextEditingController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];
  bool _loading = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final String question = _question.text.trim();
    if (question.isEmpty || _loading) return;
    setState(() {
      _messages.add(_ChatMessage(question, true));
      _question.clear();
      _loading = true;
    });
    try {
      if (_endpoint.isEmpty) {
        throw const FormatException('AI endpoint is not configured');
      }
      final http.Response response = await http
          .post(
            Uri.parse(_endpoint),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'question': question,
              'language': appLanguage.value,
              'role': 'student',
            }),
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('AI service returned ${response.statusCode}');
      }
      final dynamic decoded = jsonDecode(response.body);
      final String answer = decoded is Map && decoded['answer'] is String
          ? decoded['answer'] as String
          : 'I could not understand that answer yet.';
      if (mounted) setState(() => _messages.add(_ChatMessage(answer, false)));
    } catch (_) {
      if (mounted) {
        setState(() => _messages.add(_ChatMessage(
              _endpoint.isEmpty
                  ? 'AI assistant is being connected by the school administrator. Please try again after setup.'
                  : 'The assistant is temporarily unavailable. Please try again.',
              false,
            )));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tr('Ask SRBS AI', 'SRBS AI से पूछें')),
        ),
        body: Column(
          children: <Widget>[
            Expanded(
              child: _messages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(20),
                      children: <Widget>[
                        NmbCard(
                          color: const Color(0xFFE6F8ED),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(Icons.auto_awesome_rounded,
                                  color: NmbColors.primary, size: 36),
                              const SizedBox(height: 12),
                              Text('Your learning companion',
                                  style: NmbTypography.screenTitle),
                              const SizedBox(height: 6),
                              Text('Ask questions about lessons, homework, concepts or general knowledge. The school controls the secure AI connection.',
                                  style: NmbTypography.bodySecondary),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (_, int index) {
                        final _ChatMessage message = _messages[index];
                        return Align(
                          alignment: message.fromStudent
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 340),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: message.fromStudent
                                  ? NmbColors.primary
                                  : const Color(0xFFFFF1DC),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(message.text,
                                style: TextStyle(
                                    color: message.fromStudent
                                        ? Colors.white
                                        : NmbColors.textPrimary)),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _question,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.newline,
                        decoration: const InputDecoration(
                          hintText: 'Ask your doubt…',
                          prefixIcon: Icon(Icons.help_outline_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _loading ? null : _ask,
                      icon: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _ChatMessage {
  const _ChatMessage(this.text, this.fromStudent);
  final String text;
  final bool fromStudent;
}
