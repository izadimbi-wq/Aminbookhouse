import 'package:flutter/material.dart';

import '../appearance/appearance_controller.dart';
import '../widgets/category_tile.dart';
import 'appearance_settings_screen.dart';
import 'catalog_screen.dart';
import 'advanced_search_screen.dart';
import 'subjects_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Keep this value synchronized with the version in pubspec.yaml.
  static const _version = '0.1.23+24';
  static const _updated = '2026-11-28';

  void _openCatalog(BuildContext context, {String query = ''}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CatalogScreen(initialQuery: query),
    ));
  }

  void _openAppearance(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AppearanceSettingsScreen(controller: appAppearance),
    ));
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Aminbookhouse',
      applicationVersion: _version,
      applicationLegalese: 'Digital Bibliography Library\nLast updated: $_updated',
    );
  }

  void _openReports(BuildContext context) {
    // The catalog screen already provides real PDF, XLSX and print exports.
    _openCatalog(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (drawerContext) => IconButton(
            tooltip: 'Open navigation menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(drawerContext).openDrawer(),
          ),
        ),
        title: Row(children: [
          Image.asset('assets/brand/amin_publication_logo.png',
              width: 38, height: 38, fit: BoxFit.contain),
          const SizedBox(width: 10),
          const Flexible(
            child: Text('Aminbookhouse',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Image.asset('assets/brand/amin_publication_logo.png',
                        height: 58, fit: BoxFit.contain),
                    const SizedBox(height: 8),
                    const Text('Aminbookhouse',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const Text('نسخه $_version'),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('صفحه اصلی'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.assessment_outlined),
                title: const Text('گزارش‌ها'),
                subtitle: const Text('خروجی PDF، Excel و چاپ'),
                onTap: () {
                  Navigator.pop(context);
                  _openReports(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('تنظیمات زمینه برنامه'),
                onTap: () {
                  Navigator.pop(context);
                  _openAppearance(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('اطلاعات نسخه و آخرین به‌روزرسانی'),
                subtitle: const Text('آخرین به‌روزرسانی: $_updated'),
                onTap: () {
                  Navigator.pop(context);
                  _showAbout(context);
                },
              ),
              const Divider(),
              ListTile(
                leading: Icon(appAppearance.isNight
                    ? Icons.wb_sunny_outlined
                    : Icons.dark_mode_outlined),
                title: Text(appAppearance.isNight ? 'حالت روز' : 'حالت شب'),
                onTap: () => appAppearance.toggleMode(),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Image.asset('assets/brand/amin_publication_logo.png',
                  height: 154,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high),
            ),
            const SizedBox(height: 14),
            const Text('Digital Bibliography Library',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Explore translated publications across languages.',
                style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 20),
            TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search titles, authors, translators, editors...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (value) => _openCatalog(context, query: value),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdvancedSearchScreen(),
                  ),
                ),
                icon: const Icon(Icons.manage_search),
                label: const Text('Advanced Search'),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Browse the catalog',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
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
              children: [
                CategoryTile(icon: Icons.menu_book, title: 'Books',
                    onTap: () => _openCatalog(context)),
                CategoryTile(icon: Icons.translate, title: 'Languages',
                    onTap: () => _openCatalog(context)),
                CategoryTile(
                  icon: Icons.tag,
                  title: 'موضوعات و هشتگ‌ها',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubjectsScreen(),
                    ),
                  ),
                ),
                CategoryTile(
                  icon: Icons.manage_search,
                  title: 'Advanced Search',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedSearchScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openCatalog(context),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(children: [
                    Icon(Icons.library_books_outlined, size: 30),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Open the catalog of translated books and browse bibliographic records.',
                      ),
                    ),
                    Icon(Icons.chevron_right),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
