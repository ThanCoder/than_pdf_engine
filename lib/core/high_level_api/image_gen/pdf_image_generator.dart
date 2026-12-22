// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:io';

import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine/core/low_level_api/pdf_document.dart';
import 'package:than_pdf_engine/core/types/result.dart';

class PdfImageGenerator {
  static final PdfImageGenerator instance = PdfImageGenerator._();
  PdfImageGenerator._();
  factory PdfImageGenerator() => instance;

  final _wk = PdfMultiWorker.instance.genW;

  /// PDF Page Image Generator
  ///
  /// `targetWidth`=0 -> original size
  ///
  /// `targetHeight`=0 -> original size
  ///
  /// `overrideImage`=false && if `exists` ?  `return`=true
  Future<Result<bool, String>> generate(
    String path, {
    required String outPath,
    int pageIndex = 0,
    int quality = 100,
    int targetWidth = 300,
    int targetHeight = 300,
    bool overrideImage = true,
    PageRenderImageType renderImageType = .jpg,
  }) async {
    final out = File(outPath);
    if (!overrideImage && out.existsSync()) {
      return Ok(true);
    }
    if (!_wk.initalized) {
      await _wk.init();
    }
    return await _wk.generate(
      path,
      outPath: outPath,
      overrideImage: overrideImage,
      pageIndex: pageIndex,
      quality: quality,
      targetHeight: targetHeight,
      targetWidth: targetWidth,
      renderImageType: renderImageType,
    );
  }
}
