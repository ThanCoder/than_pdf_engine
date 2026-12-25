part of 'pdf_engine_list_reader.dart';

abstract class IPdfImageWorker {
  const new();

  Future<PdfImageWorkerResp> init(PdfSource source);
  Future<void> close();

  Future<Uint8List?> getLowImage(PageSize page);
  Future<Uint8List?> getHighImage(PageSize page);

  factory IPdfImageWorker.single() => SingleThreadImageWorker();
}

class PdfImageWorkerResp {
  final bool isError;
  final String? msg;
  final List<PageSize>? pages;

  const new({required this.isError, this.msg, this.pages});

  @override
  String toString() =>
      '''PdfImageWorkerResp(isError: $isError, msg: $msg, pages: $pages)''';
}

class SingleThreadImageWorker extends IPdfImageWorker {
  final _worker = PdfMultiWorker();
  new();
  int? _pdfId;

  @override
  Future<Uint8List?> getHighImage(PageSize page) async {
    if (_pdfId == null) return null;
    final res = await _worker.w1.getImage(
      _pdfId!,
      page.pageIndex,
      quality: 100,
      renderImageType: .jpg,
      targetHeight: page.height.toInt(),
      targetWidth: page.width.toInt(),
    );
    if (res.isOk) {
      return res.unwrap();
    }
    return null;
  }

  @override
  Future<Uint8List?> getLowImage(PageSize page) async {
    if (_pdfId == null) return null;
    final res = await _worker.w1.getImage(
      _pdfId!,
      page.pageIndex,
      quality: 20,
      renderImageType: .jpg,
      targetHeight: page.height.toInt(),
      targetWidth: page.width.toInt(),
    );
    if (res.isOk) {
      return res.unwrap();
    }
    return null;
  }

  @override
  Future<void> close() async {
    if (_pdfId != null) {
      await _worker.w1.closePdf(_pdfId!);
      _pdfId = null;
    }
  }

  @override
  Future<PdfImageWorkerResp> init(PdfSource source) async {
    await _worker.w1.init();
    final res = await _worker.w1.openPdf(source);

    if (res.isErr) {
      return .new(isError: true, msg: res.unwrapError());
    }

    _pdfId = res.unwrap();
    final pRes = await _worker.w1.getPages(_pdfId!);
    if (pRes.isErr) {
      if (res.isErr) {
        return .new(isError: true, msg: pRes.unwrapError());
      }
    }

    return .new(isError: false, pages: pRes.unwrap());
  }
}
