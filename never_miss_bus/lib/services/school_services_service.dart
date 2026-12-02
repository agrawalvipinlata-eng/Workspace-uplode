import 'package:cloud_firestore/cloud_firestore.dart';

class SchoolServicesService {
  SchoolServicesService(this._db);
  final FirebaseFirestore _db;

  Stream<List<Map<String, dynamic>>> watchSocialLinks() => _db
      .collection('schoolSocialLinks')
      .where('isPublished', isEqualTo: true)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              <String, dynamic>{
                'id': doc.id,
                ...doc.data(),
              })
          .toList());

  Future<void> submitFeedback({
    required String uid,
    required String name,
    required String message,
    required int rating,
    String category = 'General',
  }) async {
    await _db.collection('feedback').add(<String, dynamic>{
      'uid': uid,
      'name': name,
      'message': message,
      'rating': rating,
      'category': category,
      'status': 'new',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static const List<Map<String, dynamic>> demoSocialLinks =
      <Map<String, dynamic>>[
    <String, dynamic>{
      'title': 'School Website',
      'platform': 'website',
      'url': 'https://srbsinternationalschool.org/'
    },
    <String, dynamic>{
      'title': 'YouTube',
      'platform': 'youtube',
      'url': 'https://youtube.com/@RupeshKumar-qu1rd',
    },
    <String, dynamic>{
      'title': 'Instagram',
      'platform': 'instagram',
      'url': 'https://www.instagram.com/srbs_international_school/',
    },
    <String, dynamic>{
      'title': 'Facebook',
      'platform': 'facebook',
      'url': 'https://www.facebook.com/profile.php?id=100071294191986&mibextid=ZbWKwF',
    },
    <String, dynamic>{
      'title': 'X (Twitter)',
      'platform': 'x',
      'url': 'https://x.com/srbsschool',
    },
  ];

  static const List<Map<String, dynamic>> demoShivaLinks =
      <Map<String, dynamic>>[
    <String, dynamic>{
      'title': 'Shivling',
      'platform': 'shivling',
      'url': '',
    },
  ];

}
