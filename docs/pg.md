# hatchbox pg

manage PostgreSQL databases

* [`hatchbox pg:backups`](#hatchbox-pgbackups)
* [`hatchbox pg:backups:capture`](#hatchbox-pgbackupscapture)
* [`hatchbox pg:backups:download`](#hatchbox-pgbackupsdownload)
* [`hatchbox pg:backups:info`](#hatchbox-pgbackupsinfo)
* [`hatchbox pg:backups:schedule`](#hatchbox-pgbackupsschedule)
* [`hatchbox pg:backups:schedules`](#hatchbox-pgbackupsschedules)
* [`hatchbox pg:backups:test`](#hatchbox-pgbackupstest)
* [`hatchbox pg:backups:unschedule`](#hatchbox-pgbackupsunschedule)
* [`hatchbox pg:backups:url`](#hatchbox-pgbackupsurl)
* [`hatchbox pg:bloat`](#hatchbox-pgbloat)
* [`hatchbox pg:blocking`](#hatchbox-pgblocking)
* [`hatchbox pg:cache-hit`](#hatchbox-pgcache-hit)
* [`hatchbox pg:calls`](#hatchbox-pgcalls)
* [`hatchbox pg:credentials:url`](#hatchbox-pgcredentialsurl)
* [`hatchbox pg:extensions`](#hatchbox-pgextensions)
* [`hatchbox pg:index-size`](#hatchbox-pgindex-size)
* [`hatchbox pg:index-usage`](#hatchbox-pgindex-usage)
* [`hatchbox pg:info`](#hatchbox-pginfo)
* [`hatchbox pg:kill`](#hatchbox-pgkill)
* [`hatchbox pg:killall`](#hatchbox-pgkillall)
* [`hatchbox pg:list`](#hatchbox-pglist)
* [`hatchbox pg:load`](#hatchbox-pgload)
* [`hatchbox pg:locks`](#hatchbox-pglocks)
* [`hatchbox pg:long-running-queries`](#hatchbox-pglong-running-queries)
* [`hatchbox pg:outliers`](#hatchbox-pgoutliers)
* [`hatchbox pg:ps`](#hatchbox-pgps)
* [`hatchbox pg:psql`](#hatchbox-pgpsql)
* [`hatchbox pg:pull`](#hatchbox-pgpull)
* [`hatchbox pg:records-rank`](#hatchbox-pgrecords-rank)
* [`hatchbox pg:seq-scans`](#hatchbox-pgseq-scans)
* [`hatchbox pg:table-indexes-size`](#hatchbox-pgtable-indexes-size)
* [`hatchbox pg:table-size`](#hatchbox-pgtable-size)
* [`hatchbox pg:total-index-size`](#hatchbox-pgtotal-index-size)
* [`hatchbox pg:total-table-size`](#hatchbox-pgtotal-table-size)
* [`hatchbox pg:unused-indexes`](#hatchbox-pgunused-indexes)
* [`hatchbox pg:vacuum-stats`](#hatchbox-pgvacuum-stats)

## hatchbox pg:backups

List database backups and the backup schedule.

```
Usage: hatchbox pg:backups [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --json           output in json format
```

DATABASE defaults to the app's PostgreSQL database.

## hatchbox pg:backups:capture

Take a backup now.

```
Usage: hatchbox pg:backups:capture [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --no-wait        return once Hatchbox has queued it, without waiting for it to finish
```

Schedule backups first with hatchbox pg:backups:schedule.

## hatchbox pg:backups:download

Download the latest backup (ssh).

```
Usage: hatchbox pg:backups:download [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -o, --output FILE    where to write it, the backup's own file name unless you say otherwise
      --dump           skip the backups and dump the database over SSH now
```

Backups kept with the local provider come down with scp from /home/deploy/backups on the database server. With no backup to download, it offers to dump the database over SSH instead. Load what comes down with hatchbox pg:load.

Uses SSH when the backups stay on the server or there are none. It connects to the server holding the database as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:backups:info

Show the output of a backup.

```
Usage: hatchbox pg:backups:info [BACKUP_ID]

Flags:
  -a, --app APP            app to run command against
  -r, --remote REMOTE      remote saved for this repo in ~/.hatchbox to run command against
  -d, --database DATABASE  which database, when the app has more than one
```

Without BACKUP_ID, shows the most recent backup.

## hatchbox pg:backups:schedule

Schedule backups, or change where and how often they run.

```
Usage: hatchbox pg:backups:schedule [DATABASE] --at SCHEDULE

Flags:
  -a, --app APP                     app to run command against
  -r, --remote REMOTE               remote saved for this repo in ~/.hatchbox to run command against
      --at SCHEDULE                 cron expression or @hourly, @daily, @weekly, @monthly
      --provider PROVIDER           local, s3, azureblob, r2, spaces, gcs, wasabi or other
      --bucket BUCKET               bucket or container, for every provider but local
      --region REGION               for s3, spaces and wasabi
      --endpoint URL                for other, and optionally r2
      --access-key-id KEY           access key, or the storage account name on Azure
      --secret-access-key SECRET    secret key, asked for with --provider if none is stored or you pass --access-key-id
      --retention PERIOD            how long to keep them, like 7d or 6M
      --honeybadger-checkin-id ID   Honeybadger check-in to report runs to
      --appsignal-push-api-key KEY  AppSignal push key to monitor runs with
```

Only the settings you pass change, but every call turns backups on, so the first one needs the provider and its settings.

Examples:

```
$ hatchbox pg:backups:schedule --at @daily --provider s3 --region us-east-1 --bucket my-backups --access-key-id AKIA... --retention 7d
Secret access key:
Scheduling backups of DATABASE_URL (db_56237b230774)... done
```

## hatchbox pg:backups:schedules

Show the backup schedule of a database.

```
Usage: hatchbox pg:backups:schedules [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --json           output in json format
```

## hatchbox pg:backups:test

Upload a test file to the backup storage.

```
Usage: hatchbox pg:backups:test [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

## hatchbox pg:backups:unschedule

Stop backups.

```
Usage: hatchbox pg:backups:unschedule [DATABASE]

Flags:
  -a, --app APP           app to run command against
  -r, --remote REMOTE     remote saved for this repo in ~/.hatchbox to run command against
      --confirm DATABASE  the database's name, to skip the prompt
```

## hatchbox pg:backups:url

Get a temporary URL for the latest backup.

```
Usage: hatchbox pg:backups:url [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

## hatchbox pg:bloat

Show table and index bloat, the space dead rows are holding (ssh).

```
Usage: hatchbox pg:bloat [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:blocking

Display queries holding locks other queries are waiting to be released (ssh).

```
Usage: hatchbox pg:blocking [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:cache-hit

Show how often index and table reads come from the buffer cache (ssh).

```
Usage: hatchbox pg:cache-hit [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Both should sit above 0.99 on a healthy database. Lower than that usually means it needs more memory.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:calls

Show the queries that have been called the most (ssh).

```
Usage: hatchbox pg:calls [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -n, --num NUM        number of queries to show, 10 unless you say otherwise
  -t, --truncate       cut queries off at 40 characters
```

Needs the pg_stat_statements extension and PostgreSQL 13 or later.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:credentials:url

Show the connection information for a database.

```
Usage: hatchbox pg:credentials:url [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Aliases: `pg:credentials`

## hatchbox pg:extensions

List the extensions installed in the database (ssh).

```
Usage: hatchbox pg:extensions [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --all            include extensions the server has but the database hasn't installed
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:index-size

Show the size of each index, largest first (ssh).

```
Usage: hatchbox pg:index-size [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:index-usage

Show how often each table is read through an index instead of a sequential scan (ssh).

```
Usage: hatchbox pg:index-usage [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:info

Show database information.

```
Usage: hatchbox pg:info [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Aliases: `pg`

## hatchbox pg:kill

Cancel a running query (ssh).

```
Usage: hatchbox pg:kill PID [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -f, --force          terminate the connection instead of canceling its query
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:killall

Terminate every other connection to the database (ssh).

```
Usage: hatchbox pg:killall [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --confirm APP    the app's name, to skip the prompt
```

Only touches connections to this database, not the rest of a shared cluster.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:list

List the PostgreSQL databases on every cluster, or on one.

```
Usage: hatchbox pg:list [CLUSTER]

Flags:
  -t, --team TEAM  only the clusters on this account, by name or id
      --backups    include each database's backup schedule
      --json       output in json format
```

CLUSTER is a database cluster's name or id. --json leaves out each database's password and connection URI; hatchbox pg:credentials:url prints those. --backups makes one more request per database, so it's slower on big clusters.

Examples:

```
$ hatchbox pg:list
$ hatchbox pg:list 11420 --json
$ hatchbox pg:list --backups
```

## hatchbox pg:load

Restore a dump file into a new local database.

```
Usage: hatchbox pg:load FILE TARGET

Flags:
  -j, --jobs N                     tables to restore at once, default 4
      --exclude-table-data TABLES  tables to restore without their data, separated by semicolons
      --data-only                  copy rows into an existing local database that already has the schema
```

FILE is a pg_dump archive in custom, directory or tar format, like the one hatchbox pg:backups:download brings down. TARGET is a local database name or URL, which must not exist yet; it is created with createdb. Tar archives restore one table at a time, since pg_restore can't read them in parallel.

It restores the same way hatchbox pg:pull does: schema first, leaving out column options the local server doesn't know, then data, then indexes and constraints. --data-only works the same way too.

TABLES take pg_dump patterns, like public.ahoy_*.

Examples:

```
$ hatchbox pg:load mightdrop.dump might_drop_development
$ hatchbox pg:load mightdrop.dump might_drop_development --exclude-table-data 'ahoy_*'
```

## hatchbox pg:locks

Display queries with active locks (ssh).

```
Usage: hatchbox pg:locks [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:long-running-queries

Show queries that have been running for more than five minutes (ssh).

```
Usage: hatchbox pg:long-running-queries [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

hatchbox pg:kill PID cancels one.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:outliers

Show the queries with the longest total execution time (ssh).

```
Usage: hatchbox pg:outliers [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -n, --num NUM        number of queries to show, 10 unless you say otherwise
  -t, --truncate       cut queries off at 40 characters
```

Needs the pg_stat_statements extension and PostgreSQL 13 or later.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:ps

View the queries running on the database (ssh).

```
Usage: hatchbox pg:ps [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -v, --verbose        include idle connections
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:psql

Open a psql shell to the database (ssh).

```
Usage: hatchbox pg:psql [DATABASE | SQL]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -c, --command SQL    SQL command to run
  -f, --file FILE      SQL file to run
  -d, --database NAME  which PostgreSQL database, when the app has more than one
      --url            print the connection URI instead of connecting
      --direct         connect straight to the database host instead of through an SSH tunnel
      --dangerous      a session that can write, which it cannot by default
```

DATABASE is a database name or the config var it is attached as, like DATABASE_URL; anything else is run as SQL. psql's own flags go after --.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Aliases: `psql`

Examples:

```
$ hatchbox pg:psql
$ hatchbox pg:psql -c 'select count(*) from users'
$ hatchbox pg:psql RED_DATABASE_URL --dangerous
```

## hatchbox pg:pull

Pull the database into a new local database (ssh).

```
Usage: hatchbox pg:pull SOURCE TARGET

Flags:
  -a, --app APP                    app to run command against
  -r, --remote REMOTE              remote saved for this repo in ~/.hatchbox to run command against
  -j, --jobs N                     tables to dump and restore at once, default 4
      --backup                     restore the latest backup instead of dumping the database now
      --exclude-table TABLES       tables to leave out entirely, separated by semicolons
      --exclude-table-data TABLES  tables to copy without their data, separated by semicolons
      --data-only                  copy rows into an existing local database that already has the schema
      --direct                     connect straight to the database host instead of through an SSH tunnel
```

SOURCE is the app's database, like DATABASE_URL. TARGET is a local database name or URL, which must not exist yet; it is created with createdb. Needs pg_dump, pg_restore, psql and createdb at least as new as the server.

The dump goes to a temporary directory first, about the size of the server's table data, so tables can be dumped and restored in parallel. Indexes and constraints are built after the data. Each dump job is a connection to the server, so a high --jobs puts more load on it.

--backup downloads the latest backup instead, which leaves the server alone and is as old as that backup. It works with backups kept in your own storage, not the local provider's. --exclude-table can't be used with it.

Column options the local server doesn't know, which some server builds add, are left out of the schema.

With --data-only, TARGET must already exist with a schema matching the server's, like after bin/rails db:schema:load. Every table in it is emptied once the dump finishes, then the rows are restored with triggers off, which needs a superuser locally. It's slower than a full pull, since every row updates indexes that already exist.

TABLES take pg_dump patterns, like public.ahoy_*.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

Examples:

```
$ hatchbox pg:pull DATABASE_URL fpd_development
$ hatchbox pg:pull DATABASE_URL fpd_development --backup
$ hatchbox pg:pull DATABASE_URL fpd_development -j 8 --exclude-table 'ahoy_visits;ahoy_events'
$ hatchbox pg:pull DATABASE_URL fpd_development --data-only
```

## hatchbox pg:records-rank

Show the estimated number of rows in each table, largest first (ssh).

```
Usage: hatchbox pg:records-rank [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

The counts are PostgreSQL's estimates, so they lag until autovacuum or ANALYZE catches up.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:seq-scans

Show how many sequential scans each table has had (ssh).

```
Usage: hatchbox pg:seq-scans [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:table-indexes-size

Show the total size of each table's indexes, largest first (ssh).

```
Usage: hatchbox pg:table-indexes-size [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:table-size

Show the size of each table without its indexes, largest first (ssh).

```
Usage: hatchbox pg:table-size [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:total-index-size

Show the combined size of every index (ssh).

```
Usage: hatchbox pg:total-index-size [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:total-table-size

Show the size of each table including its indexes, largest first (ssh).

```
Usage: hatchbox pg:total-table-size [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:unused-indexes

Show indexes that are rarely used, biggest waste first (ssh).

```
Usage: hatchbox pg:unused-indexes [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Lists non-unique indexes with fewer than 50 scans on tables bigger than five pages. Scans count from the last stats reset and only on this server, so check replicas and give a new database time before dropping anything.

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.

## hatchbox pg:vacuum-stats

Show dead rows and whether autovacuum is expected to run (ssh).

```
Usage: hatchbox pg:vacuum-stats [DATABASE]

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
```

Uses SSH, unless the database has a public address. The connection goes through an SSH tunnel to the server holding the database, as the deploy user. A user, host or port under ssh.REMOTE for this repo in ~/.hatchbox overrides that, and HATCHBOX_SSH_OPTIONS passes extra flags.
