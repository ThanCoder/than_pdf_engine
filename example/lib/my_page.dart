import 'package:material_ui/material_ui.dart';
import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine/core/high_level_api/reader_worker/pdf_reader_worker.dart';
import 'package:than_pdf_engine/core/models/page_size.dart';
import 'package:than_pdf_engine_example/page_cache.dart';
import 'package:than_pdf_engine_example/pdf_page_item.dart';

class MyPage extends StatefulWidget {
  const MyPage({super.key, required this.path});

  final String path;

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    if (_pdfId != null) {
      _worker.w1.closePdf(_pdfId!);
    }
    _pageCache.clearAll();
    super.dispose();
  }

  final _controller = ScrollController();
  final _worker = PdfMultiWorker();
  bool _isLoading = false;
  bool _isError = false;
  String _err = '';
  List<PageSize> _pages = [];
  final _pageCache = PageCache({});
  final _scrollNoti = ValueNotifier(true);
  int? _pdfId;

  void _init() async {
    setState(() {
      _isError = false;
      _isLoading = true;
    });
    await _worker.w1.init();
    final res = await _worker.w1.openPdf(widget.path);
    if (!mounted) return;

    _isError = res.isErr;
    if (res.isErr) {
      setState(() {
        _isLoading = false;
        _err = res.unwrapError();
      });
      return;
    }
    _pdfId = res.unwrap();

    final pRes = await _worker.w1.getPages(_pdfId!);
    if (!mounted) return;
    _isError = pRes.isErr;
    if (pRes.isErr) {
      setState(() {
        _isLoading = false;
        _err = pRes.unwrapError();
      });
      return;
    }
    _pages = pRes.unwrap();
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('PDF: ${widget.path.split('/').last}')),
      body: _body,
      // floatingActionButton: Icon(Icons.home),
    );
  }

  Widget get _body {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator.adaptive());
    }
    if (_isError) {
      return Center(child: Text(_err));
    }
    return NotificationListener(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          // print('Scroll Start');
          _scrollNoti.value = false;
        }

        if (notification is ScrollEndNotification) {
          // print('Scroll End');
          _scrollNoti.value = true;
        }

        return false;
      },
      child: _listWidget(),
    );
  }

  ListView _listWidget() {
    return ListView.builder(
      controller: _controller,
      itemCount: _pages.length,
      itemBuilder: (context, index) => PdfPageItem(
        pdfId: _pdfId!,
        worker: _worker,
        page: _pages[index],
        scrollNoti: _scrollNoti,
        pageCache: _pageCache,
      ),
    );
  }
}
