module Kernel
  private

  def select(*args)
    IO.select(*args)
  end

  module_function :Pathname, :autoload, :autoload?, :load, :require_relative, :select, :system, :trap
end
