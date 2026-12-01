*** Begin Patch
*** Update File: lib/data/catalog_database.dart
@@
 import '../models/book.dart';
 import '../services/pdf_source.dart';
+import '../services/subject_index.dart';
@@
-            subjects = COALESCE(excluded.subjects, editions.subjects)
+            subjects = COALESCE(editions.subjects, excluded.subjects)
@@
     if (missingIds > 0) {
       throw StateError(
         'Catalog ID assignment incomplete: $missingIds editions have no catalog ID.',
       );
     }
+
+    // Persist the same extracted subject index used by Subjects & Hashtags.
+    // Existing manually entered subjects are retained.
+    await _persistExtractedSubjects(db);
+  }
+
+  Future<void> _persistExtractedSubjects(Database db) async {
+    final rows = await db.rawQuery('''
+      SELECT e.*, w.persian_title, l.name AS language_name
+      FROM editions e
+      JOIN works w ON w.id = e.work_id
+      JOIN languages l ON l.code = e.language_code
+      ORDER BY e.id
+    ''');
+
+    final books = rows.map(_mapBook).toList(growable: false);
+    final index = classifyBooks(books);
+    final extractedByBookId = <String, Set<String>>{};
+
+    for (final categorySubjects in index.subjectsByCategory.values) {
+      for (final entry in categorySubjects.entries) {
+        final subject = entry.key;
+        for (final book in entry.value) {
+          final terms = extractedByBookId.putIfAbsent(
+            book.id,
+            () => <String>{},
+          );
+          terms.add(subject.title);
+          terms.addAll(subject.tags);
+        }
+      }
+    }
+
+    await db.transaction((txn) async {
+      for (final book in books) {
+        final extracted = extractedByBookId[book.id];
+        if (extracted == null || extracted.isEmpty) continue;
+
+        final existing = (book.subjects ?? '').trim();
+        final additions = extracted.where((term) {
+          return !existing.toLowerCase().contains(term.toLowerCase());
+        }).toList(growable: false);
+
+        if (additions.isEmpty) continue;
+
+        final updated = existing.isEmpty
+            ? additions.join('؛ ')
+            : '$existing؛ ${additions.join('؛ ')}';
+
+        await txn.update(
+          'editions',
+          {'subjects': updated},
+          where: 'id = ?',
+          whereArgs: [book.id],
+        );
+      }
+    });
   }
*** End Patch
