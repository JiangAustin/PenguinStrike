# 🐧 企鹅罢工了 · PenguinStrike

你在上班，它们在过圣诞。

三只戴着彩色耳罩的企鹅住进了 Mac 的程序坞。它们会跟着附近的鼠标走，踩到冰面依次滑倒，偶尔还会一起打盹。雪会落在窗口和程序坞上，拖动企鹅可以把它们抛起来。

![SpriteKit 运行画面](docs/penguins.png)

## 在 Mac 上安装

1. [下载 PenguinStrike-macOS.zip](https://github.com/JiangAustin/PenguinStrike/releases/latest/download/PenguinStrike-macOS.zip)，也可以在 [Releases](https://github.com/JiangAustin/PenguinStrike/releases) 查看校验值。
2. 解压，把 PenguinStrike.app 拖进“应用程序”，双击打开。
3. 看屏幕顶部菜单栏的 🐧。左键打开控制面板，右键可以直接下达指令、暂停或退出。

首版使用本地临时签名，未经 Apple 公证。若系统提示无法验证开发者，请先确认下载来源和校验值。确认信任后，按 [Apple 的说明](https://support.apple.com/zh-cn/102445) 在“系统设置 → 隐私与安全性”中选择“仍要打开”。也可从源码编译。

## 试试这些动作

| 操作 | 企鹅的反应 |
| --- | --- |
| 按 Control + Option + B 或点「老板来了！」 | 企鹅躲起来，约 6 秒后第一只探头，另外两只随后回来。再按一次可提前返回。 |
| 冰面打滑 | 站稳的企鹅从左到右依次滑倒 |
| 集体午睡 | 小睡 8 秒，单击可以叫醒 |
| 举牌下班 | 立刻弹出下班对白，运行中本地时间 18 点也会提醒 |
| 快速连点同一只企鹅三次 | 全员起跳，放礼花 |

如果快捷键已被其他应用占用，可直接使用菜单。全屏应用中企鹅会暂时隐藏，回到普通桌面即可看到。默认开启省电模式。应用离线运行，无需账号或服务器。开机自启默认关闭。

<details>
<summary>查看控制面板</summary>

<img src="docs/panel.png" width="538" alt="企鹅罢工了控制面板">

</details>

## 从源码运行

macOS 13 或更高版本，安装 Xcode Command Line Tools 后执行以下命令。

```sh
git clone https://github.com/JiangAustin/PenguinStrike.git
cd PenguinStrike
zsh build.sh
```

要生成通用应用包，运行 `zsh make-app.sh "$PWD/dist"`。输出在 `dist/PenguinStrike.app`。首版在 Apple Silicon 上运行验证，Intel 与较早版本 macOS 尚未实机验证。

## 致谢

基于 [SnowTale](https://github.com/zeyu-snowtale/SnowTale/tree/55524ebb2b6dee7c82551109753477957b56e139) 二次开发，沿用其 Swift、SpriteKit 桌面飘雪、角色绘制、图标、木屋背景和物理互动。感谢 [WINTER_IS_COMING](https://github.com/yike-shi/WINTER_IS_COMING) 与 SnowTale 的贡献者。

保留上游 [MIT 许可和版权声明](LICENSE)。本发行版未附带上游音乐。
