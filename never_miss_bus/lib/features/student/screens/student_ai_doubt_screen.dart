import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_language.dart';
import '../../../core/theme/nmb_colors.dart';
import '../../../core/theme/nmb_typography.dart';
import '../../../core/widgets/nmb_card.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/data_providers.dart';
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
  XFile? _pendingImage;
  Uint8List? _pendingImageBytes;
  bool _loading = false;
  String? _error;
  int? _remainingToday;
  final List<AiMessage> _localMessages = <AiMessage>[];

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
    } on AiException {
      // Firestore rules/indexes may be deployed after the APK. Keep the AI
      // screen usable while the secure backend is repaired.
      if (mounted) {
        setState(() {
          _conversationId = 'local-${DateTime.now().microsecondsSinceEpoch}';
          _error = null;
        });
      }
    } catch (_) {
      // A Firebase permission/network exception must never leave the AI route
      // stuck on an indefinite spinner.
      if (mounted) {
        setState(() {
          _conversationId = 'local-${DateTime.now().microsecondsSinceEpoch}';
          _error = null;
        });
      }
    }
  }

  Future<void> _newChat() async {
    setState(() {
      _conversationId = null;
      _attachment = null;
      _error = null;
      _localMessages.clear();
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
      if (bytes.length > AiService.maxImageBytes) {
        throw AiException(tr('Image is larger than 8 MB.', 'इमेज 8 MB से बड़ी है।'));
      }
      // Do not upload while the picker is open. This keeps image selection
      // visible even when Firebase Storage rules/network are temporarily down.
      if (mounted) {
        setState(() {
          _pendingImage = file;
          _pendingImageBytes = bytes;
          _attachment = null;
          _error = null;
        });
      }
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
    final XFile? pendingImage = _pendingImage;
    final Uint8List? pendingBytes = _pendingImageBytes;
    _question.clear();
    setState(() {
      _attachment = null;
      _pendingImage = null;
      _pendingImageBytes = null;
    });
    try {
      AiAttachment? messageAttachment = attachment;
      if (pendingImage != null && pendingBytes != null) {
        if (_conversationId!.startsWith('local-')) {
          messageAttachment = AiAttachment(
            name: pendingImage.name,
            contentType: 'image/${pendingImage.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg'}',
            storagePath: 'local',
            downloadUrl: '',
          );
        } else {
          messageAttachment = await _ai.uploadImage(
            conversationId: _conversationId!,
            bytes: pendingBytes,
            fileName: pendingImage.name,
            contentType: 'image/${pendingImage.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg'}',
          );
        }
      }
      if (_conversationId!.startsWith('local-')) {
        _localMessages.add(AiMessage(
          id: 'local-q-${DateTime.now().microsecondsSinceEpoch}',
          text: question,
          fromStudent: true,
          attachment: messageAttachment,
        ));
      }
      final AiReply reply = await _ai.sendMessage(
        conversationId: _conversationId!,
        text: question,
        studentName: ref.read(myProfileProvider).valueOrNull?.fullName,
        classSection: ref.read(myProfileProvider).valueOrNull?.classSection,
        attachment: messageAttachment,
      );
      if (mounted) {
        setState(() {
          _remainingToday = reply.remainingToday;
          if (_conversationId!.startsWith('local-')) {
            _localMessages.add(AiMessage(
              id: 'local-a-${DateTime.now().microsecondsSinceEpoch}',
              text: reply.answer,
              fromStudent: false,
            ));
          }
        });
      }
    } on AiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _pendingImage = pendingImage;
          _pendingImageBytes = pendingBytes;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = tr('Please try again.', 'कृपया फिर कोशिश करें।'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setPrompt(String prompt) {
    _question
      ..text = prompt
      ..selection = TextSelection.collapsed(offset: prompt.length);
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
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.cloud_off_rounded,
                              size: 48, color: NmbColors.warning),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _startConversation,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(tr('Try again', 'फिर कोशिश करें')),
                          ),
                        ],
                      ),
                    ),
            )
          : Column(
              children: <Widget>[
                _premiumHeader(),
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
                    stream: conversationId.startsWith('local-')
                        ? Stream<List<AiMessage>>.value(_localMessages)
                        : _ai.watchMessages(conversationId),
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
                if (_attachment != null || _pendingImage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                    child: Chip(
                      avatar: const Icon(Icons.image_rounded, size: 18),
                      label: Text(_attachment?.name ?? _pendingImage!.name),
                      onDeleted: () => setState(() {
                        _attachment = null;
                        _pendingImage = null;
                        _pendingImageBytes = null;
                      }),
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

  Widget _premiumHeader() => Container(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 2),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF0B6B47), Color(0xFF18A66D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0xFF0B6B47).withOpacity(.22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('SRBS Learning Copilot', 'SRBS Learning Copilot'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tr('ONLINE', 'ONLINE'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tr('Ask clearly. Learn step by step. Never just copy an answer.',
                  'सवाल साफ पूछें। Step-by-step सीखें, केवल answer copy न करें।'),
              style: TextStyle(
                color: Colors.white.withOpacity(.88),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _promptChip(tr('Explain this topic', 'यह topic समझाओ'),
                    'Explain this topic step by step.'),
                _promptChip(tr('Solve my homework', 'मेरा homework हल कराओ'),
                    'Help me solve this homework step by step.'),
                _promptChip(tr('Give an example', 'एक example दो'),
                    'Explain this with a simple real-life example.'),
              ],
            ),
          ],
        ),
      );

  Widget _promptChip(String label, String prompt) => ActionChip(
        label: Text(label),
        onPressed: _loading ? null : () => _setPrompt(prompt),
        backgroundColor: Colors.white.withOpacity(.14),
        side: BorderSide(color: Colors.white.withOpacity(.22)),
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
      );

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
