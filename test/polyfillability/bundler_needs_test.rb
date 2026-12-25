require_relative "check"
require "digest"
require "pathname"
require "stringio"
require "zlib"

WRAPPED = File.expand_path("bundler_needs_fixtures/wrapped.rb", __dir__)

{
  "of Integers" => -> { [(0..100).bsearch { it >= 42 }, (0...42).bsearch { it >= 42 }, (0..100).bsearch { 50 <=> it }, (3..1).bsearch { true }, (2**70..2**80).bsearch { it >= 2**75 }] },
  "without an end" => -> { [(0..).bsearch { it >= 1_000_000 }, (0..).bsearch { 99 <=> it }, (..0).bsearch { it >= -12_345 }, (..0).bsearch { -99 <=> it }] },
  "of Floats" => -> { [(0.0..100.0).bsearch { it >= Math::PI }, (0.0..Float::INFINITY).bsearch { Math.log(it) >= 0 }, (-1.0...0.0).bsearch { it >= -0.5 }, (0..2.5).bsearch { it >= 2 }] },
  "of Strings" => -> { ("a".."c").bsearch { true } }, "with a String as the answer" => -> { (0..3).bsearch { "x" } }, "without a block" => -> { (0..4).bsearch.class }
}.each { |name, call| observe("Range#bsearch #{name}") { call.call } }

check("File.expand_path with nil", true) { File.expand_path("a", nil) == File.join(Dir.pwd, "a") }
check("Pathname#expand_path with nil", true) { Pathname("a").expand_path(nil).to_s == File.join(Dir.pwd, "a") }
check("Kernel#Digest", "ca978112") { Digest(:SHA256).hexdigest("a")[0, 8] }

check("Kernel#load with true", [true, nil, true]) { [load(WRAPPED, true), defined?(::Wrapped), $wrapped_name.end_with?("::Wrapped")] }
check("Kernel#load with a module", [true, true]) { made = Module.new; load(WRAPPED, made); [made.const_defined?(:Wrapped, false), made.private_method_defined?(:wrapped_method) || made.method_defined?(:wrapped_method)] }

def output_of
  reader, writer = IO.pipe
  child = fork do
    $stdout.reopen(writer)
    yield
  end
  writer.close
  Process.wait(child)
  [reader.read, $?.exitstatus]
end

check("Kernel#exec with a program and its name", [["a b $c\n", 0], ["", 1]]) { [output_of { exec(%w[echo x], "a b", "$c", close_others: true) }, output_of { exec(%w[false x]) }] }
check_raises("Kernel#exec with a missing program and its name", Errno::ENOENT, "No such file or directory - /nonexistent/x") { exec(["/nonexistent/x", "x"]) }

check("Zlib::GzipReader.wrap with external_encoding:", [Encoding::BINARY, Encoding::UTF_8]) do
  packed = Zlib.gzip("あ")
  [Zlib::GzipReader.wrap(StringIO.new(packed), external_encoding: Encoding::BINARY) { it.read.encoding }, Zlib::GzipReader.wrap(StringIO.new(packed)) { it.read.encoding }]
end

check_finish
