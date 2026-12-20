# Conapro ModLoader

> 给 **BS2改版（BSR）** 用的模组加载器 · 三个版本，各管一片天 🧩

![摸鱼](https://gpic.code-nav.cn/memecub/public/fl3xf71nlc4w.jpg)

**一句话**：把 `.rb` 小模组丢进 `Mods/small_mods/`，把大模组丢进 `Mods/big_mods/`，重启——不用再手改 `Data/` 了。改版更新？它照样在。😎

## 三个版本，别拿错了

| 版本 | 给谁用 | Ruby | 怎么装 |
|---|---|---|---|
| [`ruby31/`](ruby31/README.md) | **mkxp-z / MTool 安卓（rgss313）** | 3.1.x | 电脑/Wine：`mkxp.json` 的 `preloadScript` 加 `"mod_script.rb"`；MTool：`Game.ini` → `Scripts_conapro.rvdata2` 引导 |
| [`ruby19/`](ruby19/README.md) | 原版 RPG Maker VX Ace（RGSS3） | 1.9.2 | 作为 `Scripts.rvdata2` 的第一个脚本 |
| [`ruby18/`](ruby18/README.md) | 原版 RPG Maker XP / VX（RGSS1/RGSS2） | 1.8.1 | 作为 `Scripts.rvdata2` 的第一个脚本 |

**区别一句话**：

- `ruby31` —— 现在大家玩的改版 / MTool 用的就是这个 👈
- `ruby19` —— 原版 VX Ace
- `ruby18` —— 老 XP/VX，文件顶部内联了一堆 1.8 兼容层（`String#start_with?` 这类 1.8 没有的方法）

> 不确定用哪个？游戏里 `p RUBY_VERSION` 看一下，前两位对上号就行 😎

## 功能（三版一样）

- 🗂 **VFS 重定向**：`Mods/big_mods/*/` 的 Graphics/Audio 优先于游戏原文件
- 🔀 **数据合并**：多个大模组的 `Data/*.rvdata2` 三方合并（数组逐项、Table/Color/Tone 逐分量、对象按实例变量）
- 🧩 **小模组**：`Mods/small_mods/<名字>/*.rb` 动态 eval
- 📦 **大模组脚本包**：`Mods/big_mods/<名字>/Data/Scripts.rvdata2`
- 🗃 **平面模组**：`Mods/<名字>/main.rb`（dazashu 格式）
- 🧪 **ConaproRubyCompat**：3.x→1.9 语义、1.9→1.8 语义，失败自动回退
- 🎨 **资源搜索**：图片 / 音频在 Mods 目录里优先查找

## 配套模组（`companion/`）

- `mod_menu.rb` —— 标题界面 **Mods** 菜单（开关模组 / 热重启 / 导入 rb·zip）
- `联机模组同步/mod_sync.rb` —— 联机时房主把模组发给客户端
- `～UI适配/ui_theme.rb` —— 模组窗口套改版 MenuUI 皮肤

## 相关仓库

- 杂项（安装说明 / 包）：<https://github.com/setbook/BS2-Misc>

## License

PolyForm Noncommercial License 1.0.0 —— 见 [LICENSE.md](LICENSE.md)。
