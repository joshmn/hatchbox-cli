# hatchbox ssh

run a local script on one of the app's servers

* [`hatchbox ssh:run`](#hatchbox-sshrun)

## hatchbox ssh:run

Run a local script on one of the app's servers (ssh).

```
Usage: hatchbox ssh:run --file FILE [ARGS...]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -f, --file FILE      the script to run, or - to read it from stdin
  -e, --env ENV        environment variables to set, like FOO=bar;BAZ=qux
  -s, --server SERVER  the server to run on, by name, id or role
```

Sends the file over SSH and runs it from the app's current release, on the first server carrying an app role unless -s picks one. It runs with the interpreter its #! line names, or bash without one, and is deleted when it finishes.

There's no tty, so the script's output, errors and exit code come back as they are and you can redirect them. It can't read from your terminal. Arguments that start with a dash go after --.

Uses SSH. It connects as the deploy user to one or more of the app's servers, so your key has to be on them (and should be had you provision your server through Hatchbox. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox ssh:run --file script/disk_report.sh > report.txt
$ hatchbox ssh:run -f script/cleanup.sh -s worker -- --dry-run
$ echo 'df -h' | hatchbox ssh:run -f -
```
