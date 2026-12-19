/// Returns the generated transparent derivative for an attachment cover.
/// The original asset remains the fallback whenever processing was skipped.
String processedCoverAssetPath(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  if (!originalPath.startsWith(sourceRoot)) return originalPath;

  final fileName = originalPath.substring(sourceRoot.length);
  if (fileName.contains('/')) return originalPath;

  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) return originalPath;

  final stem = fileName.substring(0, dot);
  final extension = fileName.substring(dot + 1).toLowerCase();
  return '${sourceRoot}processed/${stem}__$extension.webp';
}
