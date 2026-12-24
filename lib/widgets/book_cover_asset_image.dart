import 'package:flutter/material.dart';

import '../utils/cover_asset_path.dart';

/// Loads the exact cover path stored in the Excel-synchronized catalog.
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
    return Image.asset(
      sourcePath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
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
