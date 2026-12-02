# hatchbox

A Heroku-style command line for [Hatchbox](https://hatchbox.io/?utm_source=hatchbox-cli). If your body remember how to use the `heroku` CLI, you'll feel at home.

## Installation

With Homebrew (Apple silicon Macs, and Linux on amd64 or arm64):

```bash
brew install joshmn/tap/hatchbox
```

Or without it, hatchbox is a single binary. Grab the one for your machine from the [latest release](https://github.com/joshmn/hatchbox-cli/releases/latest) (`darwin_arm64`, `linux_amd64` or `linux_arm64`) and put it on your PATH:

```bash
version=2.0.0
platform=darwin_arm64
curl -sL "https://github.com/joshmn/hatchbox-cli/releases/download/v$version/hatchbox_${version}_${platform}.tar.gz" | tar -xz
sudo mv "hatchbox_${version}_${platform}/hatchbox" /usr/local/bin/
```

Each release has a `checksums.txt` if you like checking. The Linux builds want OpenSSL 3 and glibc 2.35 or newer, which is Ubuntu 22.04, Debian 12 and anything after. On a Mac, a tarball downloaded through a browser gets quarantined; `xattr -d com.apple.quarantine /usr/local/bin/hatchbox` sorts it out, or use curl like above.

Cool.

## Logging in

Hatchbox has no password login for its API. Make one at https://hatchbox.io/api_tokens and then:

```bash
hatchbox login
```

## Pointing a repo at an app

From inside a repo:

```bash
hatchbox setup
```

will pull all your apps and guess which one matches your git remotes.

## Everything goes in `~/.hatchbox`

Everything is keyed with one entry per repo (per the repo's path) with its remotes and includes any SSH overrides. 

```json
{
  "token": "...",
  "projects": {
    "/Users/you/code/fpd": {
      "remotes": { "production": "13673-fpd", "qa": "20001-fpd-qa" },
      "default": "production",
      "ssh": {
        "production": { "user": "deploy", "host": "203.0.113.10", "port": 22, "app_dir": "/home/deploy/fpd/current" }
      }
    }
  }
}
```

You shouldn't need to touch this unless you use a jumpbox.

## Using it

Auto-generated docs from the CLI are in [docs](/docs).

The ones you'll use most often:

```bash
hatchbox apps
hatchbox deploy
hatchbox logs --tail
hatchbox run rails console
hatchbox config:set RAILS_ENV=production
hatchbox ps:restart sidekiq
hatchbox pg:psql
hatchbox releases:rollback
```

## Kind of important differences

These behave differently from Heroku:

* `ps:stop` keeps a process off through deploys and restarts until `ps:start` turns it back on; this is Hatchbox behavior.
* `deploy` returns once Hatchbox has queued the build. Pass `--tail` to stream it, or read it later with `deploy:log`.
* `rollback` redeploys an older commit, since Hatchbox has no releases to restore.
* `pg:psql` and `mysql:cli` sessions are read only unless you pass `--dangerous`.

## Plugins

A plugin is a Ruby file that adds commands, or runs something before or after one. It runs in [mruby](https://mruby.org) inside the binary, so you don't need Ruby installed and you don't get gems; you do get `JSON`, `ENV`, `File` and regular expressions.

```ruby
Hatchbox.command "console",
  summary: "open a rails console on one of the app's servers",
  flags: [["-s", "--server SERVER", "the server, by name, id or role"], [nil, "--sandbox", "roll back any changes when the console exits"]] do |ctx|
  rails = ctx.flag(:sandbox) ? "exec bin/rails console --sandbox" : "exec bin/rails console"
  ctx.ssh(rails, server: ctx.flag(:server), tty: true)
end

Hatchbox.before "pg:reset", "pg:killall" do |ctx|
  ctx.abort("not on production, use the dashboard") if ctx.app["name"].end_with?("-production")
end

Hatchbox.after "deploy" do |ctx|
  File.open(File.join(ENV["HOME"], "deploys.log"), "a") { |log| log.puts("#{Time.now} #{ctx.app["name"]} exited #{ctx.code}") }
end
```

Load one for a single run, or save it so it loads every time:

```bash
hatchbox --plugin ./script/hatchbox.rb console
hatchbox plugins:install ./script/hatchbox.rb
hatchbox plugins
hatchbox plugins:uninstall ./script/hatchbox.rb
```

`HATCHBOX_PLUGINS` takes more files, comma-separated, and `HATCHBOX_NO_PLUGINS=1` skips everything except `--plugin`. A plugin that won't load gets a warning and everything else keeps working.

Inside a command or hook, `ctx` has:

* `ctx.arg(:name)` and `ctx.flag(:name)` for what was passed; `ctx.argv` and `ctx.passthru` for the raw bits
* `ctx.app`, a hash with the app's `id` and `name`
* `ctx.get(path)`, `ctx.post(path, body)`, `ctx.put`, `ctx.patch` and `ctx.delete` against the Hatchbox API with your token, returning parsed JSON. Paths only (`/apps/123`), so your token never goes anywhere else
* `ctx.ssh(command, server: nil, tty: false)`, which runs in the app's directory on one of its servers
* `ctx.run("git", "status")` for a local command, `ctx.warn(text)` for a warning
* `ctx.abort(message)` to stop with an error, which in a `before` hook also stops the command
* `ctx.code` in an `after` hook, the command's exit code

A command block's return value is the exit code: an Integer is used as is, `false` is 1, anything else is 0. [examples](examples) has a couple to crib from.

## Adding a command

A command is a class in [lib/hatchbox/commands](lib/hatchbox/commands) that inherits from `Hatchbox::Command` and calls `describe`. It also needs a `require` at the bottom of [lib/hatchbox.rb](lib/hatchbox.rb), since everything gets compiled ahead of time; `rake smoke` yells if you forget. This one adds `hatchbox console`:

```ruby
module Hatchbox
  module Commands
    class Console < Hatchbox::Command
      describe "console",
        summary: "open a rails console on one of the app's servers",
        ssh: :shell,
        flags: [SERVER_FLAG, [nil, "--sandbox", "roll back any changes when the console exits"]],
        examples: ["$ hatchbox console --sandbox", "Opening a console on hehestreams ..."]

      def call
        target = ssh_target(server: options[:server])
        rails = options[:sandbox] ? "exec bin/rails console --sandbox" : "exec bin/rails console"
        ui.action("Opening a console on #{label}") { |step| step.status = "up, #{target.label}" }
        Hatchbox.run(target.ssh(command: target.login_shell("#{target.enter_or_stop}\n#{rails}"), tty: true))
      end
    end
  end
end
```

Please see the other commands for inspiration: [lib/hatchbox/commands](lib/hatchbox/commands)

## Building

hatchbox compiles to a single native binary with [spinel](https://github.com/matz/spinel), with [mruby](https://github.com/mruby/mruby) linked in for plugins. Build spinel from source, then:

```bash
SPINEL=/path/to/spinel bundle exec rake binary
```

That fetches and builds the pinned mruby into `tmp/` the first time, writes a stripped `pkg/hatchbox-VERSION-OS-CPU`, checks its help output against plain Ruby and runs [examples/hello.rb](examples/hello.rb) through it before calling it good. Spinel can't do runtime metaprogramming (`define_method` with a computed name, `public_send` of a computed name, `define_singleton_method`, `eval`) or load code it wasn't compiled with, so keep commands boring.

## Contributing

Include your favorite recipe in your hand-rolled PR; I'll ignore it otherwise, sorry.

## License

MIT. See [LICENSE.txt](LICENSE.txt).
