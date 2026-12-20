# encoding: utf-8
# 构建 Data/Scripts_conapro.rvdata2（单段引导脚本）
#   ruby build_bootstrap.rb [bootstrap.rb] [输出路径]
require 'zlib'
src = ARGV[0] || File.join(File.dirname(__FILE__), 'bootstrap.rb')
out = ARGV[1] || File.join(File.dirname(__FILE__), 'Scripts_conapro.rvdata2')
code = File.binread(src)
z = Zlib::Deflate.deflate(code)
File.binwrite(out, Marshal.dump([[1, "ConaproBootstrap", z]]))
puts "wrote #{out} (#{File.size(out)} bytes)"
