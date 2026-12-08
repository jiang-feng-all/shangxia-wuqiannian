# 上下五千年

一款以中国历史为主线的 Android 知识冒险游戏。玩家穿越 96 个历史关卡，结识英雄（含 30 位女英雄），通过答题与战役抉择推进剧情，赚取积分兑换英雄卡。

## 内容规模

- 10 章共 96 关，每关 3 道题 + 1 场战役抉择
- 96 张卡通 Q 版英雄插画（竹青 + 朱红配色）
- 四类身份标注：史实英雄 / 传说人物 / 文学形象 / 警示人物
- 谋士提示、勋章、积分兑换英雄卡、本地存档

## 构建 APK

本项目配置了 GitHub Actions 云端构建，无需本地安装 Flutter：

1. 在仓库页面点击 **Actions** 标签
2. 左侧选择 **Build Android APK**
3. 点击 **Run workflow** → 绿色按钮确认
4. 构建完成后，在运行详情页底部 **Artifacts** 下载 APK

产物按 CPU 架构分包，安卓手机一般下载 `arm64-v8a` 版本即可。

## 技术栈

Flutter (Dart) · 本地 JSON 内容资源 · SharedPreferences 本地存档 · 无需服务器、离线可玩

## 目录结构

```
lib/                  Dart 源码（页面、模型、服务、主题）
assets/data/          96 关故事/题目/战役/英雄卡 JSON
assets/images/heroes/ 96 张英雄插画
scripts/              内容构建与图片处理脚本
.github/workflows/    云端 APK 构建工作流
```
