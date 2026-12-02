# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "uri"
require "optparse"
require "pathname"
require "socket"
require "shellwords"
require "tmpdir"
require "tempfile"
require "fileutils"
require "time"
require "io/console"
require "open3"
require "rbconfig"

module Hatchbox
  class Error < StandardError; end
  class UsageError < Error; end

  NAME = /\A[A-Za-z0-9_-]+\z/.freeze

  class << self
    def blank?(value)
      value.nil? || value.to_s.strip.empty?
    end

    def color?(io = $stdout)
      return false if ENV["NO_COLOR"]

      io.tty?
    end

    def run(argv, env: {}, input: nil)
      started = input ? system(env, *argv, in: input) : system(env, *argv)
      raise Error, "#{argv.first} is required and is not installed." if started.nil?

      exit_code($?)
    end

    def browse(url)
      run([RbConfig::CONFIG["host_os"] =~ /darwin/ ? "open" : "xdg-open", url])
    end

    def exit_code(status)
      return status.exitstatus if status.exitstatus

      128 + status.termsig.to_i
    end

    def parallel(jobs)
      threads = jobs.map do |key, job|
        thread = Thread.new do
          Thread.current.report_on_exception = false
          job.call
        end
        [key, thread]
      end
      threads.to_h { |key, thread| [key, thread.value] }
    end

    def ssh_options
      Shellwords.split(ENV["HATCHBOX_SSH_OPTIONS"].to_s)
    end

    def tilde(path)
      path.sub(/\A#{Regexp.escape(Dir.home)}/, "~")
    end

    def platform
      "hatchbox/#{VERSION} #{RbConfig::CONFIG["host_os"]}-#{RbConfig::CONFIG["host_cpu"]} ruby-#{RUBY_VERSION}"
    end

    def slug_id(slug)
      slug.to_s[/\A[0-9]+/]
    end

    def slug_name(slug)
      slug.to_s.sub(/\A[0-9]+-?/, "")
    end

    def check_name!(name)
      return if name =~ NAME

      raise Error, "#{name} is not a name Hatchbox takes. Use letters, numbers, hyphens and underscores."
    end
  end
end

require "hatchbox/version"
require "hatchbox/ui"
require "hatchbox/printer"
require "hatchbox/formatter"
require "hatchbox/color"
require "hatchbox/commands/context"
require "hatchbox/commands/database_lookup"
require "hatchbox/commands/database_connection"
require "hatchbox/commands/database_listing"
require "hatchbox/activity"
require "hatchbox/commands/tracking"
require "hatchbox/command"
require "hatchbox/flag"
require "hatchbox/global_flags"
require "hatchbox/registry"
require "hatchbox/commands/deploy"
require "hatchbox/arguments"
require "hatchbox/arguments/spec"
require "hatchbox/commands/logs"
require "hatchbox/commands/remotes"
require "hatchbox/commands/status"
require "hatchbox/commands/apps/create"
require "hatchbox/commands/apps/dashboard"
require "hatchbox/commands/apps/destroy"
require "hatchbox/commands/apps/info"
require "hatchbox/commands/apps/list"
require "hatchbox/commands/apps/open"
require "hatchbox/commands/apps/rename"
require "hatchbox/commands/apps/update"
require "hatchbox/commands/auth/login"
require "hatchbox/commands/auth/logout"
require "hatchbox/commands/auth/token"
require "hatchbox/commands/auth/whoami"
require "hatchbox/commands/builds/info"
require "hatchbox/commands/builds/list"
require "hatchbox/commands/config/get"
require "hatchbox/commands/config/list"
require "hatchbox/commands/config/set"
require "hatchbox/commands/config/unset"
require "hatchbox/commands/cron/fields"
require "hatchbox/commands/cron/add"
require "hatchbox/commands/cron/info"
require "hatchbox/commands/cron/list"
require "hatchbox/commands/cron/remove"
require "hatchbox/commands/cron/update"
require "hatchbox/commands/deploy/log"
require "hatchbox/commands/domains/paths"
require "hatchbox/commands/domains/add"
require "hatchbox/commands/domains/clear"
require "hatchbox/commands/domains/info"
require "hatchbox/commands/domains/list"
require "hatchbox/commands/domains/remove"
require "hatchbox/commands/domains/update"
require "hatchbox/commands/servers/lookup"
require "hatchbox/commands/firewall/add"
require "hatchbox/commands/firewall/info"
require "hatchbox/commands/firewall/list"
require "hatchbox/commands/firewall/remove"
require "hatchbox/commands/git/providers"
require "hatchbox/commands/git/remote"
require "hatchbox/commands/maintenance/off"
require "hatchbox/commands/maintenance/on"
require "hatchbox/commands/maintenance/status"
require "hatchbox/commands/mysql/cli"
require "hatchbox/commands/pg/tools"
require "hatchbox/commands/pg/bloat"
require "hatchbox/commands/pg/blocking"
require "hatchbox/commands/pg/cache_hit"
require "hatchbox/commands/pg/calls"
require "hatchbox/commands/pg/credentials_url"
require "hatchbox/commands/pg/extensions"
require "hatchbox/commands/pg/index_size"
require "hatchbox/commands/pg/index_usage"
require "hatchbox/commands/pg/info"
require "hatchbox/commands/pg/kill"
require "hatchbox/commands/pg/killall"
require "hatchbox/commands/pg/list"
require "hatchbox/commands/pg/restoring"
require "hatchbox/commands/pg/load"
require "hatchbox/commands/pg/locks"
require "hatchbox/commands/pg/long_running_queries"
require "hatchbox/commands/pg/outliers"
require "hatchbox/commands/pg/ps"
require "hatchbox/commands/pg/psql"
require "hatchbox/commands/pg/backups/fetching"
require "hatchbox/commands/pg/pull"
require "hatchbox/commands/pg/records_rank"
require "hatchbox/commands/pg/seq_scans"
require "hatchbox/commands/pg/table_indexes_size"
require "hatchbox/commands/pg/table_size"
require "hatchbox/commands/pg/total_index_size"
require "hatchbox/commands/pg/total_table_size"
require "hatchbox/commands/pg/unused_indexes"
require "hatchbox/commands/pg/vacuum_stats"
require "hatchbox/commands/ps/copy"
require "hatchbox/commands/ps/fields"
require "hatchbox/commands/ps/create"
require "hatchbox/commands/ps/destroy"
require "hatchbox/commands/ps/exec"
require "hatchbox/commands/ps/forward"
require "hatchbox/commands/ps/info"
require "hatchbox/commands/ps/list"
require "hatchbox/commands/ps/restart"
require "hatchbox/commands/ps/socks"
require "hatchbox/commands/ps/start"
require "hatchbox/commands/ps/stop"
require "hatchbox/commands/ps/update"
require "hatchbox/commands/rails/runner"
require "hatchbox/commands/redis/tools"
require "hatchbox/commands/redis/bigkeys"
require "hatchbox/commands/redis/cli"
require "hatchbox/commands/redis/clients"
require "hatchbox/commands/redis/credentials"
require "hatchbox/commands/redis/info"
require "hatchbox/commands/redis/keyspace_notifications"
require "hatchbox/commands/redis/kill"
require "hatchbox/commands/redis/list"
require "hatchbox/commands/redis/maxmemory"
require "hatchbox/commands/redis/slowlog"
require "hatchbox/commands/redis/stats"
require "hatchbox/commands/redis/stats_reset"
require "hatchbox/commands/redis/timeout"
require "hatchbox/commands/redis/wait"
require "hatchbox/commands/releases/info"
require "hatchbox/commands/releases/list"
require "hatchbox/commands/releases/output"
require "hatchbox/commands/releases/rollback"
require "hatchbox/commands/run/attached"
require "hatchbox/commands/run/detached"
require "hatchbox/commands/scripts/activity"
require "hatchbox/commands/servers/activity"
require "hatchbox/commands/servers/info"
require "hatchbox/commands/servers/list"
require "hatchbox/commands/servers/provision"
require "hatchbox/commands/servers/reboot"
require "hatchbox/commands/ssh/run"
require "hatchbox/commands/pg/backups/tools"
require "hatchbox/commands/pg/backups/capture"
require "hatchbox/commands/pg/backups/download"
require "hatchbox/commands/pg/backups/info"
require "hatchbox/commands/pg/backups/list"
require "hatchbox/commands/pg/backups/schedule"
require "hatchbox/commands/pg/backups/schedules"
require "hatchbox/commands/pg/backups/test"
require "hatchbox/commands/pg/backups/unschedule"
require "hatchbox/commands/pg/backups/url"
require "hatchbox/commands/servers/roles/change"
require "hatchbox/commands/servers/roles/add"
require "hatchbox/commands/servers/roles/list"
require "hatchbox/commands/servers/roles/remove"
require "hatchbox/commands/servers/roles/set"
require "hatchbox/app"
require "hatchbox/backup_schedule"
require "hatchbox/cli"
require "hatchbox/client"
require "hatchbox/config"
require "hatchbox/database"
require "hatchbox/docs"
require "hatchbox/env_var_name"
require "hatchbox/fleet"
require "hatchbox/formation"
require "hatchbox/git_repo"
require "hatchbox/help"
require "hatchbox/http"
require "hatchbox/operation"
require "hatchbox/options"
require "hatchbox/placement"
require "hatchbox/project_root"
require "hatchbox/prompt"
require "hatchbox/redis_client"
require "hatchbox/release_summary"
require "hatchbox/remote_command"
require "hatchbox/remote_name"
require "hatchbox/script_upload"
require "hatchbox/session"
require "hatchbox/ssh_target"
require "hatchbox/config_store"
require "hatchbox/target"
require "hatchbox/token_store"
require "hatchbox/transfer"
require "hatchbox/tunnel"
require "hatchbox/app/catalog"
require "hatchbox/app/chooser"
require "hatchbox/app/details"
require "hatchbox/app/menu"
require "hatchbox/arguments/parser"
require "hatchbox/help/page"
require "hatchbox/http/response"
require "hatchbox/logs/connections"
require "hatchbox/logs/entry"
require "hatchbox/logs/journal"
require "hatchbox/logs/parser"
require "hatchbox/logs/plan"
require "hatchbox/logs/planner"
require "hatchbox/logs/reader"
require "hatchbox/logs/report"
require "hatchbox/plugin_host"
require "hatchbox/plugin_entry"
require "hatchbox/plugin_command"
require "hatchbox/commands/plugins/list"
require "hatchbox/commands/plugins/install"
require "hatchbox/commands/plugins/uninstall"
