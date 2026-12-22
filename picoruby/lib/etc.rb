require "rbconfig"
require RbConfig::CONFIG["host_os"].start_with?("darwin") ? "etc/darwin" : "etc/linux"

module Etc
  VERSION = "1.4.6"

  @passwd_entries = nil
  @passwd_index = 0
  @passwd_iterating = false
  @group_entries = nil
  @group_index = 0
  @group_iterating = false
  @sysconf_values = {}
  @confstr_values = {}
  @uname_values = nil

  class << Passwd
    include Enumerable

    def each(&block)
      return to_enum(:each) unless block
      Etc.passwd(&block)
      self
    end

    def inspect
      super
    end
  end

  class << Group
    include Enumerable

    def each(&block)
      return to_enum(:each) unless block
      Etc.group(&block)
      self
    end

    def inspect
      super
    end
  end

  def self.shell_quote(str)
    "'" + str.gsub("'") { "'\\''" } + "'"
  end

  def self.integer_arg(value)
    return value if value.is_a?(Integer)
    return value.to_i if value.is_a?(Float)
    raise TypeError, "no implicit conversion of #{value.nil? ? 'nil' : value.class} into Integer"
  end

  def self.string_arg(value)
    unless value.is_a?(String)
      raise TypeError, "no implicit conversion of #{value.nil? ? 'nil' : value.class} into String"
    end
    raise ArgumentError, "string contains null byte" if value.include?("\0")
    value
  end

  def self.unsigned_id(value)
    value & 0xFFFFFFFF
  end

  def self.signed_id(value)
    id = unsigned_id(value)
    id > 0x7FFFFFFF ? id - 0x100000000 : id
  end

  def self.getpwuid(uid = Process.uid)
    uid = integer_arg(uid)
    found = records("user", "uid", unsigned_id(uid)).first
    raise ArgumentError, "can't find user for #{signed_id(uid)}" unless found
    passwd_entry(found)
  end

  def self.getpwnam(name)
    name = string_arg(name)
    found = records("user", "name", name).first
    raise ArgumentError, "can't find user for #{name}" unless found
    passwd_entry(found)
  end

  def self.getgrgid(gid = Process.gid)
    gid = integer_arg(gid)
    found = records("group", "gid", unsigned_id(gid)).first
    raise ArgumentError, "can't find group for #{signed_id(gid)}" unless found
    group_entry(found)
  end

  def self.getgrnam(name)
    name = string_arg(name)
    found = records("group", "name", name).first
    raise ArgumentError, "can't find group for #{name}" unless found
    group_entry(found)
  end

  def self.setpwent
    @passwd_entries = nil
    @passwd_index = 0
    nil
  end

  def self.endpwent
    @passwd_entries = nil
    @passwd_index = 0
    nil
  end

  def self.getpwent
    @passwd_entries ||= records("user").map { |fields| passwd_entry(fields) }
    entry = @passwd_entries[@passwd_index]
    @passwd_index += 1 if entry
    entry
  end

  def self.passwd
    return getpwent unless block_given?
    raise RuntimeError, "parallel passwd iteration" if @passwd_iterating
    @passwd_iterating = true
    begin
      setpwent
      while (entry = getpwent)
        yield entry
      end
    ensure
      endpwent
      @passwd_iterating = false
    end
    nil
  end

  def self.setgrent
    @group_entries = nil
    @group_index = 0
    nil
  end

  def self.endgrent
    @group_entries = nil
    @group_index = 0
    nil
  end

  def self.getgrent
    @group_entries ||= records("group").map { |fields| group_entry(fields) }
    entry = @group_entries[@group_index]
    @group_index += 1 if entry
    entry
  end

  def self.group
    return getgrent unless block_given?
    raise RuntimeError, "parallel group iteration" if @group_iterating
    @group_iterating = true
    begin
      setgrent
      while (entry = getgrent)
        yield entry
      end
    ensure
      endgrent
      @group_iterating = false
    end
    nil
  end

  def self.getconf(name)
    `getconf #{name} 2>/dev/null`.chomp
  end

  def self.invalid_argument(function)
    error = Errno::EINVAL.new(function)
    text = "Invalid argument - #{function}"
    error.define_singleton_method(:to_s) { text }
    error.define_singleton_method(:message) { text }
    error
  end

  def self.sysconf(name)
    raise TypeError, "no implicit conversion from nil to integer" if name.nil?
    name = integer_arg(name)
    return SYSCONF_FIXED[name] if SYSCONF_FIXED.key?(name)
    return @sysconf_values[name] if @sysconf_values.key?(name)
    value = sysconf_lookup(name)
    @sysconf_values[name] = value unless SYSCONF_VARYING.include?(name)
    value
  end

  def self.sysconf_lookup(name)
    return phys_pages if name == SC_PHYS_PAGES
    conf_name = SYSCONF_NAMES[name]
    raise invalid_argument("sysconf") unless conf_name
    value = getconf(conf_name)
    ["", "undefined"].include?(value) ? nil : value.to_i
  end

  def self.confstr(name)
    name = integer_arg(name)
    return CONFSTR_FIXED[name] if CONFSTR_FIXED.key?(name)
    conf_name = CONFSTR_NAMES[name]
    raise invalid_argument("confstr") unless conf_name
    @confstr_values[name] ||= getconf(conf_name)
  end

  def self.getlogin
    login = `logname 2>/dev/null`.chomp
    login = ENV["USER"] if login.empty?
    login
  end

  def self.nprocessors
    sysconf(SC_NPROCESSORS_ONLN)
  end

  def self.sysconfdir
    RbConfig::CONFIG["sysconfdir"]
  end

  def self.uname
    @uname_values ||= {
      sysname: uname_field("s"),
      release: uname_field("r"),
      version: uname_field("v"),
      machine: uname_field("m")
    }
    {
      sysname: @uname_values[:sysname],
      nodename: uname_field("n"),
      release: @uname_values[:release],
      version: @uname_values[:version],
      machine: @uname_values[:machine]
    }
  end

  def self.uname_field(flag)
    `/usr/bin/env -i /usr/bin/uname -#{flag}`.chomp
  end
end
