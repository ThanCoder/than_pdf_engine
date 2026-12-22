part of 'pdf_multi_worker.dart';

enum MultiWorkerCommand {
  openPdf,
  closePdf,
  getOpenedPdfs,
  getPdfPages,
  getPdfPageCount,
  genThumbnailPdf,
  getPdfImage,
  getPdfRawImage,
  dispose,
}

typedef _MsgData = Map<String, dynamic>;

Future<void> _multiWorker(SendPort mainPort) async {
  final rc = ReceivePort();
  pdfium.FPDF_InitLibrary();
  mainPort.send(rc.sendPort);
  int openId = 0;
  final Map<int, PdfDocumentFile> openedDocs = {};

  rc.listen((msg) {
    if (msg case Map<String, dynamic> map) {
      final reqId = map['reqId'] as int;
      final command = map['command'] as MultiWorkerCommand;
      // open pdf
      if (command == .openPdf) {
        final newId = _openPdf(mainPort, map, reqId, openedDocs, openId);
        if (newId != -1) {
          openId++;
        }
        return;
      }
      // close pdf
      if (command == .closePdf) {
        final id = map['id'] as int;
        final doc = openedDocs.remove(id);
        if (doc == null) {
          mainPort.send({
            'reqId': reqId,
            'success': false,
            'message': 'Pdf ID:`$id` Not Found!',
          });
          return;
        }
        doc.close();
        mainPort.send({'reqId': reqId, 'success': true});
      }
      // dispose
      if (command == .dispose) {
        for (var doc in openedDocs.values) {
          doc.close();
        }
        mainPort.send({'reqId': reqId, 'success': true});
      }
      // get opened pdfs
      if (command == .getOpenedPdfs) {
        final pdfs = openedDocs.entries
            .map((e) => (e.key, e.value.source))
            .toList();
        mainPort.send({'reqId': reqId, 'success': true, 'data': pdfs});
      }
      // pdf pages
      if (command == .getPdfPages) {
        _getPdfList(mainPort, map, reqId, openedDocs);
        return;
      }
      if (command == .getPdfPageCount) {
        final id = map['id'] as int;
        final doc = openedDocs[id];
        // error
        if (doc == null) {
          mainPort.send({
            'reqId': reqId,
            'success': false,
            'message': 'Pdf ID:`$id` Not Found!',
          });
          return;
        }
        mainPort.send({'reqId': reqId, 'success': true, 'data': doc.pageCount});
      }
      // get image
      if (command == .getPdfImage) {
        _getPdfImage(mainPort, map, reqId, openedDocs);
      }
      // raw image
      if (command == .getPdfRawImage) {
        _getPdfRawImage(mainPort, map, reqId, openedDocs);
      }
      // gen thumbnail
      if (command == .genThumbnailPdf) {
        _genPdfThumbnailTask(mainPort, map, reqId);
        return;
      }
    }
  });
}

int _openPdf(
  SendPort mainPort,
  _MsgData map,
  int reqId,
  Map<int, PdfDocumentFile> openedDocs,
  int openId,
) {
  final path = map['path'] as String;
  // check already
  for (var en in openedDocs.entries) {
    final id = en.key;
    final source = en.value.source;
    // opened doc
    if (source == path) {
      mainPort.send({'reqId': reqId, 'success': true, 'data': id});
      return -1;
    }
  }

  final doc = PdfDocumentFile();
  final res = doc.open(path);
  if (res.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': 'Open Error: ${res.unwrapError().code}',
    });
    return -1;
  }
  // success
  final openedId = openId + 1;
  openedDocs[openedId] = doc;
  mainPort.send({'reqId': reqId, 'success': true, 'data': openedId});
  return openedId;
}

void _getPdfList(
  SendPort mainPort,
  _MsgData map,
  int reqId,
  Map<int, PdfDocumentFile> openedDocs,
) {
  final id = map['id'] as int;
  final doc = openedDocs[id];
  // error
  if (doc == null) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': 'Pdf ID:`$id` Not Found!',
    });
    return;
  }
  final pagesRes = doc.allPages;
  // error
  if (pagesRes.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': pagesRes.unwrapError(),
    });
    return;
  }
  // ok
  final pages = pagesRes
      .unwrap()
      .map((e) => (e.pageIndex, e.width, e.height))
      .toList();
  mainPort.send({'reqId': reqId, 'success': true, 'data': pages});
}

void _getPdfImage(
  SendPort mainPort,
  _MsgData map,
  int reqId,
  Map<int, PdfDocumentFile> openedDocs,
) {
  final id = map['id'] as int;
  final doc = openedDocs[id];
  // error
  if (doc == null) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': 'Pdf ID:`$id` Not Found!',
    });
    return;
  }

  final pageIndex = map['pageIndex'] as int;
  final quality = map['quality'] as int;
  final targetWidth = map['targetWidth'] as int;
  final targetHeight = map['targetHeight'] as int;
  final renderImageType = map['renderImageType'] as PageRenderImageType;

  final page = PdfPage(doc);
  final pageRes = page.loadPage(pageIndex);
  if (pageRes.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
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
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': imageRes.unwrapError(),
    });
    return;
  }

  // success
  mainPort.send({
    'reqId': reqId,
    'success': true,
    'data': TransferableTypedData.fromList([imageRes.unwrap()]),
  });
}

void _getPdfRawImage(
  SendPort mainPort,
  _MsgData map,
  int reqId,
  Map<int, PdfDocumentFile> openedDocs,
) {
  final id = map['id'] as int;
  final doc = openedDocs[id];
  // error
  if (doc == null) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': 'Pdf ID:`$id` Not Found!',
    });
    return;
  }
  final pageIndex = map['pageIndex'] as int;
  final targetHeight = map['targetHeight'] as int;
  final targetWidth = map['targetWidth'] as int;

  final page = PdfPage(doc);
  final pageRes = page.loadPage(pageIndex);
  if (pageRes.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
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
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': imageRes.unwrapError(),
    });
    return;
  }
  final raw = imageRes.unwrap();

  // success
  mainPort.send({
    'reqId': reqId,
    'success': true,
    'width': raw.width,
    'height': raw.height,
    'stride': raw.stride,
    'data': TransferableTypedData.fromList([raw.pixels]),
  });
}

void _genPdfThumbnailTask(SendPort mainPort, _MsgData map, int reqId) {
  final path = map['path'] as String;
  final outPath = map['outPath'] as String;
  final pageIndex = map['pageIndex'] as int;
  final quality = map['quality'] as int;
  final targetWidth = map['targetWidth'] as int;
  final targetHeight = map['targetHeight'] as int;
  final renderImageType = map['renderImage'] as PageRenderImageType;

  final doc = PdfDocumentFile();
  final docRes = doc.open(path);
  if (docRes.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message':
          'Open Error:(Code:${docRes.unwrapError().code})- Status:${docRes.unwrapError().name}',
    });
    return;
  }
  final page = PdfPage(doc);
  final pageRes = page.loadPage(pageIndex);
  // error
  if (pageRes.isErr) {
    doc.close();

    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': pageRes.unwrapError(),
    });

    return;
  }

  final res = page.saveImageFile(
    outPath,
    quality: quality,
    renderImageType: renderImageType,
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );
  // error
  if (res.isErr) {
    mainPort.send({
      'reqId': reqId,
      'success': false,
      'message': res.unwrapError(),
    });
    //free memory
    page.close();
    doc.close();
    return;
  }
  //free memory
  page.close();
  doc.close();

  // success
  mainPort.send({
    'reqId': reqId,
    'success': true,
    'message': 'Generated',
  });
}
