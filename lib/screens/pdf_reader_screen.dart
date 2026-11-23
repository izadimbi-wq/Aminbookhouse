import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../services/pdf_source.dart';

/// In-app, read-only PDF reader. No download, share, or save actions are shown.
class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({
    required this.title,
    required this.source,
    super.key,
  });

  final String title;
  final PdfSource source;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  late final PdfControllerPinch _controller;

  @override
  void initState() {
    super.initState();
    _controller = PdfControllerPinch(document: widget.source.open());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: PdfViewPinch(
        controller: _controller,
        onDocumentError: (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to open this PDF file.')),
          );
        },
      ),
    );
  }
}
