# hatchbox

A Heroku-style command line for [Hatchbox](https://hatchbox.io/?utm_source=hatchbox-cli). If your body remember how to use the `heroku` CLI, you'll feel at home.

## Installation

```bash
gem install hatchbox
```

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

hatchbox compiles to a single native binary with [spinel](https://github.com/matz/spinel). Build spinel from source, then:

```bash
SPINEL=/path/to/spinel bundle exec rake binary
```

That writes `pkg/hatchbox-VERSION-OS-CPU` and checks its help output against plain Ruby before calling it good. Spinel can't do runtime metaprogramming (`define_method` with a computed name, `public_send` of a computed name, `define_singleton_method`, `eval`) or load code it wasn't compiled with, so keep commands boring.

## Contributing

Include your favorite recipe in your hand-rolled PR; I'll ignore it otherwise, sorry.

## License

MIT. See [LICENSE.txt](LICENSE.txt).
