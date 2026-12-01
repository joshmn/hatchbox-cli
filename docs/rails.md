# hatchbox rails

run Ruby on a server with the app loaded

* [`hatchbox rails:runner`](#hatchbox-railsrunner)

## hatchbox rails:runner

Run Ruby with the app loaded, from a local file or the command line (ssh).

```
Usage: hatchbox rails:runner [CODE | --file FILE] [-- ARGS...]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -f, --file FILE      the Ruby file to run, or - to read it from stdin
  -e, --env ENV        environment variables to set, like FOO=bar;BAZ=qux
  -s, --server SERVER  the server to run on, by name, id or role
```

Runs bin/rails runner in the app's current release, on the first server carrying an app role unless -s picks one. A --file is sent over SSH and deleted when it finishes; the file stays on your machine.

There's no tty, so output, errors and the exit code come back as they are and you can redirect them. Arguments after -- end up in ARGV.

Uses SSH. It connects as the deploy user to one or more of the app's servers, so your key has to be on them (and should be had you provision your server through Hatchbox. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox rails:runner 'puts User.count'
$ hatchbox rails:runner --file script/export_orders.rb > orders.csv
$ hatchbox rails:runner -f script/backfill.rb -- --since 2026-01-01
```
