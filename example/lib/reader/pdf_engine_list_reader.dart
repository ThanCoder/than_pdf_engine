import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dart_core_extensions/dart_core_extensions.dart';
import 'package:material_ui/material_ui.dart';

import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_source.dart';
import 'package:than_pdf_engine/core/high_level_api/reader_worker/pdf_reader_worker.dart';
import 'package:than_pdf_engine/core/models/page_size.dart';
import 'package:than_pdf_engine/core/types/pdf_bitmap.dart';
import 'package:than_pdf_engine_example/reader/pdf_engine_list_reader.dart';
import 'package:than_pdf_engine_example/reader/pdf_page_cache.dart';

import 'image_request_handler.dart';

part 'pdf_controller_event.dart';
part 'pdf_engine_controller.dart';
part 'pdf_image_worker.dart';
part 'pdf_page_item.dart';
part 'pdf_reader_state.dart';
part 'state_controller.dart';

class PdfEngineListReader extends StatefulWidget {
  const new({super.key, required this.controller, required this.source});
  final PdfEngineController controller;
  final PdfSource source;

  factory PdfEngineListReader.file(
    File file, {
    required PdfEngineController controller,
  }) => PdfEngineListReader(controller: controller, source: .file(file));

  factory PdfEngineListReader.network(
    String url, {
    required PdfEngineController controller,
  }) => PdfEngineListReader(controller: controller, source: .network(url));

  @override
  State<PdfEngineListReader> createState() => _PdfEngineListReaderState();
}

class _PdfEngineListReaderState extends State<PdfEngineListReader> {
  late final stateController = StateController(
    controller: widget.controller,
    imageWorker: .single(),
  );
  PdfReaderState get state => stateController._state;

  StreamSubscription? _subPageSizeChanged;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());

    _subPageSizeChanged = stateController._events.pageSizeChanged.listen((_) {
      stateController.highImageCache.clearAll();
    });
  }

  @override
  void dispose() {
    stateController.dispose();
    _subPageSizeChanged?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    await stateController._init(widget.source);
  }

  void _setZoom(double zoom) {
    stateController._state.zoom = zoom;
    stateController._con.add(.pageSizeChanged());
  }

  final _darkNotifier = ValueNotifier(true);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: stateController._events.where(
        (e) => e.hasStateLoaded || e.isLoading || e.hasError,
      ),
      builder: (context, snapshot) {
        return _body;
      },
    );
  }

  Widget get _body {
    if (state.isLoading) {
      return Center(child: CircularProgressIndicator.adaptive());
    }
    if (state.isError) {
      return Center(
        child: Text(
          state.err,
          style: TextStyle(fontSize: 19, fontWeight: .bold, color: Colors.red),
        ),
      );
    }
    return NotificationListener(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          // print('Scroll Start');
          state.scrollDragging = true;
          stateController._con.add(.scrollbarDragStart());
        }

        if (notification is ScrollEndNotification) {
          // print('Scroll End');
          state.scrollDragging = false;
          stateController._con.add(.scrollbarDragEnd());
          print(
            'Low Image: ${stateController.lowImageCache.size.fileSizeLabel()}',
          );
          print(
            'High Image: ${stateController.highImageCache.size.fileSizeLabel()}',
          );
        }

        return false;
      },
      child: _root(),
    );
  }

  Widget _root() {
    return Stack(
      children: [
        Container(color: Colors.grey),
        Positioned.fill(top: 50, child: _listWidget()),
        Positioned(
          left: 0,
          right: 0,
          child: SizedBox(height: 50, child: _header()),
        ),
      ],
    );
  }

  Widget _listWidget() {
    return ValueListenableBuilder(
      valueListenable: _darkNotifier,
      builder: (context, isDark, child) {
        return ColorFiltered(
          colorFilter: .mode(Colors.white, isDark ? .difference : .dstIn),
          child: StreamBuilder(
            stream: stateController._events.pageSizeChanged,
            builder: (context, asyncSnapshot) {
              return ListView.builder(
                controller: stateController._scrollController,
                itemCount: state.pages.length,
                itemBuilder: (context, index) {
                  final item = state.pages[index];
                  final w = item.width * stateController._state.zoom;
                  final h = item.height * stateController._state.zoom;
                  return SizedBox(
                    key: ValueKey(item.pageIndex),
                    width: w,
                    height: h,
                    child: PdfPageItem(
                      controller: stateController,
                      page: state.pages[index],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _header() {
    return Container(
      color: Colors.white,
      child: Row(
        spacing: 10,
        children: [
          SizedBox(width: 5),
          IconButton.filled(
            onPressed: () {
              _setZoom(stateController._state.zoom - 0.1);
            },
            icon: Icon(Icons.zoom_out),
          ),
          IconButton.filled(
            onPressed: () {
              _setZoom(stateController._state.zoom + 0.1);
            },
            icon: Icon(Icons.zoom_in),
          ),
          ValueListenableBuilder(
            valueListenable: _darkNotifier,
            builder: (context, isDark, child) {
              return IconButton.filled(
                onPressed: () {
                  _darkNotifier.value = !isDark;
                },
                icon: Icon(
                  isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/*


 */
