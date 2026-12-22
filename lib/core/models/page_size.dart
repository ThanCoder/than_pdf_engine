// ignore_for_file: public_member_api_docs, sort_constructors_first
class PageSize {
  final int pageIndex;
  final double width;
  final double height;
  const new({
    required this.pageIndex,
    required this.width,
    required this.height,
  });

  Map<String, dynamic> toJson() {
    return {'pageIndex': pageIndex, 'width': width, 'height': height};
  }

  factory PageSize.fromJson(Map<String, dynamic> json) {
    return PageSize(
      pageIndex: json['pageIndex'],
      width: json['width'],
      height: json['height'],
    );
  }

  @override
  String toString() =>
      '''PageSize(pageIndex: $pageIndex, width: $width, height: $height)''';
}
