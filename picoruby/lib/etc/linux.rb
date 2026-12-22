require "etc/linux_constants"

module Etc
  SYSCONF_VARYING = [SC_ARG_MAX, SC_AVPHYS_PAGES, SC_CHILD_MAX, SC_NPROCESSORS_CONF, SC_NPROCESSORS_ONLN, SC_OPEN_MAX, SC_SIGQUEUE_MAX]

  Passwd = Struct.new(:name, :passwd, :uid, :gid, :gecos, :dir, :shell)
  Group = Struct.new(:name, :passwd, :gid, :mem)

  DATABASES = {
    "user" => ["passwd", %w[name password uid gid gecos dir shell]],
    "group" => ["group", %w[name password gid users]]
  }

  def self.records(category, *query)
    database, names = DATABASES[category]
    cmd = "getent #{database}"
    cmd += " -- #{shell_quote(query[1].to_s)}" unless query.empty?
    found = `#{cmd} 2>/dev/null`.split("\n").map { |line| names.zip(line.split(":", -1)).to_h }
    query.empty? ? found : found.select { |fields| fields[query[0]] == query[1].to_s }
  end

  def self.passwd_entry(fields)
    Passwd.new(fields["name"], fields["password"], fields["uid"].to_i, fields["gid"].to_i,
      fields["gecos"], fields["dir"], fields["shell"])
  end

  def self.group_entry(fields)
    Group.new(fields["name"], fields["password"], fields["gid"].to_i, (fields["users"] || "").split(","))
  end

  def self.systmpdir
    "/tmp"
  end

  def self.phys_pages
    getconf("_PHYS_PAGES").to_i
  end
end
