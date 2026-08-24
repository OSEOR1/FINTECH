import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.colorKey = 'brand',
    this.size = 44,
    this.iconSize,
  });

  final IconData icon;
  final String colorKey;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.tile(colorKey);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, color: fg, size: iconSize ?? size * 0.46),
    );
  }
}

class CodeTile extends StatelessWidget {
  const CodeTile({super.key, required this.code, this.colorKey = 'brand', this.size = 44});

  final String code;
  final String colorKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.tile(colorKey);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Text(
        code,
        textAlign: TextAlign.center,
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: size * 0.19),
      ),
    );
  }
}
