import 'package:cloud_firestore/cloud_firestore.dart';

/// Library data access boundary. Screens can add catalog queries here without
/// coupling the UI to Firebase directly.
class LibraryService {
  LibraryService(this._db);

  final FirebaseFirestore _db;

  // The first released catalog used `library_books`. Keep reading it so a
  // collection rename cannot make the school's existing books disappear.
  CollectionReference<Map<String, dynamic>> get books =>
      _db.collection('library_books');

  // New records can be migrated to this canonical name later; the reader
  // remains compatible with both generations of the catalog.
  CollectionReference<Map<String, dynamic>> get canonicalBooks =>
      _db.collection('libraryBooks');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBooks({
    bool publishedOnly = true,
  }) {
    Query<Map<String, dynamic>> query = books;
    if (publishedOnly) {
      query = query.where('isPublished', isEqualTo: true);
    }
    // Do not combine the published equality filter with orderBy here: that
    // would require a project-specific composite index. The small catalog is
    // sorted in the screen instead, so a fresh Firebase project also works.
    return query.snapshots();
  }
}
