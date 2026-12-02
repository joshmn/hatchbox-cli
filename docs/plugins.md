# hatchbox plugins

add commands and hooks with Ruby files

* [`hatchbox plugins`](#hatchbox-plugins)
* [`hatchbox plugins:install`](#hatchbox-pluginsinstall)
* [`hatchbox plugins:uninstall`](#hatchbox-pluginsuninstall)

## hatchbox plugins

List the plugins hatchbox loads.

```
Usage: hatchbox plugins
```

Shows the plugins saved in ~/.hatchbox, the ones from HATCHBOX_PLUGINS and --plugin, and the commands each one adds.

## hatchbox plugins:install

Load a plugin file on every run.

```
Usage: hatchbox plugins:install FILE
```

FILE is a Ruby file that calls Hatchbox.command, Hatchbox.before or Hatchbox.after. It runs in mruby inside the hatchbox binary, so gems aren't available. It only goes in the plugins list in ~/.hatchbox once it loads. hatchbox plugins:uninstall takes it back out.

Examples:

```
$ hatchbox plugins:install ./script/hatchbox.rb
~/code/app/script/hatchbox.rb adds console and db:seed
```

## hatchbox plugins:uninstall

Stop loading a plugin file.

```
Usage: hatchbox plugins:uninstall FILE
```

The file itself stays where it is.

Examples:

```
$ hatchbox plugins:uninstall ./script/hatchbox.rb
```
