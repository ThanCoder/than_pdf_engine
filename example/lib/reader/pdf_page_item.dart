part of 'pdf_engine_list_reader.dart';

class PdfPageItem extends StatefulWidget {
  const new({super.key, required this.controller, required this.page});
  final PageSize page;
  final StateController controller;

  @override
  State<PdfPageItem> createState() => _PdfPageItemState();
}

class _PdfPageItemState extends State<PdfPageItem> {
  PageImage? _image;

  ImageRequest? _lowRequest;
  ImageRequest? _highRequest;
  StreamSubscription? _subPageSizeChanged;

  @override
  void initState() {
    super.initState();
    _subPageSizeChanged = widget.controller._events.pageSizeChanged.listen((_) {
      _load();
    });
    _load();
  }

  @override
  void dispose() {
    _lowRequest?.release();
    _highRequest?.release();
    _subPageSizeChanged?.cancel();
    super.dispose();
  }

  double get w => widget.page.width * widget.controller._state.zoom;
  double get h => widget.page.height * widget.controller._state.zoom;
  PageSize get page => widget.page.copyWith(width: w, height: h);

  Future<void> _load() async {
    // Low image
    final lowRequest = widget.controller.requestImage(page, .low, priority: 0);

    _lowRequest = lowRequest;

    final low = await lowRequest.future;

    if (!mounted) return;

    if (low != null) {
      setState(() => _image = low);
    }

    // High image
    final highRequest = widget.controller.requestImage(
      page,
      .high,
      priority: 10,
    );

    _highRequest = highRequest;

    final high = await highRequest.future;

    if (!mounted) return;

    if (high != null) {
      setState(() => _image = high);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _img),
        Row(
          mainAxisAlignment: .center,
          children: [
            Text(
              'Quality: ${_image?.quality.name}- Page: ${widget.page.pageIndex}',
              style: TextStyle(
                fontWeight: .bold,
                fontSize: 18,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget get _img {
    if (_image == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SizedBox.expand(
      child: Image.memory(
        _image!.data,
        fit: BoxFit.fitHeight,
        gaplessPlayback: true,
      ),
    );
  }
}
