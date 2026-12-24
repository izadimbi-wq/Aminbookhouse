import 'package:flutter/material.dart';

import '../utils/cover_asset_path.dart';

/// Loads the exact Excel-supplied path, retaining legacy derivative support.
class BookCoverAssetImage extends StatelessWidget {
  const BookCoverAssetImage({
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    super.key,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final source = normalizedCoverSourcePath(path);
    final processed = processedCoverAssetPath(path);
    final candidates = <String>[processed, source].toSet().toList();
    return _load(candidates, 0);
  }

  Widget _load(List<String> paths, int index) {
    if (index >= paths.length) return _placeholder();
    return Image.asset(
      paths[index],
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _load(paths, index + 1),
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: const Color(0xFFE9E4D8),
        alignment: Alignment.center,
        child: const Icon(
          Icons.menu_book_rounded,
          color: Color(0xFF17324D),
          size: 34,
        ),
      );
}
