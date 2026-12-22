-- Use the bundled explorer without changing the shell's working directory.
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_browse_split = 3 -- Enter opens files in a new tab.

local api = vim.api
local group = api.nvim_create_augroup("FileTree", {})
-- Resolve the installed init.lua symlink so its companion stays in the repo.
local source = vim.fn.resolve(debug.getinfo(1, "S").source:sub(2))
local attach_icons = dofile(vim.fn.fnamemodify(source, ":p:h") .. "/tree_icons.lua")

local function tree_open()
  return vim.t.file_tree == vim.fn.win_getid(1) and vim.fn.getwinvar(1, "&filetype") == "netrw"
end

local function show_tree(manual)
  if vim.t.tree_hidden or vim.bo.buftype ~= "" or vim.bo.filetype == "netrw" then
    return
  end
  if vim.fn.exists(":Lexplore") ~= 2 then
    return
  end
  local file = api.nvim_buf_get_name(0)
  local dir = vim.fn.expand("%:p:h")
  if file == "" or file:match("^%a[%w+.-]*://") or vim.fn.isdirectory(file) == 1
      or vim.fn.isdirectory(dir) == 0 then
    if tree_open() then attach_icons(api.nvim_win_get_buf(vim.t.file_tree), "") end
    return
  end

  -- Netrw shares one tree buffer across tabs. Re-root it on return to a tab.
  if tree_open() then
    local buf = api.nvim_win_get_buf(vim.t.file_tree)
    if vim.b[buf].netrw_curdir == dir then
      attach_icons(buf, file)
      return
    end
  elseif not manual and vim.fn.winnr("$") > 1 then
    return -- Respect an explicit split layout.
  end
  local editor = api.nvim_get_current_win()
  vim.cmd("25Lexplore %:p:h")
  vim.t.file_tree = vim.fn.win_getid(1)
  -- Opening the tree inside an autocmd can skip Netrw's FileType event.
  attach_icons(api.nvim_win_get_buf(vim.t.file_tree), file)
  api.nvim_set_current_win(editor)
end

api.nvim_create_autocmd({ "VimEnter", "TabEnter", "BufEnter", "BufFilePost" }, {
  group = group,
  callback = function(event)
    if vim.v.vim_did_enter == 0 or #api.nvim_list_uis() == 0 then
      return
    end
    if event.event == "TabEnter" and tree_open() and vim.fn.winnr() == 1 then
      -- When returning to a focused tree, use its neighbouring file as the root.
      api.nvim_win_call(vim.fn.win_getid(2), show_tree)
    else
      show_tree()
    end
  end,
})

vim.keymap.set("n", "<C-b>", function()
  vim.t.tree_hidden = tree_open()
  if vim.t.tree_hidden then
    vim.cmd("Lexplore")
  else
    show_tree(true)
  end
end, { desc = "Toggle the file tree" })

-- Quitting the last file should also close its sidebar.
api.nvim_create_autocmd("QuitPre", {
  group = group,
  callback = function()
    if tree_open() and vim.fn.winnr("$") == 2 and vim.fn.winnr() == 2 then
      vim.cmd("Lexplore")
    end
  end,
})
