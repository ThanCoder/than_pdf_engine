import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:than_pdf_engine/core/high_level_api/reader_worker/pdf_reader_worker.dart';
import 'package:than_pdf_engine/core/models/page_size.dart';

class PdfPageItem extends StatefulWidget {
  const new({
    super.key,
    required this.worker,
    required this.page,
    required this.scrollNoti,
  });
  final PdfReaderWorker worker;
  final PageSize page;
  final ValueNotifier<bool> scrollNoti;

  @override
  State<PdfPageItem> createState() => _PdfPageItemState();
}

class _PdfPageItemState extends State<PdfPageItem> {
  Uint8List? _data;

  @override
  void dispose() {
    if (_data != null) {
      _data = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey(widget.page.page),
      decoration: BoxDecoration(border: .all()),
      child: SizedBox(
        height: widget.page.height,
        width: widget.page.width,
        child: _body(),
      ),
    );
  }

  Widget _body() {
    return ValueListenableBuilder(
      valueListenable: widget.scrollNoti,
      builder: (context, value, child) {
        if (_data != null) {
          return Image.memory(_data!);
        }
        if (!value) {
          return Placeholder();
        }
        return FutureBuilder(
          future: widget.worker.getImage(widget.page.page, quality: 100),
          builder: (context, snapshot) {
            if (snapshot.connectionState == .waiting) {
              return Center(child: CircularProgressIndicator.adaptive());
            }
            final res = snapshot.data!;
            if (res.isErr) {
              return Placeholder();
            }
            _data = res.unwrap();
            return Image.memory(res.unwrap());
          },
        );
      },
    );
  }
}
