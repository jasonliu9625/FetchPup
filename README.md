# 小狗光标 · FetchPup

鼠标指针变成一颗小球，你一移动鼠标，小狗就追着球跑。停下来，它会坐在球旁边，歪头、摇尾巴，偶尔抬起前爪。等上约 8 秒，它就趴下睡着了。

**v1.1 新增雪纳瑞和萨摩耶。** 点击菜单栏的爪印，打开「小狗设置」，选择喜欢的小狗。切换立即生效，重新打开应用时会保留你的选择。

![上排雪纳瑞，下排萨摩耶，分别展示追球、歪头、抬爪和睡觉](追球与等球.gif)

[下载 macOS 版](https://github.com/jasonliu9625/FetchPup/releases/latest/download/FetchPup-macOS-arm64.zip) · [观看新品种动画](https://github.com/jasonliu9625/FetchPup/releases/latest/download/FetchPup-demo.mp4) · [金色小狗实机录屏](https://github.com/jasonliu9625/FetchPup/releases/download/v1.0/FetchPup-demo.mp4)

## 安装与使用

1. 在搭载 Apple 芯片、运行 macOS 13 或更高版本的 Mac 上解压 ZIP，将「小狗光标」拖入应用程序文件夹。
2. 打开应用，默认由雪纳瑞陪你追球。可以在「小狗设置」中切换到萨摩耶或经典金色小狗。点击时，小球周围会出现蓝色波纹。
3. 点击菜单栏的爪印，调整小狗大小和追球速度，或关闭「停下后睡觉」。暂停或退出即可恢复系统指针。

下载包使用本地临时签名，未经 Apple 公证，macOS 可能阻止首次打开。也可以从源码构建。

## 从源码运行

安装 Xcode 和 Swift 5.9 或更高版本，在项目根目录运行以下命令。

```bash
./script/build_and_run.sh
```

构建脚本会启动生成的 `dist/小狗光标.app`。使用 `./script/build_and_run.sh --verify` 可检查启动、光标隐藏与恢复状态。

运行 `./script/preview.sh` 可以重新生成图标、静态预览和 GIF 动画。生成 GIF 需要安装 FFmpeg。

## 工作方式

应用使用 Swift 和 AppKit 绘制两个不拦截点击的透明窗口，在本机读取鼠标位置和按键状态，不保存鼠标轨迹，不上传数据。后台隐藏系统指针依赖非公开的 macOS 接口，系统更新可能影响兼容性。无法确认系统指针已隐藏时，应用会暂时收起小球，避免显示两个指针。
