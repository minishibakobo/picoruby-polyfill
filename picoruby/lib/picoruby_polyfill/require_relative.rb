module Kernel
  alias __caller_locations_with_core_methods caller_locations

  private

  def require_relative(path)
    location = __caller_locations_with_core_methods(1, 1)[0]
    file = location && location.path
    raise LoadError, "cannot infer basepath" if file.nil? || file == "(eval)" || file == "(unknown)"
    file = File.realpath(file) if File.exist?(file)
    require(File.expand_path(path, File.dirname(file)))
  end
end
