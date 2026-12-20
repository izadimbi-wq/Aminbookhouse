# Cover filename normalization backup

- Android baseline before this change: `main` at `76c1cb27511606d618afc6cf9fb5d6c5305ab9a3`.
- Windows source repository was not modified.
- `assets/data/cover_rename_map.csv` records every confirmed operation and rollback path.
- 244 existing numeric-name Android images were renamed without re-encoding.
- 20 absent Android images were copied byte-for-byte from Windows.
- 129 numeric-name files were retained because a BookID-named image already exists; visual comparison is still required.
- 4 lowercase BookID filenames were case-normalized.
- 28 catalog paths were repointed to the sole existing asset with the same BookID, preserving each file's real extension.
- Unresolved/conflicting catalog paths were preserved and never set to null.

Rollback: revert this commit. Git history retains the original file paths and blobs from the parent commit.
