// The current Material UI package does not re-export all Flutter Material APIs.
// Keep the stable Flutter Material library until the migration is fully supported.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../widgets/category_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Aminbookhouse',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'About',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Aminbookhouse',
              applicationVersion: '0.1.5',
              applicationLegalese: 'Digital Bibliography Library',
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Digital Bibliography Library',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Explore translated publications across languages.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search titles, translators, publishers...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Catalog search will be enabled in a later version.',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Browse the catalog',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              children: const [
                CategoryTile(icon: Icons.menu_book, title: 'Books'),
                CategoryTile(icon: Icons.article_outlined, title: 'Articles'),
                CategoryTile(icon: Icons.translate, title: 'Languages'),
                CategoryTile(icon: Icons.public, title: 'Countries'),
              ],
            ),
            const SizedBox(height: 24),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.library_books_outlined, size: 30),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'The verified bibliography catalog will be added '
                        'after structured extraction of the source PDF.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
