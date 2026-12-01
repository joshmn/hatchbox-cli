# frozen_string_literal: true

require "bundler/gem_tasks"
require "open3"
require "fileutils"

desc "check every file is required, load every command and render its help"
task :smoke do
  required = File.read("lib/hatchbox.rb").scan(/^require "(hatchbox\/[^"]+)"$/).flatten
  on_disk = Dir["lib/hatchbox/**/*.rb"].map { |path| path.delete_prefix("lib/").delete_suffix(".rb") }
  missing = on_disk - required
  abort("lib/hatchbox.rb doesn't require #{missing.join(", ")}") if missing.any?

  require_relative "lib/hatchbox"
  require "stringio"

  failed = []
  ([["--version"], ["help"], ["commands"]] + Hatchbox::Registry.commands.map { |klass| ["help", klass.meta[:name]] }).each do |argv|
    out = StringIO.new
    $stdout = out
    code = begin
      Hatchbox::Cli.start(argv)
    ensure
      $stdout = STDOUT
    end
    failed << argv.join(" ") if code != 0 || out.string.empty?
  end
  abort("these failed: #{failed.join(", ")}") if failed.any?
  puts("#{Hatchbox::Registry.commands.length} commands load and render help")
end

desc "compile a native binary into pkg/ with spinel, then check it against ruby (set SPINEL if spinel isn't on PATH)"
task binary: :smoke do
  spinel = ENV.fetch("SPINEL", "spinel")
  found = spinel.include?("/") ? File.executable?(spinel) : ENV["PATH"].to_s.split(File::PATH_SEPARATOR).any? { |dir| File.executable?(File.join(dir, spinel)) }
  abort("can't find spinel at #{spinel}. build it from https://github.com/matz/spinel and run make install, or point SPINEL at it") unless found
  os = RbConfig::CONFIG["host_os"][/darwin|linux/] || RbConfig::CONFIG["host_os"]
  output = "pkg/hatchbox-#{Hatchbox::VERSION}-#{os}-#{RbConfig::CONFIG["host_cpu"]}"
  FileUtils.mkdir_p("pkg")
  puts("compiling #{output}, this takes a couple of minutes")
  sh(spinel, "-I", "lib", "exe/hatchbox", "-o", output)

  checks = [["help"], ["commands"], ["nope"]] + Hatchbox::Registry.commands.map { |klass| ["help", klass.meta[:name]] }
  env = { "NO_COLOR" => "1" }
  mismatched = checks.reject do |argv|
    expected = Open3.capture2e(env, RbConfig.ruby, "-Ilib", "exe/hatchbox", *argv)
    actual = Open3.capture2e(env, output, *argv)
    expected[0] == actual[0] && expected[1].exitstatus == actual[1].exitstatus
  end
  abort("#{output} doesn't match ruby on: #{mismatched.map { |argv| argv.join(" ") }.join(", ")}") if mismatched.any?
  puts("#{output} matches ruby on #{checks.length} checks")
end

task(default: [:smoke, :build])
