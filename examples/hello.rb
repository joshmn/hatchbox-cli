Hatchbox.command "hello",
  summary: "say hello from a plugin",
  args: { name: "[NAME]" },
  flags: [[nil, "--shout", "say it louder"]],
  app: false do |ctx|
  text = "hello, #{ctx.arg(:name) || "world"}"
  puts(ctx.flag(:shout) ? text.upcase : text)
  JSON.parse('{"ok": true}')["ok"] ? 0 : 1
end

Hatchbox.before "hello" do |ctx|
  ctx.abort("no hellos today") if ENV["HATCHBOX_NO_HELLO"]
end

Hatchbox.after "hello" do |ctx|
  warn("hello exited #{ctx.code}") if ENV["HATCHBOX_HELLO_DEBUG"]
end
