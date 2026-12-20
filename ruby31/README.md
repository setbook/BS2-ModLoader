# Conapro ModLoader · Ruby 3.1 版

**给 mkxp-z / MTool（rgss313）用的** —— 现在大家玩的 BS2改版 就是这个 🧩

## 它管什么

- 加载 `Mods/small_mods/<名字>/*.rb`（小模组，动态 eval）
- 加载 `Mods/big_mods/<名字>/` 的数据（`Data/*.rvdata2` 动态合并，不覆盖原 Data）
- 加载 `Mods/<名字>/main.rb`（平面模组）
- VFS 资源重定向（Graphics / Audio 优先）
- `ConaproRubyCompat`：3.x 模拟 1.9 语义（比如 `String#split` 带块）

## 安装

**PC / Wine（mkxp-z）**

1. `mod_script.rb` 放游戏根目录
2. `mkxp.json` 的 `preloadScript` 数组末尾加 `"mod_script.rb"`
3. 重启

**MTool 安卓**

MTool 每次启动都会重写 `mkxp.json`，改 `preloadScript` 会被冲掉（别白改了 😅）。所以走 `Game.ini`：

- `Game.ini` 的 `Scripts=` 改成 `Data\Scripts_conapro.rvdata2`
- 这个引导脚本（由 `bootstrap.rb` 生成）运行时再动态加载真正的 `Data/Scripts.rvdata2` 和 `mod_script.rb`

## 日志

- `small_mod_load.log` / `small_mod_error.log` —— 小模组加载
- `Mods/mod_loader.log` —— 加载器日志
- `conapro_merge.log` —— 大模组合并
- `mod_script_trace.log` —— 启动轨迹

## 相关

- 主 README：[../README.md](../README.md)
- 杂项仓库：<https://github.com/setbook/BS2-Misc>
