class Pathname
  def self.mktmpdir
    tmp = ENV["TMPDIR"] || "/tmp"
    path = nil
    loop do
      path = File.join(tmp, "d#{Time.now.to_i}-#{Random.rand(0x100000000).to_s(36)}")
      begin
        Dir.mkdir(path, 0700)
        break
      rescue Errno::EEXIST
        next
      end
    end
    dir = new(path)
    return dir unless block_given?
    begin
      yield dir
    ensure
      dir.rmtree
    end
  end

  def rmtree(noop: nil, verbose: nil)
    warn "rm -rf #{@path}" if verbose
    remove_tree(@path) unless noop
    self
  end

  def find(ignore_error: true)
    return to_enum(:find, ignore_error: ignore_error) unless block_given?
    raise Errno::ENOENT, @path unless File.exist?(@path) || File.symlink?(@path)
    stack = [@path]
    until stack.empty?
      file = stack.pop
      yield self.class.new(@path == "." ? file.delete_prefix("./") : file)
      next if File.symlink?(file) || !File.directory?(file)
      begin
        children = Dir.children(file)
      rescue SystemCallError
        raise unless ignore_error
        next
      end
      children.sort.reverse_each { |c| stack.push(File.join(file, c)) }
    end
    nil
  end

  private

  def remove_tree(path)
    if File.symlink?(path) || !File.directory?(path)
      File.delete(path) if File.symlink?(path) || File.exist?(path)
    else
      Dir.children(path).each { |c| remove_tree(File.join(path, c)) }
      Dir.rmdir(path)
    end
  end
end
