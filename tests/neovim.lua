-- Run from the repository root with nvim --headless -u NONE -i NONE -c 'luafile tests/neovim.lua'
-- Attach a real Neovim UI so the child runs the same startup path as Terminal.
local root = vim.fn.resolve(vim.fn.tempname())
local first = root .. "/one folder/first file.lua"
local second = root .. "/two/second.lua"
local nested = root .. "/one folder/child/third.lua"
vim.fn.mkdir(root .. "/one folder/child", "p")
vim.fn.mkdir(root .. "/two", "p")
vim.fn.writefile({ "return 1" }, first)
vim.fn.writefile({ "return 2" }, second)
vim.fn.writefile({ "return 3" }, nested)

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

  local function tree(file, focused)
    assert(request("nvim_eval", "winnr('$')") == 2, "expected a sidebar and an editor")
    assert(request("nvim_eval", "winnr()") == (focused or 2), "unexpected keyboard focus")
    assert(request("nvim_eval", "fnamemodify(bufname(winbufnr(2)), ':p')") == file, "wrong file")
    assert(request("nvim_eval", "winwidth(1)") == 25, "expected 25% tree width")
    assert(request("nvim_eval", "getbufvar(winbufnr(1), 'netrw_liststyle')") == 3, "expected tree mode")
    local dir = request("nvim_eval", "getbufvar(winbufnr(1), 'netrw_curdir')")
    assert(dir == vim.fn.fnamemodify(file, ":h"), "unexpected root " .. dir)
  end

  tree(first)
  request("nvim_command", "tabnext")
  tree(second)
  request("nvim_command", "tabprevious")
  tree(first)
  request("nvim_command", "wincmd h")
  request("nvim_command", "tabnext")
  tree(second)
  request("nvim_command", "tabprevious")
  tree(first, 1)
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

  -- Exercise Netrw's Enter mapping with an unsaved edit in the original tab.
  request("nvim_set_current_line", "return 42")
  request("nvim_command", "wincmd h")
  local function enter(name)
    assert(request("nvim_call_function", "search", { name .. "$", "w" }) > 0, "missing " .. name)
    request("nvim_command", "normal \r")
  end
  enter("child/")
  assert(request("nvim_eval", "tabpagenr('$')") == 1, "folder opened a tab")
  enter("third.lua")
  assert(request("nvim_eval", "tabpagenr('$')") == 2, "file did not open in a new tab")
  tree(nested)
  request("nvim_command", "tabprevious")
  tree(first, 1)
  request("nvim_command", "wincmd l")
  assert(request("nvim_get_current_line") == "return 42", "lost the original edit")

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
