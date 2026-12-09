import 'package:flutter/material.dart';

/// 英雄插画占位组件：专属图片未内置时用色块+首字代替，保证 App 可运行。
class HeroImage extends StatelessWidget {
  final String assetPath;
  final String name;
  final double? size; // null 表示撑满父容器

  const HeroImage({
    super.key,
    required this.assetPath,
    required this.name,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    if (assetPath.isEmpty) return _placeholder();
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return SizedBox(
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF6E8F7D).withOpacity(0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          name.isEmpty ? '英' : name.substring(0, 1),
          style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
