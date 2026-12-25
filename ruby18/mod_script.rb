







CONAPRO_LOADER_VERSION = "0.4.0"
CONAPRO_RUBY_TARGET = "1.8"




class String
  unless method_defined?(:start_with?)
    def start_with?(*prefixes)
      prefixes.each { |p| return true if self[0, p.to_s.size] == p.to_s }
      false
    end
  end
  unless method_defined?(:end_with?)
    def end_with?(*suffixes)
      suffixes.each do |sfx|
        sfx = sfx.to_s
        return true if sfx.size == 0 || self[-sfx.size, sfx.size] == sfx
      end
      false
    end
  end
end

module Enumerable
  unless method_defined?(:count)
    def count(*args, &block)
      if block
        n = 0
        each { |*x| n += 1 if block.call(*x) }
        n
      elsif args.empty?
        inject(0) { |n, x| n + 1 }
      else
        inject(0) { |n, x| n + (x == args[0] ? 1 : 0) }
      end
    end
  end
end

class Hash
  unless method_defined?(:key?)
    alias key? has_key?
  end
end

class << Dir
  unless method_defined?(:exist?)
    def exist?(path)
      File.directory?(path)
    end
  end
end

class << File
  unless method_defined?(:binwrite)
    def binwrite(path, data)
      File.open(path, "wb") { |f| f.write(data) }
      data.to_s.size
    end
  end
  unless method_defined?(:binread)
    def binread(path)
      File.open(path, "rb") { |f| f.read }
    end
  end
end

begin
  File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] === preload 开始 ===" }
rescue Exception => _e
end







ORIGINAL_MOD_CODE = <<'RUBY'









module ConaproRubyCompat
  def self.log(msg)
    begin
      File.open("conapro_compat.log", "a") { |f| f.puts "[#{Time.now}] #{msg}" }
    rescue Exception
    end
  end

  
  def self.apply_19_semantics
    
    String.class_eval do
      unless method_defined?(:conapro_split_19)
        alias_method :conapro_split_19, :split
      end
      def split(*args, &block)
        conapro_split_19(*args)
      end
    end

    
    Object.const_set(:Fixnum, Integer) unless defined?(Fixnum)
    Object.const_set(:Bignum, Integer) unless defined?(Bignum)
    class << File
      alias_method :exists?, :exist? unless method_defined?(:exists?)
    end
    class << Dir
      alias_method :exists?, :exist? unless method_defined?(:exists?)
    end
    unless Object.method_defined?(:"=~")
      Object.class_eval do
        def =~(other); nil; end
      end
    end
    [:taint, :untaint, :trust, :untrust, :tainted?, :untrusted?].each do |m|
      next if Object.method_defined?(m)
      Object.class_eval do
        define_method(m) { self }
      end
    end
  end

  
  def self.apply_18_semantics
    String.class_eval do
      unless method_defined?(:each)
        def each(&block); each_line(&block); end
      end
      unless method_defined?(:to_a)
        def to_a; lines; end
      end
      unless method_defined?(:start_with?)
        def start_with?(*prefixes)
          prefixes.each { |p| return true if self[0, p.to_s.size] == p.to_s }
          false
        end
      end
      unless method_defined?(:end_with?)
        def end_with?(*suffixes)
          suffixes.each do |s|
            s = s.to_s
            return true if s.size == 0 || self[-s.size, s.size] == s
          end
          false
        end
      end
    end
    unless Enumerable.method_defined?(:count)
      Enumerable.class_eval do
        def count(*args, &block)
          if block
            n = 0
            each { |*x| n += 1 if block.call(*x) }
            n
          elsif args.empty?
            inject(0) { |n, x| n + 1 }
          else
            inject(0) { |n, x| n + (x == args[0] ? 1 : 0) }
          end
        end
      end
    end
    unless Hash.method_defined?(:key?)
      Hash.class_eval { alias_method :key?, :has_key? }
    end
    class << Dir
      unless method_defined?(:exist?)
        def exist?(path); File.directory?(path); end
      end
    end
  end

  def self.install
    v = RUBY_VERSION
    if v >= "3.0"
      begin
        apply_19_semantics
        log("Ruby #{v}: 已应用 1.9 语义兼容层")
      rescue Exception => e
        log("3.x 层失败: #{e.class}: #{e.message}，回退 1.9 层")
        begin
          apply_18_semantics
          log("回退：已应用 1.8 语义兼容层")
        rescue Exception => e2
          log("1.9 层也失败: #{e2.class}: #{e2.message}")
        end
      end
    elsif v >= "1.9"
      begin
        apply_18_semantics
        log("Ruby #{v}: 已应用 1.8 语义兼容层")
      rescue Exception => e
        log("1.9 层失败: #{e.class}: #{e.message}")
      end
    else
      log("Ruby #{v}: 无需兼容层")
    end
  rescue Exception => e
    log("install 异常: #{e.class}: #{e.message}")
  end
end

ConaproRubyCompat.install

CONAPRO_MODS_HOME = "Mods"


module ConaproVFS
  MAP = {}
  DIRS = {}

  def self.build
    MAP.clear
    DIRS.clear
    begin
      ConaproBigMods.roots.each do |root|
        Dir.glob("#{root}**/*").each do |p|
          next unless File.file?(p)
          rel = p.sub(root, "").tr("\\", "/")
          next if rel.empty?
          next if rel.start_with?("Data/", "Graphics/", "Audio/")
          MAP[rel] ||= p
          top = rel.split("/").first
          DIRS[top] = true if top && !top.include?(".")
        end
      end
    rescue
    end
    check_required
  end

  def self.resolve(path)
    return path unless path.is_a?(String)
    key = path.to_s.tr("\\", "/").sub(%r{^\./}, "")
    MAP[key] || path
  end

  def self.check_required
    begin
      ConaproBigMods.roots.each do |root|
        req = File.join(root, "required_files.txt")
        next unless File.exist?(req)
        File.readlines(req).each do |line|
          name = line.strip
          next if name.empty? || name.start_with?("#")
          have = MAP[name]
          ok = have && File.file?(have)
          ok ||= File.file?(name)
          unless ok
            mod = File.basename(root.chomp("/"))
            raise "模块 [#{mod}] 缺少必需文件: #{name}（模组和游戏根目录都没有）"
          end
        end
      end
    rescue => e
      begin
        File.open("conapro_vfs_error.log", "a") { |f| f.puts "[#{Time.now}] #{e.message}" }
      rescue
      end
      raise e
    end
  end
end

if defined?(File)
  class << File
    unless method_defined?(:conapro_vfs_open)
      alias_method :conapro_vfs_open, :open
      alias_method :conapro_vfs_read, :read
      alias_method :conapro_vfs_binread, :binread
      alias_method :conapro_vfs_exist, :exist?
      alias_method :conapro_vfs_file, :file?
      alias_method :conapro_vfs_readlines, :readlines
    end
    def open(name, *args, &blk)
      conapro_vfs_open(ConaproVFS.resolve(name), *args, &blk)
    end
    def read(name, *args)
      p = ConaproVFS.resolve(name)
      if args.last.is_a?(Hash)
        h = args.pop
        s = conapro_vfs_read(p, *args)
        enc = h[:encoding] || h["encoding"]
        if enc && s.respond_to?(:force_encoding)
          begin
            s = s.dup if s.frozen?
            s.force_encoding(enc)
          rescue
          end
        end
        s
      else
        conapro_vfs_read(p, *args)
      end
    end
    def binread(name, *args)
      conapro_vfs_binread(ConaproVFS.resolve(name), *args)
    end
    def exist?(name)
      conapro_vfs_exist(ConaproVFS.resolve(name))
    end
    def file?(name)
      conapro_vfs_file(ConaproVFS.resolve(name))
    end
    def readlines(name, *args)
      p = ConaproVFS.resolve(name)
      if args.last.is_a?(Hash)
        h = args.pop
        chomp = h[:chomp] || h["chomp"]
        lines = conapro_vfs_readlines(p, *args)
        if chomp
          lines = lines.map { |l| l.to_s.chomp }
        end
        enc = h[:encoding] || h["encoding"]
        if enc
          lines = lines.map do |l|
            begin
              l = l.dup if l.frozen?
              l.force_encoding(enc)
            rescue
              l
            end
          end
        end
        lines
      else
        conapro_vfs_readlines(p, *args)
      end
    end
  end
end

if defined?(Dir)
  class << Dir
    unless method_defined?(:conapro_vfs_dir_exist)
      alias_method :conapro_vfs_dir_exist, :exist?
    end
    def exist?(name)
      begin
        return true if ConaproVFS::DIRS[name.to_s.tr("\\", "/").sub(%r{^\./}, "")]
      rescue
      end
      conapro_vfs_dir_exist(name)
    end
  end
end


module ConaproAutoInstall
  MARK = "autoinstall.ok"

  def self.copy_tree(src_dir, dst_dir)
    Dir.glob("#{src_dir}/**/*").each do |path|
      next unless File.file?(path)
      rel = path.sub("#{src_dir}/", "")
      target = File.join(dst_dir, rel)
      dir = File.dirname(target)
      unless Dir.exist?(dir)
        parts = dir.split("/")
        cur = nil
        parts.each do |p|
          cur = cur ? File.join(cur, p) : p
          Dir.mkdir(cur) unless Dir.exist?(cur)
        end
      end
      begin
        File.binwrite(target, File.binread(path))
      rescue
      end
    end
  end

  STANDARD_DIRS = ["Data", "Graphics", "Audio", "Movies", "System", "Mods",
                   "Font", "UserData", "_MtoolScripts", "event", "Text", "Log"]

  
  def self.extras(md)
    Dir.glob("#{md}/*").sort.each do |p|
      next unless File.directory?(p)
      n = File.basename(p)
      next if STANDARD_DIRS.include?(n)
      copy_tree(p, n)
    end
    
    req = File.join(md, "required_dirs.txt")
    if File.exist?(req)
      File.readlines(req).each do |line|
        name = line.strip
        next if name.empty? || name.start_with?("#")
        Dir.mkdir(name) unless Dir.exist?(name)
      end
    end
  rescue
  end

  def self.run
    base = "#{CONAPRO_MODS_HOME}/big_mods"
    return 0 unless Dir.exist?(base)
    count = 0
    Dir.glob("#{base}/*/").sort.each do |md|
      name = File.basename(md.chomp("/"))
      next if File.exist?(File.join(md, MARK))
      next unless File.exist?(File.join(md, "Data", "Scripts.rvdata2"))
      next if File.exist?(File.join(md, "overlay.txt"))
      backup = "Data_原版备份"
      Dir.mkdir(backup) unless Dir.exist?(backup)
      Dir.glob(File.join(md, "Data", "*.rvdata2")).each do |src|
        fn = File.basename(src)
        dst = File.join("Data", fn)
        begin
          next if File.exist?(dst) && File.size(src) < File.size(dst)
          if File.exist?(dst) && !File.exist?(File.join(backup, fn))
            File.binwrite(File.join(backup, fn), File.binread(dst))
          end
          File.binwrite(dst, File.binread(src))
        rescue
        end
      end
      g = File.join(md, "Graphics")
      copy_tree(g, "Graphics") if Dir.exist?(g)
      begin
        File.open(File.join(md, MARK), "w") { |f| f.puts "installed #{Time.now}" }
      rescue
      end
      begin
        File.open("conapro_merge.log", "a") do |lg|
          lg.puts "[#{Time.now}] 自动覆盖安装: #{name}（脚本类改动若未生效请重启游戏一次）"
        end
      rescue
      end
      count += 1
    end
    count
  end
end

unless $original_load_data
  begin
    $original_load_data = method(:load_data)
  rescue Exception
    $original_load_data = nil
  end
end

module ConaproBigMods
  def self.mod_dir?(p)
    File.directory?(p) &&
      (File.directory?(File.join(p, "Data")) ||
       File.directory?(File.join(p, "Graphics")) ||
       File.directory?(File.join(p, "Audio")))
  end

  
  def self.discovered
    base = "#{CONAPRO_MODS_HOME}/big_mods"
    list = []
    list << "#{base}/" if File.directory?(File.join(base, "Data"))
    Dir.glob("#{base}/*/").sort.each do |d|
      n = File.basename(d.chomp("/"))
      next if n.start_with?("!") || n.end_with?(".disabled")
      next if File.exist?(File.join(d, "autoinstall.ok"))
      list << d if mod_dir?(d)
    end
    Dir.glob("#{CONAPRO_MODS_HOME}/*/").sort.each do |d|
      name = File.basename(d.chomp("/"))
      next if name == "big_mods" || name == "small_mods"
      next if name.start_with?("!") || name.end_with?(".disabled")
      list << d if mod_dir?(d)
    end
    list
  end

  ASSET_CONFLICTS = {}

  def self.note_asset_conflict(dir, name, root)
    key = File.join(dir, name)
    (ASSET_CONFLICTS[key] ||= []) << root
  end

  
  def self.report!
    File.open("conapro_merge.log", "a") do |lg|
      mods = roots
      lg.puts "[#{Time.now}] 发现模组 #{mods.size} 个"
      mods.each do |m|
        files = Dir.glob("#{m}**/*").count { |f| File.file?(f) }
        lg.puts "    #{File.basename(m.chomp('/'))}  文件 #{files}"
      end
      unless ASSET_CONFLICTS.empty?
        lg.puts "    资源同名冲突 #{ASSET_CONFLICTS.size} 处（取优先级高者）："
        ASSET_CONFLICTS.each do |k, roots|
          lg.puts "      #{k}  ← #{roots.map { |r| File.basename(r.chomp('/')) }.join(', ')}"
        end
      end
    end
  rescue
  end

  
  def self.roots
    found = discovered
    order_file = "#{CONAPRO_MODS_HOME}/load_order.txt"
    return found unless File.exist?(order_file)
    order = File.readlines(order_file).map { |l| l.strip }.reject { |l| l.empty? || l.start_with?("#") }
    ordered = []
    order.each do |name|
      hit = found.find { |d| File.basename(d.chomp("/")) == name }
      ordered << hit if hit
    end
    ordered + (found - ordered)
  end
end


module ConaproMerge
  CONFLICTS = []

  def self.eq?(x, y)
    begin
      Marshal.dump(x) == Marshal.dump(y)
    rescue
      x.equal?(y)
    end
  end

  
  def self.overrides
    @overrides ||= (begin
      h = {}
      f = "Mods/merge_overrides.txt"
      if File.exist?(f)
        File.readlines(f).each do |line|
          line = line.strip
          next if line.empty? || line.start_with?("#")
          k, v = line.split("=", 2)
          h[k.strip] = v.strip if k && v
        end
      end
      h
    rescue
      {}
    end)
  end

  
  def self.merge_table(base, a, b, path)
    xs = [a.xsize, b.xsize, base ? base.xsize : 0].max
    ys = [a.ysize, b.ysize, base ? base.ysize : 0].max
    zs = [a.zsize, b.zsize, base ? base.zsize : 0].max
    out = Table.new(xs, ys, zs)
    zs.times do |z|
      ys.times do |y|
        xs.times do |x|
          bv = (base && x < base.xsize && y < base.ysize && z < base.zsize) ? base[x, y, z] : nil
          av = (x < a.xsize && y < a.ysize && z < a.zsize) ? a[x, y, z] : nil
          ev = (x < b.xsize && y < b.ysize && z < b.zsize) ? b[x, y, z] : nil
          out[x, y, z] = merge3(bv, av, ev, "#{path}[#{x},#{y},#{z}]")
        end
      end
    end
    out
  end

  
  def self.merge_color(base, a, b, path)
    out = Color.new
    [:red, :green, :blue, :alpha].each do |ch|
      bv = base ? base.send(ch) : nil
      av = a.send(ch)
      ev = b.send(ch)
      out.send("#{ch}=", merge3(bv, av, ev, "#{path}.#{ch}"))
    end
    out
  end

  
  def self.merge_tone(base, a, b, path)
    out = Tone.new
    [:red, :green, :blue, :gray].each do |ch|
      bv = base ? base.send(ch) : nil
      av = a.send(ch)
      ev = b.send(ch)
      out.send("#{ch}=", merge3(bv, av, ev, "#{path}.#{ch}"))
    end
    out
  end

  def self.pick(path, base, a, b)
    rule = overrides[path]
    case rule
    when "2" then return b
    when "1" then return a
    when "sum" then return a + b if a.is_a?(Numeric) && b.is_a?(Numeric)
    when "max" then return (a > b ? a : b) if a.is_a?(Comparable) && b.class == a.class
    when "min" then return (a < b ? a : b) if a.is_a?(Comparable) && b.class == a.class
    end
    CONFLICTS << [path, a, b]
    a
  end

  def self.merge3(base, a, b, path)
    
    return a if b.nil?
    return b if a.nil?
    
    if a.is_a?(Array) && b.is_a?(Array)
      bs = base.is_a?(Array) ? base.size : 0
      n = [a.size, b.size, bs].max
      out = []
      (0...n).each do |k|
        bv = k < bs ? base[k] : nil
        av = k < a.size ? a[k] : nil
        ev = k < b.size ? b[k] : nil
        out << merge3(bv, av, ev, "#{path}[#{k}]")
      end
      return out
    end
    return b if eq?(a, base)
    return a if eq?(b, base)
    return a if eq?(a, b)

    
    if a.is_a?(Array) && b.is_a?(Array) && (base.nil? || base.is_a?(Array))
      n = [a.size, b.size, base ? base.size : 0].max
      out = []
      (0...n).each do |k|
        bv = base && k < base.size ? base[k] : nil
        av = k < a.size ? a[k] : nil
        ev = k < b.size ? b[k] : nil
        out << merge3(bv, av, ev, "#{path}[#{k}]")
      end
      return out
    end

    
    if defined?(Table) && a.is_a?(Table) && b.is_a?(Table)
      return merge_table(base, a, b, path)
    end
    if defined?(Color) && a.is_a?(Color) && b.is_a?(Color)
      return merge_color(base, a, b, path)
    end
    if defined?(Tone) && a.is_a?(Tone) && b.is_a?(Tone)
      return merge_tone(base, a, b, path)
    end

    
    if a.is_a?(Hash) && b.is_a?(Hash) && (base.nil? || base.is_a?(Hash))
      out = {}
      keys = a.keys | b.keys
      keys.each do |k|
        bv = base && base.key?(k) ? base[k] : nil
        out[k] = merge3(bv, a[k], b[k], "#{path}.#{k}")
      end
      return out
    end

    
    if !base.nil? && a.class == b.class && b.class == base.class &&
       !a.is_a?(Numeric) && !a.is_a?(String) && !a.is_a?(Symbol) && !a.is_a?(TrueClass) &&
       !a.is_a?(FalseClass) && !a.is_a?(NilClass) && a.respond_to?(:instance_variables)
      ivs = a.instance_variables | b.instance_variables
      ivs.each do |iv|
        va = a.instance_variable_get(iv)
        vb = b.instance_variable_get(iv)
        vbase = base.instance_variable_get(iv) rescue nil
        a.instance_variable_set(iv, merge3(vbase, va, vb, "#{path}@#{iv}"))
      end
      return a
    end

    pick(path, base, a, b)
  end
end

def load_data(filename)
  unless defined?(CONAPRO_MODS_HOME) && Dir.exist?(CONAPRO_MODS_HOME)
    return $original_load_data.call(filename)
  end
  
  if filename.to_s.start_with?("Mods")
    return Marshal.load(File.binread(filename))
  end
  hits = ConaproBigMods.roots.map { |r| File.join(r, filename) }.select { |f| File.exist?(f) }
  begin
    base = $original_load_data.call(filename)
  rescue
    base = nil
  end
  return base if hits.empty?
  acc = base
  hits.each do |f|
    begin
      mod = Marshal.load(File.binread(f))
      acc = ConaproMerge.merge3(base, acc, mod, filename)
    rescue ScriptError, StandardError => e
      File.open("conapro_merge.log", "a") { |lg| lg.puts "[错误] #{f}: #{e.message}" }
    end
  end
  if ConaproMerge::CONFLICTS.size > 0
    File.open("conapro_merge.log", "a") do |lg|
      lg.puts "[#{Time.now}] #{filename} 冲突 #{ConaproMerge::CONFLICTS.size} 处（已按优先级保留）"
      ConaproMerge::CONFLICTS.first(20).each do |c|
        lg.puts "    路径: #{c[0]}"
        lg.puts "      前一个模组: #{c[1].inspect[0, 120]}"
        lg.puts "      后一个模组: #{c[2].inspect[0, 120]}"
      end
    end
    ConaproMerge::CONFLICTS.clear
  end
  acc
end
RUBY

EARLY_MOD_CODE = <<'RUBY'

module FlatModAssets
  SKIP = %w[big_mods small_mods big_mods_disabled]
  def self.dirs
    return [] unless defined?(CONAPRO_MODS_HOME) && Dir.exist?(CONAPRO_MODS_HOME)
    Dir.glob("#{CONAPRO_MODS_HOME}/*/").sort.select do |d|
      b = File.basename(d.chomp('/'))
      !SKIP.include?(b) && !b.start_with?('.') && !b.start_with?('_') &&
        Dir.exist?(File.join(d, "assets"))
    end
  end
  def self.find(rel_dir, base, exts)
    dirs.each do |d|
      target = File.join(d, "assets", rel_dir)
      next unless Dir.exist?(target)
      exts.each do |ext|
        path = File.join(target, base + ext)
        return path if File.exist?(path)
      end
    end
    nil
  end
end


module ImageSearch
  EXTENSIONS = ['.png', '.bmp', '.jpg', '.jpeg', '.gif']
  def self.find_path(filename)
    return nil if filename.nil? || filename.empty?
    path = filename.to_s.tr('\\', '/')
    if path.include?('/')
      dir = File.dirname(path)
      base = File.basename(path, ".*")
    else
      return nil
    end

    small_base = "#{CONAPRO_MODS_HOME}/small_mods/"
    if Dir.exist?(small_base)
      Dir.glob("#{small_base}*/").each do |mod_dir|
        target_dir = File.join(mod_dir, dir)
        next unless Dir.exist?(target_dir)
        EXTENSIONS.each do |ext|
          full_path = File.join(target_dir, base + ext)
          return full_path if File.exist?(full_path)
        end
      end
    end

    if defined?(FlatModAssets)
      fp = FlatModAssets.find(dir, base, EXTENSIONS)
      return fp if fp
    end

    ConaproBigMods.roots.each do |root|
      big_dir = File.join(root, dir)
      next unless Dir.exist?(big_dir)
      EXTENSIONS.each do |ext|
        full_path = File.join(big_dir, base + ext)
        next unless File.exist?(full_path)
        ConaproBigMods.note_asset_conflict(dir, base + ext, root) if ConaproBigMods.respond_to?(:note_asset_conflict)
        return full_path
      end
    end
    nil
  end
end


class << Cache
  alias_method :mod_load_bitmap, :load_bitmap unless method_defined?(:mod_load_bitmap)

  def load_bitmap(folder_name, filename, hue = 0)
    return empty_bitmap if filename.nil? || filename.empty?
    found = mod_bitmap(folder_name, filename, hue)
    return found if found
    mod_load_bitmap(folder_name, filename, hue)
  end

  
  def mod_bitmap(folder_name, filename, hue)
    return nil unless defined?(CONAPRO_MODS_HOME) && Dir.exist?(CONAPRO_MODS_HOME)
    subdir = folder_name.to_s.sub(/\AGraphics\//, '').sub(%r{/+\z}, '')
    exts = ['.png', '.bmp', '.jpg', '.jpeg', '.gif']
    small_base = "#{CONAPRO_MODS_HOME}/small_mods/"
    if Dir.exist?(small_base)
      Dir.glob("#{small_base}*/").each do |mod_dir|
        graphics_dir = File.join(mod_dir, "Graphics")
        next unless Dir.exist?(graphics_dir)
        search_dir = File.join(graphics_dir, subdir)
        next unless Dir.exist?(search_dir)
        exts.each do |ext|
          mp = File.join(search_dir, filename + ext)
          return((hue == 0) ? normal_bitmap(mp) : hue_changed_bitmap(mp, hue)) if File.exist?(mp)
        end
      end
    end
    if defined?(FlatModAssets)
      fp = FlatModAssets.find("Graphics/#{subdir}", filename, exts)
      return((hue == 0) ? normal_bitmap(fp) : hue_changed_bitmap(fp, hue)) if fp
    end
    big_path = "#{CONAPRO_MODS_HOME}/big_mods"
    if Dir.exist?(big_path)
      mod_folder = "#{big_path}/#{folder_name}/"
      if Dir.exist?(mod_folder)
        exts.each do |ext|
          mp = mod_folder + filename + ext
          return((hue == 0) ? normal_bitmap(mp) : hue_changed_bitmap(mp, hue)) if File.exist?(mp)
        end
      end
    end
    nil
  rescue Exception => e
    begin
      File.open("mods_vfs_error.log", "a") { |f| f.puts "[#{Time.now}] load_bitmap: #{e.class}: #{e.message}" }
    rescue Exception
    end
    nil
  end
end

module AudioSearch
  EXTENSIONS = ['.ogg', '.wav', '.mid', '.mp3']
  def self.find_path(name, audio_type)
    return nil if name.nil? || name.empty?
    return nil unless defined?(CONAPRO_MODS_HOME) && Dir.exist?(CONAPRO_MODS_HOME)
    small_base = "#{CONAPRO_MODS_HOME}/small_mods/"
    if Dir.exist?(small_base)
      Dir.glob("#{small_base}*/").each do |mod_dir|
        audio_dir = File.join(mod_dir, "Audio", audio_type)
        next unless Dir.exist?(audio_dir)
        EXTENSIONS.each do |ext|
          path = File.join(audio_dir, name + ext)
          return path if File.exist?(path)
        end
      end
    end
    if defined?(FlatModAssets)
      fp = FlatModAssets.find(File.join("Audio", audio_type), name, EXTENSIONS)
      return fp if fp
    end
    ConaproBigMods.roots.each do |root|
      big_audio = File.join(root, "Audio", audio_type)
      next unless Dir.exist?(big_audio)
      EXTENSIONS.each do |ext|
        path = File.join(big_audio, name + ext)
        return path if File.exist?(path)
      end
    end
    nil
  end
end

module Audio
  class << self
    unless method_defined?(:original_bgm_play)
      alias original_bgm_play bgm_play
      alias original_bgs_play bgs_play
      alias original_me_play me_play
      alias original_se_play se_play
    end

    def bgm_play(filename, volume = 80, pitch = 100, pos = 0)
      mod_path = AudioSearch.find_path(filename, "BGM")
      mod_path ? original_bgm_play(mod_path, volume, pitch, pos) : original_bgm_play(filename, volume, pitch, pos)
    end

    def bgs_play(filename, volume = 80, pitch = 100, pos = 0)
      mod_path = AudioSearch.find_path(filename, "BGS")
      mod_path ? original_bgs_play(mod_path, volume, pitch, pos) : original_bgs_play(filename, volume, pitch, pos)
    end

    def me_play(filename, volume = 80, pitch = 100)
      mod_path = AudioSearch.find_path(filename, "ME")
      mod_path ? original_me_play(mod_path, volume, pitch) : original_me_play(filename, volume, pitch)
    end

    def se_play(filename, volume = 80, pitch = 100)
      mod_path = AudioSearch.find_path(filename, "SE")
      mod_path ? original_se_play(mod_path, volume, pitch) : original_se_play(filename, volume, pitch)
    end
  end
end


class << Bitmap
  unless method_defined?(:original_new)
    alias original_new new
  end
  def new(*args)
    if args.size == 1 && args[0].is_a?(String)
      mod_path = ImageSearch.find_path(args[0])
      return original_new(mod_path) if mod_path
    end
    original_new(*args)
  end
end
RUBY

LATE_MOD_CODE = <<'RUBY'
CONAPRO_MODS_HOME = "Mods"


begin
  module ModLoader
    VERSION = "0.4.0".freeze
    LOG_PATH = "Mods/mod_loader.log"
    @loaded = []
    @errors = []
    @notes  = []
    class << self
      attr_reader :loaded, :errors, :notes
      def log(msg)
        line = "[#{Time.now.strftime('%Y-%m-%d %H:%M:%S')}] #{msg}"
        File.open(LOG_PATH, "a") { |f| f.puts(line) } rescue nil
        puts line rescue nil
      end
      def note(msg)
        @notes << msg.to_s
        log(msg)
      end
      def record_load(name)
        @loaded << name.to_s
        log("[load] #{name}")
      end
      def record_error(name, e)
        @errors << [name.to_s, e.message]
        log("[error] #{name}: #{e.class}: #{e.message}")
      end

      
      def mod_meta(dir)
        h = {}
        f = File.join(dir, "mod.ini")
        if File.exist?(f)
          File.readlines(f).each do |line|
            line = line.strip
            next if line.empty? || line.start_with?("#") || line.start_with?(";")
            k, v = line.split("=", 2)
            h[k.strip] = v.to_s.strip if k
          end
        end
        h
      rescue Exception
        {}
      end

      def read_ini(path)
        h = {}
        if File.exist?(path)
          File.readlines(path).each do |line|
            line = line.strip
            next if line.empty? || line.start_with?("#") || line.start_with?(";")
            k, v = line.split("=", 2)
            h[k.strip] = v.to_s.strip if k
          end
        end
        h
      rescue Exception
        {}
      end

      def coerce(type, value)
        case type.to_s
        when "bool" then %w[1 true yes on].include?(value.to_s.strip.downcase)
        when "int" then value.to_i
        when "float" then value.to_f
        else value.to_s
        end
      end

      def load_settings(dir)
        schema = File.join(dir, "settings.schema")
        ini = File.join(dir, "settings.ini")
        order = []
        defaults = {}
        if File.exist?(schema)
          File.readlines(schema).each do |line|
            line = line.strip
            next if line.empty? || line.start_with?("#")
            parts = line.split("|").map { |x| x.strip }
            key = parts[0]
            next if key.nil? || key.empty?
            type = parts[2].to_s
            order << [key, type]
            defaults[key] = coerce(type, parts[3].to_s)
          end
        end
        user = read_ini(ini)
        vals = {}
        order.each do |key, type|
          vals[key] = user.key?(key) ? coerce(type, user[key]) : defaults[key]
        end
        user.each { |k, v| vals[k] = v unless vals.key?(k) }
        vals
      rescue Exception
        {}
      end

      def settings
        @settings ||= {}
      end

      def settings=(v)
        @settings = v
      end

      def key_code(name)
        s = name.to_s.strip.upcase
        return nil if s.empty?
        s.to_sym
      end

      def mod_enabled_ids
        ids = {}
        Dir.glob("Mods/small_mods/*/mod.ini").each do |f|
          m = mod_meta(File.dirname(f))
          ids[m["id"]] = true if m["id"] && m["enabled"].to_s.downcase != "false"
        end
        Dir.glob("Mods/*/mod.ini").each do |f|
          m = mod_meta(File.dirname(f))
          ids[m["id"]] = true if m["id"] && m["enabled"].to_s.downcase != "false"
        end
        ids
      rescue Exception
        {}
      end

      def requirements_ok?(dir)
        meta = mod_meta(dir)
        req = meta["requires"].to_s.strip
        return true if req.empty?
        ids = mod_enabled_ids
        missing = req.split(",").map { |x| x.strip }.reject { |x| x.empty? || ids[x] }
        unless missing.empty?
          log("[requires] #{File.basename(dir)} 缺少前置: #{missing.join(', ')}")
          return false
        end
        true
      rescue Exception
        true
      end

    end
    class Hotkey
      def initialize(key)
        @key = ModLoader.key_code(key)
      end
      def trigger?
        return false unless @key
        begin
          if defined?(::Keyboard) && ::Keyboard.respond_to?(:trigger?)
            return true if ::Keyboard.trigger?(@key)
          end
        rescue Exception
        end
        begin
          Input.trigger?(@key)
        rescue Exception
          false
        end
      end
    end
  end
rescue => e
end


begin
  puts "Conapro ModLoader 正在初始化..."
  begin
    ModLoader.log("[init] Conapro ModLoader #{ModLoader::VERSION} / Ruby #{RUBY_VERSION} / target #{defined?(CONAPRO_RUBY_TARGET) ? CONAPRO_RUBY_TARGET : '?'}") if defined?(ModLoader)
  rescue Exception
  end
  begin
    ConaproVFS.build if defined?(ConaproVFS)
  rescue
  end
  begin
    
    installed = 0
    puts "自动安装覆盖型模组 #{installed} 个" if installed.to_i > 0
  rescue
  end
  begin
    ConaproBigMods.report! if defined?(ConaproBigMods) && ConaproBigMods.respond_to?(:report!)
  rescue
  end
  if Dir.exist?(CONAPRO_MODS_HOME)
    mod_folder = "#{CONAPRO_MODS_HOME}/small_mods/"
    if Dir.exist?(mod_folder)
      mod_files = Dir.glob("#{mod_folder}*/*.rb")
      puts "找到小Mod文件: #{mod_files}"
      mod_files.each do |mod_file|
        begin
          _mdir = File.dirname(mod_file)
          _meta = ModLoader.mod_meta(_mdir)
          if _meta["enabled"].to_s.downcase == "false"
            ModLoader.log("[skip] #{File.basename(mod_file)} (enabled=false)")
            next
          end
          unless ModLoader.requirements_ok?(_mdir)
            next
          end
          ModLoader.settings = ModLoader.load_settings(_mdir)
          content = File.open(mod_file, 'rb') { |f| f.read }
          eval(content, TOPLEVEL_BINDING, mod_file, 1)
          File.open("small_mod_load.log", "a") do |log|
            log.puts "[#{Time.now}] [✓] 成功加载小Mod: #{File.basename(mod_file)}"
          end
        rescue ScriptError, StandardError => e
          File.open("small_mod_error.log", "a") do |log|
            log.puts "[#{Time.now}] [✗] 小Mod加载失败: #{File.basename(mod_file)}"
            log.puts "    错误: #{e.message}"
          end
        end
      end
    end
  end
end



begin
  if Dir.exist?(CONAPRO_MODS_HOME)
    flat_dirs = Dir.glob("#{CONAPRO_MODS_HOME}/*/").sort.select do |d|
      b = File.basename(d.chomp('/'))
      next false if %w[big_mods small_mods big_mods_disabled].include?(b)
      next false if b.start_with?('.') || b.start_with?('_')
      File.exist?(File.join(d, "main.rb"))
    end
    unless flat_dirs.empty?
      puts "找到平面格式 mod: #{flat_dirs.size} 个"
      flat_dirs.each do |d|
        name = File.basename(d.chomp('/'))
        begin
          _mdir = d.chomp('/')
          _meta = (ModLoader.mod_meta(_mdir) rescue {})
          if _meta["enabled"].to_s.downcase == "false"
            ModLoader.log("[skip] #{name} (enabled=false)") if defined?(ModLoader)
            next
          end
          if defined?(ModLoader) && ModLoader.respond_to?(:requirements_ok?) && !ModLoader.requirements_ok?(_mdir)
            next
          end
          ModLoader.settings = ModLoader.load_settings(_mdir) if defined?(ModLoader) && ModLoader.respond_to?(:load_settings)
          code = File.open(File.join(d, "main.rb"), "rb") { |f| f.read }
          eval(code, TOPLEVEL_BINDING, "Mods/#{name}/main.rb", 1)
          ModLoader.record_load(name) if defined?(ModLoader)
        rescue ScriptError, StandardError => e
          ModLoader.record_error(name, e) if defined?(ModLoader)
          puts "[flat] #{name} 加载失败: #{e.message}"
        end
      end
    end
  end
rescue => e
end


if defined?(CONAPRO_MODS_HOME) && Dir.exist?(CONAPRO_MODS_HOME)
  big_script_paths = ConaproBigMods.roots.map { |r| File.join(r, "Data", "Scripts.rvdata2") }.select { |f| File.exist?(f) }
  if big_script_paths.size > 0
    puts "检测到 #{big_script_paths.size} 个大 Mod 脚本包，按顺序加载..."
    begin
      existing_names = []
      if defined?($RGSS_SCRIPTS) && $RGSS_SCRIPTS.is_a?(Array)
        existing_names = $RGSS_SCRIPTS.map { |x| x[1] }
        puts "原版已有 #{existing_names.size} 个脚本"
      end
      loaded_count = 0
      skipped_count = 0
      big_script_paths.each do |path|
        _root = File.dirname(File.dirname(path))
        overlay = File.exist?(File.join(_root, "overlay.txt"))
        puts "→ 脚本包: #{path}#{overlay ? ' [overlay]' : ''}"
        begin
          scripts = load_data(path)
        rescue ScriptError, StandardError => e
          puts "  [错误] 读取失败: #{e.message}"
          next
        end
        begin
          _names = scripts.map { |x| x[1] }
          _dup = (_names & existing_names).size
          if _names.size > 0 && _dup.to_f / _names.size > 0.5
            File.open("conapro_merge.log", "a") do |lg|
              lg.puts "[#{Time.now}] [警告] 整包替换型模组：#{path}"
              lg.puts "    同名脚本 #{_dup}/#{_names.size}，已跳过同名脚本"
              lg.puts "    这类模组建议按作者方式覆盖安装 Data 文件"
            end
            puts "  [警告] 整包替换型（同名 #{_dup}/#{_names.size}），同名脚本跳过"
          end
        rescue
        end
        scripts.each do |id, name, zlib_code|
          dup = existing_names.include?(name)
          label = dup ? "#{name}@mod#{loaded_count + skipped_count}" : name
          begin
            code = Zlib::Inflate.inflate(zlib_code)
            code = code.force_encoding("UTF-8") if code.respond_to?(:force_encoding)
            $conapro_script_defs ||= {}
            defs = code.scan(/^\s*def\s+(?:self\.)?([A-Za-z_][A-Za-z0-9_]*[?!]?)/).flatten.uniq
            
            if overlay && (name.to_s.empty? || name.to_s == ".rb" || name.to_s == "Main" ||
                           code =~ /rgss_main|SceneManager\.run/)
              File.open("conapro_merge.log", "a") do |lg|
                lg.puts "[#{Time.now}] overlay 跳过引导脚本 #{name.inspect}"
              end
              skipped_count += 1
              next
            end
            if dup && !overlay && !($CONAPRO_OVERLAY_SCRIPTS)
              File.open("conapro_merge.log", "a") do |lg|
                lg.puts "[#{Time.now}] 跳过同名脚本 #{name}（整包替换型模组请用覆盖安装）"
              end
              skipped_count += 1
              next
            end
            if dup
              old_defs = $conapro_script_defs[name] || []
              overlap = defs & old_defs
              if overlap.any?
                File.open("conapro_merge.log", "a") do |lg|
                  lg.puts "[#{Time.now}] 脚本重叠 #{name}: #{overlap.first(12).join(', ')}（后加载覆盖）"
                end
                puts "  [重叠] #{name}: #{overlap.first(5).join(', ')}"
              end
              $conapro_script_defs[name] = (old_defs + defs).uniq
            else
              $conapro_script_defs[name] = defs
            end
            puts dup ? "  [叠加] #{name}" : "  [加载] #{name}"
            eval(code, TOPLEVEL_BINDING, label, id)
            existing_names << name unless dup
            loaded_count += 1
          rescue ScriptError, StandardError => e
            skipped_count += 1
            puts "  [错误] #{name}: #{e.message}"
          end
        end
      end
      File.open("big_mod_load.log", "a") do |log|
        log.puts "[#{Time.now}] [✓] 大Mod脚本加载完成: 成功 #{loaded_count} 个, 跳过 #{skipped_count} 个"
      end
      puts "大 Mod 脚本处理完成：加载 #{loaded_count} 个，跳过 #{skipped_count} 个。"
    rescue => e
      File.open("big_mod_error.log", "a") do |log|
        log.puts "[#{Time.now}] [✗] 大Mod脚本加载失败: #{e.message}"
      end
    end
  end
end


class RPG::BGM < RPG::AudioFile
  unless method_defined?(:mod_play)
    alias mod_play play
  end
  def play(pos=0)
    if @name.empty?
      Audio.bgm_stop
      @@last = RPG::BGM.new
    else
      mod_path = AudioSearch.find_path(@name, "BGM")
      if mod_path
        Audio.bgm_play(mod_path, @volume, @pitch, pos)
      else
        mod_play(pos)
      end
      @@last = self.clone
    end
  end
end
class RPG::BGS < RPG::AudioFile
  unless method_defined?(:mod_play)
    alias mod_play play
  end
  def play(pos=0)
    if @name.empty?
      Audio.bgs_stop
      @@last = RPG::BGS.new
    else
      mod_path = AudioSearch.find_path(@name, "BGS")
      if mod_path
        Audio.bgs_play(mod_path, @volume, @pitch, pos)
      else
        mod_play(pos)
      end
      @@last = self.clone
    end
  end
end
class RPG::ME < RPG::AudioFile
  unless method_defined?(:mod_play)
    alias mod_play play
  end
  def play
    if @name.empty?
      Audio.me_stop
      @@last = RPG::ME.new
    else
      mod_path = AudioSearch.find_path(@name, "ME")
      if mod_path
        Audio.me_play(mod_path, @volume, @pitch)
      else
        mod_play
      end
    end
  end
end
class RPG::SE < RPG::AudioFile
  unless method_defined?(:mod_play)
    alias mod_play play
  end
  def play
    unless @name.empty?
      mod_path = AudioSearch.find_path(@name, "SE")
      if mod_path
        Audio.se_play(mod_path, @volume, @pitch)
      else
        mod_play
      end
    end
  end
end

RUBY







$mod_loaded = false

Thread.new do
  begin
    File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] thread: 启动" }
  rescue Exception
  end
  
  begin
    eval(ORIGINAL_MOD_CODE, TOPLEVEL_BINDING)
    File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] thread: ORIGINAL 完成" }
  rescue Exception => e
    begin
      File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] thread: ORIGINAL 失败 #{e.class}: #{e.message}" }
    rescue Exception
    end
    raise
  end

  
  loop do
    break if Object.const_defined?(:Graphics) && Object.const_defined?(:Scene_Base) && Object.const_defined?(:Scene_Title)
    Thread.pass
  end

  
  begin
    File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] thread: 开始 hook Scene_Title" }
  rescue Exception
  end
  Scene_Title.class_eval do
    unless method_defined?(:conapro_original_start)
      alias conapro_original_start start
    end
    def start
      unless $mod_loaded
        begin
          File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] start: 进入 mod 加载" }
        rescue Exception
        end
        begin
          eval(EARLY_MOD_CODE, TOPLEVEL_BINDING)
          eval(LATE_MOD_CODE, TOPLEVEL_BINDING)
          begin
            File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] start: LATE 完成" }
          rescue Exception
          end
          
          begin
            _warm = Bitmap.new(16, 16)
            _warm.draw_text(0, 0, 16, 16, "字", 0)
            _warm.dispose
            File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] start: 字体预热完成" }
          rescue Exception => _we
            File.open("mod_script_trace.log", "a") { |f| f.puts "[#{Time.now.strftime('%H:%M:%S')}] start: 字体预热失败 #{_we.class}: #{_we.message}" } rescue nil
          end
          $mod_loaded = true
        rescue Exception
        end
      end
      conapro_original_start
    end
  end
  $conapro_hook_ready = true
end