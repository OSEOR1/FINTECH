import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.initials, this.size = 44, this.brand = true});

  final String initials;
  final double size;
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = brand ? (AppColors.brand100, AppColors.brand700) : (AppColors.slate200, AppColors.slate600);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        initials,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.34),
      ),
    );
  }
}
