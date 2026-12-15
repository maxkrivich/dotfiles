-- One prefix: ctrl+a, then a key named after its action. ctrl+a ? lists every key.
-- ctrl+a ctrl+a sends ctrl+a to the program. Rex cmd+* defaults still apply.
-- Apply changes with `rex config reload`.

local PREFIX = "ctrl+a"

local function dir(d) return { direction = d } end

local KEYS = {
  -- Panes
  { "r", "split right", "pane.split", dir("right") },
  { "d", "split down", "pane.split", dir("down") },
  { "h", "focus left", "pane.focus", dir("left") },
  { "j", "focus down", "pane.focus", dir("down") },
  { "k", "focus up", "pane.focus", dir("up") },
  { "l", "focus right", "pane.focus", dir("right") },
  { "shift+h", "move pane left", "pane.move", dir("left") },
  { "shift+j", "move pane down", "pane.move", dir("down") },
  { "shift+k", "move pane up", "pane.move", dir("up") },
  { "shift+l", "move pane right", "pane.move", dir("right") },
  { "o", "other pane (last focused)", "client.navigate.back" },
  { "x", "close pane", "pane.close" },
  { "z", "zoom pane", "pane.zoom" },
  { "f", "float or embed pane", "pane.float" },
  { "shift+f", "show or hide floating panes", "pane.minimize_all_floating" },
  { "e", "equalize panes", "pane.balance" },
  { "shift+r", "resize mode (hjkl, esc to leave)", "client.mode.enter", { name = "resize" } },
  { "c", "copy mode", "pane.copy_mode.enter" },
  -- Tabs
  { "t", "new tab", "client.tab.new" },
  { "n", "next tab", "client.tab.next" },
  { "p", "previous tab", "client.tab.previous" },
  { "shift+n", "name (rename) tab", "client.tab.rename" },
  { "shift+x", "close tab", "client.tab.close" },
  { "b", "break pane into new tab", "pane.move_to_new_tab" },
  { "m", "move pane to tab", "pane.move_to_tab" },
  -- Sessions
  { "s", "switch session", "session.switch" },
  { "shift+c", "create session", "session.new" },
  { "shift+s", "name (rename) session", "session.rename" },
  -- Rex extras
  { "g", "go to anything", "pane.go_to" },
  { "shift+d", "go to directory", "pane.go_to_directory" },
  { "i", "insert path", "pane.insert_path" },
  { "a", "activity", "pane.view_activity" },
  { "q", "quick terminal", "client.quick_terminal.toggle" },
  { "/", "find in scrollback", "client.find.open" },
  { "[", "previous prompt", "client.prompt.previous" },
  { "]", "next prompt", "client.prompt.next" },
  { "space", "command palette", "client.palette.toggle" },
}
for i = 1, 9 do
  KEYS[#KEYS + 1] = { "[Digit" .. i .. "]", "go to tab " .. i, "client.tab.goto", { index = i } }
end

for _, key in ipairs(KEYS) do
  rex.bind(PREFIX .. ">" .. key[1], key[3], key[4] or {})
end
rex.bind(PREFIX .. ">" .. PREFIX, "pane.send_key", { key = PREFIX })

rex.action{
  name = "keys_help",
  title = "Show Rex Keys…",
  run = function()
    local items = {}
    for i, key in ipairs(KEYS) do
      items[i] = { id = tostring(i), title = key[2], detail = PREFIX .. " " .. key[1] }
    end
    local id = rex.ui.pick{ title = "Rex keys", items = items }
    if id == nil then return end
    local key = KEYS[tonumber(id)]
    rex.client.queue(key[3], key[4] or {})
  end,
}
rex.bind(PREFIX .. ">shift+/", "keys_help")

-- Rebase every wt worktree of the focused pane's repo onto origin's default branch.
local SYNC_SCRIPT = "git fetch -q origin && wt step for-each -- sh -c "
  .. "'git rebase origin/{{ default_branch }} || git rebase --abort'"

rex.action{
  name = "wt_sync",
  title = "Rebase All Worktrees on Main",
  run = function(ctx)
    local proc, err = rex.block.call(
      "com.superlogical.terminal", "process", { block_id = ctx.block_id })
    if not proc then error("wt_sync: cannot read the focused pane's directory: " .. err) end
    rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = "vertical",
      side = "after",
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = {
          cwd = proc.foreground.cwd,
          command = { "zsh", "-lic", SYNC_SCRIPT },
          exit = { on_completion = false },
        },
      },
    }
  end,
}
rex.bind(PREFIX .. ">u", "wt_sync")

-- Resize mode: hjkl grows the pane that way, shift+hjkl shrinks it. esc or enter leaves.
rex.mode("resize", { exclusive = true })
for key, d in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", dir(d))
end
local OPPOSITE = { h = "right", j = "up", k = "down", l = "left" }
for key, d in pairs(OPPOSITE) do
  rex.bind("resize/shift+" .. key, "pane.resize", dir(d))
end
rex.bind("resize/e", "pane.balance")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("resize/enter", "client.mode.exit")

rex.bind("shift+left", "client.tab.previous")
rex.bind("shift+right", "client.tab.next")
