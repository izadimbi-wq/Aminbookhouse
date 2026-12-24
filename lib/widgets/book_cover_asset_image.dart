import 'package:flutter/material.dart';

import '../utils/cover_asset_path.dart';

/// Displays a processed transparent cover when available, otherwise the
/// untouched source image. Legacy double-dot paths are normalized first.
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
    final sourcePath = normalizedCoverSourcePath(path);
    final processedPath = processedCoverAssetPath(path);

    return Image.asset(
      processedPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          sourcePath,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _placeholder(),
        );
      },
    );
  }

  Widget _buildAsset(List<String> paths, int index) {\n    if (index >= paths.length) return _placeholder();\n    return Image.asset(\n      paths[index],\n      width: width,\n      height: height,\n      fit: fit,\n      errorBuilder: (_, __, ___) => _buildAsset(paths, index + 1),\n    );\n  }\n\n  Widget _placeholder() {
    return Container(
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
}
