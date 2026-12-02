MRuby::Build.new do |conf|
  conf.toolchain
  conf.gem core: "mruby-compiler"
  conf.gembox "stdlib"
  conf.gembox "stdlib-ext"
  conf.gembox "math"
  conf.gem core: "mruby-io"
  conf.gem core: "mruby-env"
  conf.gem core: "mruby-regexp"
  conf.gem github: "mattn/mruby-json", checksum_hash: "b9871a463a1c7b7c81a3100aa128a17539ad7e53"
end
