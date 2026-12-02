# frozen_string_literal: true

require "bundler/gem_tasks"
require "open3"
require "fileutils"
require "etc"

MRUBY_REF = "36f35067dfd66dcccc6d12426f52f4728b853b11"
MRUBY_DIR = "tmp/mruby"
MRUBY_BUILD = File.expand_path("tmp/mruby-build")
MRUBY_LIB = File.join(MRUBY_BUILD, "host/lib/libmruby.a")
PLUGIN_DIR = "tmp/plugin"

desc "check every file is required, load every command and render its help"
task :smoke do
  required = File.read("lib/hatchbox.rb").scan(/^require "(hatchbox\/[^"]+)"$/).flatten
  on_disk = Dir["lib/hatchbox/**/*.rb"].map { |path| path.delete_prefix("lib/").delete_suffix(".rb") }
  missing = on_disk - required
  abort("lib/hatchbox.rb doesn't require #{missing.join(", ")}") if missing.any?

  require_relative "lib/hatchbox"
  require "stringio"

  ENV["HATCHBOX_NO_PLUGINS"] = "1"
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

namespace :plugin do
  desc "fetch and build the pinned mruby the plugin runtime links against"
  task :mruby do
    unless File.directory?(File.join(MRUBY_DIR, ".git"))
      FileUtils.mkdir_p(MRUBY_DIR)
      sh("git", "-C", MRUBY_DIR, "init", "-q")
    end
    current = `git -C #{MRUBY_DIR} rev-parse -q --verify HEAD 2>/dev/null`.strip
    if current != MRUBY_REF
      sh("git", "-C", MRUBY_DIR, "fetch", "-q", "--depth", "1", "https://github.com/mruby/mruby.git", MRUBY_REF)
      sh("git", "-C", MRUBY_DIR, "checkout", "-q", "FETCH_HEAD")
    end
    env = { "MRUBY_CONFIG" => File.expand_path("ext/plugin/build_config.rb"), "MRUBY_BUILD_DIR" => MRUBY_BUILD }
    Dir.chdir(MRUBY_DIR) { sh(env, RbConfig.ruby, "-S", "rake", "-j#{Etc.nprocessors}", "all") }
  end

  desc "compile the C that hosts mruby inside the binary"
  task host: :mruby do
    FileUtils.mkdir_p(PLUGIN_DIR)
    literal = File.binread("ext/plugin/prelude.rb").lines.map do |line|
      escaped = line.bytes.map { |byte| byte.between?(32, 126) && ![34, 63, 92].include?(byte) ? byte.chr : format("\\%03o", byte) }.join
      "  \"#{escaped}\"\n"
    end
    File.write(File.join(PLUGIN_DIR, "prelude.h"), "static const char hb_prelude[] =\n#{literal.join}  ;\n")
    sh(ENV.fetch("CC", "cc"), "-c", "-O2", "-I#{MRUBY_DIR}/include", "-I#{MRUBY_BUILD}/host/include", "-I#{PLUGIN_DIR}", "ext/plugin/host.c", "-o", File.join(PLUGIN_DIR, "host.o"))
  end
end

desc "compile a stripped native binary into pkg/ with spinel, then check it against ruby (set SPINEL if spinel isn't on PATH)"
task binary: [:smoke, "plugin:host"] do
  spinel = ENV.fetch("SPINEL", "spinel")
  found = spinel.include?("/") ? File.executable?(spinel) : ENV["PATH"].to_s.split(File::PATH_SEPARATOR).any? { |dir| File.executable?(File.join(dir, spinel)) }
  abort("can't find spinel at #{spinel}. build it from https://github.com/matz/spinel and run make install, or point SPINEL at it") unless found

  os = RbConfig::CONFIG["host_os"][/darwin|linux/] || RbConfig::CONFIG["host_os"]
  output = "pkg/hatchbox-#{Hatchbox::VERSION}-#{os}-#{RbConfig::CONFIG["host_cpu"]}"
  FileUtils.mkdir_p("pkg")
  puts("compiling #{output}, this takes a couple of minutes")
  sh(spinel, "-I", "lib", "exe/hatchbox", "--link", File.join(PLUGIN_DIR, "host.o"), "--link", MRUBY_LIB, "-o", output)
  sh("strip", output)

  checks = [["help"], ["commands"], ["nope"]] + Hatchbox::Registry.commands.map { |klass| ["help", klass.meta[:name]] }
  env = { "NO_COLOR" => "1", "HATCHBOX_NO_PLUGINS" => "1" }
  mismatched = checks.reject do |argv|
    expected = Open3.capture2e(env, RbConfig.ruby, "-Ilib", "exe/hatchbox", *argv)
    actual = Open3.capture2e(env, output, *argv)
    expected[0] == actual[0] && expected[1].exitstatus == actual[1].exitstatus
  end
  abort("#{output} doesn't match ruby on: #{mismatched.map { |argv| argv.join(" ") }.join(", ")}") if mismatched.any?

  plugin = [
    [{}, ["hello", "josh", "--shout"], "HELLO, JOSH\n", 0],
    [{}, ["help", "hello"], nil, 0],
    [{ "HATCHBOX_NO_HELLO" => "1" }, ["hello"], nil, 1]
  ]
  plugin.each do |extra, argv, want, status|
    out, result = Open3.capture2e(env.merge(extra), output, "--plugin", "examples/hello.rb", *argv)
    ok = result.exitstatus == status && (want.nil? || out == want)
    abort("#{output} --plugin examples/hello.rb #{argv.join(" ")} gave #{result.exitstatus}:\n#{out}") unless ok
  end
  puts("#{output} matches ruby on #{checks.length} checks and runs the example plugin")
end

Rake::Task["release"].clear
desc "bump the version, tag it and push so github actions publishes the release (rake release[patch|minor|major|VERSION])"
task :release, [:version] do |_task, args|
  sh("bin/release", *[args[:version]].compact)
end

task(default: [:smoke, :build])
