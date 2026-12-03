import 'package:flutter/material.dart';

import '../../shared/library_screen.dart';

class AdminLibraryScreen extends StatelessWidget {
  const AdminLibraryScreen({super.key});

  @override
  Widget build(BuildContext context) => const LibraryScreen(showAllBooks: true);
}
