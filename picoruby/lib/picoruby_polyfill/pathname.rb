class Pathname
  SEPARATOR_PAT = /#{Regexp.quote(File::SEPARATOR)}/
  VERSION = "0.4.0"

  def self.getwd = new(Dir.getwd)

  def self.pwd = new(Dir.getwd)

  def self.glob(*args, **kwargs)
    paths = Dir.glob(*args, **kwargs).map { new(it) }
    return paths unless block_given?
    paths.each { yield it }
    nil
  end

  def initialize(path)
    path = path.to_path if path.respond_to?(:to_path)
    path = path.to_str if !path.is_a?(String) && path.respond_to?(:to_str)
    raise TypeError, "Pathname.new requires a String, #to_path or #to_str" unless path.is_a?(String)
    raise ArgumentError, "path name contains null byte" if path.include?("\0")
    @path = path.dup
  end

  def to_s = @path.dup

  alias to_path to_s

  def path = @path

  protected :path

  def freeze
    super
    @path.freeze
    self
  end

  def ==(other)
    return false unless Pathname === other
    other.to_s == @path
  end

  alias === ==
  alias eql? ==

  def <=>(other)
    return nil unless Pathname === other
    @path.tr("/", "\0") <=> other.to_s.tr("/", "\0")
  end

  def hash = @path.hash

  def inspect = "#<Pathname:#{@path}>"

  def sub(*args, &block) = self.class.new(@path.sub(*args, &block))

  def sub_ext(repl)
    ext = extname_of(@path)
    self.class.new(@path[0, @path.length - ext.length] + repl)
  end

  def realpath(basedir = nil) = self.class.new(basedir ? File.realpath(@path, basedir) : File.realpath(@path))

  def realdirpath(basedir = nil)
    full = basedir ? File.expand_path(@path, basedir) : File.expand_path(@path)
    return self.class.new(File.realpath(full)) if File.exist?(full)
    self.class.new(File.join(File.realpath(File.dirname(full)), File.basename(full)))
  end

  def each_line(*args, &block)
    return to_enum(:each_line, *args) unless block
    File.foreach(@path, *args, &block)
    nil
  end

  def read(*args) = File.read(@path, *args)

  def binread(*args) = File.binread(@path, *args)

  def readlines(*args) = File.readlines(@path, *args)

  def write(*args, **kwargs) = File.write(@path, *args, **kwargs)

  def binwrite(*args, **kwargs) = File.binwrite(@path, *args, **kwargs)

  def sysopen(*args) = IO.sysopen(@path, *args)

  def atime = File.atime(@path)

  def birthtime = File.birthtime(@path)

  def ctime = File.ctime(@path)

  def mtime = File.mtime(@path)

  def chmod(mode) = File.chmod(mode, @path)

  def truncate(length) = File.open(@path, "r+") { it.truncate(length) }

  def utime(atime, mtime) = File.utime(atime, mtime, @path)

  def basename(*args) = self.class.new(File.basename(@path, *args))

  def dirname = self.class.new(File.dirname(@path))

  def extname = extname_of(@path)

  def expand_path(*args) = self.class.new(File.expand_path(@path, *args))

  def split = File.split(@path).map { self.class.new(it) }

  def blockdev? = File.blockdev?(@path)

  def chardev? = File.chardev?(@path)

  def executable? = File.executable?(@path)

  def executable_real? = File.executable_real?(@path)

  def exist? = File.exist?(@path)

  def grpowned? = File.grpowned?(@path)

  def directory? = File.directory?(@path)

  def file? = File.file?(@path)

  def pipe? = File.pipe?(@path)

  def socket? = File.socket?(@path)

  def owned? = File.owned?(@path)

  def readable? = File.readable?(@path)

  def world_readable? = File.world_readable?(@path)

  def readable_real? = File.readable_real?(@path)

  def setuid? = File.setuid?(@path)

  def setgid? = File.setgid?(@path)

  def size = File.size(@path)

  def size? = File.size?(@path)

  def sticky? = File.sticky?(@path)

  def symlink? = File.symlink?(@path)

  def writable? = File.writable?(@path)

  def world_writable? = File.world_writable?(@path)

  def writable_real? = File.writable_real?(@path)

  def zero? = File.zero?(@path)

  def empty?
    return Dir.empty?(@path) if File.directory?(@path)
    File.empty?(@path)
  end

  def fnmatch(pattern, *args) = File.fnmatch(pattern, @path, *args)

  alias fnmatch? fnmatch

  def ftype = File.ftype(@path)

  def stat = File.stat(@path)

  def lstat = File.lstat(@path)

  def mountpoint?
    stat1 = lstat
    stat2 = parent.lstat
    stat1.dev != stat2.dev || stat1.ino == stat2.ino
  rescue Errno::ENOENT
    false
  end

  def make_symlink(old) = File.symlink(old, @path)

  def open(*args, &block) = File.open(@path, *args, &block)

  def readlink = self.class.new(File.readlink(@path))

  def rename(to) = File.rename(@path, to.to_s)

  def glob(pattern, flags = 0)
    paths = Dir.glob(pattern, flags, base: @path).map { self + it }
    return paths unless block_given?
    paths.each { yield it }
    nil
  end

  def entries = Dir.entries(@path).map { self.class.new(it) }

  def mkdir(*args) = Dir.mkdir(@path, *args)

  def rmdir = Dir.rmdir(@path)

  def opendir(&block) = Dir.open(@path, &block)

  def each_entry
    return to_enum(:each_entry) unless block_given?
    Dir.foreach(@path) { yield self.class.new(it) }
    nil
  end

  def unlink
    if !File.symlink?(@path) && File.directory?(@path)
      Dir.unlink(@path)
    else
      File.unlink(@path)
    end
  end

  alias delete unlink

  def mkpath(mode: nil)
    missing = []
    path = @path
    until File.directory?(path)
      missing.unshift(path)
      parent = File.dirname(path)
      break if parent == path
      path = parent
    end
    missing.each { mode ? Dir.mkdir(it, mode) : Dir.mkdir(it) }
    self
  end

  def +(other)
    other = Pathname.new(other) unless Pathname === other
    Pathname.new(plus(@path, other.to_s))
  end

  alias / +

  def join(*args)
    return self if args.empty?
    result = args.pop
    result = Pathname.new(result) unless Pathname === result
    return result if result.absolute?
    args.reverse_each do |arg|
      arg = Pathname.new(arg) unless Pathname === arg
      result = arg + result
      return result if result.absolute?
    end
    self + result
  end

  def parent = self + ".."

  def root? = chop_basename(@path).nil? && @path.include?("/")

  def absolute? = !relative?

  def relative?
    path = @path
    while r = chop_basename(path)
      path, = r
    end
    path == ""
  end

  def each_filename
    return to_enum(:each_filename) unless block_given?
    _, names = split_names(@path)
    names.each { yield it }
    nil
  end

  def descend
    return to_enum(:descend) unless block_given?
    vs = []
    ascend { vs << it }
    vs.reverse_each { yield it }
    nil
  end

  def ascend
    return to_enum(:ascend) unless block_given?
    path = @path
    yield self
    while r = chop_basename(path)
      path, = r
      break if path.empty?
      yield self.class.new(del_trailing_separator(path))
    end
  end

  def children(with_directory = true)
    with_directory = false if @path == "."
    result = []
    Dir.foreach(@path) do |e|
      next if e == "." || e == ".."
      result << (with_directory ? self.class.new(File.join(@path, e)) : self.class.new(e))
    end
    result
  end

  def each_child(with_directory = true, &block) = children(with_directory).each(&block)

  def cleanpath(consider_symlink = false) = consider_symlink ? cleanpath_conservative : cleanpath_aggressive

  def relative_path_from(base_directory)
    base_directory = Pathname.new(base_directory) unless base_directory.is_a?(Pathname)
    dest_directory = cleanpath.to_s
    base_directory = base_directory.cleanpath.to_s
    dest_prefix = dest_directory
    dest_names = []
    while r = chop_basename(dest_prefix)
      dest_prefix, basename = r
      dest_names.unshift(basename) if basename != "."
    end
    base_prefix = base_directory
    base_names = []
    while r = chop_basename(base_prefix)
      base_prefix, basename = r
      base_names.unshift(basename) if basename != "."
    end
    unless dest_prefix == base_prefix
      raise ArgumentError, "different prefix: #{dest_prefix.inspect} and #{base_directory.inspect}"
    end
    while !dest_names.empty? && !base_names.empty? && dest_names.first == base_names.first
      dest_names.shift
      base_names.shift
    end
    if base_names.include?("..")
      raise ArgumentError, "base_directory has ..: #{base_directory.inspect}"
    end
    base_names.fill("..")
    relpath_names = base_names + dest_names
    return Pathname.new(".") if relpath_names.empty?
    Pathname.new(File.join(*relpath_names))
  end

  private

  def extname_of(path) = File.extname(File.basename(path).sub(/\A\.+/, ""))

  def chop_basename(path)
    base = File.basename(path)
    return nil if base.empty? || base == "/"
    [path[0, path.rindex(base)], base]
  end

  def split_names(path)
    names = []
    while r = chop_basename(path)
      path, basename = r
      names.unshift(basename)
    end
    [path, names]
  end

  def prepend_prefix(prefix, relpath)
    if relpath.empty?
      File.dirname(prefix)
    elsif prefix.include?("/")
      prefix = File.dirname(prefix)
      prefix = File.join(prefix, "") if File.basename(prefix + "a") != "a"
      prefix + relpath
    else
      prefix + relpath
    end
  end

  def cleanpath_aggressive
    names = []
    pre = @path
    while r = chop_basename(pre)
      pre, base = r
      case base
      when "."
      when ".."
        names.unshift(base)
      else
        if names[0] == ".."
          names.shift
        else
          names.unshift(base)
        end
      end
    end
    names.shift while names[0] == ".." if File.basename(pre).include?("/")
    self.class.new(prepend_prefix(pre, File.join(*names)))
  end

  def cleanpath_conservative
    path = @path
    names = []
    pre = path
    while r = chop_basename(pre)
      pre, base = r
      names.unshift(base) if base != "."
    end
    names.shift while names[0] == ".." if File.basename(pre).include?("/")
    if names.empty?
      self.class.new(File.dirname(pre))
    else
      names << "." if names.last != ".." && File.basename(path) == "."
      result = prepend_prefix(pre, File.join(*names))
      if names.last != "." && names.last != ".." && has_trailing_separator?(path)
        self.class.new(add_trailing_separator(result))
      else
        self.class.new(result)
      end
    end
  end

  def has_trailing_separator?(path)
    r = chop_basename(path)
    return false unless r
    pre, basename = r
    pre.length + basename.length < path.length
  end

  def add_trailing_separator(path)
    return path if File.basename(path + "a") == "a"
    File.join(path, "")
  end

  def del_trailing_separator(path)
    if r = chop_basename(path)
      pre, basename = r
      pre + basename
    elsif path.end_with?("/")
      i = path.length
      i -= 1 while i > 0 && path[i - 1] == "/"
      dir = File.dirname(path)
      j = dir.length
      j -= 1 while j > 0 && dir[j - 1] == "/"
      path[0, i] + dir[j, dir.length - j]
    else
      path
    end
  end

  def plus(path1, path2)
    prefix2 = path2
    index_list2 = []
    basename_list2 = []
    while r2 = chop_basename(prefix2)
      prefix2, basename2 = r2
      index_list2.unshift(prefix2.length)
      basename_list2.unshift(basename2)
    end
    return path2 if prefix2 != ""
    prefix1 = path1
    while true
      while !basename_list2.empty? && basename_list2.first == "."
        index_list2.shift
        basename_list2.shift
      end
      break unless r1 = chop_basename(prefix1)
      prefix1, basename1 = r1
      next if basename1 == "."
      if basename1 == ".." || basename_list2.empty? || basename_list2.first != ".."
        prefix1 += basename1
        break
      end
      index_list2.shift
      basename_list2.shift
    end
    r1 = chop_basename(prefix1)
    if !r1 && File.basename(prefix1).include?("/")
      r1 = true
      while !basename_list2.empty? && basename_list2.first == ".."
        index_list2.shift
        basename_list2.shift
      end
    end
    if !basename_list2.empty?
      suffix2 = path2[index_list2.first..-1]
      r1 ? File.join(prefix1, suffix2) : prefix1 + suffix2
    else
      r1 ? prefix1 : File.dirname(prefix1)
    end
  end
end

module Kernel
  def Pathname(path)
    return path if Pathname === path
    Pathname.new(path)
  end

  private :Pathname
end
