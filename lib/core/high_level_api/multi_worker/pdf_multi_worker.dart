import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:than_pdf_engine/core/low_level_api/index.dart';
import 'package:than_pdf_engine/core/types/result.dart';
import 'package:than_pdf_engine/than_pdf_engine.dart';

part 'multi_worker_bg.dart';
part 'multi_worker.dart';

class PdfMultiWorker {
  static final PdfMultiWorker instance = PdfMultiWorker._();
  PdfMultiWorker._();
  factory PdfMultiWorker() => instance;

  final w1 = MultiWorker();
  final w2 = MultiWorker();
  final genW = MultiWorker();
}
