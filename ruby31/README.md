# Conapro ModLoader · Ruby 3.1 版

适用于 mkxp-z / MTool（rgss313），也是 BS2改版 使用的版本。

## 功能

- 加载 `Mods/small_mods/<名字>/*.rb`（小模组，动态 eval）
- 加载 `Mods/big_mods/<名字>/` 的数据（`Data/*.rvdata2` 动态合并，不覆盖原 Data）
- 加载 `Mods/<名字>/main.rb`（平面模组）
- VFS 资源重定向（Graphics / Audio 优先）
- `ConaproRubyCompat`：3.x 模拟 1.9 语义（例如 `String#split` 带块）

## 安装

**PC / Wine（mkxp-z）**

1. 将 `mod_script.rb` 放到游戏根目录
2. 在 `mkxp.json` 的 `preloadScript` 数组末尾加上 `"mod_script.rb"`
3. 重启游戏

**MTool 安卓**

MTool 每次启动都会重写 `mkxp.json`，修改 `preloadScript` 会被覆盖。请改用 `Game.ini`：

- 将 `Game.ini` 的 `Scripts=` 改为 `Data\Scripts_conapro.rvdata2`
- 该引导脚本（由 `bootstrap.rb` 生成）运行时再动态加载真正的 `Data/Scripts.rvdata2` 和 `mod_script.rb`

## 日志

- `small_mod_load.log` / `small_mod_error.log` —— 小模组加载
- `Mods/mod_loader.log` —— 加载器日志
- `conapro_merge.log` —— 大模组合并
- `mod_script_trace.log` —— 启动轨迹

## 相关

- 主 README：[../README.md](../README.md)
- 杂项仓库：<https://github.com/setbook/BS2-Misc>
