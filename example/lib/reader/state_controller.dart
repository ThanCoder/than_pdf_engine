part of 'pdf_engine_list_reader.dart';

class StateController {
  new({required this.controller, required this._imageWorker});
  final PdfEngineController controller;
  final IPdfImageWorker _imageWorker;

  final _scrollController = ScrollController();

  final PdfReaderState _state = .new();
  final _con = StreamController<PdfControllerEvent>.broadcast();
  Stream<PdfControllerEvent> get _events => _con.stream;
  final lowImageCache = PdfPageCache();
  final highImageCache = PdfPageCache();

  Future<void> _init(PdfSource source) async {
    _state.isError = false;
    _state.isLoading = true;

    _con.add(.loading());
    final res = await _imageWorker.init(source);
    if (res.isError) {
      _state.isLoading = false;
      _state.err = res.msg!;
      _state.isError = true;
      _con.add(.error(_state.err));
      return;
    }

    _state.pages = res.pages!;
    _state.isLoading = false;
    _con.add(.stateLoaded());
    _con.add(.initalized());
  }

  Future<void> dispose() async {
    // controller.
    _scrollController.dispose();
    _imageWorker.close();
    lowImageCache.clearAll();
    highImageCache.clearAll();
  }

  final _imageQueue = PdfImageQueue(maxConcurrent: 1);

  ImageRequest requestImage(
    PageSize page,
    ImageQuality quality, {
    int priority = 0,
  }) {
    // Separate cache
    final cache = switch (quality) {
      .low => lowImageCache,
      .high => highImageCache,
    };

    final cached = cache.getCacheOrNull(page);

    if (cached != null) {
      return ImageRequest(future: Future.value(cached), release: () {});
    }

    final key = (page.pageIndex, quality);

    return _imageQueue.request(
      key: key,
      priority: priority,
      loader: () async {
        final bytes = switch (quality) {
          .low => await _imageWorker.getLowImage(page),
          .high => await _imageWorker.getHighImage(page),
        };

        if (bytes == null) return null;

        final image = PageImage(
          data: bytes,
          quality: quality,
          width: page.width,
          height: page.height,
        );

        cache.add(page, image);

        return image;
      },
    );
  }
}
