import 'package:flutter/widgets.dart';

/// Chữ luôn nằm trên một dòng, dài quá thì thu nhỏ cho vừa.
///
/// Phải có `softWrap: false`: thiếu nó, `IntrinsicHeight` (vd. trong `ColumnListView`) tính chiều cao như chữ xuống nhiều dòng,
/// ở cỡ chữ lớn khung cao vọt và đẩy phần dưới ra khỏi màn hình.
class OneLineText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const OneLineText(this.text, {this.style, super.key});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, style: style, maxLines: 1, softWrap: false),
    );
  }
}
