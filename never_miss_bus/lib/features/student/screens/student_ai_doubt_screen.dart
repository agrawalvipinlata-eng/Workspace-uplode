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
        // Keep the student feature useful in builds where the school has not
        // configured a remote endpoint yet. The remote endpoint is still used
        // automatically when SRBS_AI_ENDPOINT is supplied at build time.
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (mounted) {
          setState(() => _messages.add(_ChatMessage(
                _localAnswer(question),
                false,
              )));
        }
        return;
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

  String _localAnswer(String question) {
    final String q = question.toLowerCase();
    if (appLanguage.value == 'hi') {
      if (q.contains('math') || q.contains('गणित') || q.contains('formula')) {
        return 'गणित के सवाल को छोटे steps में लिखकर हल करें। अपना पूरा सवाल और दिए गए numbers भेजें, मैं method समझाने में मदद करूंगा।';
      }
      if (q.contains('science') || q.contains('विज्ञान')) {
        return 'विज्ञान के concept को definition, कारण और एक real-life example से समझें। अपना chapter या exact doubt भेजें।';
      }
      if (q.contains('homework') || q.contains('होमवर्क')) {
        return 'Homework का subject, class और पूरा question भेजें। मैं answer copy करने के बजाय उसे step-by-step समझाऊंगा।';
      }
      return 'मैं आपके doubt को समझने की कोशिश कर रहा हूं। कृपया subject, class और पूरा सवाल लिखें ताकि मैं step-by-step मदद कर सकूं।';
    }
    if (q.contains('math') || q.contains('formula')) {
      return 'Break the maths problem into small steps. Send the complete question and numbers, and I will explain the method.';
    }
    if (q.contains('science')) {
      return 'Understand a science concept through its definition, reason and a real-life example. Send the chapter or exact doubt.';
    }
    if (q.contains('homework')) {
      return 'Send the subject, class and complete homework question. I will explain it step by step instead of encouraging copy-paste.';
    }
    return 'I am ready to help. Please include your class, subject and complete question so I can explain it step by step.';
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
                              Text(tr('Your learning companion', 'आपका learning companion'),
                                  style: NmbTypography.screenTitle),
                              const SizedBox(height: 6),
                              Text(tr(
                                  'Ask questions about lessons, homework, concepts or general knowledge.',
                                  'Lessons, homework, concepts या general knowledge के बारे में सवाल पूछें।',
                                ),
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
                        decoration: InputDecoration(
                          hintText: tr('Ask your doubt…', 'अपना doubt पूछें…'),
                          prefixIcon: const Icon(Icons.help_outline_rounded),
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
