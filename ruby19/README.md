# Conapro ModLoader · Ruby 1.9 版

**给原版 RPG Maker VX Ace（RGSS3，Ruby 1.9.2）用的。**

## 安装

把 `mod_script.rb` 作为 `Scripts.rvdata2` 的**第一个脚本**加载（或用你自己的注入方式）。

## 和别的版本有什么区别

- 和 `ruby31` 版代码同源，只差 `CONAPRO_RUBY_TARGET = "1.9"` 和头注释
- `ConaproRubyCompat`：1.9 环境补 1.8 语义（`String#each`、`Enumerable#count`、`Hash#key?` 等）

## 功能 / 日志

同主 README：[../README.md](../README.md)
