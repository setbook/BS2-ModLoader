# Conapro ModLoader

给 **BS2改版（BSR）** 用的模组加载器，按 Ruby 版本分为三份自包含脚本。

**一句话**：把 `.rb` 小模组放进 `Mods/small_mods/`，把大模组放进 `Mods/big_mods/`，重启即可；不用再手改 `Data/` 文件，改版更新后模组也还在。


## 下载

- [conapro-modloader-v0.4.0.zip](https://github.com/setbook/BS2-ModLoader/releases/download/v0.4.0/conapro-modloader-v0.4.0.zip) — 加载器完整包（三版源码 + 安装脚本 + bootstrap + 配套模组）
- [conapro-modloader-mtool.zip](https://github.com/setbook/BS2-ModLoader/releases/download/v0.4.0/conapro-modloader-mtool.zip) — MTool 手机一键包（Game.ini + 引导脚本 + mod_script.rb）

## 三个版本

| 版本 | 适用环境 | Ruby | 安装方式 |
|---|---|---|---|
| [`ruby31/`](ruby31/README.md) | mkxp-z / MTool 安卓（rgss313） | 3.1.x | 电脑/Wine：`mkxp.json` 的 `preloadScript` 加 `"mod_script.rb"`；MTool：`Game.ini` → `Scripts_conapro.rvdata2` 引导 |
| [`ruby19/`](ruby19/README.md) | 原版 RPG Maker VX Ace（RGSS3） | 1.9.2 | 作为 `Scripts.rvdata2` 的第一个脚本 |
| [`ruby18/`](ruby18/README.md) | 原版 RPG Maker XP / VX（RGSS1/RGSS2） | 1.8.1 | 作为 `Scripts.rvdata2` 的第一个脚本 |

区别简述：

- `ruby31`：BS2改版 / MTool 使用的版本
- `ruby19`：原版 VX Ace
- `ruby18`：原版 XP/VX，文件顶部内联了 Ruby 1.8 兼容层（`String#start_with?` 等 1.8 缺少的方法）

不确定用哪个，可以在游戏里执行 `p RUBY_VERSION`，按前两位对照上表。

## 功能（三版一致）

- **VFS 重定向**：`Mods/big_mods/*/` 的 Graphics/Audio 优先于游戏原文件
- **数据合并**：多个大模组的 `Data/*.rvdata2` 三方合并（数组逐项、Table/Color/Tone 逐分量、对象按实例变量）
- **小模组**：`Mods/small_mods/<名字>/*.rb` 动态 eval
- **大模组脚本包**：`Mods/big_mods/<名字>/Data/Scripts.rvdata2`
- **平面模组**：`Mods/<名字>/main.rb`（dazashu 格式）
- **ConaproRubyCompat**：3.x→1.9 语义、1.9→1.8 语义，失败自动回退
- **资源搜索**：图片 / 音频在 Mods 目录里优先查找

## 配套模组（`companion/`）

- `mod_menu.rb` —— 标题界面 **Mods** 菜单（开关模组 / 热重启 / 导入 rb·zip）
- `联机模组同步/mod_sync.rb` —— 联机时房主把模组发给客户端
- `～UI适配/ui_theme.rb` —— 模组窗口使用改版 MenuUI 皮肤

## 相关仓库

- 杂项（安装说明 / 包）：<https://github.com/setbook/BS2-Misc>
