# 魂灵之歌

**[下载 Windows 64 位试玩版 · 0.2.0（43.4 MiB）](https://github.com/minatoaquaqaq-afk/soul-song/releases/download/v0.2.0/SoulSong-0.2-Windows.zip)**　·　[发布说明与校验文件](https://github.com/minatoaquaqaq-afk/soul-song/releases/tag/v0.2.0)

百年后，你在枝江的地下防空洞里醒来。先取回高台上的残剑，沿着灯火找到阿草，再去雪山与深海，带失散的伙伴重返舞台。

![游戏实机画面，地底防空洞左上方的残剑](shelter.png)

## 开始游玩

1. 将 ZIP 完整解压到一个文件夹，双击 `SoulSong.exe`。无需安装 Godot。
2. 选择「新的旅程」并选一个空存档位。向左走，长按 K 跳上左侧高台，靠近微光按 F。
3. 拿到残剑后往右走，面向裂门按 J。迷路时，离开门和人物后按 F 查看下一步。

**在魂灯旁休息只会更新复活点。** 选择「保存旅程」并选定存档位，看到「旅程已保存」后再退出。存档目录为 `%APPDATA%\SoulSong_Godot\profiles`。

## 常用按键

| 操作 | 键盘 |
| --- | --- |
| 移动、跳跃 | A / D 或方向键，K 或空格跳跃 |
| 下穿平台 | 按住 S 再按 K |
| 挥击、上挑、下劈 | J、W + J、空中 S + J |
| 拾取、对话、进门 | F |
| 治疗 | 静止时长按 C |
| 护符、地图、小地图 | I、M、Tab |
| 暂停、查看旅途记录 | Esc |
| 切换全屏 | F11 |

完整操作、手柄键位和首区路线见[《开始游玩》](开始游玩.txt)。

## 从源码运行

[下载 0.2.0 Godot 工程](https://github.com/minatoaquaqaq-afk/soul-song/releases/download/v0.2.0/SoulSong-0.2-Godot.zip)，或克隆本仓库的 `main` 分支。用 **Godot 4.6.3 标准版** 导入 [game/project.godot](game/project.godot)，等待音频资源导入完成后按 F5。

工程内已包含音乐和音效。[tools/audio](tools/audio) 下的 Python 脚本供重新制作与检查音频时使用，运行游戏无需安装 Python。

### 验证与导出

以下命令从仓库根目录执行，假设 Godot 命令名为 `godot`。前两行导入资源并运行 [8 组自动测试](game/tests/run.gd)，成功时会显示 `Tests completed. Failures: 0`。

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/run.gd --quit-after 4000
```

安装与编辑器版本匹配的导出模板，在仓库根目录创建 `build` 文件夹，再运行以下命令。导出的 `build/SoulSong.exe` 已内嵌游戏资源。

```sh
godot --headless --path game --export-release "Windows Desktop"
```
