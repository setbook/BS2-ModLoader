# encoding: utf-8
# 改版 UI 适配 v2
#  - 模组窗口用改版 MenuUI 的窗口皮肤 + 对话框背景（MsgImage）
#  - 关键修复：不套 MenuUI 的 PatternBitmap 背景
#    （改版会每 4 帧对 PatternBitmap 窗口 refresh，F8 物品列表上千项会卡死）
module ConaproThemeUI
  CLASSES = %w[
    Window_AdminHelp Window_AdminCmd Window_AdminSub
    Window_AdminItemCategory Window_AdminDebugList Window_AdminItemList Window_AdminSkillList
    Window_CheatCommand Window_Cheat_Level Window_Cheat_Gold Window_GetItem
    Window_ModsCommand Window_ModImportList
  ]

  module Mixin
    def initialize(*args, &blk)
      super
      begin
        self.windowskin = MenuUI.windowskin if defined?(MenuUI)
      rescue Exception
      end
    end
  end

  def self.mod_window?(w)
    CLASSES.any? do |n|
      begin
        k = Object.const_get(n)
        k.is_a?(Class) && w.is_a?(k)
      rescue Exception
        false
      end
    end
  rescue Exception
    false
  end

  def self.apply
    return unless defined?(MenuUI)
    CLASSES.each do |n|
      begin
        k = Object.const_get(n)
        next unless k.is_a?(Class)
        next if k.ancestors.include?(Mixin)
        k.prepend(Mixin) if k.respond_to?(:prepend)
      rescue Exception
      end
    end
    begin
      class << MenuUI
        unless method_defined?(:conapro_orig_pattern_window?)
          alias_method :conapro_orig_pattern_window?, :pattern_window?
        end
        def pattern_window?(window)
          return false if ConaproThemeUI.mod_window?(window)
          conapro_orig_pattern_window?(window)
        end
        unless method_defined?(:conapro_orig_dialog_window?)
          alias_method :conapro_orig_dialog_window?, :dialog_window?
        end
        def dialog_window?(window)
          return true if ConaproThemeUI.mod_window?(window)
          conapro_orig_dialog_window?(window)
        end
      end
    rescue Exception
    end
  end
end

ConaproThemeUI.apply
