
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../appearance/appearance_controller.dart';
import '../appearance/app_language_cnontroller.dart';
import '../data/catalog_database.dart';
import '../l10n/app_strings.dart';
import '../services/catalog_export_service.dart';
import '../widgets/category_tile.dart';
import 'advanced_search_screen.dart';
import 'about_screen.dart';
import 'creators_screen.dart';
import 'appearance_settings_screen.dart';
import 'catalog_screen.dart';
import 'language_screen.dart';
import 'subjects_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static bool _exitDialogOpen = false;

  Future<void> _confirmExit(BuildContext context) async {
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    try {
      final shouldExit = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('خروج از برنامه'),
          content: const Text('آیا مطمئن هستید که می‌خواهید از برنامه خارج شوید؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('خیر'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('بله، خارج شو'),
            ),
          ],
        ),
      );
      if (shouldExit == true) await SystemNavigator.pop();
    } finally {
      _exitDialogOpen = false;
    }
  }

  static const _version = '0.1.30';
  static const _logo = 'assets/brand/1000175512.png';
  static const _banner = 'assets/brand/Khamenei.jpg';

  String _t(BuildContext context, String key) {
    return AppStrings.get(context, key);
  }

  void _openCatalog(BuildContext context, {String query = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(initialQuery: query),
      ),
    );
  }

  void _openAdvancedSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AdvancedSearchScreen(),
      ),
    );
  }

  void _openCreators(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CreatorsScreen(),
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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      ),
    );
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    Navigator.pop(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: AnimatedBuilder(
            animation: appLanguage,
            builder: (context, _) {
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(
                  left: 12,
                  right: 12,
                  bottom: 16,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12, 4, 12, 14,
                    ),
                    child: Text(
                      _t(context, 'interface_language'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...AppLanguageController.languages.map((language) {
                    final selected =
                        appLanguage.languageCode == language.code;

                    return ListTile(
                      leading: const Icon(Icons.translate),
                      title: Text(
                        language.nativeName,
                        textDirection: language.code == 'ar' ||
                                language.code == 'ur'
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                      ),
                      trailing: selected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      selected: selected,
                      onTap: () async {
                        await appLanguage.setLanguage(language.code);

                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext);
                        }
                      },
                    );
                  }),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _exportAll(BuildContext context, String action) async {
    try {
      final books = await CatalogDatabase.instance.getBooks();

      if (!context.mounted) return;

      if (books.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t(context, 'no_records')),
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
            content: Text('${_t(context, 'report_error')}: $error'),
          ),
        );
      }
    }
  }

  Widget _buildBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: double.infinity,
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _banner,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => Container(
                color: colors.primaryContainer,
                child: Icon(
                  Icons.menu_book_rounded,
                  size: 70,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.02),
                    Colors.black.withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              start: 18,
              end: 18,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Aminbookhouse',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          shadows: const [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 8,
                            ),
                          ],
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Digital Bibliography Library',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          shadows: const [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 6,
                            ),
                          ],
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final height = screen.height;
    final compact = height < 760;
    final veryCompact = height < 680;

    final horizontalPadding = veryCompact ? 12.0 : compact ? 14.0 : 18.0;
    final sectionGap = veryCompact ? 8.0 : compact ? 10.0 : 14.0;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit(context);
      },
      child: Scaffold(
      appBar: AppBar(
        toolbarHeight: 54,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Open navigation menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: 'خروج از برنامه',
            icon: const Icon(Icons.exit_to_app),
            onPressed: () => _confirmExit(context),
          ),
        ],
        title: Row(
          children: [
            Image.asset(
              _logo,
              width: 34,
              height: 34,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.menu_book, size: 30),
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
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.menu_book, size: 42),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Aminbookhouse',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${_t(context, 'version')} $_version'),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(_t(context, 'home')),
                onTap: () => Navigator.pop(context),
              ),
              ExpansionTile(
                leading: const Icon(Icons.assessment_outlined),
                title: Text(_t(context, 'reports')),
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(start: 72, end: 16),
                    leading: const Icon(Icons.table_chart_outlined),
                    title: Text(_t(context, 'excel')),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'excel');
                    },
                  ),
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(start: 72, end: 16),
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(_t(context, 'pdf')),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'pdf');
                    },
                  ),
                  ListTile(
                    contentPadding:
                        const EdgeInsetsDirectional.only(start: 72, end: 16),
                    leading: const Icon(Icons.print_outlined),
                    title: Text(_t(context, 'print')),
                    onTap: () {
                      Navigator.pop(context);
                      _exportAll(context, 'print');
                    },
                  ),
                ],
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(_t(context, 'settings')),
                onTap: () {
                  Navigator.pop(context);
                  _openAppearance(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate_outlined),
                title: Text(_t(context, 'interface_language')),
                subtitle: AnimatedBuilder(
                  animation: appLanguage,
                  builder: (context, _) {
                    return Text(
                      appLanguage.selectedLanguage.nativeName,
                    );
                  },
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showLanguagePicker(context),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(_t(context, 'about')),
                subtitle: Text(
                  '${_t(context, 'last_updated')}: 2026-12-02',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showAbout(context);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.exit_to_app),
                title: const Text('خروج از برنامه'),
                onTap: () {
                  Navigator.pop(context);
                  _confirmExit(context);
                },
              ),
              ListTile(
                leading: Icon(
                  appAppearance.isNight
                      ? Icons.wb_sunny_outlined
                      : Icons.dark_mode_outlined,
                ),
                title: Text(
                  _t(
                    context,
                    appAppearance.isNight ? 'day_mode' : 'night_mode',
                  ),
                ),
                onTap: () => appAppearance.toggleMode(),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: veryCompact ? 8 : 12,
          ),
          children: [
            _buildBanner(context),
            SizedBox(height: sectionGap),
            Text(
              _t(context, 'explore'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            SizedBox(height: sectionGap),
            TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: _t(context, 'search_hint'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (value) => _openCatalog(context, query: value),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => _openAdvancedSearch(context),
                icon: const Icon(Icons.manage_search, size: 20),
                label: Text(_t(context, 'advanced_search')),
              ),
            ),
            SizedBox(height: veryCompact ? 2 : 6),
            Text(
              _t(context, 'browse'),
              style: TextStyle(
                fontSize: compact ? 16 : 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: sectionGap * 0.65),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: veryCompact ? 6 : 9,
                crossAxisSpacing: 9,
                childAspectRatio: veryCompact
                    ? 2.15
                    : compact
                        ? 1.95
                        : 1.7,
              ),
              children: [
                CategoryTile(
                  icon: Icons.menu_book_rounded,
                  title: _t(context, 'books'),
                  onTap: () => _openCatalog(context),
                ),
                CategoryTile(
                  icon: Icons.translate_rounded,
                  title: _t(context, 'languages'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LanguageScreen(),
                      ),
                    );
                  },
                ),
                CategoryTile(
                  icon: Icons.auto_stories_rounded,
                  title: _t(context, 'subjects'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubjectsScreen(),
                      ),
                    );
                  },
                ),
                CategoryTile(
                  icon: Icons.people_alt_rounded,
                  title: _t(context, 'creators'),
                  onTap: () => _openCreators(context),
                ),
              ],
            ),
            SizedBox(height: sectionGap * 0.7),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openCatalog(context),
                child: Padding(
                  padding: EdgeInsets.all(veryCompact ? 10 : 13),
                  child: Row(
                    children: [
                      const Icon(Icons.library_books_outlined, size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _t(context, 'home_catalog_description'),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
