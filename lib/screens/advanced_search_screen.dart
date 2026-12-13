import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../data/advanced_search_engine.dart';
import '../models/advanced_search_query.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() =>
      _AdvancedSearchScreenState();
}

class _SearchRow {
  SearchField field = SearchField.title;
  SearchOperator operator = SearchOperator.contains;
  final TextEditingController value = TextEditingController();
  final TextEditingController secondValue = TextEditingController();

  void dispose() {
    value.dispose();
    secondValue.dispose();
  }
}

class _AdvancedSearchScreenState
    extends State<AdvancedSearchScreen> {
  final List<_SearchRow> _rows = [_SearchRow()];

  BooleanOperator _booleanOperator = BooleanOperator.and;
  bool _negated = false;
  bool _hasText = false;
  bool _hasAudio = false;

  Future<List<Book>>? _results;
  String? _error;

  static const Map<SearchField, String> _fields = {
    SearchField.title: 'Title',
    SearchField.persianTitle: 'Persian Title',
    SearchField.catalogId: 'Book ID',
    SearchField.author: 'Author',
    SearchField.translator: 'Translator',
    SearchField.editor: 'Editor',
    SearchField.publisher: 'Publisher',
    SearchField.publicationPlace: 'Publication Place',
    SearchField.publicationYear: 'Publication Year',
    SearchField.language: 'Language',
    SearchField.languageCode: 'Language Code',
    SearchField.subjects: 'Subjects',
    SearchField.keywords: 'Keywords',
  };

  List<SearchOperator> _operators(SearchField field) {
    if (field == SearchField.publicationYear) {
      return [
        SearchOperator.equals,
        SearchOperator.greaterThan,
        SearchOperator.greaterThanOrEqual,
        SearchOperator.lessThan,
        SearchOperator.lessThanOrEqual,
        SearchOperator.between,
        SearchOperator.isEmpty,
        SearchOperator.isNotEmpty,
      ];
    }

    return [
      SearchOperator.contains,
      SearchOperator.equals,
      SearchOperator.startsWith,
      SearchOperator.endsWith,
      SearchOperator.doesNotContain,
      SearchOperator.isEmpty,
      SearchOperator.isNotEmpty,
    ];
  }

  String _operatorLabel(SearchOperator operator) {
    switch (operator) {
      case SearchOperator.contains:
        return 'Contains';
      case SearchOperator.equals:
        return 'Equals';
      case SearchOperator.startsWith:
        return 'Starts with';
      case SearchOperator.endsWith:
        return 'Ends with';
      case SearchOperator.doesNotContain:
        return 'Does not contain';
      case SearchOperator.isEmpty:
        return 'Is empty';
      case SearchOperator.isNotEmpty:
        return 'Is not empty';
      case SearchOperator.greaterThan:
        return 'Greater than';
      case SearchOperator.greaterThanOrEqual:
        return 'At least';
      case SearchOperator.lessThan:
        return 'Less than';
      case SearchOperator.lessThanOrEqual:
        return 'At most';
      case SearchOperator.between:
        return 'Between';
    }
  }

  void _addRow() {
    setState(() {
      _rows.add(_SearchRow());
      _results = null;
      _error = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length == 1) return;

    setState(() {
      _rows.removeAt(index).dispose();
      _results = null;
      _error = null;
    });
  }

  void _clear() {
    for (final row in _rows) {
      row.dispose();
    }

    setState(() {
      _rows
        ..clear()
        ..add(_SearchRow());

      _booleanOperator = BooleanOperator.and;
      _negated = false;
      _hasText = false;
      _hasAudio = false;
      _results = null;
      _error = null;
    });
  }

  Future<void> _search() async {
    final expressions = <SearchExpression>[];

    for (final row in _rows) {
      final noValue =
          row.operator == SearchOperator.isEmpty ||
          row.operator == SearchOperator.isNotEmpty;

      final first = row.value.text.trim();
      final second = row.secondValue.text.trim();

      if (!noValue && first.isEmpty) {
        setState(() {
          _error = 'Please complete all search conditions.';
          _results = null;
        });
        return;
      }

      if (row.operator == SearchOperator.between &&
          second.isEmpty) {
        setState(() {
          _error = 'Please enter both year values.';
          _results = null;
        });
        return;
      }

      expressions.add(
        SearchCondition(
          field: row.field,
          operator: row.operator,
          value: first,
          secondValue: second.isEmpty ? null : second,
        ),
      );
    }

    if (_hasText) {
      expressions.add(
        const SearchCondition(
          field: SearchField.textAttachment,
          operator: SearchOperator.isNotEmpty,
        ),
      );
    }

    if (_hasAudio) {
      expressions.add(
        const SearchCondition(
          field: SearchField.audioAttachment,
          operator: SearchOperator.isNotEmpty,
        ),
      );
    }

    if (_negated) {
      final group = SearchGroup(
        expressions: expressions,
        operator: _booleanOperator,
      );

      expressions
        ..clear()
        ..add(
          SearchGroup(
            expressions: [group],
            negated: true,
          ),
        );
    }

    final query = AdvancedSearchQuery(
      root: SearchGroup(
        expressions: expressions,
        operator: _negated
            ? BooleanOperator.and
            : _booleanOperator,
      ),
    );

    setState(() {
      _error = null;
      _results = AdvancedSearchEngine.search(query);
    });
  }

  Widget _buildCondition(_SearchRow row, int index) {
    final operators = _operators(row.field);

    if (!operators.contains(row.operator)) {
      row.operator = operators.first;
    }

    final noValue =
        row.operator == SearchOperator.isEmpty ||
        row.operator == SearchOperator.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Condition ${index + 1}',
                    style: Theme.of(context)
                        .textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove condition',
                  onPressed: _rows.length == 1
                      ? null
                      : () => _removeRow(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            DropdownButtonFormField<SearchField>(
              initialValue: row.field,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Search field',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _fields.entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  row.field = value;
                  row.operator = _operators(value).first;
                  _results = null;
                });
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<SearchOperator>(
              initialValue: row.operator,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Operator',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: operators.map((operator) {
                return DropdownMenuItem(
                  value: operator,
                  child: Text(_operatorLabel(operator)),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  row.operator = value;
                  _results = null;
                });
              },
            ),
            if (!noValue) ...[
              const SizedBox(height: 10),
              TextField(
                controller: row.value,
                decoration: InputDecoration(
                  labelText: row.operator ==
                          SearchOperator.between
                      ? 'First value'
                      : 'Search value',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (row.operator == SearchOperator.between) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: row.secondValue,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Second value',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    return FutureBuilder<List<Book>>(
      future: _results,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Search error: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final books = snapshot.data ?? const <Book>[];

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${books.length} ${books.length == 1 ? 'result' : 'results'} found',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: books.isEmpty
                  ? const Center(
                      child: Text('No matching records found.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      itemCount: books.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 5),
                      itemBuilder: (context, index) {
                        final book = books[index];

                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.menu_book_outlined,
                            ),
                            title: Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${book.language ?? 'Unknown'}'
                              ' · ${book.author ?? book.translator ?? ''}',
                              maxLines: 2,
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      BookDetailScreen(book: book),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Search'),
      ),
      body: Column(
        children: [
          Expanded(
            flex: _results == null ? 1 : 5,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(
                  'Build a combined bibliographic search.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                ...List.generate(
                  _rows.length,
                  (index) => _buildCondition(_rows[index], index),
                ),
                OutlinedButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add condition'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<BooleanOperator>(
                  initialValue: _booleanOperator,
                  decoration: const InputDecoration(
                    labelText: 'Combine conditions with',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: BooleanOperator.and,
                      child: Text('AND – all conditions'),
                    ),
                    DropdownMenuItem(
                      value: BooleanOperator.or,
                      child: Text('OR – any condition'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _booleanOperator = value;
                      _results = null;
                    });
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('NOT – negate this search'),
                  value: _negated,
                  onChanged: (value) {
                    setState(() {
                      _negated = value;
                      _results = null;
                    });
                  },
                ),
                const Divider(),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('TEXT – PDF, Word, EPUB, DjVu'),
                  value: _hasText,
                  onChanged: (value) {
                    setState(() {
                      _hasText = value ?? false;
                      _results = null;
                    });
                  },
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('AUDIO – Audiobook available'),
                  value: _hasAudio,
                  onChanged: (value) {
                    setState(() {
                      _hasAudio = value ?? false;
                      _results = null;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _search,
                        icon: const Icon(Icons.search),
                        label: const Text('Search'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _clear,
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_results != null)
            Expanded(
              flex: 4,
              child: _buildResults(),
            ),
        ],
      ),
    );
  }
}
