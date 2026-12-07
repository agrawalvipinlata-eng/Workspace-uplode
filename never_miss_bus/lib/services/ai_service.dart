import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;

import '../core/constants/app_language.dart';

/// Client-side contract for the school AI.
///
/// The provider key is intentionally not present here or in the APK. The
/// configured endpoint must verify the Firebase ID token, enforce quotas and
/// call the model provider from a trusted server.
class AiService {
  AiService(this._db, this._auth, this._storage);

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  static const String endpoint = String.fromEnvironment('SRBS_AI_ENDPOINT');
  static const int clientDailyMessageLimit = int.fromEnvironment(
    'SRBS_AI_DAILY_LIMIT',
    defaultValue: 30,
  );
  static const int maxQuestionCharacters = 4000;
  static const int maxImageBytes = 8 * 1024 * 1024;
  static const int messageRetentionDays = 7;

  String get _uid => _auth.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _threads =>
      _db.collection('aiConversations').doc(_uid).collection('threads');

  Stream<List<AiConversation>> watchConversations() {
    if (_uid.isEmpty) return const Stream<List<AiConversation>>.empty();
    return _threads
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AiConversation.fromSnapshot(doc))
            .toList());
  }

  Stream<List<AiMessage>> watchMessages(String conversationId) {
    if (_uid.isEmpty) return const Stream<List<AiMessage>>.empty();
    return _threads
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt')
        .limit(100)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                AiMessage.fromSnapshot(doc))
            .toList());
  }

  Future<String> createConversation() async {
    _requireUser();
    final DocumentReference<Map<String, dynamic>> ref = _threads.doc();
    await ref.set(<String, dynamic>{
      'ownerUid': _uid,
      'title': 'New doubt',
      'language': appLanguage.value,
      'messageCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: messageRetentionDays)),
      ),
    });
    return ref.id;
  }

  Future<AiAttachment> uploadImage({
    required String conversationId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    _requireUser();
    if (bytes.length > maxImageBytes) {
      throw AiException('Image is larger than 8 MB. Please choose a smaller image.');
    }
    final String safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final String path = 'aiAttachments/$_uid/$conversationId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final Reference ref = _storage.ref(path);
    final TaskSnapshot snapshot = await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return AiAttachment(
      name: safeName,
      contentType: contentType,
      storagePath: snapshot.ref.fullPath,
      downloadUrl: await snapshot.ref.getDownloadURL(),
    );
  }

  Future<AiReply> sendMessage({
    required String conversationId,
    required String text,
    String? studentName,
    String? classSection,
    AiAttachment? attachment,
  }) async {
    _requireUser();
    final String question = text.trim();
    if (question.isEmpty && attachment == null) {
      throw AiException('Write a question or attach an image.');
    }
    if (question.length > maxQuestionCharacters) {
      throw AiException('Please keep the question under 4,000 characters.');
    }

    final DocumentReference<Map<String, dynamic>> thread =
        _threads.doc(conversationId);
    final CollectionReference<Map<String, dynamic>> messages =
        thread.collection('messages');
    final DocumentReference<Map<String, dynamic>> userMessage = messages.doc();
    final bool localConversation = conversationId.startsWith('local-');
    if (!localConversation) {
      await userMessage.set(<String, dynamic>{
        'sender': 'student',
        'text': question,
        'attachment': attachment?.toMap(),
        'language': appLanguage.value,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: messageRetentionDays)),
        ),
      });
      await thread.set(<String, dynamic>{
        'ownerUid': _uid,
        'title': question.isEmpty ? 'Image doubt' : question.substring(0, question.length > 42 ? 42 : question.length),
        'language': appLanguage.value,
        'updatedAt': FieldValue.serverTimestamp(),
        'messageCount': FieldValue.increment(1),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: messageRetentionDays)),
        ),
      }, SetOptions(merge: true));
    }

    try {
      final User? user = _auth.currentUser;
      final String? token = await user?.getIdToken();
      if (endpoint.isEmpty) {
        final String answer = _localAnswer(question);
        if (!localConversation) await messages.add(<String, dynamic>{
          'sender': 'assistant',
          'text': answer,
          'createdAt': FieldValue.serverTimestamp(),
          'mode': 'local-fallback',
          'expiresAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: messageRetentionDays)),
          ),
        });
        return AiReply(
          answer: answer,
          remainingToday: null,
          persistedRemotely: false,
        );
      }
      final http.Response response = await http
          .post(
            Uri.parse(endpoint),
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
              'X-SRBS-Client-Version': '1.0.0',
            },
            body: jsonEncode(<String, dynamic>{
              'conversationId': conversationId,
              'messageId': userMessage.id,
              'question': question,
              'language': appLanguage.value,
              'role': 'student',
              'studentContext': <String, dynamic>{
                if (studentName != null && studentName.trim().isNotEmpty)
                  'firstName': studentName.trim().split(' ').first,
                if (classSection != null && classSection.trim().isNotEmpty)
                  'classSection': classSection.trim(),
                'language': appLanguage.value,
              },
              'image': attachment?.toMap(),
              'storageMode': 'managed-backend',
              'retentionDays': messageRetentionDays,
            }),
          )
          .timeout(const Duration(seconds: 35));
      final dynamic decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
      if (response.statusCode == 429) {
        throw AiException(decoded is Map && decoded['message'] is String
            ? decoded['message'] as String
            : 'Today’s AI limit has been reached. Please try again tomorrow.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiException('The school AI is temporarily unavailable.');
      }
      final String answer = decoded is Map && decoded['answer'] is String
          ? decoded['answer'] as String
          : 'I could not prepare an answer yet. Please try again.';
      final int? remaining = decoded is Map && decoded['remainingToday'] is num
          ? (decoded['remainingToday'] as num).toInt()
          : null;
      if (!localConversation) await messages.add(<String, dynamic>{
        'sender': 'assistant',
        'text': answer,
        'createdAt': FieldValue.serverTimestamp(),
        'usage': decoded is Map && decoded['usage'] is Map ? decoded['usage'] : null,
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: messageRetentionDays)),
        ),
      });
      return AiReply(answer: answer, remainingToday: remaining, persistedRemotely: true);
    } catch (error) {
      if (error is AiException) rethrow;
      throw AiException('The school AI is temporarily unavailable.');
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    _requireUser();
    await _threads.doc(conversationId).delete();
  }

  void _requireUser() {
    if (_uid.isEmpty) throw AiException('Please log in to use SRBS AI.');
  }

  String _localAnswer(String question) {
    if (appLanguage.value == 'hi') {
      return question.isEmpty
          ? 'Image मिल गई। कृपया थोड़ी देर में school AI backend चालू होने पर फिर पूछें।'
          : 'आपका सवाल सेव हो गया। Secure school AI backend configure होने पर इसका step-by-step उत्तर मिलेगा।';
    }
    return question.isEmpty
        ? 'I received the image. The secure school AI backend will analyse it after it is configured.'
        : 'Your question is saved. A step-by-step answer will be returned when the secure school AI backend is configured.';
  }
}

class AiConversation {
  const AiConversation({required this.id, required this.title, this.updatedAt});

  factory AiConversation.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return AiConversation(
      id: doc.id,
      title: data['title'] as String? ?? 'New doubt',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  final String id;
  final String title;
  final DateTime? updatedAt;
}

class AiMessage {
  const AiMessage({required this.id, required this.text, required this.fromStudent, this.attachment});

  factory AiMessage.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final Map<String, dynamic>? attachment = (data['attachment'] as Map?)?.cast<String, dynamic>();
    return AiMessage(
      id: doc.id,
      text: data['text'] as String? ?? '',
      fromStudent: data['sender'] == 'student',
      attachment: attachment == null ? null : AiAttachment.fromMap(attachment),
    );
  }

  final String id;
  final String text;
  final bool fromStudent;
  final AiAttachment? attachment;
}

class AiAttachment {
  const AiAttachment({required this.name, required this.contentType, required this.storagePath, required this.downloadUrl});

  factory AiAttachment.fromMap(Map<String, dynamic> data) => AiAttachment(
        name: data['name'] as String? ?? 'image',
        contentType: data['contentType'] as String? ?? 'image/jpeg',
        storagePath: data['storagePath'] as String? ?? '',
        downloadUrl: data['downloadUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'name': name,
        'contentType': contentType,
        'storagePath': storagePath,
        'downloadUrl': downloadUrl,
      };

  final String name;
  final String contentType;
  final String storagePath;
  final String downloadUrl;
}

class AiReply {
  const AiReply({required this.answer, required this.remainingToday, required this.persistedRemotely});

  final String answer;
  final int? remainingToday;
  final bool persistedRemotely;
}

class AiException implements Exception {
  const AiException(this.message);
  final String message;
  @override
  String toString() => message;
}
