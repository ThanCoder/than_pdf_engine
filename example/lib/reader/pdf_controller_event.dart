part of 'pdf_engine_list_reader.dart';

sealed class PdfControllerEvent {
  const new();

  bool get hasScrollbarDragStart => this is ScrollbarDragStart;
  bool get hasScrollbarDragEnd => this is ScrollbarDragEnd;
  bool get hasInitalized => this is Initalized;
  bool get hasError => this is Error;
  bool get hasStateLoaded => this is StateLoaded;
  bool get isLoading => this is Loading;

  factory PdfControllerEvent.loading() => const Loading();
  factory PdfControllerEvent.initalized() => const Initalized();
  factory PdfControllerEvent.stateLoaded() => const StateLoaded();
  factory PdfControllerEvent.error(String msg) => Error(msg);
  factory PdfControllerEvent.scrollbarDragStart() => const ScrollbarDragStart();
  factory PdfControllerEvent.scrollbarDragEnd() => const ScrollbarDragEnd();
  factory PdfControllerEvent.pageSizeChanged() => const PageSizeChanged();
}

extension PdfControllerEventX on Stream<PdfControllerEvent> {
  Stream<Initalized> get initalized => whereType<Initalized>();
  Stream<StateLoaded> get stateLoaded => whereType<StateLoaded>();
  Stream<Error> get error => whereType<Error>();
  Stream<Loading> get loading => whereType<Loading>();
  Stream<PageSizeChanged> get pageSizeChanged => whereType<PageSizeChanged>();

  Stream<T> whereType<T extends PdfControllerEvent>() =>
      where((e) => e is T).cast<T>();
}

class PageSizeChanged extends PdfControllerEvent {
  const new();
}

class StateLoaded extends PdfControllerEvent {
  const new();
}

class Loading extends PdfControllerEvent {
  const new();
}

class Initalized extends PdfControllerEvent {
  const new();
}

class Error extends PdfControllerEvent {
  final String msg;
  const new(this.msg);
}

class ScrollbarDragStart extends PdfControllerEvent {
  const new();
}

class ScrollbarDragEnd extends PdfControllerEvent {
  const new();
}
