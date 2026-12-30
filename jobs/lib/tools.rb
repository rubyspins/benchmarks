# frozen_string_literal: true

require "open3"
require_relative "services"

module JobsBench
  # Finds the gems pinned in jobs/ruby/Gemfile.lock and the Spinel compiler.
  module Tools
    RUBY_DIR = File.expand_path("../ruby", __dir__)

    extend self

    # An environment variable such as SPIN_JOBS_LIB points at a checkout instead.
    def gem_lib(name, override)
      return File.expand_path(ENV.fetch(override)) if ENV[override]

      out, status = Open3.capture2("bundle", "show", name, chdir: RUBY_DIR)
      abort "#{name} is missing. Run jobs/setup." unless status.success?
      File.join(out.lines.last.strip, "lib")
    end

    def spinel = ENV["SPINEL_BIN"] || Services.executable("spinel")
  end
end
