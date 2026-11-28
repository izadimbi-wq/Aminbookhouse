
import 'package:flutter/material.dart';

import '../appearance/appearance_controller.dart';
import '../data/catalog_database.dart';
import '../services/catalog_export_service.dart';
import '../widgets/category_tile.dart';
import 'advanced_search_screen.dart';
import 'appearance_settings_screen.dart';
import 'catalog_screen.dart';
import 'language_screen.dart';
import 'subjects_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _version = '0.1.26+27';
  static const _updated = '2026-11-28';
  static const _logo = 'assets/brand/amin_publication_logo.png';

  void _openCatalog(BuildContext context, {String query = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(initialQuery: query),
      ),
    );
  }

  void _openAppearance(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppearanceSettingsScreen(
          controller: appAppearance,
        ),
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Aminbookhouse',
      applicationVersion: _version,
      applicationLegalese:
          'Digital Bibliography Library\nLast updated: $_updated',
    );
  }

  Future<void> _exportAll(BuildContext context, String action) async {
    try {
      final books = await CatalogDatabase.instance.getBooks();

      if (!context.mounted) return;

      if (books.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('There are no records to export.'),
          ),
        );
        return;
      }

      switch (action) {
        case 'excel':
          await CatalogExportService.saveExcel(books);
          break;
        case 'pdf':
          await CatalogExportService.savePdf(books);
          break;
        case 'print':
          await CatalogExportService.printResults(books);
          break;
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report could not be created: $error'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 760;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Open navigation menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Image.asset(
              _logo,
              width: 34,
              height: 34,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Aminbookhouse',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      ),

      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                margin: EdgeInsets.zero,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Image.asset(
                      _logo,
                      height: 48,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Aminbookhouse',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text('Version $_version'),
                  ],
                ),
              ),

              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Home'),
                onTap: () => Navigator.pop(context),
              ),

              ExpansionTile(
                leading: const Icon(Icons.assessment_outlined),
                title: const Text('Reports & Export'),
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(
                      start: 72,
                      end: 16,
                    ),
                    leading: const Icon(Icons.table_chart_outlined),
                    title: const Text('Excel Export'),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'excel');
                    },
                  ),
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(
                      start: 72,
                      end: 16,
                    ),
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: const Text('PDF Export'),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'pdf');
                    },
                  ),
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(
                      start: 72,
                      end: 16,
                    ),
                    leading: const Icon(Icons.print_outlined),
                    title: const Text('Print'),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'print');
                    },
                  ),
                ],
              ),

              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.pop(context);
                  _openAppearance(context);
                },
              ),

              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About'),
                subtitle: const Text('Last updated: 2026-11-28'),
                onTap: () {
                  Navigator.pop(context);
                  _showAbout(context);
                },
              ),

              const Divider(),

              ListTile(
                leading: Icon(
                  appAppearance.isNight
                      ? Icons.wb_sunny_outlined
                      : Icons.dark_mode_outlined,
                ),
                title: Text(
                  appAppearance.isNight ? 'Day Mode' : 'Night Mode',
                ),
                onTap: () => appAppearance.toggleMode(),
              ),
            ],
          ),
        ),
      ),

      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(compact ? 14 : 18),
          children: [
            Center(
              child: Image.asset(
                _logo,
                height: compact ? 104 : 124,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),

            SizedBox(height: compact ? 8 : 12),

            const Text(
              'Digital Bibliography Library',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              'Explore translated publications across languages.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            SizedBox(height: compact ? 14 : 18),

            TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText:
                    'Search titles, authors, translators, editors...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (v) => _openCatalog(context, query: v),
            ),

            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedSearchScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.manage_search, size: 19),
                label: const Text('Advanced Search'),
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Browse the Catalog',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 10),

            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                childAspectRatio: compact ? 1.9 : 1.7,
              ),
              children: [
                CategoryTile(
                  icon: Icons.menu_book,
                  title: 'Books',
                  onTap: () => _openCatalog(context),
                ),
                CategoryTile(
                  icon: Icons.translate,
                  title: 'Languages',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LanguageScreen(),
                      ),
                    );
                  },
                ),
                CategoryTile(
                  icon: Icons.tag,
                  title: 'Subjects & Hashtags',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubjectsScreen(),
                      ),
                    );
                  },
                ),
                CategoryTile(
                  icon: Icons.manage_search,
                  title: 'Advanced Search',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdvancedSearchScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openCatalog(context),
                child: const Padding(
                  padding: EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Icon(Icons.library_books_outlined, size: 26),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Open the catalog of translated books and browse bibliographic records.',
                        ),
                      ),
                      Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
