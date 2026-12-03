import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_language.dart';
import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';
import '../../../providers/app_providers.dart';
import '../../../services/ai_service.dart';

class StudentAiDoubtScreen extends ConsumerStatefulWidget {
  const StudentAiDoubtScreen({super.key});

  @override
  ConsumerState<StudentAiDoubtScreen> createState() =>
      _StudentAiDoubtScreenState();
}

class _StudentAiDoubtScreenState extends ConsumerState<StudentAiDoubtScreen> {
  final TextEditingController _question = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _conversationId;
  AiAttachment? _attachment;
  bool _loading = false;
  String? _error;
  int? _remainingToday;

  AiService get _ai => ref.read(aiServiceProvider);

  @override
  void initState() {
    super.initState();
    _startConversation();
  }

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _startConversation() async {
    try {
      final String id = await _ai.createConversation();
      if (mounted) setState(() => _conversationId = id);
    } on AiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _newChat() async {
    setState(() {
      _conversationId = null;
      _attachment = null;
      _error = null;
    });
    await _startConversation();
  }

  Future<void> _showConversationHistory() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => StreamBuilder<List<AiConversation>>(
        stream: _ai.watchConversations(),
        builder: (BuildContext context, AsyncSnapshot<List<AiConversation>> snapshot) {
          final List<AiConversation> conversations = snapshot.data ?? const <AiConversation>[];
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.add_comment_rounded),
                  title: Text(tr('Start new chat', 'नई चैट शुरू करें')),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _newChat();
                  },
                ),
                if (conversations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(tr('No previous chats yet.', 'अभी कोई पुरानी चैट नहीं है।')),
                  ),
                ...conversations.map(
                  (AiConversation conversation) => ListTile(
                    leading: const Icon(Icons.chat_bubble_outline_rounded),
                    title: Text(conversation.title),
                    selected: conversation.id == _conversationId,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      setState(() {
                        _conversationId = conversation.id;
                        _error = null;
                        _attachment = null;
                      });
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _chooseImage() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 88,
    );
    if (file == null || _conversationId == null) return;
    try {
      final Uint8List bytes = await file.readAsBytes();
      final AiAttachment attachment = await _ai.uploadImage(
        conversationId: _conversationId!,
        bytes: bytes,
        fileName: file.name,
        contentType: 'image/${file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg'}',
      );
      if (mounted) setState(() => _attachment = attachment);
    } on AiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr('Image upload failed.', 'इमेज अपलोड नहीं हो सकी।'));
    }
  }

  Future<void> _ask() async {
    final String question = _question.text.trim();
    if (_conversationId == null || _loading ||
        (question.isEmpty && _attachment == null)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final AiAttachment? attachment = _attachment;
    _question.clear();
    setState(() => _attachment = null);
    try {
      final AiReply reply = await _ai.sendMessage(
        conversationId: _conversationId!,
        text: question,
        attachment: attachment,
      );
      if (mounted) setState(() => _remainingToday = reply.remainingToday);
    } on AiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr('Please try again.', 'कृपया फिर कोशिश करें।'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? conversationId = _conversationId;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('SRBS AI', 'SRBS AI')),
        actions: <Widget>[
          IconButton(
            tooltip: tr('New chat', 'नई चैट'),
            onPressed: _loading ? null : _newChat,
            icon: const Icon(Icons.add_comment_rounded),
          ),
          IconButton(
            tooltip: tr('Chat history', 'पुरानी चैट'),
            onPressed: _showConversationHistory,
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: conversationId == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                if (_remainingToday != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tr('AI messages left today: $_remainingToday',
                            'आज AI messages बाकी: $_remainingToday'),
                        style: NmbTypography.caption,
                      ),
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: NmbCard(
                      color: const Color(0xFFFFE8E6),
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.info_outline_rounded,
                              color: Color(0xFFC5221F)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_error!)),
                          IconButton(
                            onPressed: () => setState(() => _error = null),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: StreamBuilder<List<AiMessage>>(
                    stream: _ai.watchMessages(conversationId),
                    builder: (BuildContext context,
                        AsyncSnapshot<List<AiMessage>> snapshot) {
                      final List<AiMessage> messages = snapshot.data ??
                          const <AiMessage>[];
                      if (messages.isEmpty) return _emptyState();
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (_, int index) => _messageBubble(messages[index]),
                      );
                    },
                  ),
                ),
                if (_attachment != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                    child: Chip(
                      avatar: const Icon(Icons.image_rounded, size: 18),
                      label: Text(_attachment!.name),
                      onDeleted: () => setState(() => _attachment = null),
                    ),
                  ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          tooltip: tr('Attach image', 'इमेज लगाएं'),
                          onPressed: _loading ? null : _chooseImage,
                          icon: const Icon(Icons.image_outlined),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _question,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: AiService.maxQuestionCharacters,
                            decoration: InputDecoration(
                              hintText: tr('Ask your doubt…', 'अपना doubt पूछें…'),
                              prefixIcon: const Icon(Icons.help_outline_rounded),
                              counterText: '',
                            ),
                            onSubmitted: (_) => _ask(),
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

  Widget _emptyState() => ListView(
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
                Text(
                  tr('Ask about lessons, homework or concepts. You can also attach a question image.',
                      'Lessons, homework या concepts के बारे में पूछें। सवाल की इमेज भी लगा सकते हैं।'),
                  style: NmbTypography.bodySecondary,
                ),
              ],
            ),
          ),
        ],
      );

  Widget _messageBubble(AiMessage message) => Align(
        alignment: message.fromStudent
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 350),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: message.fromStudent ? NmbColors.primary : const Color(0xFFFFF1DC),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (message.attachment?.downloadUrl.isNotEmpty ?? false)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(message.attachment!.downloadUrl,
                        height: 140, width: 240, fit: BoxFit.cover),
                  ),
                ),
              if (message.text.isNotEmpty)
                Text(
                  message.text,
                  style: TextStyle(
                    color: message.fromStudent ? Colors.white : NmbColors.textPrimary,
                  ),
                ),
            ],
          ),
        ),
      );
}
