import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../data/catalog_database.dart';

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

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final db = await CatalogDatabase.instance.database;
      final q = _search.text.trim();
      final rows = await db.rawQuery(
        'SELECT catalog_id, title, author, translator, editor, subjects, subject_categories FROM editions WHERE ? = ? OR catalog_id LIKE ? OR title LIKE ? OR author LIKE ? ORDER BY catalog_id LIMIT 500',
        [q, '', '%'+q+'%', '%'+q+'%', '%'+q+'%'],
      );
      if (mounted) setState(() => _rows = rows);
    } catch (e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _createRecord() async {
    final id = TextEditingController(), title = TextEditingController();
    final author = TextEditingController(), translator = TextEditingController();
    final subjects = TextEditingController(), categories = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ثبت رکورد جدید'),
          content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final pair in <(String, TextEditingController)>[
              ('Book ID', id), ('عنوان', title), ('نویسنده', author),
              ('مترجم', translator), ('موضوعات با /', subjects), ('دسته‌بندی‌ها با /', categories),
            ]) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: pair.$2, decoration: InputDecoration(labelText: pair.$1, border: const OutlineInputBorder()))),
          ]))),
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
        if (!RegExp(r'^[A-Z]{2,8}\d{4}$').hasMatch(bookId) || title.text.trim().isEmpty) {
          throw const FormatException('Book ID و عنوان معتبر الزامی است.');
        }
        final db = await CatalogDatabase.instance.database;
        await db.transaction((txn) async {
          final found = await txn.query('editions', columns: ['id'], where: 'catalog_id = ?', whereArgs: [bookId], limit: 1);
          if (found.isNotEmpty) throw StateError('این Book ID قبلاً ثبت شده است.');
          await txn.insert('languages', {'code': 'en', 'name': 'English'}, conflictAlgorithm: ConflictAlgorithm.ignore);
          final workId = 'admin-work-' + bookId.toLowerCase();
          await txn.insert('works', {'id': workId, 'persian_title': null}, conflictAlgorithm: ConflictAlgorithm.ignore);
          await txn.insert('editions', {
            'id': 'admin-edition-' + bookId.toLowerCase(),
            'catalog_id': bookId, 'work_id': workId, 'language_code': 'en',
            'title': title.text.trim(),
            'author': author.text.trim().isEmpty ? null : author.text.trim(),
            'translator': translator.text.trim().isEmpty ? null : translator.text.trim(),
            'subjects': subjects.text.trim().isEmpty ? null : subjects.text.trim(),
            'subject_categories': categories.text.trim().isEmpty ? null : categories.text.trim(),
          });
        });
        await _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ثبت ناموفق: '+e.toString())));
      }
    }
    for (final c in [id, title, author, translator, subjects, categories]) { c.dispose(); }
  }

  Future<void> _editRecord(Map<String, Object?> row) async {
    final title = TextEditingController(text: (row['title'] ?? '').toString());
    final author = TextEditingController(text: (row['author'] ?? '').toString());
    final translator = TextEditingController(text: (row['translator'] ?? '').toString());
    final editor = TextEditingController(text: (row['editor'] ?? '').toString());
    final subjects = TextEditingController(text: (row['subjects'] ?? '').toString());
    final categories = TextEditingController(text: (row['subject_categories'] ?? '').toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ویرایش رکورد ' + (row['catalog_id'] ?? '').toString()),
          content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pair in <(String, TextEditingController)>[
                ('عنوان', title), ('نویسنده', author), ('مترجم', translator),
                ('ویراستار', editor), ('موضوعات با /', subjects), ('دسته‌بندی‌ها با /', categories),
              ]) Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(controller: pair.$2, decoration: InputDecoration(labelText: pair.$1, border: const OutlineInputBorder())),
              ),
            ],
          ))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ذخیره')),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        if (title.text.trim().isEmpty) throw const FormatException('عنوان کتاب الزامی است.');
        final db = await CatalogDatabase.instance.database;
        await db.update('editions', {
          'title': title.text.trim(),
          'author': author.text.trim().isEmpty ? null : author.text.trim(),
          'translator': translator.text.trim().isEmpty ? null : translator.text.trim(),
          'editor': editor.text.trim().isEmpty ? null : editor.text.trim(),
          'subjects': subjects.text.trim().isEmpty ? null : subjects.text.trim(),
          'subject_categories': categories.text.trim().isEmpty ? null : categories.text.trim(),
        }, where: 'catalog_id = ?', whereArgs: [row['catalog_id']]);
        await _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ویرایش ناموفق: ' + e.toString())));
      }
    }
    for (final controller in [title, author, translator, editor, subjects, categories]) { controller.dispose(); }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('Aminbookhouse — مدیریت')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _createRecord, icon: const Icon(Icons.add), label: const Text('ثبت رکورد')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          controller: _search, onSubmitted: (_) => _load(),
          decoration: InputDecoration(hintText: 'جست‌وجو با BookID یا عنوان', border: const OutlineInputBorder(), suffixIcon: IconButton(onPressed: _load, icon: const Icon(Icons.search))),
        )),
        if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) :
          _rows.isEmpty ? const Center(child: Text('رکوردی یافت نشد.')) :
          ListView.separated(itemCount: _rows.length, separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = _rows[i];
              return ListTile(title: Text((r['title'] ?? '').toString()), subtitle: Text((r['catalog_id'] ?? '').toString()+' • '+(r['author'] ?? r['translator'] ?? '').toString()), trailing: const Icon(Icons.edit_outlined), onTap: () => _editRecord(r));
            },
          ),
        ),
      ]),
    ),
  );
}
