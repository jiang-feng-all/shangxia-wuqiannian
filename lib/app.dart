import 'package:flutter/material.dart';

import 'routes.dart';
import 'theme/app_theme.dart';

/// 根 Widget：配置主题与路由表。
class WuQianNianApp extends StatelessWidget {
  const WuQianNianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '上下五千年',
      theme: AppTheme.light,
      initialRoute: Routes.home,
      routes: Routes.pages,
      debugShowCheckedModeBanner: false,
    );
  }
}
