// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Cho [child] cao ít nhất bằng chỗ trống (các kiểu dàn đều của Column vẫn đúng); không đủ chỗ thì cuộn thay vì tràn.
/// Dùng cho màn có nút cố định ở dưới, để cỡ chữ lớn trên màn nhỏ không đẩy nút ra ngoài.
class FillOrScroll extends StatelessWidget {
  final Widget child;

  const FillOrScroll({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth, minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}
