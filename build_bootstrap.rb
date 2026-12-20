


require 'zlib'
src = ARGV[0] || File.join(File.dirname(__FILE__), 'bootstrap.rb')
out = ARGV[1] || File.join(File.dirname(__FILE__), 'Scripts_conapro.rvdata2')
code = File.binread(src)
z = Zlib::Deflate.deflate(code)
File.binwrite(out, Marshal.dump([[1, "ConaproBootstrap", z]]))
puts "wrote #{out} (#{File.size(out)} bytes)"
