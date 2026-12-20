# encoding: utf-8
# ============================================================
#  Conapro 单段引导脚本（bootstrap）
#  由 Game.ini 的 Scripts= 指向本脚本（Data/Scripts_conapro.rvdata2）。
#  它动态加载游戏真正的 Data/Scripts.rvdata2，再加载 mod_script.rb，
#  这样改版更新 Scripts.rvdata2 也不会把加载器冲掉。
# ============================================================
begin
  _conapro_orig = "Data/Scripts.rvdata2"
  _conapro_main = nil
  _conapro_scripts = load_data(_conapro_orig)

  # 让 TDS 的 <Disabled_Scripts> 处理（改 $RGSS_SCRIPTS）作用于我们这份脚本列表
  begin
    $RGSS_SCRIPTS = _conapro_scripts if defined?($RGSS_SCRIPTS)
  rescue Exception
  end

  _conapro_scripts.each do |_id, _name, _z|
    _z = _z.to_s
    next if _z.empty?
    _code = Zlib::Inflate.inflate(_z)
    _code = _code.force_encoding("UTF-8") if _code.respond_to?(:force_encoding)
    if _code =~ /rgss_main/
      _conapro_main = [_id, _name, _code]
      next
    end
    eval(_code, TOPLEVEL_BINDING, _name.to_s, _id.to_i)
  end

  load "mod_script.rb" if File.exist?("mod_script.rb")

  _conapro_wait = 0
  while _conapro_wait < 500 && !$conapro_hook_ready
    sleep 0.01
    _conapro_wait += 1
  end

  if _conapro_main
    eval(_conapro_main[2], TOPLEVEL_BINDING, _conapro_main[1].to_s, _conapro_main[0].to_i)
  else
    rgss_main { SceneManager.run }
  end
rescue Exception => _e
  begin
    File.open("conapro_bootstrap_error.log", "a") do |_f|
      _f.puts "[#{Time.now}] #{_e.class}: #{_e.message}"
      _f.puts _e.backtrace.join("\n")
    end
  rescue Exception
  end
  raise
end
