# Conapro ModLoader · Ruby 1.9 版

适用于原版 RPG Maker VX Ace（RGSS3，Ruby 1.9.2）。

## 安装

将 `mod_script.rb` 作为 `Scripts.rvdata2` 的第一个脚本加载（或使用自己的注入方式）。

## 与其它版本的区别

- 与 `ruby31` 版代码同源，只差 `CONAPRO_RUBY_TARGET = "1.9"` 和头注释
- `ConaproRubyCompat`：1.9 环境补 1.8 语义（`String#each`、`Enumerable#count`、`Hash#key?` 等）

## 功能 / 日志

同主 README：[../README.md](../README.md)
