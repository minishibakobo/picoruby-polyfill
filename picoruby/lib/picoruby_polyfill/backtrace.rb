module PicorubyPolyfillBacktrace
  CORE_METHODS = ["#{File.dirname(__dir__)}/"]

  def self.without_core_methods(locations) = locations.reject { it.path.start_with?(*CORE_METHODS) }

  def self.format(line)
    return line if !(String === line) || line.start_with?("(unknown):")
    case line
    when /\A(.+?:\d+):in ([^'`].*)\z/ then "#{$1}:in '#{$2}'"
    when /\A.+:\d+\z/ then "#{line}:in '<main>'"
    else line
    end
  end

  def self.format_all(lines) = lines&.reject { String === it && it.start_with?(*CORE_METHODS) }&.map { format(it) }

  def self.locations(frames, start = 1, length = nil)
    levels = frames.first(1) + without_core_methods(frames.drop(1))
    return levels[start] if Range === start
    raise ArgumentError, "negative level (#{start})" if start < 0
    length ? levels[start, length] : levels[start..]
  end
end

module Kernel
  def caller(*args) = PicorubyPolyfillBacktrace.locations(__caller_locations_with_core_methods(1), *args)&.map(&:to_s)

  def caller_locations(*args) = PicorubyPolyfillBacktrace.locations(__caller_locations_with_core_methods(1), *args)

  module_function :caller, :caller_locations
end

class Exception
  alias __backtrace_of_vm backtrace
  alias __backtrace_locations_of_vm backtrace_locations

  def backtrace = @__backtrace || PicorubyPolyfillBacktrace.format_all(__backtrace_of_vm)

  def backtrace_locations
    return @__backtrace_locations if @__backtrace
    locations = __backtrace_locations_of_vm
    locations && PicorubyPolyfillBacktrace.without_core_methods(locations)
  end
end

class Thread::Backtrace::Location
  alias __to_s_of_vm to_s
  alias __label_of_vm label
  alias __base_label_of_vm base_label

  def to_s = path == "(unknown)" ? __to_s_of_vm : "#{path}:#{lineno}:in '#{label}'"
  def inspect = to_s.inspect
  def label = __label_of_vm || "<main>"
  def base_label = __base_label_of_vm || "<main>"
end
