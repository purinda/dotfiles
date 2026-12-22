-- Run from the repository root with nvim --headless -u NONE -i NONE -c 'luafile tests/neovim.lua'
-- Attach a real Neovim UI so the child runs the same startup path as Terminal.
local root = vim.fn.resolve(vim.fn.tempname())
local first = root .. "/one folder/first file.lua"
local second = root .. "/two/second.lua"
local nested = root .. "/one folder/child/third.lua"
vim.fn.mkdir(root .. "/one folder/child/deeper/last", "p")
vim.fn.mkdir(root .. "/two", "p")
vim.fn.mkdir(root .. "/long/sub", "p")
vim.fn.writefile({}, root .. "/long/start.lua")
for i = 1, 60 do vim.fn.writefile({}, root .. "/long/sub/item" .. i .. ".lua") end
vim.fn.writefile({ "return 1" }, first)
vim.fn.writefile({ "return 2" }, second)
vim.fn.writefile({ "return 3" }, nested)
vim.fn.writefile({}, root .. "/one folder/child/first file.lua")
vim.fn.writefile({}, root .. "/one folder/child/deeper/last/leaf.lua")
vim.fn.writefile({}, root .. "/one folder/run.py")
vim.fn.setfperm(root .. "/one folder/run.py", "rwx------")
vim.fn.writefile({}, root .. "/one folder/Dockerfile")
vim.fn.writefile({}, root .. "/one folder/unknown.xyz")
vim.fn.writefile({}, root .. "/one folder/README.MD")

local child = vim.fn.jobstart({
  vim.v.progpath, "--embed", "-n", "-i", "NONE", "-u", "neovim/init.lua", "-p", "--", first, second,
}, { rpc = true, env = {
  XDG_CONFIG_HOME = root, XDG_DATA_HOME = root, XDG_STATE_HOME = root, XDG_CACHE_HOME = root,
} })

local function request(method, ...)
  return vim.rpcrequest(child, method, ...)
end

local function check()
  request("nvim_ui_attach", 100, 25, { rgb = true })
  assert(vim.wait(3000, function()
    return request("nvim_eval", "v:vim_did_enter") == 1
  end), "Neovim did not start")

  -- Decorations must leave the actual Netrw filenames intact.
  local inline = vim.fn.has("nvim-0.10") == 1
  local function icon(entry, glyph, branches, compact)
    local buf = request("nvim_eval", "winbufnr(1)")
    local lines = request("nvim_buf_get_lines", buf, 0, -1, false)
    local row = vim.fn.index(lines, (entry:gsub("|", "│"))) + 1
    if row == 0 then row = vim.fn.index(lines, entry) + 1 end
    assert(row > 0, "missing tree entry " .. entry)
    -- Check the screen as well as the buffer, including every level of indentation.
    request("nvim_command", "redraw")
    local screen = request("nvim_call_function", "screenpos", { request("nvim_eval", "win_getid(1)"), row, 1 })
    local indent = entry:match("^[| ]*")
    local actual = ""
    local width = #indent * (inline and 2 or 1)
    for offset = 0, width - 1 do
      actual = actual .. request("nvim_call_function", "screenstring", { screen.row, screen.col + offset })
    end
    if branches then
      local expected = inline and branches or compact
      assert(actual == expected, "wrong branches for " .. entry .. ": expected " .. expected .. " got " .. actual)
    elseif width > 0 then
      assert(actual:find("├─") or actual:find("└─"), "missing branch for " .. entry)
    end
    if inline then
      local shown = request("nvim_call_function", "screenstring", { screen.row, screen.col + width })
      assert(shown == glyph, "missing visible icon for " .. entry)
      local ns = request("nvim_get_namespaces").DotfilesTree
      assert(ns, "missing inline icon namespace")
      local marks = request("nvim_buf_get_extmarks", buf, ns, { row - 1, 0 }, { row - 1, -1 }, { details = true })
      assert(#marks == 1, "expected one inline icon for " .. entry)
      local mark = marks[1]
      local col = #lines[row] - #entry + #indent
      assert(mark[3] == col and mark[4].virt_text_pos == "inline", "wrong icon position for " .. entry)
      local text = mark[4].virt_text[#mark[4].virt_text]
      assert(text[1] == glyph .. " " and text[2] ~= "", "wrong icon for " .. entry)
      return
    end
    local signs = request("nvim_call_function", "sign_getplaced", {
      buf, { group = "DotfilesTree", lnum = row },
    })[1].signs
    assert(#signs == 1, "expected one icon for " .. entry)
    local sign = request("nvim_call_function", "sign_getdefined", { signs[1].name })[1]
    assert(vim.trim(sign.text) == glyph and sign.texthl ~= "", "wrong icon for " .. entry)
  end

  local function active(entry)
    local buf = request("nvim_eval", "winbufnr(1)")
    local ns = request("nvim_get_namespaces").DotfilesTreeActive
    assert(ns, "missing active file highlight")
    local marks = request("nvim_buf_get_extmarks", buf, ns, 0, -1, { details = true })
    if not entry then
      assert(#marks == 0, "stale highlight on a hidden file")
      return
    end
    assert(#marks == 1, "expected one active row for " .. entry)
    local mark = marks[1]
    local line = request("nvim_buf_get_lines", buf, mark[2], mark[2] + 1, false)[1]
    assert(line:gsub("│", "|") == entry, "wrong active row: " .. line)
    assert(line:sub(mark[3] + 1) == entry:gsub("^[| ]*", ""), "highlight missed the filename")
    assert(mark[4].hl_group == "DotfilesTreeActiveFile", "missing filename style")
  end

  local function tree(file, focused, base, entry, width)
    assert(request("nvim_eval", "winnr('$')") == 2, "expected a sidebar and an editor")
    assert(request("nvim_eval", "winnr()") == (focused or 2), "unexpected keyboard focus")
    assert(request("nvim_eval", "fnamemodify(bufname(winbufnr(2)), ':p')") == file, "wrong file")
    local actual = request("nvim_eval", "winwidth(1)")
    assert(actual == (width or 25), "expected tree width " .. (width or 25) .. ", got " .. actual)
    assert(request("nvim_eval", "getbufvar(winbufnr(1), 'netrw_liststyle')") == 3, "expected tree mode")
    local dir = request("nvim_eval", "getwinvar(1, 'netrw_treetop')")
    assert(dir == (base or vim.fn.fnamemodify(file, ":h")), "unexpected root " .. dir)
    entry = entry or "| " .. vim.fn.fnamemodify(file, ":t")
    icon(entry, "")
    active(entry)
  end

  tree(first)
  -- Exercise the separator with a Normal-mode drag in both directions.
  local mouse = request("nvim_eval", "&mouse")
  assert(mouse:find("[na]"), "Normal-mode mouse input is disabled")
  local function drag(from, to)
    request("nvim_command", "redraw")
    -- Mouse input is queued. Wait for each phase before sending the next.
    request("nvim_input_mouse", "left", "press", "", 0, 5, from)
    assert(vim.wait(1000, function()
      return request("nvim_eval", "getmousepos().screencol") == from + 1
    end), "divider press failed")
    request("nvim_input_mouse", "left", "drag", "", 0, 5, to)
    assert(vim.wait(1000, function()
      return request("nvim_eval", "winwidth(1)") == to
    end), "divider drag failed from " .. from .. " to " .. to)
    request("nvim_input_mouse", "left", "release", "", 0, 5, to)
  end
  drag(25, 35)
  drag(35, 25)
  tree(first)
  local function entry_row(name)
    local lines = request("nvim_buf_get_lines", request("nvim_eval", "winbufnr(1)"), 0, -1, false)
    for row, line in ipairs(lines) do
      if vim.endswith(line, name) then
        return request("nvim_call_function", "screenpos", { request("nvim_eval", "win_getid(1)"), row, 1 }).row
      end
    end
  end
  -- Check the rendered background at the end of the row, including on 0.7
  -- where extmark details omit line_hl_group.
  local function row_style(name)
    local row = assert(entry_row(name), "missing " .. name)
    return request("nvim_call_function", "screenattr", { row, 25 })
  end
  assert(row_style("first file.lua") ~= row_style("run.py*"), "missing active row background")
  icon("../", "")
  icon("one folder/", "")
  icon("| child/", "", "├── ", "├─")
  icon("| run.py*", "")
  icon("| Dockerfile", "")
  icon("| unknown.xyz", "")
  icon("| README.MD", "")
  local editor = request("nvim_eval", "winbufnr(2)")
  local signs = request("nvim_call_function", "sign_getplaced", { editor, { group = "DotfilesTree" } })
  assert(#signs[1].signs == 0, "tree icons leaked into the editor")
  for name, ns in pairs(request("nvim_get_namespaces")) do
    if name:match("^DotfilesTree") then
      assert(#request("nvim_buf_get_extmarks", editor, ns, 0, -1, {}) == 0, "tree marks leaked into the editor")
    end
  end
  request("nvim_command", "tabnext")
  tree(second)
  icon("| second.lua", "", "└── ", "└─")
  request("nvim_command", "tabprevious")
  tree(first)
  request("nvim_command", "wincmd h")
  request("nvim_command", "tabnext")
  tree(second)
  request("nvim_command", "tabprevious")
  tree(first, 1)

  local function click(row, col)
    request("nvim_command", "redraw")
    for _, action in ipairs({ "press", "release" }) do
      request("nvim_input_mouse", "left", action, "", 0, row - 1, col - 1)
    end
    assert(vim.wait(1000, function()
      local pos = request("nvim_eval", "getmousepos()")
      return pos.screenrow == row and pos.screencol == col
    end), "mouse click was not processed")
  end

  -- A tab click from a focused tree must not activate its selected entry.
  -- Tabs start beside the sidebar. Both of their rows are clickable.
  local second_row = request("nvim_eval", "exists('+winbar')") == 1 and 2 or 1
  click(1, 50)
  assert(request("nvim_eval", "tabpagenr()") == 2, "tree intercepted tab click")
  tree(second)
  click(second_row, 30)
  tree(first, 1)
  local folder = assert(entry_row("child/"), "missing child folder")
  click(folder, 24) -- beyond the name
  click(18, 8) -- below the last entry
  assert(not entry_row("third.lua"), "blank space expanded a folder")
  assert(request("nvim_eval", "tabpagenr('$')") == 2, "blank space opened a file")
  click(second_row + 1, 32) -- editor
  tree(first)
  -- Keep these consecutive clicks inside Neovim's multiple-click interval.
  request("nvim_command", "set mousetime=1000")
  click(folder, 8)
  assert(entry_row("third.lua"), "first click from editor did not expand folder")
  click(folder, 8)
  assert(not entry_row("third.lua"), "click did not collapse folder")
  click(folder, 8)
  request("nvim_command", "set mousetime&")
  click(assert(entry_row("third.lua"), "rapid click did not reopen folder"), 12)
  assert(request("nvim_eval", "tabpagenr('$')") == 3, "file click did not open exactly one tab")
  tree(nested, 2, root .. "/one folder", "| | third.lua")
  request("nvim_command", "tabclose")
  request("nvim_command", "tabfirst")
  tree(first, 1)
  click(folder, 8)

  request("nvim_command", "normal " .. string.char(2)) -- Ctrl+B
  assert(request("nvim_eval", "winnr('$')") == 1, "toggle did not close the tree")
  request("nvim_command", "tabnext")
  tree(second)
  request("nvim_command", "tabprevious")
  assert(request("nvim_eval", "winnr('$')") == 1, "hidden tree reopened")
  request("nvim_command", "normal " .. string.char(2))
  tree(first)
  request("nvim_command", "quit")
  assert(request("nvim_eval", "tabpagenr('$')") == 1, "quit left a tree-only tab")
  tree(second)
  request("nvim_command", "edit " .. vim.fn.fnameescape(first))
  tree(first)
  -- Switching files in the same directory does not rebuild Netrw's listing.
  local executable = vim.fn.fnameescape(root .. "/one folder/run.py")
  request("nvim_command", "edit " .. executable)
  active("| run.py*")
  request("nvim_command", "edit " .. vim.fn.fnameescape(first))
  request("nvim_command", "tabedit " .. executable)
  active("| run.py*")
  request("nvim_command", "tabclose")
  tree(first)
  request("nvim_command", "enew")
  active(nil)
  request("nvim_command", "edit " .. vim.fn.fnameescape(first))
  tree(first)

  -- Exercise Netrw's Enter mapping with an unsaved edit in the original tab.
  request("nvim_set_current_line", "return 42")
  request("nvim_command", "wincmd h")
  local function enter(name)
    assert(request("nvim_call_function", "search", { name .. "$", "w" }) > 0, "missing " .. name)
    request("nvim_command", "normal \r")
  end
  enter("child/")
  assert(request("nvim_eval", "tabpagenr('$')") == 1, "folder opened a tab")
  icon("| child/", "", "├── ", "├─")
  icon("| | deeper/", "", "│   ├── ", "│ ├─")
  icon("| | third.lua", "", "│   └── ", "│ └─")
  icon("| | first file.lua", "")
  active("| first file.lua")
  enter("deeper/")
  enter("last/")
  icon("| | | last/", "", "│   │   └── ", "│ │ └─")
  icon("| | | | leaf.lua", "", "│   │       └── ", "│ │   └─")
  enter("child/")
  icon("| child/", "", "├── ", "├─")
  enter("child/")
  icon("| child/", "")
  local function listing()
    return request("nvim_buf_get_lines", request("nvim_eval", "winbufnr(1)"), 0, -1, false)
  end
  local expanded = listing()
  drag(25, 37)
  enter("third.lua")
  assert(request("nvim_eval", "tabpagenr('$')") == 2, "file did not open in a new tab")
  tree(nested, 2, root .. "/one folder", "| | third.lua", 37)
  assert(vim.deep_equal(listing(), expanded), "opening a file changed the expanded tree")
  -- Resizing the child tab must not resize its parent.
  drag(37, 31)
  request("nvim_command", "normal " .. string.char(2))
  request("nvim_command", "normal " .. string.char(2))
  tree(nested, 2, root .. "/one folder", "| | third.lua", 31)
  request("nvim_command", "tabprevious")
  tree(first, 1, nil, nil, 37)
  assert(vim.deep_equal(listing(), expanded), "returning to the original tab changed the tree")
  request("nvim_command", "tabnext")
  tree(nested, 2, root .. "/one folder", "| | third.lua", 31)
  request("nvim_command", "tabprevious")
  request("nvim_command", "wincmd l")
  assert(request("nvim_get_current_line") == "return 42", "lost the original edit")

  request("nvim_command", "wincmd h")
  request("nvim_command", "normal -")
  assert(request("nvim_eval", "b:netrw_curdir") == root, "parent navigation failed")
  icon(vim.fn.fnamemodify(root, ":t") .. "/", "")
  active("| | first file.lua")
  enter("one folder/")
  active(nil)
  enter("one folder/")
  active("| | first file.lua")

  -- The selected row and viewport should survive a new tab and a sidebar toggle.
  request("nvim_command", "wincmd l")
  request("nvim_command", "tabedit " .. vim.fn.fnameescape(root .. "/long/start.lua"))
  tree(root .. "/long/start.lua", 2, nil, nil, 37)
  request("nvim_command", "wincmd h")
  enter("sub/")
  request("nvim_call_function", "search", { "item40.lua$", "w" })
  request("nvim_command", "normal! zz")
  local function topline()
    request("nvim_command", "redraw")
    return request("nvim_eval", "getwininfo(win_getid(1))[0].topline")
  end
  local top = topline()
  assert(top > 1, "expected a scrolled tree")
  request("nvim_command", "normal \r")
  active("| | item40.lua")
  assert(request("nvim_eval", "winwidth(1)") == 37, "nested tab lost the inherited width")
  assert(topline() == top, "opening a file scrolled the sidebar")
  request("nvim_command", "normal " .. string.char(2))
  request("nvim_command", "normal " .. string.char(2))
  active("| | item40.lua")
  assert(topline() == top, "toggling the sidebar lost the scroll position")
  request("nvim_command", "tabprevious")
  assert(topline() == top, "returning to the original tab lost the scroll position")
  request("nvim_command", "tabnext")
  active("| | item40.lua")

  -- The first click from the editor must use the visible row, even after scrolling.
  click(assert(entry_row("item41.lua"), "missing adjacent file"), 13)
  tree(root .. "/long/sub/item41.lua", 2, root .. "/long", "| | item41.lua", 37)
  assert(topline() == top, "file click scrolled the sidebar")
  request("nvim_command", "wincmd h")
  request("nvim_command", "normal! gg")
  request("nvim_command", "redraw")
  click(assert(entry_row("../"), "missing parent entry"), 3)
  assert(request("nvim_eval", "b:netrw_curdir") == root, "parent click failed")

  -- Netrw uses silent! when unmapping keys, so v:errmsg can contain a stale E31.
  local messages = request("nvim_command_output", "messages")
  assert(not messages:match("E%d+:"), messages)
end

local ok, err = pcall(check)
vim.fn.jobstop(child)
vim.fn.delete(root, "rf")
if not ok then
  print(err)
  vim.cmd("cquit")
end
print("Neovim tree checks passed.")
vim.cmd("qa!")
