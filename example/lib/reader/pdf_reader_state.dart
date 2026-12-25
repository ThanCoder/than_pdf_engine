part of 'pdf_engine_list_reader.dart';

class PdfReaderState {
  bool isLoading = false;
  bool isError = false;
  String err = '';
  List<PageSize> pages = [];
  bool scrollDragging = false;
  double zoom = 1.1;
}
