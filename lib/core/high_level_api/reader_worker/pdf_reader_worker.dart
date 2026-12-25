// ignore_for_file: avoid_print

import 'dart:typed_data';

import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine/core/low_level_api/index.dart';
import 'package:than_pdf_engine/core/types/result.dart';
import 'package:than_pdf_engine/than_pdf_engine.dart';

class PdfReaderWorker {
  final PdfMultiWorker _worker = .new();
  int? _pdfId;

  /// open pdf doc file
  ///
  /// if `error` -> it will call auto close
  ///
  ///```dart
  /// final reader = PdfReaderWorker();
  ///
  /// final res = await reader.open(path);
  ///
  /// if (res.isErr) {
  ///   print('open Error: ${res.unwrapError().status}');
  ///   return;
  /// }
  /// print('wait 3 sec');
  /// await Future.delayed(Duration(seconds: 3));
  /// await reader.close();
  /// ```
  Future<Result<int, String>> open(PdfSource source) async {
    await _worker.w1.init();
    final openRes = await _worker.w1.openPdf(source);
    if (openRes.isOk) {
      _pdfId = openRes.unwrap();
    }
    return openRes;
  }

  /// get all pdf sizes
  Future<Result<List<PageSize>, String>> getAllPageSizes() async {
    if (_pdfId == null) {
      return Err('Pdf Id is Null!');
    }
    return await _worker.w1.getPages(_pdfId!);
  }

  ///
  /// Usage
  ///```dart
  ///  if (imageRes.isErr) {
  ///   print('image Error: ${imageRes.unwrapError()}');
  /// } else {
  ///   // data
  ///   print('image: ${imageRes.unwrap()}');
  /// }
  /// ```
  Future<Result<Uint8List, String>> getImage(
    int pageIndex, {
    int targetWidth = 0,
    int targetHeight = 0,
    int quality = 100,
    PageRenderImageType renderImageType = .jpg,
  }) async {
    if (_pdfId == null) {
      return Err('Pdf Id is Null!');
    }
    return await _worker.w1.getImage(
      _pdfId!,
      pageIndex,
      quality: quality,
      renderImageType: renderImageType,
      targetHeight: targetHeight,
      targetWidth: targetWidth,
    );
  }

  /// raw image
  ///
  /// ```dart
  /// import 'dart:ui' as ui;
  ///
  /// Future`<ui.Image>` decodePixels(PdfPixels pdf) async {
  ///   final completer = Completer`<ui.Image>`();
  ///
  ///   ui.decodeImageFromPixels(
  ///     pdf.pixels,
  ///     pdf.width,
  ///     pdf.height,
  ///     ui.PixelFormat.bgra8888,
  ///     completer.complete,
  ///   );
  ///
  ///   return completer.future;
  /// }
  /// FutureBuilder`<ui.Image>`(
  ///   future: decodePixels(pdfPixels),
  ///   builder: (context, snapshot) {
  ///     if (!snapshot.hasData) {
  ///       return const CircularProgressIndicator();
  ///     }
  ///
  ///     return RawImage(image: snapshot.data);
  ///   },
  /// )
  /// ```
  Future<Result<PdfPixels, String>> getRawImage(
    int pageIndex, {
    int targetWidth = 0,
    int targetHeight = 0,
  }) async {
    if (_pdfId == null) {
      return Err('Pdf Id is Null!');
    }
    return await _worker.w1.getRawImage(
      _pdfId!,
      pageIndex,
      targetHeight: targetHeight,
      targetWidth: targetWidth,
    );
  }

  Future<Result<bool, String>> close() async {
    if (_pdfId == null) {
      return Err('Pdf Id is Null!');
    }
    return await _worker.w1.closePdf(_pdfId!);
  }
}
