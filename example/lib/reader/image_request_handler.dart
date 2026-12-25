import 'dart:async';
import 'dart:ui';

import 'package:than_pdf_engine_example/reader/pdf_page_cache.dart';

class ImageRequest {
  final Future<PageImage?> future;
  final VoidCallback _release;

  bool _released = false;

  ImageRequest({required this.future, required this._release});

  void release() {
    if (_released) return;
    _released = true;
    _release();
  }
}

typedef ImageKey = (int, ImageQuality);

class _ImageTask {
  final ImageKey key;
  final Future<PageImage?> Function() loader;
  final Completer<PageImage?> completer;

  final int priority;
  final int order;

  int subscribers = 1;

  bool started = false;
  bool cancelled = false;

  new({
    required this.key,
    required this.loader,
    required this.priority,
    required this.order,
  }) : completer = Completer<PageImage?>();
}

class PdfImageQueue {
  final Map<ImageKey, _ImageTask> _tasks = {};
  final List<_ImageTask> _pending = [];

  final int maxConcurrent;

  int _running = 0;
  int _order = 0;

  PdfImageQueue({this.maxConcurrent = 1});

  ImageRequest request({
    required ImageKey key,
    required Future<PageImage?> Function() loader,
    int priority = 0,
  }) {
    // Deduplicate
    var task = _tasks[key];

    if (task != null && !task.cancelled) {
      task.subscribers++;

      return _createHandle(task);
    }

    task = _ImageTask(
      key: key,
      loader: loader,
      priority: priority,
      order: _order++,
    );

    _tasks[key] = task;
    _pending.add(task);

    // Priority: smaller number runs first.
    _pending.sort((a, b) {
      final result = a.priority.compareTo(b.priority);

      if (result != 0) return result;

      return a.order.compareTo(b.order);
    });

    _pump();

    return _createHandle(task);
  }

  ImageRequest _createHandle(_ImageTask task) {
    return ImageRequest(
      future: task.completer.future,
      release: () => _release(task),
    );
  }

  void _release(_ImageTask task) {
    if (task.subscribers <= 0) return;

    task.subscribers--;

    // No longer needed and not started yet.
    if (task.subscribers == 0 && !task.started) {
      task.cancelled = true;

      _pending.remove(task);
      _tasks.remove(task.key);

      if (!task.completer.isCompleted) {
        task.completer.complete(null);
      }
    }
  }

  void _pump() {
    while (_running < maxConcurrent && _pending.isNotEmpty) {
      final task = _pending.removeAt(0);

      if (task.cancelled || task.subscribers == 0) {
        continue;
      }

      _execute(task);
    }
  }

  Future<void> _execute(_ImageTask task) async {
    task.started = true;
    _running++;

    try {
      final result = await task.loader();

      if (!task.completer.isCompleted) {
        task.completer.complete(result);
      }
    } catch (e, st) {
      if (!task.completer.isCompleted) {
        task.completer.completeError(e, st);
      }
    } finally {
      _tasks.remove(task.key);

      _running--;

      _pump();
    }
  }

  void clearPending() {
    for (final task in _pending) {
      task.cancelled = true;

      if (!task.completer.isCompleted) {
        task.completer.complete(null);
      }
    }

    _pending.clear();

    _tasks.removeWhere((key, task) => !task.started);
  }
}
