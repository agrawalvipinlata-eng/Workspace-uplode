import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_language.dart';
import '../../core/widgets/state_views.dart';
import '../../providers/app_providers.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key, this.showAllBooks = false});

  final bool showAllBooks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(libraryServiceProvider).watchBooks(
          publishedOnly: !showAllBooks,
        );
    return Scaffold(
      appBar: AppBar(title: Text(tr('Library', 'लाइब्रेरी'))),
      body: StreamBuilder(
        stream: stream,
        builder: (BuildContext context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: tr('Library could not load.', 'लाइब्रेरी लोड नहीं हो सकी।'),
            );
          }
          final docs = snapshot.data?.docs.toList() ?? [];
          docs.sort((a, b) => '${a.data()['title'] ?? ''}'
              .toLowerCase()
              .compareTo('${b.data()['title'] ?? ''}'.toLowerCase()));
          if (docs.isEmpty) {
            return EmptyState(
              icon: Icons.local_library_rounded,
              title: tr('No books yet', 'अभी कोई किताब नहीं है'),
              message: tr(
                'Books added by the school will appear here.',
                'स्कूल द्वारा जोड़ी गई किताबें यहां दिखाई देंगी।',
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (BuildContext context, int index) {
              final data = docs[index].data();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_rounded),
                  title: Text('${data['title'] ?? tr('Untitled book', 'बिना नाम की किताब')}'),
                  subtitle: Text('${data['description'] ?? ''}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
