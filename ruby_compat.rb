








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
