require "etc"

PTHREAD = %w[DESTRUCTOR_ITERATIONS KEYS_MAX STACK_MIN THREADS_MAX].to_h { |name| ["THREAD_#{name}", "PTHREAD_#{name}"] }
SPECIAL = PTHREAD.merge(
  "GETGR_R_SIZE_MAX" => "NSS_BUFLEN_GROUP",
  "GETPW_R_SIZE_MAX" => "NSS_BUFLEN_PASSWD"
)
UNSUPPORTED_VALUE = :unsupported

def value_of(kind, number)
  kind == "SC" ? Etc.sysconf(number) : Etc.confstr(number)
rescue Errno::EINVAL
  UNSUPPORTED_VALUE
end

def candidates(name)
  posix2 = name.sub(/\A2_/, "")
  [SPECIAL[name], name, "_#{name}", "_POSIX_#{name}", "POSIX2_#{posix2}", "_POSIX2_#{posix2}", "_XBS5_#{name.sub(/\AV\d_/, '')}"].compact
end

def getconf(name)
  text = IO.popen(["getconf", name], err: File::NULL, &:read).chomp
  $?.success? ? text : nil
end

def getconf_name(name, value)
  candidates(name).find do |candidate|
    text = getconf(candidate)
    next false unless text
    value.nil? ? ["", "undefined"].include?(text) : name == "AVPHYS_PAGES" || text == value.to_s
  end
end

constants = Etc.constants.map(&:to_s).grep(/\A(?:SC|PC|CS)_/).sort_by { |name| [%w[SC PC CS].index(name[0, 2]), name] }
tables = {"SC" => {}, "CS" => {}}
fixed = {"SC" => {}, "CS" => {}}
constants.each do |constant|
  kind, name = constant.split("_", 2)
  next if kind == "PC"
  number = Etc.const_get(constant)
  value = value_of(kind, number)
  next if value == UNSUPPORTED_VALUE
  found = getconf_name(name, value)
  if found
    tables[kind][number] = found
  elsif kind == "CS" || value.nil?
    fixed[kind][number] = value
  else
    abort "no getconf name gives #{constant} = #{value.inspect}"
  end
end

def table(name, pairs)
  "  #{name} = {\n#{pairs.sort.map { |number, text| "    #{number} => #{text.inspect}" }.join(",\n")}\n  }\n"
end

puts "module Etc"
constants.each { |constant| puts "  #{constant} = #{Etc.const_get(constant)}" }
puts
puts table("SYSCONF_NAMES", tables["SC"])
puts
puts table("SYSCONF_FIXED", fixed["SC"])
puts
puts table("CONFSTR_NAMES", tables["CS"])
puts
puts table("CONFSTR_FIXED", fixed["CS"])
puts "end"
