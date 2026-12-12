# 晴汐前线 · TIDE SHIFT

一款面向安卓横屏的原创 3D 第一人称团队射击游戏。晴汐港的两支信使小队争夺海岛通信网络。项目使用 Godot 4.7.2、GDScript 和 OpenGL ES 3 兼容渲染器。

![晴汐前线主菜单](docs/menu.png)

## 开始游戏

- **单人作战**。选进攻或防守，设置 AI 难度，点击「开始对局」。离线也能完整游玩，四名队友和五名对手由 AI 控制。
- **局域网联机**。房主选阵营并点击「创建房间」，其余玩家在同一 Wi-Fi 下输入房主屏幕左侧的 IPv4 地址，点击「加入房间」。房主也在场内，最多十人。建议所有玩家使用同一版本。
- **自由探索**。走出中心街区，穿过步道、樱林和集装箱码头，寻找六座金色地标。靠近后点亮，打开大地图就能点击已点亮的地标传送。探索进度在当次游玩中有效。青色箭头圆台可以弹跳到高处。

## 信标争夺

每局 5 对 5，固定阵营，先赢 3 回合获胜。每回合一条生命，出局后可切换观战队友。准备期 10 秒，对战时间 115 秒。

| 阵营 | 目标 |
| --- | --- |
| 逐浪 · 进攻 | 前往 A 或 B 圆圈，停止移动和开火，按住交互 2.35 秒启动上传。坚持 35 秒，或淘汰所有守方队员。 |
| 赤霞 · 防守 | 上传前守到超时或淘汰全部进攻队员。上传后到对应信标长按交互 3.25 秒中断。即使进攻方全员出局，上传仍会继续。 |

准备期与开局前 15 秒的出生区内可以补给。存活者带着装备进入下一回合。基础装备「白羽」始终可用，可再买一件主装备和 50 点护盾。每次击破奖励 300 点，胜方和负方分别获得 2700 和 1950 点。

![晴汐港中央街道与触屏操作](docs/street.png)
![信标 A](docs/site.png)

## 操作

| 动作 | 触屏 | 键鼠 |
| --- | --- | --- |
| 移动、转向 | 左侧滑动、右侧拖动 | WASD、鼠标 |
| 开火、瞄准 | 按住开火并可拖动，点按瞄准切换 | 左键、按住右键 |
| 跳跃、换能、主副切换 | 对应圆形按钮 | 空格、R、Q |
| 启动或中断上传 | 进入目标范围后长按交互 | 按住 E |
| 补给 | 左侧黄色按钮 | B，按 1 至 4 购买 |
| 地图、战绩 | 点击小地图、顶部分数 | M、按住 Tab |
| 切换观战、暂停 | 出局后点屏幕、右上暂停 | 左键或回车、Esc |

游戏内可调视角灵敏度、声音、阴影和触屏按键。联机时打开设置不会暂停房间。

## 联机说明

房主通过 ENet 在 UDP 28747 端口监听，负责移动、命中、经济、AI 和回合判定。客户端发送操作，接收约每秒 20 次状态更新。联机中途加入会接管人数较少一侧的 AI，沿用原位置的当前状态。断线后 AI 自动接手。房主退出会关闭房间。

房间适用于互信局域网。访客 Wi-Fi 的客户端隔离或电脑防火墙可能阻止连接。使用多个网卡时选择与队友同一网段的地址。此版本没有公网匹配、账号服务、语音、房主迁移或跨局存档。

## 地图和资源

晴汐港为一张约 640 × 640 米的连续地图。对战集中在中心街区，外围包含星轮乐园、北岬灯塔、落樱庭、风车原、南港码头和潮汐站。建筑以街巷、屋顶和部分穿楼通道为可走区域。主菜单和天空使用本项目生成的二次元插画。角色和场景使用程序建模，音乐和音效由合成脚本生成，文字使用设备系统字体及 Godot 内置字体。

![星轮乐园](docs/park.png)

| 位置 | 内容 |
| --- | --- |
| `src/main.gd` | 启动、设置、房间生命周期和 RPC |
| `src/match.gd`、`src/fighter.gd` | 回合、队员、AI、判定、观战和状态同步 |
| `src/geometry.gd`、`src/models.gd` | 网格合批、队员、装备与手部建模 |
| `src/harbor.gd` | 建筑、地标、碰撞、天空、寻路与街区布局 |
| `src/overlay.gd` | 中文界面、小地图和多点触控 |
| `art/`、`tools/make_audio.py` | 原创插画、图标、声音和音频生成工具 |

## 运行和导出

用标准版 Godot 4.7.2 打开根目录的 `project.godot`，等待首次导入后按 F5。也可以在项目根目录运行以下命令。

```sh
godot --headless --import
godot
```

安卓导出需要对应版本的 Godot 导出模板、JDK 和 Android SDK。按 [Godot 安卓导出文档](https://docs.godotengine.org/zh-cn/stable/tutorials/export/exporting_for_android.html) 配置编辑器中的 SDK、JDK 和调试签名。标准 APK 预设无需自定义 Gradle 构建。

```sh
mkdir -p build
godot --headless --export-debug Android build/TideShift.apk
```

预设包名为 `org.deepshawn.tideshift`，最低 Android API 24，目标 API 36，包含 ARM64、ARMv7 和 x86_64。使用 GLES 3.0。部分旧版模拟器的 SwiftShader 4.0 驱动可能无法编译 Godot 的默认着色器。遇到纯色画面可在模拟器端改用 ANGLE 或主机图形加速。正式分发前请配置由发布者保管的签名密钥。仓库不包含签名凭据。

## 验证

```sh
# 离线规则与 AI 完整对局
godot --headless --fixed-fps 60 --script tests/rounds.gd

# 在本机启动两个独立进程验证 ENet、操作同步和断线补位
sh tools/test_lan.sh

# 以下命令需要可用的图形显示环境
godot --resolution 1400x630 --fixed-fps 60 --script tests/touch.gd
godot --resolution 1024x768 --fixed-fps 60 --script tests/touch.gd
mkdir -p build/captures
godot --fixed-fps 60 --script tests/capture.gd -- "$PWD/build/captures"
```

截图脚本在 Godot 中摆放相机及队员，便于重复检查角色、触控布局与场景。文档配图来自桌面版兼容渲染器。重新合成全部声音可运行 `python3 tools/make_audio.py`。

引擎许可见 [GODOT-LICENSE.txt](GODOT-LICENSE.txt) 及 [Godot 第三方组件说明](https://godotengine.org/license/)。
