-- Use the bundled explorer without changing the shell's working directory.
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_browse_split = 3 -- Enter opens files in a new tab.

-- Neovim 0.7 defaults to no mouse input. Allow dragging the tree divider.
if vim.fn.has("nvim-0.8") == 0 and vim.o.mouse == "" then
  vim.o.mouse = "n"
end

local api = vim.api
local group = api.nvim_create_augroup("FileTree", {})
-- Resolve the installed init.lua symlink so its companions stay in the repo.
local source = vim.fn.resolve(debug.getinfo(1, "S").source:sub(2))
local function load_module(name) return dofile(vim.fn.fnamemodify(source, ":p:h") .. "/" .. name .. ".lua") end
load_module("syntax")
load_module("appearance")
local attach_icons = load_module("tree_icons")

local function tree_open()
  return vim.t.file_tree == vim.fn.win_getid(1) and vim.fn.getwinvar(1, "&filetype") == "netrw"
end

local function tree_view(win)
  return api.nvim_win_call(win, function()
    return { root = vim.w.netrw_treetop, folders = vim.w.netrw_treedict,
      view = vim.w.tree_position or vim.fn.winsaveview() }
  end)
end

-- Redrawing the shared listing in another tab can move an inactive cursor.
api.nvim_create_autocmd("TabLeave", {
  group = group,
  callback = function()
    if tree_open() then
      local win = vim.t.file_tree
      vim.w[win].tree_position = api.nvim_win_call(win, vim.fn.winsaveview)
    end
  end,
})

-- Width follows the source tab. Only tabs opened from the sidebar also
-- inherit its directory, expanded folders and scroll position.
api.nvim_create_autocmd("TabNew", {
  group = group,
  callback = function()
    local prev = vim.fn.tabpagenr("#")
    local win = vim.fn.gettabvar(prev, "file_tree")
    if win == vim.fn.win_getid(1, prev) and api.nvim_win_is_valid(win) then
      vim.t.inherited_width = api.nvim_win_get_width(win)
      if vim.bo.filetype == "netrw" then vim.t.inherited_tree = tree_view(win) end
    end
  end,
})

local function contains(root, file)
  return root and vim.startswith(file, root:gsub("/?$", "/"))
end

local function on_tree_entry()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= vim.t.file_tree or mouse.winrow <= 0 or mouse.line <= 0 or not tree_open() then
    return false -- editor, tabline, status line or divider
  end

  -- Below the listing getmousepos() reports the last line. To the right of
  -- an entry it reports a byte column past the end of the name.
  local buf = api.nvim_win_get_buf(mouse.winid)
  local line = api.nvim_buf_get_lines(buf, mouse.line - 1, mouse.line, false)[1]
  return line and mouse.column <= #line
    and vim.fn.screenpos(mouse.winid, mouse.line, mouse.column).row == mouse.screenrow
end

-- Mouse mappings run in the focused buffer, even when clicking another pane.
-- Let Neovim place the cursor first, then use the tree's existing Enter mapping.
vim.keymap.set("n", "<LeftMouse>", function()
  return on_tree_entry() and "<LeftMouse><CR>" or "<LeftMouse>"
end, { expr = true, remap = true, silent = true })

-- Netrw recreates a buffer-local click mapping on every folder refresh.
-- Remove it only in the sidebar so both panes use the same handler.
local function map_tree_mouse()
  if api.nvim_get_current_win() ~= vim.t.file_tree then return end
  if vim.fn.maparg("<LeftMouse>", "n") ~= "<Plug>NetrwLeftmouse" then return end
  vim.keymap.del("n", "<LeftMouse>", { buffer = true })

  -- Rapid clicks on a folder should toggle it each time. Netrw normally
  -- treats the second click as a request to browse the parent directory.
  for _, key in ipairs({ "<2-LeftMouse>", "<3-LeftMouse>", "<4-LeftMouse>" }) do
    vim.keymap.set("n", key, function()
      return on_tree_entry() and "<CR>" or key
    end, { buffer = true, expr = true, remap = true, silent = true })
  end
end

api.nvim_create_autocmd("FileType", {
  group = group, pattern = "netrw", callback = map_tree_mouse,
})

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

  local open = tree_open()
  if not open and not manual and vim.fn.winnr("$") > 1 then
    return -- Respect an explicit split layout.
  end
  local editor = api.nvim_get_current_win()
  local saved = vim.t.inherited_tree
  vim.t.inherited_tree = nil
  if saved and not contains(saved.root, file) then saved = nil end
  local win = vim.t.file_tree
  if open and contains(vim.w[win].netrw_treetop, file) then
    -- The listing buffer is shared, but the expanded folders belong to the window.
    if vim.b[api.nvim_win_get_buf(win)].dotfiles_tree_owner ~= win then
      saved = tree_view(win)
    end
  else
    -- Netrw interprets negative sizes as columns and positive sizes as percentages.
    local size = vim.t.inherited_width and -vim.t.inherited_width or 25
    vim.fn["netrw#Lexplore"](size, 0, saved and saved.root or dir)
    vim.t.inherited_width = nil
    win = vim.fn.win_getid(1)
    vim.t.file_tree = win
  end
  if saved then
    api.nvim_win_call(win, function()
      vim.w.netrw_treedict = saved.folders
      vim.fn["netrw#LocalBrowseCheck"](saved.root)
      vim.fn.winrestview(saved.view)
      vim.fn.line("w0") -- A new tab bar can hide the cursor's row. Scroll it back into view.
    end)
  end
  local buf = api.nvim_win_get_buf(win)
  api.nvim_win_call(win, map_tree_mouse)
  vim.w[win].tree_position = nil
  vim.b[buf].dotfiles_tree_owner = win
  -- Opening the tree inside an autocmd can skip Netrw's FileType event.
  attach_icons(buf, file)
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
    vim.t.inherited_tree = tree_view(vim.t.file_tree)
    vim.t.inherited_width = api.nvim_win_get_width(vim.t.file_tree)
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

-- Loaded last, so the sidebar is in place when the tabs line up with it.
load_module("tabs")
