# NEON · Hyprland Theme

一套霓虹风格（cyberpunk neon）的 Hyprland 0.57 桌面主题：Caelestia 风格的 Lua 配置 +
自研 Quickshell 桌面层（状态栏 / 媒体面板 / 控制中心 / 通知 / OSD / 系统面板 / 锁屏），
配套 fuzzel、foot、fastfetch 的霓虹主题。

![NEON status bar](screenshots/bar.png)

![NEON launcher](screenshots/launcher.png)

![NEON system panel](screenshots/system-panel.png)

## 特性

- **状态栏**（`NeonBar.qml`）：工作区徽章、Now Playing 胶囊（cava 实时频谱 + 播呼吸环）、CPU / 内存 / 音量、
  天气图标 + 温度、更新数量徽标、网络（有线 / Wi-Fi / 断开）、fcitx5 中 / 英、通知铃铛、时钟；
  底部霓虹轨道流光脉冲。
- **媒体面板**（`MediaPanel.qml`）：MPRIS 自动识别、封面 / 频谱 / 进度跳转 / 播放控制 / 音量。
- **控制中心**（`ControlCenter.qml`）：音量滑条、麦克风开关、快捷操作、通知历史。
- **系统面板**（`SystemPanel.qml`）：Wi-Fi（扫描 / 连接 / 密码认证 / 无线开关）、
  蓝牙（开关 / 扫描 / 连接设备）、电源模式（性能 / 均衡 / 省电）三标签。
- **电源菜单**（`SessionMenu.qml`）：锁屏 / 注销 / 睡眠 / 重启 / 关机 / 返回。
- **通知弹窗**（`NotificationPopups.qml`）：作为 `org.freedesktop.Notifications` 守护进程，右上角弹窗 + 历史记录。
- **OSD / HUD / 截图闪光**：音量与麦克风 OSD、工作区切换 RGB 错位 HUD、截图全屏闪光。
- **自动锁屏与息屏**：空闲 5 分钟锁屏、15 分钟关闭显示器（DPMS），播放媒体时豁免，可用环境变量调整。
- **状态栏天气与更新提示**：`wttr.in` 天气（30 分钟缓存，点击刷新）；`checkupdates` 更新数量徽标。
- **底部弹出式启动器**：fuzzel 霓虹主题（启动器 / 剪贴板历史 / 表情选择器共用，dmenu 模式自适应高度）。
- **hyprlock 霓虹锁屏**：模糊压暗截图背景、渐变边框、错位大时钟、霓虹描边密码框。
- **视觉特效**：聚焦窗口青→品红渐变边框、模糊 / 阴影 / Wobbly；动态壁纸（mpvpaper + swww）。
- **fastfetch 霓虹主题** + 自绘 ASCII 徽标。
- **详细说明**：见 [`quickshell/neon/README.md`](quickshell/neon/README.md)。

## 目录结构

| 仓库路径 | 安装到 |
| --- | --- |
| `hypr/` | `~/.config/hypr/`（Hyprland Lua 配置、`hyprlock.conf`、主题配色） |
| `quickshell/neon/` | `~/.config/quickshell/neon/`（Quickshell 桌面层、脚本、`fuzzel-neon.ini`） |
| `caelestia/hypr-user.lua` | `~/.config/caelestia/hypr-user.lua`（加载 `neon.lua` 并启动 NEON shell） |
| `foot/foot.ini` | `~/.config/foot/foot.ini`（半透明模糊终端） |
| `fastfetch/` | `~/.config/fastfetch/`（`config.jsonc` + `neon-logo.txt`） |
| `quickshell/neon/fuzzel-neon.ini` | `~/.config/fuzzel/fuzzel.ini`（软链接） |
| `screenshots/` | 预览图（不安装） |

## 依赖

- **系统**：Arch Linux（其他发行版需自行安装下列包），Hyprland **0.57+**（Lua 配置），
  `quickshell` **0.3.2+**（0.3.2 已验证）、`hyprlock`、`fuzzel`、`foot`、`fastfetch`、`swww`、`mpvpaper`
- **字体 / 图标**：`ttf-jetbrains-mono-nerd`、`papirus-icon-theme`
- **工具**：`jq`、`curl`、`wl-clipboard`、`cliphist`、`grim`、`slurp`、`cava`、`gpu-screen-recorder`、
  `hyprpicker`、`ydotool`、`fcitx5`、`power-profiles-daemon`、`networkmanager`（`nmcli`）、
  `bluez`（`bluetoothctl`）、`pacman-contrib`（`checkupdates`）

> 缺少可选组件时对应功能会自动隐藏或降级（例如无蓝牙适配器时系统面板显示提示，
> 无背光设备则不显示亮度）。
>
> `hypr/variables.lua` 中的 `cursorTheme = "sweet-cursors"` 需要安装 `sweet-cursors`
> （或将 `cursorTheme` 改为本机已有的光标主题）。

## 安装

```bash
git clone git@github.com:Fog-normal-passing-ftgplayer/Neon-hyprland-theme.git
cd Neon-hyprland-theme
./install.sh
```

`install.sh` 会把 `~/.config` 中已有的同名文件/目录移动到
`~/.config/neon-theme-backup-<时间戳>/`，然后建立软链接指向本仓库。
安装后重载 Hyprland 或重新登录即可；手动启动 shell：

```bash
~/.config/quickshell/neon/neon-ctl.sh start
```

手动安装（等价于 `install.sh`）：

```bash
CONFIG=~/.config
ln -s "$PWD/hypr" "$CONFIG/hypr"
ln -s "$PWD/quickshell/neon" "$CONFIG/quickshell/neon"
ln -s "$PWD/caelestia/hypr-user.lua" "$CONFIG/caelestia/hypr-user.lua"
ln -s "$PWD/foot/foot.ini" "$CONFIG/foot/foot.ini"
ln -s "$PWD/fastfetch/config.jsonc" "$CONFIG/fastfetch/config.jsonc"
ln -s "$PWD/fastfetch/neon-logo.txt" "$CONFIG/fastfetch/neon-logo.txt"
ln -s "$PWD/quickshell/neon/fuzzel-neon.ini" "$CONFIG/fuzzel/fuzzel.ini"
chmod +x "$PWD/quickshell/neon/"*.sh
```

## 常用快捷键

| 按键 | 功能 |
| --- | --- |
| `SUPER + SUPER_L` / 点击状态栏 NEON 标志 | 底部弹出式启动器 |
| `SUPER + M` | Now Playing 媒体面板 |
| `SUPER + K` / 点击时钟或铃铛 | 控制中心 |
| 点击状态栏网络图标 | 系统面板（Wi-Fi / 蓝牙 / 电源模式） |
| `CTRL + ALT + Delete` | 电源菜单 |
| `SUPER + L` | 锁屏 |
| `SUPER + V` / `SUPER + .` | 剪贴板历史 / 表情选择器 |
| `SUPER + T` / `SUPER + W` | 终端 / 浏览器 |
| `Print` / `SUPER+SHIFT+S` / `SUPER+SHIFT+ALT+S` | 全屏 / 选区 / 当前窗口截图 |
| `CTRL+ALT+R` / `SUPER+ALT+R` / `SUPER+SHIFT+ALT+R` | 录屏 / 含声音 / 选区录制 |
| `CTRL + SUPER + ALT + R` | 重启 NEON shell |
| `SUPER + ALT + W` | 下一张壁纸 |

完整快捷键与全局动作（`neon:system`、`neon:media`、`neon:launcher` 等）见
[`quickshell/neon/README.md`](quickshell/neon/README.md)。

## 环境变量

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `NEON_IDLE_LOCK_SEC` | `300` | 空闲多少秒后自动锁屏 |
| `NEON_IDLE_SCREEN_SEC` | `900` | 空闲多少秒后关闭显示器（DPMS） |
| `NEON_WEATHER_TTL` | `1800` | 天气缓存秒数 |
| `NEON_UPDATES_TTL` | `21600` | 更新检查缓存秒数 |
| `NEON_SHOT_SILENT` | 未设置 | 设为 `1` 时截图静音 |

在启动 shell 前设置（例如写入 `~/.config/caelestia/hypr-user.lua` 的 `os.getenv` 环境或
systemd 用户环境）即可生效。

## 自定义

- **壁纸**：放到 `~/Pictures/wallpapers/`（视频 / GIF 由 `mpvpaper` 播放，静态图由 `swww` 显示）。
  动态壁纸文件较大，未包含在仓库中。
- **配色**：`hypr/scheme/` 与 `hypr/variables.lua` 控制 Hyprland 侧配色；
  QML 侧霓虹色常量集中在 `quickshell/neon/Theme.qml`。
- **主显示器**：布局按 1920×1080 调校，其他分辨率下可在 `NeonBar.qml` / 各面板中微调尺寸与边距。

## 已知限制

- 亮度控制未接入（本机无背光设备）；有背光的设备可在 `neon-osd.sh` 中接入 `brightnessctl`。
- 截图脚本支持 `grim` + `slurp`；录屏依赖 `gpu-screen-recorder` 的 GPU 加速。
- `power-profiles-daemon` 通过 `busctl --system` 访问，避免依赖 `powerprofilesctl` 的 gi 模块。
- 本主题以 Hyprland 0.57 的 Lua 配置语法编写（`hl.*` 调度器），不适用于旧版 hyprland.conf 语法。
- **输入卡顿 / 按键被吞**：Hyprland 0.57.2 存在缺陷——当某个“无修饰键绑定”的按键（如媒体键、麦克风静音）被输入设备报告为一直按住时，任意修饰键（Caps Lock / Shift / Ctrl / Super）抬起后的第一个按键会被吞掉。部分 2.4G 无线接收器（如 YJX-CHIP）会把 `XF86MonBrightnessUp/Down`、`XF86AudioMicMute` 卡在按下状态。`hypr/hyprland/keybinds.lua` 已给所有无修饰键的媒体 / 音量绑定加上 `auto_consuming = true` 规避；要彻底清除卡键状态，拔插一次该 USB 接收器或重启即可。
- **Quickshell 版本提示**：Quickshell 0.3.2 在 Qt 6.12.1 下启动会有一条 “built against Qt 6.12.0” 的打包版本警告，不影响使用；旧版 0.3.1 在 Qt 6.12 下会出现兼容警告，不建议继续使用。
- **锁屏/息屏解锁后状态栏与壁纸消失**：Hyprland 0.57 在 DPMS 关闭或 HDMI HPD 掉线时会销毁并重建 output，layer-shell 表面随 output 一起销毁；Quickshell 0.3.2 可能卡在 Qt 占位屏幕不再重建窗口，`linux-wallpaperengine` 也不会重新挂载壁纸层。`quickshell/neon/neon-display-watch.sh`（由 `hypr/hyprland/execs.lua` 自启）会检测图层缺失并自动重启 Quickshell / MotionPaper，最多约 15 秒内恢复；锁屏与息屏状态不会误触发。
