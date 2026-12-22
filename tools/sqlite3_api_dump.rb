require "sqlite3"

base = Object.instance_methods
base_singleton = Object.singleton_methods + Class.instance_methods
%w[Database Statement ResultSet].each do |name|
  next unless SQLite3.const_defined?(name)
  klass = SQLite3.const_get(name)
  (klass.instance_methods - base).sort.each { puts "SQLite3::#{name}##{it}" }
  (klass.singleton_methods - base_singleton).sort.each { puts "SQLite3::#{name}.#{it}" }
end
