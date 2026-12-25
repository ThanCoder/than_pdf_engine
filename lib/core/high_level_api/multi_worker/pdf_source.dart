import 'dart:io';

sealed class PdfSource {
  const new();

  bool get isFile => this is PdfFileSource;
  bool get isNetwork => this is PdfNetworkSource;

  factory PdfSource.file(File file) => PdfFileSource(file);
  factory PdfSource.network(String url) => PdfNetworkSource(url);
}

class PdfFileSource extends PdfSource {
  final File file;
  const new(this.file);
}

class PdfNetworkSource extends PdfSource {
  final String url;

  /// if cachePath==null -> it will use auto cache path
  final String? cachePath;
  const new(this.url, {this.cachePath});
}
