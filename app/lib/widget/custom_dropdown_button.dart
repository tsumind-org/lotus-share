// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:localsend_app/config/theme.dart';

/// A [DropdownButton] with a custom theme.
/// Currently, there is no easy way to apply color and border radius to all [DropdownButton].
class CustomDropdownButton<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T>? onChanged;
  final bool expanded;

  const CustomDropdownButton({
    required this.value,
    required this.items,
    this.onChanged,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).inputDecorationTheme.fillColor,
      shape: RoundedRectangleBorder(borderRadius: Theme.of(context).inputDecorationTheme.borderRadius),
      child: DropdownButton<T>(
        value: value,
        isExpanded: expanded,
        elevation: 0, // lotus-share: kiểu phẳng (ADR-0074); nền đậm hơn một bậc tách danh sách khỏi trang
        dropdownColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        underline: Container(),
        borderRadius: Theme.of(context).inputDecorationTheme.borderRadius,
        items: items,
        // Cỡ chữ lớn: thu nhỏ cho vừa ô thay vì xuống dòng rồi bị cắt.
        selectedItemBuilder: (_) => [
          for (final item in items)
            Align(
              alignment: item.alignment,
              child: FittedBox(fit: BoxFit.scaleDown, child: item.child),
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (value) {
                if (value != null) {
                  onChanged!(value);
                }
              },
      ),
    );
  }
}
