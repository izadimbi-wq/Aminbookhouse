# Catalog seed provenance

`catalog_seed.json` is a partial catalog extracted from the searchable text in the Esfand 1403 bibliography PDF.

- The reference bibliography reports 607 titles across 27 languages.
- This release contains 597 extracted bibliographic entries from 308 pages that yielded identifiable title entries.
- 58 low-text or non-searchable pages are intentionally deferred to a later catalog update.
- The remaining difference against the reference totals is not filled with guessed records.
- Missing metadata remains null. No cover images or book PDF files are fabricated or inferred from the bibliography text.
- Repeated titles are retained as separate source occurrences because they may represent distinct editions.

The PDF page number is preserved in each record's `sourcePage` field.
