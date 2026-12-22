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
-- Resolve the installed init.lua symlink so its companion stays in the repo.
local source = vim.fn.resolve(debug.getinfo(1, "S").source:sub(2))
local attach_icons = dofile(vim.fn.fnamemodify(source, ":p:h") .. "/tree_icons.lua")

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

-- Netrw consumes pending drag events in its click handler. Pass divider
-- presses to Neovim and keep the normal Netrw action for listing clicks.
local function map_tree_mouse()
  if api.nvim_get_current_win() ~= vim.t.file_tree then return end
  if vim.fn.maparg("<LeftMouse>", "n") ~= "<Plug>NetrwLeftmouse" then return end
  vim.keymap.set("n", "<LeftMouse>", function()
    local mouse = vim.fn.getmousepos()
    if mouse.winid == vim.t.file_tree and mouse.wincol > api.nvim_win_get_width(mouse.winid) then
      return "<LeftMouse>"
    end
    return "<Plug>NetrwLeftmouse"
  end, { buffer = true, expr = true, silent = true })
end

-- Netrw recreates its mappings whenever a folder is expanded.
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
