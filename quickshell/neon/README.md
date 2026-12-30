# NEON — Hyprland 0.57 霓虹桌面组件

一套自包含的 Hyprland 0.57 桌面层（状态栏 / 媒体 / 通知 / OSD / 控制中心 / 启动器），
用来替代已停止维护、无法运行的 caelestia shell。不需要 caelestia 本体，仅复用了它
预留的用户配置钩子（`~/.config/caelestia/hypr-user.lua`）来加载 `neon.lua` 并启动 shell。

## 组成

| 文件 | 作用 |
| --- | --- |
| `shell.qml` | Quickshell 入口：状态共享、遥测轮询、通知守护、`neon:*` 全局快捷键 |
| `Theme.qml` | 霓虹配色常量（青 / 品红 / 紫 / 绿 / 琥珀）+ 颜色插值 / 频谱渐变函数 |
| `NeonBar.qml` | 顶部悬浮状态栏：工作区、Now Playing、CPU/MEM/VOL、天气温度、更新徽标、网络、fcitx5 中/英、通知铃铛、时钟；带流光脉冲与播放呼吸环 |
| `WsHud.qml` | 全屏可穿透覆盖层：切换工作区时闪现 RGB 错位大号编号（约 1.2s） |
| `NowPlaying.qml` | MPRIS 播放器自动识别 + cava 实时频谱 + 进度插值 |
| `MediaPanel.qml` | Now Playing 详情卡片（封面/频谱/进度跳转/播放控制/音量） |
| `Osd.qml` | 底部音量 / 麦克风 OSD（1.7s 自动隐藏） |
| `ControlCenter.qml` | 控制中心：音量滑条、麦克风开关、快捷操作、通知历史 |
| `SessionMenu.qml` | 电源菜单：锁屏 / 注销 / 睡眠 / 重启 / 关机 / 返回（锁屏、睡眠即时生效，危险操作二次确认） |
| `SystemPanel.qml` | 系统面板（右下弹出）：Wi-Fi（网络列表/连接/密码认证/无线开关）、蓝牙（开关/扫描/设备连接）、电源模式（performance / balanced / power-saver）三标签 |
| `NotificationPopups.qml` | 右上角通知弹窗（Overlay 层，全屏应用之上也可见；支持自动消失、关闭、倒计时线） |
| `Flash.qml` | 截图反馈：全屏可穿透 Overlay 闪光（白光 + 霓虹边框 + `// CAPTURED`，约 0.4s） |
| `cava-neon.conf` | cava 频谱配置（10 段、60fps、raw ascii 输出） |
| `fuzzel-neon.ini` | fuzzel 霓虹主题（底部弹出式面板，启动器 / 剪贴板 / 表情共用；dmenu 模式自适应高度） |
| `neon-osd.sh` | 音量 / 麦克风控制并输出状态（供 OSD 与快捷键调用） |
| `ime-watch.sh` | 持续轮询 fcitx5 状态（0 未运行 / 1 英文 / 2 中文）供状态栏指示器使用 |
| `neon-ime.sh` | fcitx5 控制：切换中英、打开配置（`toggle` / `config` / `status`） |
| `neon-clip.sh` | 剪贴板历史选择器（cliphist + fuzzel，`-d` 为删除模式） |
| `neon-emoji.sh` + `emoji.txt` | 表情选择器（复制到剪贴板） |
| `neon-shot.sh` | 截图：全屏 / 选区 / 当前窗口（保存到 `~/图片/截图` + 复制 + 闪光 + 快门音 + 置顶通知；`NEON_SHOT_SILENT=1` 静音） |
| `neon-rec.sh` | 录屏开关（gpu-screen-recorder，`--sound` / `--region`） |
| `neon-lock.sh` | 锁屏包装：优先系统 hyprlock，其次 `~/.local/opt/hyprlock` 用户态副本，再退回 swaylock / waylock（使用 `~/.config/hypr/hyprlock.conf` NEON 主题） |
| `neon-display-watch.sh` | 显示恢复守护：显示器输出被重建（DPMS 唤醒、HPD 掉线、热插拔、休眠恢复）导致图层（状态栏/壁纸）丢失时，自动重启 Quickshell 与 MotionPaper（pid 文件 `/tmp/neon-display-watch.pid`，日志 `/tmp/neon-display-watch.log`） |
| `neon-xrepeat.sh` | 开关 Xwayland（X11）键盘自动重复（`on` / `off`）：`input.lua` 在游戏窗口获得/失去焦点时调用，避免 Proton 游戏把按住 Tab 当成连按 |
| `neon-weather.sh` | 天气查询（wttr.in + jq）：缓存 30 分钟（`NEON_WEATHER_TTL` 秒），输出 `code/temp/feels/desc/humidity/city`；`--force` 强制刷新，失败回退旧缓存 |
| `neon-updates.sh` | 系统更新计数（checkupdates）：缓存 6 小时（`NEON_UPDATES_TTL` 秒），输出 `count=N`；`--refresh` 强制刷新 |
| `neon-net.sh` | 网络控制（nmcli）：`status` / `list` / `connect SSID [PASS]` / `toggle`（无线开关） |
| `neon-bt.sh` | 蓝牙控制（bluetoothctl）：`status` / `devices` / `toggle` / `scan` / `connect MAC`（已连接则断开） |
| `neon-power.sh` | 电源模式（power-profiles-daemon，走 `busctl --system` 避开 powerprofilesctl 的 gi 依赖）：`status` / `set PROFILE` |
| `neon-wall.sh` | 动态壁纸管理：视频 / gif → mpvpaper，静态图 → swww（`start` / `stop` / `toggle` / `next` / `status`） |
| `neon-ctl.sh` | 启停 / 重载 / 状态 / 触发面板 |
| `stats.sh` | 系统遥测采集（locale 无关的 `key=value` 输出） |
| `neon.lua` | Hyprland Lua 视觉覆盖（边框/发光/阴影/wobble/模糊）+ 媒体面板按键 |

## 按键

| 按键 | 功能 |
| --- | --- |
| `SUPER + M` | 打开/收起 Now Playing 媒体面板（原音乐特殊工作区改为 `SUPER + ALT + M`） |
| `SUPER + SUPER_L`（轻按 Super）或点击状态栏 NEON 标志 | 底部弹出式应用启动器（fuzzel 霓虹主题，可搜索/启动/执行桌面动作） |
| `SUPER + K` / 点击时钟或铃铛 | 控制中心（音量/麦克风/快捷操作/通知历史） |
| 点击状态栏网络图标 / `neon:system` | 系统面板（Wi-Fi / 蓝牙 / 电源模式） |
| 点击状态栏天气温度 | 立即刷新天气（`neon-weather.sh --force`） |
| 点击状态栏更新徽标 | 立即刷新更新数量（`neon-updates.sh --refresh`） |
| `CTRL + ALT + Delete` | 电源菜单（锁屏/注销/睡眠/重启/关机/返回） |
| `SUPER + V` / `SUPER + ALT + V` | 剪贴板历史 / 删除剪贴板记录 |
| `SUPER + .` | 表情选择器 |
| `SUPER + L` | 锁屏（hyprlock NEON 主题，`neon-lock.sh`） |
| `SUPER + ALT + W` | 切换下一张壁纸（`~/Pictures/wallpapers` 内轮换） |
| `CTRL + ALT + C` | 清空全部通知 |
| `XF86Audio*` | 播放控制（MPRIS）、音量增减/静音 + OSD、麦克风静音 + OSD |
| `Print` / `SUPER+SHIFT+S` / `SUPER+SHIFT+ALT+S` | 全屏 / 选区 / 当前窗口截图（全屏应用/游戏中也会闪光 + 快门音 + 置顶通知提示） |
| `CTRL+ALT+R` / `SUPER+ALT+R` / `SUPER+SHIFT+ALT+R` | 录屏 / 含声音 / 选区录制（再次按下停止） |
| `CTRL + SUPER + ALT + R` | 重启 NEON shell（`CTRL + SUPER + SHIFT + R` 停止） |
| `SUPER + Z` / `SUPER + 鼠标左键` | 自由拖动窗口（含平铺窗口） |
| `SUPER + 鼠标右键` | 缩放窗口 |

## 全局快捷键（`hl.dsp.global("neon:*")`）

`media` `panel` `session` `system` `launcher` `clearNotifs` `mediaToggle` `mediaNext` `mediaPrev` `mediaStop`
`volUp` `volDown` `volMute` `micMute` `hud`（预览工作区 HUD）`flash`（截图闪光反馈）

## 视觉特效

- **动态壁纸**：`mpvpaper` 播放 `~/Pictures/wallpapers/preconvert/the_drive_by_visualdon_WIDE.mp4`
  （`-s -a full`：有全屏窗口时自动暂停省资源），登录时由 `hyprland/execs.lua` 自动启动；
  静态图片交给 `swww`（grow 过渡）。`neon-wall.sh next` / `SUPER + ALT + W` 轮换。
- **霓虹渐变窗框**：聚焦窗口边框 2px，青色 → 品红 45° 渐变（`variables.lua` 中 `activeWindowBorderColour`
  用 Lua 渐变色表 `{ colors = {...}, angle = 45 }`，注意 0.57 Lua 配置不接受字符串式渐变）。
- **状态栏**：底部霓虹轨道有一道白色光脉冲循环扫过；播放中媒体胶囊外圈有青→紫→品红渐变呼吸环；
  频谱柱按音量在 青→紫→品红 之间连续渐变。
- **工作区 HUD**：切到 1–10 号工作区时，屏幕中央闪现 RGB 错位的大号编号 + 进度点；
  全屏透明层用空 `Region` 作为 `mask`，点击完全穿透。

## 输入法（fcitx5）

- 状态栏右侧显示 fcitx5 指示药丸：**中**（青色高亮，输入法开启）/ **英**（灰色，英文状态），fcitx5 未运行时自动隐藏。
- **左键点击**切换中/英（`fcitx5-remote -t`）；**右键点击**打开 `fcitx5-configtool`。
- `hyprland/env.lua` 已补齐 `GTK_IM_MODULE` / `QT_IM_MODULE` / `XMODIFIERS` / `SDL_IM_MODULE` / `INPUT_METHOD` / `GLFW_IM_MODULE`（fcitx）。
- `hyprland/execs.lua` 在登录时自动启动 `fcitx5 -d`（若尚未运行）。

## 锁屏（hyprlock）

- `SUPER + L` 或电源菜单的「锁屏」磁贴调用 `neon-lock.sh`，使用 `~/.config/hypr/hyprlock.conf`：
  当前桌面截图 + 模糊压暗、全屏青→品红渐变边框、左侧 `NEON // LOCKSCREEN` 标识、环形 `N` 徽标、
  三通道错位大时钟（青/品红残影 + 白色主字）、大写英文日期、霓虹描边密码框（`// ENTER PASSPHRASE`）、
  左下 `USER / SESSION`、右下 `SESSION UPTIME`。
- 解锁：输入当前登录密码回车（PAM 模块 `hyprlock` 不存在时自动回退 `/etc/pam.d/su`）。
  `ESC` 清空输入；`Ctrl+U` 也可清空。解锁成功后 `fadeOut` 淡出回桌面。
- 本机 hyprlock 为**用户态安装**：从官方 `extra/hyprlock 0.9.8` 包解出到 `~/.local/opt/hyprlock/`，
  入口软链 `~/.local/bin/hyprlock`（沙箱内没有 root 权限，无法 `pacman -S`）。
  以后执行 `sudo pacman -S hyprlock` 后，`neon-lock.sh` 会自动优先使用系统版本（并生成 `/etc/pam.d/hyprlock`），
  配置无需改动；用户态目录可直接删除。

## 系统面板 / 状态栏天气与更新

- **系统面板**（`SystemPanel.qml`）：点击状态栏网络图标（或 `hl.dsp.global("neon:system")`）在右上角弹出，
  三标签：
  - **Wi-Fi**：当前连接卡片 + 无线开关；网络列表（信号、加密锁、已保存标记）；点击网络直接连接，
    加密网络弹出密码框（支持 `安全` 回车提交）；`REFRESH ↻` 重新扫描；无无线网卡时提示「未检测到无线网卡」并显示当前有线连接。
  - **蓝牙**：适配器卡片 + 开关；设备列表（连接状态/已配对）；`SCAN ↻` 扫描；点击设备连接/断开；无适配器时提示不可用。
  - **电源模式**：当前模式 + 三个卡片（高性能 / 均衡 / 省电，`performance` / `balanced` / `power-saver`），
    点击即时切换并显示结果消息。
  - `ESC` 逐级关闭（密码框 → 面板）；面板可见时按 6s / 7s / 10s 轮询当前标签数据。
- **天气**：状态栏芯片显示天气图标 + 温度（`--°` 表示暂无数据）；数据来自 `wttr.in`（`/` 为当前位置），
  每 30 分钟自动刷新，点击强制刷新；图标按 WMO 天气码映射（晴/多云/阴/雷/雾/雪/雨）。
- **更新提示**：`checkupdates` 发现待更新包时显示琥珀色徽标 + 数量，点击立即刷新；`0` 时隐藏。
- 状态栏网络图标样式随连接类型变化（有线 / Wi-Fi / 断开）。

## 自动锁屏与息屏

- 空闲 **5 分钟**（`NEON_IDLE_LOCK_SEC`，秒）自动执行 `neon-lock.sh` 锁屏；
  空闲 **15 分钟**（`NEON_IDLE_SCREEN_SEC`，秒）通过 Hyprland DPMS 调度关闭显示器。
- 有任何输入活动时自动点亮屏幕（`hl.dsp.dpms({ action = "enable" })`）并重新计时。
- **媒体播放豁免**：MPRIS 有播放器处于播放状态时不锁屏、不息屏；锁屏/息屏检查每 15 秒重试，音乐停止/暂停后才继续。
- 实现：`shell.qml` 内两个 Quickshell `IdleMonitor`（`Quickshell.Wayland`），
  `respectInhibitors: false`；`timeout` 单位为**秒**（Quickshell 内部换算为毫秒传给 Wayland）。
- 可通过环境变量覆盖（启动 shell 前设置，如写进 `~/.config/caelestia/hypr-user.lua` 或 systemd 用户环境）：
  `NEON_IDLE_LOCK_SEC=300`、`NEON_IDLE_SCREEN_SEC=900`。

> **息屏/锁屏后状态栏与壁纸消失的修复**：Hyprland 0.57 的 DPMS 关闭或 HDMI HPD 掉线会销毁并重建 output，
> 依附于 output 的 layer-shell 表面（状态栏、壁纸）会随之销毁；Quickshell 0.3.2 可能卡在 Qt 的占位屏幕上不再
> 重建窗口，`linux-wallpaperengine` 也不会重新挂载壁纸层。`neon-display-watch.sh`（由 `execs.lua` 在 Hyprland
> 启动时拉起）每 2 秒检查一次图层：显示器亮着且未锁屏时，若 `quickshell` 层缺失 4 秒 → 重启 NEON shell；
> 若 MotionPaper 壁纸层缺失 10 秒 → 重启 MotionPaper 守护进程。锁屏/息屏期间不会触发。

> **游戏中按住键触发连发（Deadlock 按 Tab 记分板闪烁）**：Hyprland 运行时的 `input:repeat_rate = 0`
> 只改变 Hyprland 自己的重复逻辑，**不会**同步更新 Xwayland 已有的 X11 自动重复状态，而 Proton/Deadlock
> 经由 Xwayland 收到的是 Xwayland 生成的 X11 重复 KeyPress。`input.lua` 在检测到游戏窗口
> （`steam_app_*` / `deadlock` / `cs2` / `dota2` / `gamescope`）聚焦时同时设置 `repeat_rate = 0`
> 并调用 `neon-xrepeat.sh off`（`XAutoRepeatOff`），离开游戏时再 `neon-xrepeat.sh on` 恢复。

## 通知

shell 通过 `NotificationServer` 注册为 session 的 `org.freedesktop.Notifications` 守护进程，
`notify-send` 等应用的通知会显示为右上角弹窗并保留在控制中心历史里（最多 12 条）。

## 管理

```bash
~/.config/quickshell/neon/neon-ctl.sh start     # 启动
~/.config/quickshell/neon/neon-ctl.sh stop      # 停止
~/.config/quickshell/neon/neon-ctl.sh restart   # 重启 shell
~/.config/quickshell/neon/neon-ctl.sh reload    # 重载 Hyprland + 重启 shell
~/.config/quickshell/neon/neon-ctl.sh status    # 查看状态
~/.config/quickshell/neon/neon-ctl.sh media     # 切换媒体面板
~/.config/quickshell/neon/neon-ctl.sh panel     # 切换控制中心
~/.config/quickshell/neon/neon-ctl.sh session   # 切换电源菜单
~/.config/quickshell/neon/neon-wall.sh next     # 下一张壁纸
~/.config/quickshell/neon/neon-wall.sh toggle   # 开/关动态壁纸
~/.config/quickshell/neon/neon-wall.sh status   # 当前壁纸
```

登录自启动由 `~/.config/caelestia/hypr-user.lua` 中的 `hyprland.start` 钩子负责。

## 已知限制

- **亮度**：本机没有 backlight 设备（`brightnessctl` 只暴露有线网卡的 LED），状态栏不再显示 BRI 芯片，
  亮度快捷键未绑定。换到有背光的设备后可接入 `brightnessctl --device='backlight:*'` 并加回 OSD。
- **锁屏**：hyprlock 为用户态副本（`~/.local/opt/hyprlock`），PAM 回退到 `/etc/pam.d/su`；如需系统级安装运行 `sudo pacman -S hyprlock` 即可无缝切换。
- **录屏**：`gpu-screen-recorder` 依赖可用的 OpenGL 硬件加速；若当前环境是软件渲染（llvmpipe）会录制失败并弹通知。
- **网络/蓝牙**：本机仅有有线网卡 `enp3s0`、无蓝牙适配器，系统面板的 Wi-Fi 列表与蓝牙设备仅验证了降级提示；
  接入真实无线网卡/蓝牙适配器后自动生效（依赖 `nmcli` / `bluetoothd` + `bluetoothctl`）。

## 备份

本轮改动前的备份：
- `~/.config/quickshell/neon.bak-20261229-230843/`（视觉特效升级前）
- `~/WorkBuddy/2026-12-29-22-38-51/backup-neon3/`（variables.lua / execs.lua / keybinds.lua）
- `~/.config/quickshell/neon.bak-20261229-224343/`（旧 NEON 全套）
- `~/.config/hypr/hyprland/keybinds.lua.bak-neon2`
- `~/.config/hypr/hyprland/execs.lua.bak-neon2`
- `~/.config/hypr/variables.lua.bak-neon2`
- 更早：`~/.config/caelestia/hypr-user.lua.bak-neon`、`execs.lua.bak-neon`
