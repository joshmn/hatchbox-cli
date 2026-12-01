# hatchbox redis

manage Redis databases

* [`hatchbox redis:bigkeys`](#hatchbox-redisbigkeys)
* [`hatchbox redis:cli`](#hatchbox-rediscli)
* [`hatchbox redis:clients`](#hatchbox-redisclients)
* [`hatchbox redis:credentials`](#hatchbox-rediscredentials)
* [`hatchbox redis:info`](#hatchbox-redisinfo)
* [`hatchbox redis:keyspace-notifications`](#hatchbox-rediskeyspace-notifications)
* [`hatchbox redis:kill`](#hatchbox-rediskill)
* [`hatchbox redis:list`](#hatchbox-redislist)
* [`hatchbox redis:maxmemory`](#hatchbox-redismaxmemory)
* [`hatchbox redis:slowlog`](#hatchbox-redisslowlog)
* [`hatchbox redis:stats`](#hatchbox-redisstats)
* [`hatchbox redis:stats-reset`](#hatchbox-redisstats-reset)
* [`hatchbox redis:timeout`](#hatchbox-redistimeout)
* [`hatchbox redis:wait`](#hatchbox-rediswait)

## hatchbox redis:bigkeys

Find the biggest key of each type (ssh).

```
Usage: hatchbox redis:bigkeys [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -m, --memory         rank by memory used instead of length
      --direct         connect straight to the Redis host instead of through an SSH tunnel
```

Runs redis-cli --bigkeys, or --memkeys with --memory, which SCANs every key. It's safe on a live server but takes a while on a big one. Needs redis-cli installed.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:cli

Open a redis-cli session to the app's Redis (ssh).

```
Usage: hatchbox redis:cli [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --direct         connect straight to the Redis host instead of through an SSH tunnel
```

redis-cli's own arguments go after --.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox redis:cli
$ hatchbox redis:cli -- --scan --pattern 'session:*'
```

## hatchbox redis:clients

List the connections open to Redis (ssh).

```
Usage: hatchbox redis:clients [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --direct         connect straight to the Redis host instead of through an SSH tunnel
      --json           output in json format
```

Leaves out this command's own connection. hatchbox redis:kill closes one by its ID.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:credentials

Show the connection URL for a Redis database.

```
Usage: hatchbox redis:credentials [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Aliases: `redis:credentials:url`

## hatchbox redis:info

Show the app's Redis databases.

```
Usage: hatchbox redis:info [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

hatchbox redis:stats asks Redis itself for memory, clients and hit rate.

Aliases: `redis`

## hatchbox redis:keyspace-notifications

Show or set which keyspace events Redis publishes (ssh).

```
Usage: hatchbox redis:keyspace-notifications [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -c, --config CONFIG  event classes, like Ex or KEA, or '' to turn them off
      --direct         connect straight to the Redis host instead of through an SSH tunnel
```

With no --config it prints the current setting. CONFIG is made of these characters, and needs K, E or both to publish anything:

```
K  keyspace events, published on __keyspace@<db>__
E  keyevent events, published on __keyevent@<db>__
g  generic commands like DEL, EXPIRE and RENAME
$  string commands
l  list commands
s  set commands
h  hash commands
z  sorted set commands
t  stream commands
x  expired events
e  evicted events
m  key miss events, left out of A
n  new key events, left out of A
d  module key type events
A  alias for g$lshzxetd
```

m, n and d need newer Redis versions; Redis rejects what it doesn't know.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox redis:keyspace-notifications
$ hatchbox redis:keyspace-notifications --config Ex
$ hatchbox redis:keyspace-notifications --config ''
```

## hatchbox redis:kill

Close a connection to Redis (ssh).

```
Usage: hatchbox redis:kill CLIENT_ID [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --direct         connect straight to the Redis host instead of through an SSH tunnel
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:list

List the Redis databases on every cluster, or on one.

```
Usage: hatchbox redis:list [CLUSTER]

Flags:
  -t, --team TEAM  only the clusters on this account, by name or id
      --json       output in json format
```

CLUSTER is a database cluster's name or id. --json leaves out each database's password and connection URI; hatchbox redis:credentials prints those.

Examples:

```
$ hatchbox redis:list
$ hatchbox redis:list cache --json
```

## hatchbox redis:maxmemory

Show or set what Redis evicts when it runs out of memory (ssh).

```
Usage: hatchbox redis:maxmemory [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -p, --policy POLICY  eviction policy: noeviction, allkeys-lru, allkeys-lfu, allkeys-random, volatile-lru, volatile-lfu, volatile-random, volatile-ttl
      --size SIZE      memory limit, like 512mb or 2gb, or 0 for none
      --direct         connect straight to the Redis host instead of through an SSH tunnel
```

With neither flag it prints the current policy and limit. A policy only kicks in once there's a limit, and Redis has none by default.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox redis:maxmemory
$ hatchbox redis:maxmemory --policy allkeys-lru --size 512mb
```

## hatchbox redis:slowlog

Show the slowest recent commands (ssh).

```
Usage: hatchbox redis:slowlog [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -n, --num NUM        number of entries to show, 10 unless you say otherwise
      --direct         connect straight to the Redis host instead of through an SSH tunnel
      --json           output in json format
```

Redis keeps commands slower than slowlog-log-slower-than, 10ms by default, and only the last slowlog-max-len of them, 128 by default.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:stats

Show memory, clients, hit rate and keys, straight from Redis (ssh).

```
Usage: hatchbox redis:stats [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --direct         connect straight to the Redis host instead of through an SSH tunnel
      --json           output in json format
```

Reads INFO, so counters like hit rate and evictions go back to the last restart or hatchbox redis:stats-reset. --json prints all of INFO.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:stats-reset

Reset the counters hatchbox redis:stats reports (ssh).

```
Usage: hatchbox redis:stats-reset [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --direct         connect straight to the Redis host instead of through an SSH tunnel
      --confirm APP    the app's name, to skip the prompt
```

Runs CONFIG RESETSTAT, which zeroes hits, misses, evictions, command stats and the like. Keys stay put.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox redis:timeout

Show or set how long Redis keeps idle connections open (ssh).

```
Usage: hatchbox redis:timeout [DATABASE]

Flags:
  -a, --app APP          app to run command against
  -r, --remote REMOTE    remote saved for this repo in ~/.hatchbox to run command against
  -s, --seconds SECONDS  idle seconds before Redis drops a connection, or 0 to never drop it
      --direct           connect straight to the Redis host instead of through an SSH tunnel
```

With no --seconds it prints the current timeout. Clients that hold idle connections, like a connection pool, need to reconnect on their own once this is set.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox redis:timeout
$ hatchbox redis:timeout --seconds 60
```

## hatchbox redis:wait

Wait for a Redis database to finish provisioning.

```
Usage: hatchbox redis:wait [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```
