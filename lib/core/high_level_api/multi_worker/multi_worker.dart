part of 'pdf_multi_worker.dart';

class MultiWorker {
  Isolate? _isolate;
  SendPort? _bgPort;
  int _reqId = 0;

  /// initalized isolate
  bool get initalized => _opened;
  bool _opened = false;
  final Map<int, Completer<_MsgData>> _pending = {};

  /// initalized background worker
  ///
  /// is Opened -> Return=true
  Future<Result<bool, String>> init() async {
    if (initalized) return Ok(true);
    final completer = Completer<void>();

    final rc = ReceivePort();
    rc.listen((msg) {
      if (msg case SendPort sendP) {
        _bgPort = sendP;
        completer.complete();
        return;
      }
      if (msg case _MsgData map) {
        final reqId = map['reqId'] as int;
        final completer = _pending.remove(reqId);
        if (completer != null && !completer.isCompleted) {
          completer.complete(map);
        }
      }
    });
    try {
      _isolate = await Isolate.spawn(_multiWorker, rc.sendPort);
      await completer.future;
      _opened = true;
      return Ok(true);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// close worker && all opened pdfs
  Future<Result<bool, String>> dispose() async {
    final rx = _bgPort;
    if (rx == null) {
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      _opened = false;
      return Ok(true);
    }
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({'reqId': reqId, 'command': MultiWorkerCommand.dispose});

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      if (!success) {
        return Err(res['message'] as String);
      }
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      _opened = false;
      return Ok(true);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// open pdf
  ///
  ///.file(file)
  ///
  ///.network(url)
  ///
  /// Return -> PDF Opened ID
  ///
  Future<Result<int, String>> openPdf(PdfSource source) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'reqId': reqId,
      'command': MultiWorkerCommand.openPdf,
      if (source case PdfFileSource(file: final val)) 'path': val.path,
      if (source case PdfNetworkSource(url: final val)) 'url': val,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as int;
      return Ok(data);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// close pdf
  ///
  /// Return -> Closed=bool
  Future<Result<bool, String>> closePdf(int pdfId) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'reqId': reqId,
      'command': MultiWorkerCommand.closePdf,
      'id': pdfId,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      if (!success) {
        return Err(res['message'] as String);
      }
      return Ok(true);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// opened pdf config
  ///
  /// [(1, ...Mysteries-ch-1-310.pdf)]
  ///
  Future<Result<List<(int, String)>, String>> get openedPdfs async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({'reqId': reqId, 'command': MultiWorkerCommand.getOpenedPdfs});

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as List<(int, String)>;
      return Ok(data);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// pdf page count
  Future<Result<int, String>> getPageCount(int pdfId) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'id': pdfId,
      'reqId': reqId,
      'command': MultiWorkerCommand.getPdfPageCount,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      // error
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as int;
      return Ok(data);
    } catch (e) {
      return Err(e.toString());
    }
  }

  /// get all pdf pages
  Future<Result<List<PageSize>, String>> getPages(int pdfId) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'id': pdfId,
      'reqId': reqId,
      'command': MultiWorkerCommand.getPdfPages,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      // error
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as List<(int, double, double)>;
      final pages = data
          .map((e) => PageSize(pageIndex: e.$1, width: e.$2, height: e.$3))
          .toList();
      return Ok(pages);
    } catch (e) {
      return Err(e.toString());
    }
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
    int pdfId,
    int pageIndex, {
    int targetWidth = 0,
    int targetHeight = 0,
    int quality = 100,
    PageRenderImageType renderImageType = .jpg,
  }) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'id': pdfId,
      'reqId': reqId,
      'command': MultiWorkerCommand.getPdfImage,
      'pageIndex': pageIndex,
      'quality': quality,
      'targetWidth': targetWidth,
      'targetHeight': targetHeight,
      'renderImageType': renderImageType,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      // error
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as TransferableTypedData;

      return Ok(data.materialize().asUint8List());
    } catch (e) {
      return Err(e.toString());
    }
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
    int pdfId,
    int pageIndex, {
    int targetWidth = 0,
    int targetHeight = 0,
  }) async {
    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'id': pdfId,
      'reqId': reqId,
      'command': MultiWorkerCommand.getPdfRawImage,
      'pageIndex': pageIndex,
      'targetWidth': targetWidth,
      'targetHeight': targetHeight,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      // error
      if (!success) {
        return Err(res['message'] as String);
      }
      final data = res['data'] as TransferableTypedData;
      final pixels = data.materialize().asUint8List();
      final width = res['width'] as int;
      final height = res['height'] as int;
      final stride = res['stride'] as int;
      return Ok(
        .new(width: width, height: height, pixels: pixels, stride: stride),
      );
    } catch (e) {
      return Err(e.toString());
    }
  }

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
    PageRenderImageType renderImageType = .jpg,
    int targetWidth = 300,
    int targetHeight = 300,
    bool overrideImage = true,
  }) async {
    final out = File(outPath);
    if (!overrideImage && out.existsSync()) {
      return Ok(true);
    }

    final rx = _bgPort;
    if (rx == null) return Err('background port is null');
    final reqId = ++_reqId;
    final completer = Completer<_MsgData>();
    _pending[reqId] = completer;

    rx.send({
      'reqId': reqId,
      'command': MultiWorkerCommand.genThumbnailPdf,
      'path': path,
      'outPath': outPath,
      'pageIndex': pageIndex,
      'quality': quality,
      'targetWidth': targetWidth,
      'targetHeight': targetHeight,
      'renderImage': renderImageType,
    });

    try {
      final res = await completer.future;
      final success = res['success'] as bool;
      if (!success) {
        return Err(res['message'] as String);
      }
      return Ok(true);
    } catch (e) {
      return Err(e.toString());
    }
  }
}
