import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine/core/high_level_api/reader_worker/pdf_reader_worker.dart';
import 'package:than_pdf_engine/core/models/page_size.dart';
import 'package:than_pdf_engine_example/reader/pdf_page_cache.dart';
import 'package:than_pdf_engine_example/reader/pdf_engine_list_reader.dart';

class MyPage extends StatefulWidget {
  const MyPage({super.key, required this.path});

  final String path;

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final _controller = PdfEngineController();

  void _init() async {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.path.split('/').last)),
      body: PdfEngineListReader.file(
        File(widget.path),
        controller: _controller,
      ),
    );
  }
}
