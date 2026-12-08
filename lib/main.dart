import 'package:flutter/material.dart';

import 'app.dart';

/// 应用入口：初始化 Flutter 绑定后启动 App。
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WuQianNianApp());
}
