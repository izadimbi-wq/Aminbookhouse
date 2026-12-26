import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../data/catalog_database.dart';
import '../services/admin_github_service.dart';

class AdminMobileScreen extends StatefulWidget {
  const AdminMobileScreen({super.key});

  @override
  State<AdminMobileScreen> createState() => _AdminMobileScreenState();
}

class _AdminMobileScreenState extends State<AdminMobileScreen> {
  final _search = TextEditingController();
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;
  String? _error;

  static const Map<String, String> _prefixToLanguage = {
    'AR': 'ar', 'EN': 'en', 'FA': 'fa', 'UR': 'ur', 'TR': 'tr',
    'KK': 'kk', 'HA': 'ha', 'SW': 'sw', 'PS': 'ps', 'KU': 'ku',
    'KS': 'ku-sor', 'SQ': 'sq', 'DE': 'de', 'ES': 'es', 'IT': 'it',
    'SV': 'sv', 'MS': 'ms', 'BN': 'bn', 'BS': 'bs', 'AZ': 'az',
    'TH': 'th', 'ZH': 'zh', 'RU': 'ru', 'FR': 'fr', 'HI': 'hi',
    'PT': 'pt', 'EL': 'el', 'ARM': 'arm',
  };

  static const List<(String, String)> _textFields = [
    ('persian_title', 'عنوان فارسی اثر'),
    ('title', 'عنوان نسخه'),
    ('author', 'نویسنده'),
    ('translator', 'مترجم'),
    ('editor', 'ویراستار'),
    ('edition', 'ویرایش'),
    ('printing_number', 'نوبت چاپ'),
    ('series', 'مجموعه'),
    ('volume_number', 'شماره جلد'),
    ('publisher', 'ناشر'),
    ('isbn', 'ISBN'),
    ('publication_place', 'محل نشر'),
    ('publication_year', 'سال انتشار'),
    ('page_count', 'تعداد صفحات'),
    ('source_page', 'صفحه منبع'),
    ('summary_text', 'خلاصه کتاب'),
    ('subjects', 'موضوعات با /'),
    ('subject_categories', 'دسته‌بندی‌ها با /'),
    ('hashtags', 'کلیدواژه‌ها'),
    ('status', 'وضعیت رکورد'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final db = await CatalogDatabase.instance.database;
      final q = _search.text.trim();
      final rows = await db.rawQuery(
        'SELECT e.*, w.persian_title FROM editions e '
        'LEFT JOIN works w ON w.id = e.work_id '
        'WHERE ? = ? OR e.catalog_id LIKE ? OR e.title LIKE ? '
        'OR e.author LIKE ? OR e.isbn LIKE ? OR w.persian_title LIKE ? '
        'ORDER BY e.catalog_id LIMIT 500',
        [q, '', '%$q%', '%$q%', '%$q%', '%$q%', '%$q%'],
      );
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, TextEditingController> _controllersFor(
    Map<String, Object?>? row,
  ) {
    return {
      for (final field in _textFields)
        field.$1: TextEditingController(
          text: field.$1 == 'status'
              ? ((row?['status']?.toString().trim().isNotEmpty ?? false)
                  ? row!['status'].toString()
                  : 'active')
              : (row?[field.$1] ?? '').toString(),
        ),
    };
  }

  List<Widget> _formFields(
    Map<String, TextEditingController> controllers,
  ) {
    return [
      for (final field in _textFields)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: controllers[field.$1],
            keyboardType: const {
              'publication_year', 'page_count', 'source_page',
            }.contains(field.$1)
                ? TextInputType.number
                : TextInputType.text,
            minLines: field.$1 == 'summary_text' ? 3 : 1,
            maxLines: field.$1 == 'summary_text' ? 5 : 1,
            decoration: InputDecoration(
              labelText: field.$2,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
    ];
  }

  Map<String, Object?> _valuesFromControllers(
    Map<String, TextEditingController> controllers,
  ) {
    final values = <String, Object?>{};
    const integerFields = {'publication_year', 'page_count', 'source_page'};
    for (final field in _textFields) {
      final key = field.$1;
      final value = controllers[key]!.text.trim();
      if (value.isEmpty) {
        values[key] = null;
        continue;
      }
      if (integerFields.contains(key)) {
        final parsed = int.tryParse(value);
        if (parsed == null || parsed < 0) {
          throw FormatException('مقدار «${field.$2}» باید عدد صحیح و نامنفی باشد.');
        }
        values[key] = parsed;
      } else {
        values[key] = value;
      }
    }
    return values;
  }

  Future<void> _createRecord() async {
    final controllers = _controllersFor(null);
    final id = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ثبت رکورد جدید'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: id,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Book ID',
                        helperText: 'زبان از پیشوند Book ID تشخیص داده می‌شود.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  ..._formFields(controllers),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ثبت')),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final bookId = id.text.trim().toUpperCase();
        final match = RegExp(r'^([A-Z]{2,8})-?(\d{4})$').firstMatch(bookId);
        if (match == null) throw const FormatException('Book ID معتبر نیست؛ مانند UR0001 وارد کنید.');
        final languageCode = _prefixToLanguage[match.group(1)];
        if (languageCode == null) throw const FormatException('پیشوند این زبان در فهرست زبان‌های برنامه تعریف نشده است.');
        final values = _valuesFromControllers(controllers);
        values['status'] = (values['status'] as String?)?.trim().isNotEmpty == true
            ? values['status']
            : 'active';
        if (values['title'] == null || (values['title'] as String).isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final persianTitle = values.remove('persian_title');
        final db = await CatalogDatabase.instance.database;

        await db.transaction((txn) async {
          final existing = await txn.query(
            'editions',
            columns: ['id'],
            where: 'catalog_id = ?',
            whereArgs: [bookId],
            limit: 1,
          );
          if (existing.isNotEmpty) throw StateError('این Book ID قبلاً ثبت شده است.');

          final language = await txn.query(
            'languages',
            columns: ['code'],
            where: 'code = ?',
            whereArgs: [languageCode],
            limit: 1,
          );
          if (language.isEmpty) throw StateError('زبان $languageCode در داده‌های برنامه موجود نیست؛ ابتدا همگام‌سازی داده‌ها را بررسی کنید.');

          final workId = 'admin-work-${bookId.toLowerCase()}';
          await txn.insert(
            'works',
            {'id': workId, 'persian_title': persianTitle},
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          await txn.insert(
            'editions',
            {
              'id': 'admin-edition-${bookId.toLowerCase()}',
              'catalog_id': bookId,
              'work_id': workId,
              'language_code': languageCode,
              ...values,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رکورد با موفقیت ثبت شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ثبت ناموفق: $e')));
      }
    }

    id.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _editRecord(Map<String, Object?> row) async {
    final controllers = _controllersFor(row);
    final idController = TextEditingController(
      text: row['catalog_id']?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ویرایش رکورد ${row['catalog_id']}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Book ID (غیرقابل تغییر)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._formFields(controllers),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final values = _valuesFromControllers(controllers);
        values['status'] =
            (values['status'] as String?)?.trim().isNotEmpty == true
                ? values['status']
                : 'active';
        final persianTitle = values.remove('persian_title');
        if (controllers['title']!.text.trim().isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final db = await CatalogDatabase.instance.database;
        await db.transaction((txn) async {
          if (values.isNotEmpty) {
            await txn.update(
              'editions',
              values,
              where: 'catalog_id = ?',
              whereArgs: [row['catalog_id']],
            );
          }
          if (row['work_id'] != null) {
            await txn.update(
              'works',
              {'persian_title': persianTitle},
              where: 'id = ?',
              whereArgs: [row['work_id']],
            );
          }
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تغییرات ذخیره شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ویرایش ناموفق: $e')));
      }
    }

    idController.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _editCover(Map<String, Object?> row) async {
    final bookId = row['catalog_id']?.toString().trim().toUpperCase() ?? '';
    if (bookId.isEmpty) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 86,
        maxWidth: 1800,
        maxHeight: 2600,
      );
      if (picked == null) return;
      final appDirectory = await getApplicationDocumentsDirectory();
      final coverDirectory = Directory(p.join(appDirectory.path, 'covers'));
      await coverDirectory.create(recursive: true);
      final extension = p.extension(picked.path).toLowerCase();
      final safeExtension = {'.jpg', '.jpeg', '.png', '.webp'}.contains(extension)
          ? extension
          : '.jpg';
      final destination = File(p.join(coverDirectory.path, '$bookId$safeExtension'));
      if (await destination.exists()) await destination.delete();
      await File(picked.path).copy(destination.path);
      final db = await CatalogDatabase.instance.database;
      await db.update(
        'editions',
        {'cover_image_path': destination.path},
        where: 'catalog_id = ?',
        whereArgs: [bookId],
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تصویر جلد ذخیره شد.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ذخیره جلد ناموفق بود: $e')),
        );
      }
    }
  }

  Future<void> _removeCover(Map<String, Object?> row) async {
    final bookId = row['catalog_id']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف تصویر جلد'),
        content: Text('تصویر جلد $bookId حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed != true) return;
    final db = await CatalogDatabase.instance.database;
    await db.update(
      'editions',
      {'cover_image_path': null},
      where: 'catalog_id = ?',
      whereArgs: [bookId],
    );
    await _load();
  }

  Future<void> _configureGitHubToken() async {
    final controller = TextEditingController();
    final current = await AdminGitHubService.instance.hasToken();
    if (!mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اتصال امن به GitHub'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'توکن Fine-grained با دسترسی Contents: Read and write برای هر دو مخزن وارد کنید. توکن فقط در فضای امن گوشی نگهداری می‌شود.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'GitHub token',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (current)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('در حال حاضر یک توکن ذخیره شده است؛ با ذخیره توکن جدید جایگزین می‌شود.'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('بررسی و ذخیره')),
          ],
        ),
      ),
    );
    if (save == true) {
      try {
        await AdminGitHubService.instance.saveToken(controller.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اتصال هر دو مخزن تأیید و توکن در فضای امن ذخیره شد.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('اتصال تأیید نشد: $e')),
          );
        }
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Aminbookhouse — مدیریت'),
        actions: [
          IconButton(
            tooltip: 'اتصال GitHub',
            onPressed: _configureGitHubToken,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createRecord,
        icon: const Icon(Icons.add),
        label: const Text('ثبت رکورد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'جست‌وجو با BookID، عنوان، نویسنده یا ISBN',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(child: Text('رکوردی یافت نشد.'))
                    : ListView.separated(
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = _rows[i];
                          final author = row['author'] ?? row['translator'] ?? '';
                          return ListTile(
                            title: Text((row['title'] ?? '').toString()),
                            subtitle: Text('${row['catalog_id']} • $author'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'انتخاب یا جایگزینی جلد',
                                  onPressed: () => _editCover(row),
                                  icon: const Icon(Icons.add_photo_alternate_outlined),
                                ),
                                IconButton(
                                  tooltip: 'حذف جلد',
                                  onPressed: row['cover_image_path'] == null
                                      ? null
                                      : () => _removeCover(row),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                                const Icon(Icons.edit_outlined),
                              ],
                            ),
                            onTap: () => _editRecord(row),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
).firstMatch(bookId);
        if (match == null) throw const FormatException('Book ID معتبر نیست؛ مانند UR0001 وارد کنید.');
        final languageCode = _prefixToLanguage[match.group(1)];
        if (languageCode == null) throw const FormatException('پیشوند این زبان در فهرست زبان‌های برنامه تعریف نشده است.');
        final values = _valuesFromControllers(controllers);
        values['status'] = (values['status'] as String?)?.trim().isNotEmpty == true
            ? values['status']
            : 'active';
        if (values['title'] == null || (values['title'] as String).isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final persianTitle = values.remove('persian_title');
        final db = await CatalogDatabase.instance.database;

        await db.transaction((txn) async {
          final existing = await txn.query(
            'editions',
            columns: ['id'],
            where: 'catalog_id = ?',
            whereArgs: [bookId],
            limit: 1,
          );
          if (existing.isNotEmpty) throw StateError('این Book ID قبلاً ثبت شده است.');

          final language = await txn.query(
            'languages',
            columns: ['code'],
            where: 'code = ?',
            whereArgs: [languageCode],
            limit: 1,
          );
          if (language.isEmpty) throw StateError('زبان $languageCode در داده‌های برنامه موجود نیست؛ ابتدا همگام‌سازی داده‌ها را بررسی کنید.');

          final workId = 'admin-work-${bookId.toLowerCase()}';
          await txn.insert(
            'works',
            {'id': workId, 'persian_title': persianTitle},
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          await txn.insert(
            'editions',
            {
              'id': 'admin-edition-${bookId.toLowerCase()}',
              'catalog_id': bookId,
              'work_id': workId,
              'language_code': languageCode,
              ...values,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رکورد با موفقیت ثبت شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ثبت ناموفق: $e')));
      }
    }

    id.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _editRecord(Map<String, Object?> row) async {
    final controllers = _controllersFor(row);
    final idController = TextEditingController(
      text: row['catalog_id']?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ویرایش رکورد ${row['catalog_id']}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Book ID (غیرقابل تغییر)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._formFields(controllers),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final values = _valuesFromControllers(controllers);
        values['status'] =
            (values['status'] as String?)?.trim().isNotEmpty == true
                ? values['status']
                : 'active';
        final persianTitle = values.remove('persian_title');
        if (values['title'] == null &&
            (row['title'] == null || row['title'].toString().trim().isEmpty)) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final db = await CatalogDatabase.instance.database;
        await db.transaction((txn) async {
          if (values.isNotEmpty) {
            await txn.update(
              'editions',
              values,
              where: 'catalog_id = ?',
              whereArgs: [row['catalog_id']],
            );
          }
          if (persianTitle != null && row['work_id'] != null) {
            await txn.update(
              'works',
              {'persian_title': persianTitle},
              where: 'id = ?',
              whereArgs: [row['work_id']],
            );
          }
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تغییرات ذخیره شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ویرایش ناموفق: $e')));
      }
    }

    idController.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _configureGitHubToken() async {
    final controller = TextEditingController();
    final current = await AdminGitHubService.instance.hasToken();
    if (!mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اتصال امن به GitHub'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'توکن Fine-grained با دسترسی Contents: Read and write برای هر دو مخزن وارد کنید. توکن فقط در فضای امن گوشی نگهداری می‌شود.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'GitHub token',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (current)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('در حال حاضر یک توکن ذخیره شده است؛ با ذخیره توکن جدید جایگزین می‌شود.'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('بررسی و ذخیره')),
          ],
        ),
      ),
    );
    if (save == true) {
      try {
        await AdminGitHubService.instance.saveToken(controller.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اتصال هر دو مخزن تأیید و توکن در فضای امن ذخیره شد.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('اتصال تأیید نشد: $e')),
          );
        }
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Aminbookhouse — مدیریت'),
        actions: [
          IconButton(
            tooltip: 'اتصال GitHub',
            onPressed: _configureGitHubToken,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createRecord,
        icon: const Icon(Icons.add),
        label: const Text('ثبت رکورد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'جست‌وجو با BookID، عنوان، نویسنده یا ISBN',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(child: Text('رکوردی یافت نشد.'))
                    : ListView.separated(
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = _rows[i];
                          final author = row['author'] ?? row['translator'] ?? '';
                          return ListTile(
                            title: Text((row['title'] ?? '').toString()),
                            subtitle: Text('${row['catalog_id']} • $author'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => _editRecord(row),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
).firstMatch(bookId);
        if (match == null) throw const FormatException('Book ID معتبر نیست؛ مانند UR0001 وارد کنید.');
        final languageCode = _prefixToLanguage[match.group(1)];
        if (languageCode == null) throw const FormatException('پیشوند این زبان در فهرست زبان‌های برنامه تعریف نشده است.');
        final values = _valuesFromControllers(controllers);
        values['status'] = (values['status'] as String?)?.trim().isNotEmpty == true
            ? values['status']
            : 'active';
        if (values['title'] == null || (values['title'] as String).isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final persianTitle = values.remove('persian_title');
        final db = await CatalogDatabase.instance.database;

        await db.transaction((txn) async {
          final existing = await txn.query(
            'editions',
            columns: ['id'],
            where: 'catalog_id = ?',
            whereArgs: [bookId],
            limit: 1,
          );
          if (existing.isNotEmpty) throw StateError('این Book ID قبلاً ثبت شده است.');

          final language = await txn.query(
            'languages',
            columns: ['code'],
            where: 'code = ?',
            whereArgs: [languageCode],
            limit: 1,
          );
          if (language.isEmpty) throw StateError('زبان $languageCode در داده‌های برنامه موجود نیست؛ ابتدا همگام‌سازی داده‌ها را بررسی کنید.');

          final workId = 'admin-work-${bookId.toLowerCase()}';
          await txn.insert(
            'works',
            {'id': workId, 'persian_title': persianTitle},
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          await txn.insert(
            'editions',
            {
              'id': 'admin-edition-${bookId.toLowerCase()}',
              'catalog_id': bookId,
              'work_id': workId,
              'language_code': languageCode,
              ...values,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رکورد با موفقیت ثبت شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ثبت ناموفق: $e')));
      }
    }

    id.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _editRecord(Map<String, Object?> row) async {
    final controllers = _controllersFor(row);
    final idController = TextEditingController(
      text: row['catalog_id']?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ویرایش رکورد ${row['catalog_id']}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Book ID (غیرقابل تغییر)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._formFields(controllers),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final values = _valuesFromControllers(controllers);
        values['status'] =
            (values['status'] as String?)?.trim().isNotEmpty == true
                ? values['status']
                : 'active';
        final persianTitle = values.remove('persian_title');
        if (controllers['title']!.text.trim().isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final db = await CatalogDatabase.instance.database;
        await db.transaction((txn) async {
          if (values.isNotEmpty) {
            await txn.update(
              'editions',
              values,
              where: 'catalog_id = ?',
              whereArgs: [row['catalog_id']],
            );
          }
          if (row['work_id'] != null) {
            await txn.update(
              'works',
              {'persian_title': persianTitle},
              where: 'id = ?',
              whereArgs: [row['work_id']],
            );
          }
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تغییرات ذخیره شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ویرایش ناموفق: $e')));
      }
    }

    idController.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _configureGitHubToken() async {
    final controller = TextEditingController();
    final current = await AdminGitHubService.instance.hasToken();
    if (!mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اتصال امن به GitHub'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'توکن Fine-grained با دسترسی Contents: Read and write برای هر دو مخزن وارد کنید. توکن فقط در فضای امن گوشی نگهداری می‌شود.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'GitHub token',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (current)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('در حال حاضر یک توکن ذخیره شده است؛ با ذخیره توکن جدید جایگزین می‌شود.'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('بررسی و ذخیره')),
          ],
        ),
      ),
    );
    if (save == true) {
      try {
        await AdminGitHubService.instance.saveToken(controller.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اتصال هر دو مخزن تأیید و توکن در فضای امن ذخیره شد.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('اتصال تأیید نشد: $e')),
          );
        }
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Aminbookhouse — مدیریت'),
        actions: [
          IconButton(
            tooltip: 'اتصال GitHub',
            onPressed: _configureGitHubToken,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createRecord,
        icon: const Icon(Icons.add),
        label: const Text('ثبت رکورد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'جست‌وجو با BookID، عنوان، نویسنده یا ISBN',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(child: Text('رکوردی یافت نشد.'))
                    : ListView.separated(
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = _rows[i];
                          final author = row['author'] ?? row['translator'] ?? '';
                          return ListTile(
                            title: Text((row['title'] ?? '').toString()),
                            subtitle: Text('${row['catalog_id']} • $author'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => _editRecord(row),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
).firstMatch(bookId);
        if (match == null) throw const FormatException('Book ID معتبر نیست؛ مانند UR0001 وارد کنید.');
        final languageCode = _prefixToLanguage[match.group(1)];
        if (languageCode == null) throw const FormatException('پیشوند این زبان در فهرست زبان‌های برنامه تعریف نشده است.');
        final values = _valuesFromControllers(controllers);
        values['status'] = (values['status'] as String?)?.trim().isNotEmpty == true
            ? values['status']
            : 'active';
        if (values['title'] == null || (values['title'] as String).isEmpty) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final persianTitle = values.remove('persian_title');
        final db = await CatalogDatabase.instance.database;

        await db.transaction((txn) async {
          final existing = await txn.query(
            'editions',
            columns: ['id'],
            where: 'catalog_id = ?',
            whereArgs: [bookId],
            limit: 1,
          );
          if (existing.isNotEmpty) throw StateError('این Book ID قبلاً ثبت شده است.');

          final language = await txn.query(
            'languages',
            columns: ['code'],
            where: 'code = ?',
            whereArgs: [languageCode],
            limit: 1,
          );
          if (language.isEmpty) throw StateError('زبان $languageCode در داده‌های برنامه موجود نیست؛ ابتدا همگام‌سازی داده‌ها را بررسی کنید.');

          final workId = 'admin-work-${bookId.toLowerCase()}';
          await txn.insert(
            'works',
            {'id': workId, 'persian_title': persianTitle},
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          await txn.insert(
            'editions',
            {
              'id': 'admin-edition-${bookId.toLowerCase()}',
              'catalog_id': bookId,
              'work_id': workId,
              'language_code': languageCode,
              ...values,
            },
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رکورد با موفقیت ثبت شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ثبت ناموفق: $e')));
      }
    }

    id.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _editRecord(Map<String, Object?> row) async {
    final controllers = _controllersFor(row);
    final idController = TextEditingController(
      text: row['catalog_id']?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ویرایش رکورد ${row['catalog_id']}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Book ID (غیرقابل تغییر)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._formFields(controllers),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        final values = _valuesFromControllers(controllers);
        values['status'] =
            (values['status'] as String?)?.trim().isNotEmpty == true
                ? values['status']
                : 'active';
        final persianTitle = values.remove('persian_title');
        if (values['title'] == null &&
            (row['title'] == null || row['title'].toString().trim().isEmpty)) {
          throw const FormatException('عنوان نسخه الزامی است.');
        }
        final db = await CatalogDatabase.instance.database;
        await db.transaction((txn) async {
          if (values.isNotEmpty) {
            await txn.update(
              'editions',
              values,
              where: 'catalog_id = ?',
              whereArgs: [row['catalog_id']],
            );
          }
          if (persianTitle != null && row['work_id'] != null) {
            await txn.update(
              'works',
              {'persian_title': persianTitle},
              where: 'id = ?',
              whereArgs: [row['work_id']],
            );
          }
        });
        await _load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تغییرات ذخیره شد.')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ویرایش ناموفق: $e')));
      }
    }

    idController.dispose();
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _configureGitHubToken() async {
    final controller = TextEditingController();
    final current = await AdminGitHubService.instance.hasToken();
    if (!mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اتصال امن به GitHub'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'توکن Fine-grained با دسترسی Contents: Read and write برای هر دو مخزن وارد کنید. توکن فقط در فضای امن گوشی نگهداری می‌شود.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'GitHub token',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (current)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('در حال حاضر یک توکن ذخیره شده است؛ با ذخیره توکن جدید جایگزین می‌شود.'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('بررسی و ذخیره')),
          ],
        ),
      ),
    );
    if (save == true) {
      try {
        await AdminGitHubService.instance.saveToken(controller.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اتصال هر دو مخزن تأیید و توکن در فضای امن ذخیره شد.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('اتصال تأیید نشد: $e')),
          );
        }
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Aminbookhouse — مدیریت'),
        actions: [
          IconButton(
            tooltip: 'اتصال GitHub',
            onPressed: _configureGitHubToken,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createRecord,
        icon: const Icon(Icons.add),
        label: const Text('ثبت رکورد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'جست‌وجو با BookID، عنوان، نویسنده یا ISBN',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(child: Text('رکوردی یافت نشد.'))
                    : ListView.separated(
                        itemCount: _rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final row = _rows[i];
                          final author = row['author'] ?? row['translator'] ?? '';
                          return ListTile(
                            title: Text((row['title'] ?? '').toString()),
                            subtitle: Text('${row['catalog_id']} • $author'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => _editRecord(row),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
