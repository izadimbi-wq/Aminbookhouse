/// Returns the generated transparent derivative for an attachment cover.
///
/// Older catalog exports accidentally stored names such as AR0001..jpeg.
/// Normalize that historical typo before trying either the processed or source
/// asset so existing on-device databases continue to display their covers.
String processedCoverAssetPath(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  if (!originalPath.startsWith(sourceRoot)) return originalPath;

  final rawName = originalPath.substring(sourceRoot.length);
  if (rawName.contains('/')) return originalPath;

  // Remove exactly one redundant dot immediately before the extension.
  final fileName = rawName.replaceFirst(RegExp(r'\.\.(?=[^.]+$)'), '.');
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) return fileName == rawName ? originalPath : '$sourceRoot$fileName';

  final stem = fileName.substring(0, dot);
  final extension = fileName.substring(dot + 1).toLowerCase();
  return '${sourceRoot}processed/${stem.toUpperCase()}__$extension.png';
}

/// Resolves the original source path with the same legacy-name correction.
String normalizedCoverSourcePath(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  if (!originalPath.startsWith(sourceRoot)) return originalPath;
  final fileName = originalPath.substring(sourceRoot.length);
  if (fileName.contains('/')) return originalPath;
  return '$sourceRoot${fileName.replaceFirst(RegExp(r'\.\.(?=[^.]+$)'), '.')}';
}
