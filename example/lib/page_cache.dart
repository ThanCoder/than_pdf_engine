// ignore_for_file: avoid_print

import 'package:flutter/foundation.dart';

enum RenderQuality { low, high }

class PageCache {
  final Map<int, PageImage> _cache;
  final int limit;
  const PageCache(this._cache, {this.limit = 100});

  bool exists(int pageIndex) => _cache.containsKey(pageIndex);

  int get cacheSize {
    int size = 0;
    for (var e in _cache.values) {
      size += e.data.length;
    }
    return size;
  }

  void add(int pageIndex, PageImage img) {
    _cache[pageIndex] = img;
  }

  PageImage? getCacheOrNull(int pageIndex) {
    if (exists(pageIndex)) {
      return _cache[pageIndex];
    }
    return null;
  }

  void clearAll() {
    _cache.clear();
  }
}

class PageImage {
  final Uint8List data;
  final RenderQuality quality;

  const PageImage({required this.data, required this.quality});
}
