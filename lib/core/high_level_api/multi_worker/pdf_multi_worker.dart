part 'multi_worker_bg.dart';

class PdfMultiWorker {
  static final PdfMultiWorker instance = PdfMultiWorker._();
  PdfMultiWorker._();
  factory PdfMultiWorker() => instance;

  // final _worker = PdfReaderWorker();

  Future<void> open() async {}
}
