# Conapro ModLoader · Ruby 1.8 版

适用于原版 RPG Maker XP / VX（RGSS1 / RGSS2，Ruby 1.8.1）。

## 安装

将 `mod_script.rb` 作为 `Scripts.rvdata2` 的第一个脚本加载。

## 与其它版本的区别

文件顶部内联了 Ruby 1.8 兼容层（1.8.1 缺少的方法都在这里补上）：

- `String#start_with?` / `end_with?`
- `Enumerable#count`
- `Hash#key?`
- `Dir.exist?`

其余功能与其它版本一致。

## 功能 / 日志

同主 README：[../README.md](../README.md)
