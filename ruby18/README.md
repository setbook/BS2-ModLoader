# Conapro ModLoader · Ruby 1.8 版

**给原版 RPG Maker XP / VX（RGSS1 / RGSS2，Ruby 1.8.1）用的。**

## 安装

把 `mod_script.rb` 作为 `Scripts.rvdata2` 的**第一个脚本**加载。

## 和别的版本有什么区别

文件顶部**内联了 Ruby 1.8 兼容层**（1.8.1 缺的方法都在这里补上）：

- `String#start_with?` / `end_with?`
- `Enumerable#count`
- `Hash#key?`
- `Dir.exist?`

其余功能和其它版本一致。梗都在这儿了，别拿 1.8 版去跑 3.1 的游戏就行 😄

## 功能 / 日志

同主 README：[../README.md](../README.md)
