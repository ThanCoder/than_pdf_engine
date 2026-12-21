import 'dart:async';

import 'package:dart_core_extensions/dart_core_extensions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:than_pdf_engine/core/high_level_api/reader_worker/pdf_reader_worker.dart';
import 'package:than_pdf_engine/core/models/page_size.dart';
import 'package:than_pdf_engine/core/types/pdf_bitmap.dart';
import 'package:than_pdf_engine_example/page_cache.dart';

import 'dart:ui' as ui;

class PdfPageItem extends StatefulWidget {
  const new({
    super.key,
    required this.worker,
    required this.page,
    required this.scrollNoti,
    required this.pageCache,
  });
  final PdfReaderWorker worker;
  final PageSize page;
  final ValueNotifier<bool> scrollNoti;
  final PageCache pageCache;

  @override
  State<PdfPageItem> createState() => _PdfPageItemState();
}

class _PdfPageItemState extends State<PdfPageItem> {
  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey(widget.page.pageIndex),
      decoration: BoxDecoration(border: .all()),
      child: SizedBox(
        height: widget.page.height,
        width: widget.page.width,
        child: _body(),
      ),
    );
  }

  ui.Image? _data;

  Widget _body() {
    return ValueListenableBuilder(
      valueListenable: widget.scrollNoti,
      builder: (context, value, child) {
        final cache = widget.pageCache.getCacheOrNull(widget.page.pageIndex);

        if (_data != null) {
          return RawImage(
            image: _data!,
            height: widget.page.height,
            width: widget.page.width,
          );
        }

        if (cache != null) {
          return Image.memory(cache.data);
        }
        if (!value) {
          return Placeholder();
        }
        return FutureBuilder(
          future: widget.worker.getRawImage(
            widget.page.pageIndex,
            targetWidth: widget.page.width.toInt(),
            targetHeight: widget.page.height.toInt(),
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == .waiting) {
              return Placeholder();
            }
            final res = snapshot.data!;
            final pdf = res.unwrap();
            return FutureBuilder(
              future: decodePixels(pdf),
              builder: (context, snapshot) {
                if (snapshot.connectionState == .waiting) {
                  return Placeholder();
                }
                _data = snapshot.data;
                return RawImage(
                  image: snapshot.data!,
                  height: widget.page.height,
                  width: widget.page.width,
                );
              },
            );
          },
        );
        // return FutureBuilder(
        //   future: worker.getImage(page.page, quality: 100),
        //   builder: (context, snapshot) {
        //     if (snapshot.connectionState == .waiting) {
        //       return Center(child: CircularProgressIndicator.adaptive());
        //     }
        //     final res = snapshot.data!;
        //     if (res.isErr) {
        //       return Placeholder();
        //     }
        //     pageCache.add(page.page, .new(data: res.unwrap(), quality: .high));
        //     print('cache Size: ${pageCache.cacheSize.fileSizeLabel()}');
        //     return Image.memory(res.unwrap());
        //   },
        // );
      },
    );
  }
}

Future<ui.Image> decodePixels(PdfPixels pdf) async {
  final completer = Completer<ui.Image>();

  ui.decodeImageFromPixels(
    pdf.pixels,
    pdf.width,
    pdf.height,
    ui.PixelFormat.bgra8888,
    completer.complete,
    rowBytes: pdf.stride,
  );

  return completer.future;
}
