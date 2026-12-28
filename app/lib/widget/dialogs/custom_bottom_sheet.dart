// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:routerino/routerino.dart';

class CustomBottomSheet extends StatelessWidget {
  final String title;
  final String? description;
  final Widget child;
  const CustomBottomSheet({
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Cỡ chữ lớn trên màn nhỏ: cuộn thay vì đẩy nút ra ngoài.
    return SingleChildScrollView(
      child: RouterinoBottomSheet(
        title: title,
        description: description,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: 20,
        child: child,
      ),
    );
  }
}
