# frozen_string_literal: true

module Hatchbox
  module Commands
    module Redis
      class KeyspaceNotifications < Hatchbox::Command
        include Hatchbox::Commands::Redis::Tools

        CLASSES = "KEg$lshzxetmdnA"

        describe "redis:keyspace-notifications",
          summary: "show or set which keyspace events Redis publishes",
          args: { database: "[DATABASE]" },
          ssh: :tunnel,
          flags: [["-c", "--config CONFIG", "event classes, like Ex or KEA, or '' to turn them off"], DIRECT_FLAG],
          help: [
            "With no --config it prints the current setting. CONFIG is made of these",
            "characters, and needs K, E or both to publish anything:",
            "",
            "  K  keyspace events, published on __keyspace@<db>__",
            "  E  keyevent events, published on __keyevent@<db>__",
            "  g  generic commands like DEL, EXPIRE and RENAME",
            "  $  string commands",
            "  l  list commands",
            "  s  set commands",
            "  h  hash commands",
            "  z  sorted set commands",
            "  t  stream commands",
            "  x  expired events",
            "  e  evicted events",
            "  m  key miss events, left out of A",
            "  n  new key events, left out of A",
            "  d  module key type events",
            "  A  alias for g$lshzxetd",
            "",
            "m, n and d need newer Redis versions; Redis rejects what it doesn't know."
          ],
          examples: ["$ hatchbox redis:keyspace-notifications", "$ hatchbox redis:keyspace-notifications --config Ex", "$ hatchbox redis:keyspace-notifications --config ''"]

        def call
          value = options[:config]
          bad = value.to_s.chars.uniq.reject { |char| CLASSES.include?(char) }
          raise Hatchbox::Error, "Keyspace notifications don't take #{bad.join(", ")}. hatchbox help redis:keyspace-notifications lists what they do take." if bad.any?

          verb = Hatchbox.blank?(value) ? "Turning keyspace notifications off" : "Setting keyspace notifications to #{value}"
          show_or_set(name: "notify-keyspace-events", value: value, verb: verb, shown: ->(current) { Hatchbox.blank?(current) ? "off" : current })
        end
      end
    end
  end
end
