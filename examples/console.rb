Hatchbox.command "console",
  summary: "open a rails console on one of the app's servers",
  flags: [["-s", "--server SERVER", "the server, by name, id or role"], [nil, "--sandbox", "roll back any changes when the console exits"]],
  examples: ["$ hatchbox console --sandbox"] do |ctx|
  rails = ctx.flag(:sandbox) ? "exec bin/rails console --sandbox" : "exec bin/rails console"
  ctx.ssh(rails, server: ctx.flag(:server), tty: true)
end

Hatchbox.before "pg:reset", "pg:killall" do |ctx|
  ctx.abort("not on production, use the dashboard") if ctx.app["name"].end_with?("-production")
end
