import 'package:cloud_firestore/cloud_firestore.dart';

/// Library data access boundary. Screens can add catalog queries here without
/// coupling the UI to Firebase directly.
class LibraryService {
  LibraryService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get books =>
      _db.collection('library_books');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBooks() =>
      books.orderBy('title').snapshots();
}
