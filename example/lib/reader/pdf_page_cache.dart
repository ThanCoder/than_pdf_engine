// ignore_for_file: avoid_print

import 'dart:typed_data';

import 'package:than_pdf_engine/core/models/page_size.dart';

enum ImageQuality { low, high }

class PdfPageCache {
  final Map<int, PageImage> _cache = {};
  final int limit;
  new({this.limit = 100});

  bool exists(PageSize page) => _cache.containsKey(page.pageIndex);

  int _size = 0;

  int get size => _size;

  void add(PageSize page, PageImage img) {
    _cache[page.pageIndex] = img;
    _size += img.data.length;
  }

  PageImage? getCacheOrNull(PageSize page) {
    if (exists(page)) {
      return _cache[page.pageIndex];
    }
    return null;
  }

  void clearAll() {
    _cache.clear();
    _size = 0;
  }
}

class PageImage {
  final Uint8List data;
  final ImageQuality quality;
  final double width;
  final double height;

  const new({
    required this.data,
    required this.quality,
    required this.width,
    required this.height,
  });
}
