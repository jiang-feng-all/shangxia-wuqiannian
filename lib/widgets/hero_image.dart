import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 英雄插画组件：专属图片未内置时用色块+首字代替，保证 App 可运行。
/// framed=true 时加竹青描边 + 品质淡色衬底的水墨画框，用于图鉴/成长/抽卡/商店展示。
/// tier 决定衬底颜色：常见淡绿 / 稀有淡蓝 / 史诗淡紫 / 传说淡橙。
class HeroImage extends StatelessWidget {
  final String assetPath;
  final String name;
  final double? size; // null 表示撑满父容器
  final bool framed; // 是否加国风描边框
  final String? tier; // 英雄品质，决定衬底淡色

  const HeroImage({
    super.key,
    required this.assetPath,
    required this.name,
    this.size = 96,
    this.framed = false,
    this.tier,
  });

  @override
  Widget build(BuildContext context) {
    if (!framed) return _image(fill: false);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.tierBackground(tier ?? '常见'), // 品质淡色衬底
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF6E8F7D), width: 1.6), // 竹青描边
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: _image(fill: true),
      ),
    );
  }

  Widget _image({required bool fill}) {
    if (assetPath.isEmpty) return _placeholder(fill: fill);
    return Image.asset(
      assetPath,
      width: fill ? null : size,
      height: fill ? null : size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _placeholder(fill: fill),
    );
  }

  Widget _placeholder({required bool fill}) {
    return SizedBox(
      width: fill ? double.infinity : size,
      height: fill ? double.infinity : size,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.tierBackground(tier ?? '常见'),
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
