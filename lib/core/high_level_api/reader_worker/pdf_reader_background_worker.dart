part of 'pdf_reader_worker.dart';

enum PdfReaderWorkerCommand { genImage, genRawImage, getPageSize, close }

enum PdfReaderWorkerResult { success, error, unknown }

class PdfReaderWorkerOpenErrorResult {
  final PdfiumStatus? status;
  final String message;

  const PdfReaderWorkerOpenErrorResult({this.status, required this.message});
}

typedef PageSizeRaw = (int page, double width, double height);

Future<void> _backgroundWorker((SendPort, String) args) async {
  final rec = ReceivePort();
  final (port, path) = args;

  pdfium.FPDF_InitLibrary();
  // pdfium.FPDF_InitLibraryWithConfig()

  final doc = PdfDocumentFile();
  final docRes = doc.open(path);
  if (docRes.isErr) {
    port.send({
      'result': PdfReaderWorkerResult.error,
      'status': docRes.unwrapError(),
      'message': docRes.unwrapError().toString(),
    });
    rec.close();
    pdfium.FPDF_DestroyLibrary();
    return;
  }

  port.send({
    'result': PdfReaderWorkerResult.success,
    'workerPort': rec.sendPort,
  });

  rec.listen((message) {
    if (message is! Map) return;
    final reply = message['reply'] as SendPort;
    final command = message['command'] as PdfReaderWorkerCommand;

    // close
    if (command == .close) {
      doc.close();
      reply.send(true);
      rec.close();
      return;
    }
    // get page size
    if (command == .getPageSize) {
      final res = doc.allPages;
      if (res.isErr) {
        reply.send({
          'result': PdfReaderWorkerResult.error,
          'message': res.unwrapError(),
        });
        return;
      }
      final list = res
          .unwrap()
          .map((e) => [e.pageIndex, e.width, e.height])
          .toList();
      // success
      reply.send({'result': PdfReaderWorkerResult.success, 'list': list});
    }
    // gen raw image
    if (command == .genRawImage) {
      final pageIndex = message['pageIndex'] as int;
      final targetHeight = message['targetHeight'] as int;
      final targetWidth = message['targetWidth'] as int;

      final page = PdfPage(doc);
      final pageRes = page.loadPage(pageIndex);
      if (pageRes.isErr) {
        reply.send({
          'result': PdfReaderWorkerResult.error,
          'message': pageRes.unwrapError(),
        });
        return;
      }
      final imageRes = page.renderPage(
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      // close page
      page.close();

      if (imageRes.isErr) {
        reply.send({
          'result': PdfReaderWorkerResult.error,
          'message': imageRes.unwrapError(),
        });
        return;
      }
      final raw = imageRes.unwrap();

      // success
      reply.send({
        'result': PdfReaderWorkerResult.success,
        'width': raw.width,
        'height': raw.height,
        'stride': raw.stride,
        'data': TransferableTypedData.fromList([raw.pixels]),
      });
    }
    // gen image
    if (command == .genImage) {
      final pageIndex = message['pageIndex'] as int;
      final quality = message['quality'] as int;
      final targetWidth = message['targetWidth'] as int;
      final targetHeight = message['targetHeight'] as int;
      final renderImageType = message['renderImageType'] as PageRenderImageType;

      final page = PdfPage(doc);
      final pageRes = page.loadPage(pageIndex);
      if (pageRes.isErr) {
        reply.send({
          'result': PdfReaderWorkerResult.error,
          'message': pageRes.unwrapError(),
        });
        return;
      }
      final imageRes = page.renderPageImage(
        quality: quality,
        targetWidth: targetWidth,
        targetHeight: targetHeight,
        renderImageType: renderImageType,
      );
      // close page
      page.close();

      if (imageRes.isErr) {
        reply.send({
          'result': PdfReaderWorkerResult.error,
          'message': imageRes.unwrapError(),
        });
        return;
      }

      // success
      reply.send({
        'result': PdfReaderWorkerResult.success,
        'data': TransferableTypedData.fromList([imageRes.unwrap()]),
      });
    }
  });
}
