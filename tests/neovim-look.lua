-- Run from the repository root with nvim --headless -u NONE -i NONE -c 'luafile tests/neovim-look.lua'
-- Checks line numbers, the current line, tabs and highlighting through a real Neovim UI.
local root = vim.fn.resolve(vim.fn.tempname())

-- One sample per language in the README, with the colour group expected for some of its words.
local languages = {
  { "a.swift", { "// Orders note", "final class Store: Base { let max = 3 }", 'func load() { fetch("Text") }' },
    { Orders = "Comment", final = "Statement", Store = "Function", Base = "Type", ["3"] = "Constant", fetch = "Function", Text = "String" } },
  { "a.kt", { "// Orders note", 'fun load(): Order { return fetch("Text") }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "A.java", { "// Orders note", 'class A { Order b() { return fetch("Text"); } }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.scala", { "// Orders note", 'def load(): Order = fetch("Text")' },
    { Orders = "Comment", Order = "Type", fetch = "Function", Text = "String" } },
  { "a.dart", { "// Orders note", "Order load() { return fetch('Text'); }" },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.cs", { "// Orders note", 'class A { Order B() { return Fetch("Text"); } int c = api.Load(); }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", Load = "Function", Text = "String" } },
  { "a.c", { "// Orders note", 'int main(void) { return fetch("Text"); }' },
    { Orders = "Comment", int = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.cpp", { "// Orders note", 'Order load() { return fetch("Text"); }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.go", { "package main", "// Orders note", 'func load() Order { return api.Fetch("Text") }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", Fetch = "Function", Text = "String" } },
  { "a.rs", { "// Orders note", 'fn load() -> Order { return fetch("Text"); }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.js", { "// Orders note", 'const a = () => { return fetch(new Order(), "Text"); };' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.ts", { "// Orders note", 'function load(): Order { return send(new Item(), "Text"); }', "class A extends Base { go() { this.run(1); } }" },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", send = "Function", Item = "Type", Text = "String", Base = "Type", run = "Function" } },
  { "a.tsx", { "// Orders note", 'function load(): Order { return send("Text"); }' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", send = "Function", Text = "String" } },
  { "a.py", { "# Orders note", "def load() -> Order:", '    return fetch("Text")' },
    { Orders = "Comment", Order = "Type", ["return"] = "Statement", fetch = "Function", Text = "String" } },
  { "a.php", { "<?php", "// Orders note", 'function load() { return count("Text"); }' },
    { Orders = "Comment", ["return"] = "Statement", count = "Function", Text = "String" } },
  { "a.rb", { "# Orders note", "def load", '  return "Text"', "end" },
    { Orders = "Comment", load = "Function", ["return"] = "Statement", Text = "String" } },
  { "a.sh", { "# Orders note", 'if true; then echo "Text"; fi' },
    { Orders = "Comment", ["if"] = "Statement", Text = "String" } },
  { "a.sql", { "-- Orders note", "SELECT a FROM b WHERE c = 'Text' LIMIT 10;" },
    { Orders = "Comment", SELECT = "Statement", LIMIT = "Statement", ["10"] = "Constant", Text = "String" } },
  { "a.html", { "<!-- Orders note -->", '<a href="Text">b</a>' },
    { Orders = "Comment", href = "Type", Text = "String" } },
  { "a.css", { "/* Orders note */", 'a { color: red; content: "Text"; }' },
    { Orders = "Comment", a = "Statement", Text = "String" } },
  { "a.json", { '{ "name": "Text", "count": 10 }' }, { Text = "String", ["10"] = "Constant" } },
  { "a.yaml", { "# Orders note", 'name: "Text"' }, { Orders = "Comment", Text = "String" } },
  { "a.toml", { "# Orders note", 'name = "Text"' }, { Orders = "Comment", Text = "String" } },
  { "Dockerfile", { "# Orders note", "FROM node" }, { Orders = "Comment", FROM = "Statement" } },
  { "a.tf", { "# Orders note", 'variable "a" { default = "Text" }' }, { Orders = "Comment", Text = "String" } },
  { "a.md", { "# Heading", "Some `code`." }, { Heading = "Title" } },
  { "a.lua", { "-- Orders note", 'local function load() return "Text" end' },
    { Orders = "Comment", ["return"] = "Statement", Text = "String" } },
}

vim.fn.mkdir(root .. "/other", "p")
for _, sample in ipairs(languages) do vim.fn.writefile(sample[2], root .. "/" .. sample[1]) end
vim.fn.writefile({}, root .. "/other/a.py")
vim.fn.writefile({}, root .. "/100%.txt")

local child = vim.fn.jobstart({
  vim.v.progpath, "--embed", "-n", "-i", "NONE", "-u", "neovim/init.lua", "--", root .. "/a.py",
}, { rpc = true, env = {
  XDG_CONFIG_HOME = root, XDG_DATA_HOME = root, XDG_STATE_HOME = root, XDG_CACHE_HOME = root,
} })

local function request(method, ...) return vim.rpcrequest(child, method, ...) end
local function eval(expr) return request("nvim_eval", expr) end
local function command(text) request("nvim_command", text) end

local function check()
  request("nvim_ui_attach", 110, 24, { rgb = true })
  assert(vim.wait(3000, function() return eval("v:vim_did_enter") == 1 end), "Neovim did not start")
  local has_winbar = eval("exists('+winbar')") == 1

  local function settle()
    eval("wait(20, 0)") -- Run scheduled updates.
    command("redraw")
  end
  local function row(number)
    settle()
    return eval(("join(map(range(1, &columns), 'screenstring(%d, v:val)'), '')"):format(number))
  end
  local function editor(message)
    assert(eval("&l:number") == 1, "missing line numbers " .. message)
    assert(eval("&l:cursorline") == 1, "missing current line highlight " .. message)
  end

  -- One file needs no tabs, so nothing should take up space above it.
  editor("at startup")
  assert(eval("getwinvar(1, '&number')") == 0, "line numbers in the sidebar")
  assert(row(1):find("# Orders note", 1, true), "empty row above a single file")
  -- The highlighted row covers the line number and runs to the edge of the window.
  local attr = function(line, col) return eval(("screenattr(%d, %d)"):format(line, col)) end
  assert(attr(1, 109) ~= attr(2, 109), "current line stops short of the edge")
  local function background(name)
    return eval(("synIDattr(synIDtrans(hlID('%s')), 'bg#', 'gui')"):format(name))
  end
  assert(background("CursorLine") ~= "" and background("CursorLineNr") == background("CursorLine"),
    "current line stops at the number")

  -- Opening the second tab from the sidebar must not scroll it, or lose the numbers.
  command("wincmd h")
  request("nvim_call_function", "search", { "a.go$", "w" })
  command("normal \r")
  assert(eval("expand('%:t')") == "a.go", "tree did not open the file")
  editor("in a file opened from the sidebar")
  settle()
  assert(eval("getwininfo(win_getid(1))[0].topline") == 1, "second tab row scrolled the sidebar")

  -- The tab bar takes rows from the sidebar, but the file just opened stays in view.
  command("tabonly")
  settle()
  command("wincmd h")
  local rows = eval("getwininfo(win_getid(1))[0].height")
  assert(#request("nvim_buf_get_lines", 0, 0, -1, false) > rows, "expected a listing longer than the window")
  request("nvim_win_set_cursor", 0, { rows, 0 })
  command("normal \r")
  settle()
  assert(eval(("screenpos(win_getid(1), %d, 1).row"):format(rows)) > 0, "opened file is hidden in the sidebar")
  command("tabclose")
  command("wincmd l")
  command("0tabedit " .. root .. "/a.py")
  command("2tabnext")

  -- Tabs start beside the sidebar, and the row below lines up with them.
  local names = row(1)
  local width = eval("winwidth(1)") + 1
  assert(vim.trim(names:sub(1, width)) == "", "tab drawn over the sidebar")
  assert(names:sub(width + 1):find("^  a%.py     a%.go  "), "unexpected tabs: " .. names)
  if has_winbar then
    assert(row(2):find("│" .. ("▀"):rep(8) .. " " .. ("▀"):rep(8) .. " ", 1, true), "unexpected edge: " .. row(2))
  end

  local function click(line, col)
    settle()
    for _, action in ipairs({ "press", "release" }) do
      request("nvim_input_mouse", "left", action, "", 0, line - 1, col - 1)
    end
    assert(vim.wait(1000, function()
      return eval("getmousepos().screenrow") == line and eval("getmousepos().screencol") == col
    end), "mouse click was not processed")
  end
  click(has_winbar and 2 or 1, width + 3)
  assert(eval("tabpagenr()") == 1, "second row of a tab is not clickable")
  click(1, width + 12)
  assert(eval("tabpagenr()") == 2, "tab is not clickable")

  -- Splits below the first row of windows keep all their lines.
  if has_winbar then
    command("split")
    settle()
    assert(eval("getwinvar(2, '&winbar')") ~= "" and eval("getwinvar(3, '&winbar')") == "", "wrong window bars in a split")
    command("close")
  end

  -- Files that share a name show their folder. Changes and percent signs are kept.
  command("tabedit " .. root .. "/other/a.py")
  assert(row(1):find("other/a.py", 1, true), "same names are not told apart: " .. row(1))
  command("tabedit " .. root .. "/100\\%.txt")
  request("nvim_buf_set_lines", 0, 0, -1, false, { "edited" })
  assert(row(1):find("  100%.txt +  ", 1, true), "wrong name for a changed file: " .. row(1))
  command("write")

  -- The active tab stays visible when there are too many to fit.
  for _, sample in ipairs(languages) do command("tabedit " .. root .. "/" .. sample[1]) end
  local folder = vim.fn.fnamemodify(root, ":t")
  for tab, name in pairs({ [1] = folder .. "/a.py", [15] = "a.js", [31] = "a.lua" }) do
    command(tab .. "tabnext")
    local shown = row(1)
    assert(shown:find("  " .. name .. "  ", 1, true), "active tab is hidden: " .. shown)
    assert((shown:find("‹") ~= nil) == (tab > 1) and (shown:find("›") ~= nil) == (tab < 31), "wrong overflow marks: " .. shown)
    assert(shown:find(" X $"), "missing close button")
  end
  command("tabonly")
  settle()
  assert(eval("getwinvar(2, '&winbar')") == "", "empty row left above a single file")

  -- Compare resolved colours, so links between groups don't matter.
  local inspect = [[
    local name, groups = ...
    local function hl(group) return vim.fn.synIDattr(vim.fn.synIDtrans(vim.fn.hlID(group)), "fg#", "gui") end
    local tree = vim.treesitter.highlighter and vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()]
    if tree then vim.treesitter.get_parser():parse(true) end
    local wrong = {}
    for word, group in pairs(groups) do
      local row, col = unpack(vim.fn.searchpos("\\C\\<" .. word .. "\\>", "cnw"))
      local actual = hl(vim.fn.synIDattr(vim.fn.synID(row, col, 1), "name"))
      if tree then
        for _, capture in ipairs(vim.treesitter.get_captures_at_pos(0, row - 1, col - 1)) do
          local colour = hl("@" .. capture.capture .. "." .. capture.lang)
          if colour == "" then colour = hl("@" .. capture.capture) end
          if colour ~= "" then actual = colour end
        end
      end
      if row == 0 or actual ~= hl(group) then
        wrong[#wrong + 1] = ("%s: %s should look like %s, got '%s'"):format(name, word, group, actual)
      end
    end
    return wrong
  ]]
  local wrong = {}
  local newer = { kotlin = true, terraform = true } -- Not bundled with Neovim 0.9 and older.
  for _, sample in ipairs(languages) do
    command("edit " .. root .. "/" .. sample[1])
    editor("in " .. sample[1])
    local language = eval("&filetype")
    if newer[language] and eval("empty(globpath(&runtimepath, 'syntax/' . &filetype . '.vim'))") == 1 then
      assert(eval("synID(1, 4, 1)") == 0, "extra rules ran without bundled ones for " .. language)
      print("Skipped " .. language .. ": this Neovim has no rules for it.\n")
    else
      vim.list_extend(wrong, request("nvim_exec_lua", inspect, { sample[1], sample[3] }))
    end
  end
  assert(#wrong == 0, table.concat(wrong, "\n"))
  local colours = {}
  for _, group in ipairs({ "Normal", "Comment", "Statement", "Function", "Type", "String", "Constant" }) do
    colours[eval(("synIDattr(synIDtrans(hlID('%s')), 'fg#', 'gui')"):format(group))] = true
  end
  -- The fallback for Neovim 0.7 shares one colour between strings and numbers.
  local expected = eval("g:colors_name") == "desert" and 6 or 7
  assert(vim.tbl_count(colours) == expected, "colour scheme draws different kinds of code alike")

  command("set background=light")
  assert(background("CursorLineNr") == background("CursorLine"), "current line lost its style on a light background")
  command("help")
  assert(eval("&l:number") == 0, "line numbers in help")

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
print("Neovim look checks passed.")
vim.cmd("qa!")
