-- Tabs one and a half rows high, starting beside the sidebar. Names are drawn on
-- the tab line. Window bars form the row below it, where half blocks extend each tab.
local api = vim.api
local group = api.nvim_create_augroup("DotfilesTabs", {})
local has_winbar = vim.fn.exists("+winbar") == 1
local padding, gap, close_width, min_name = 2, 1, 3, 14

local palettes = {
  dark = { bar = { "#11111b", 233 }, on = { "#45475a", 240, "#ffffff", 255 }, off = { "#292a3b", 236, "#a6adc8", 146 } },
  light = { bar = { "#dce0e8", 254 }, on = { "#7287fd", 63, "#ffffff", 255 }, off = { "#ccd0da", 252, "#4c4f69", 239 } },
}

local function define_styles()
  local p = palettes[vim.o.background]
  api.nvim_set_hl(0, "DotfilesTabBar", { fg = p.off[3], ctermfg = p.off[4], bg = p.bar[1], ctermbg = p.bar[2] })
  for name, tab in pairs({ DotfilesTabOn = p.on, DotfilesTabOff = p.off }) do
    api.nvim_set_hl(0, name, { fg = tab[3], ctermfg = tab[4], bg = tab[1], ctermbg = tab[2], bold = tab == p.on })
    api.nvim_set_hl(0, name .. "Edge", { fg = tab[1], ctermfg = tab[2], bg = p.bar[1], ctermbg = p.bar[2] })
  end
end

define_styles()
api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_styles })
-- Older dark-only schemes unload when the background changes, without a ColorScheme event.
api.nvim_create_autocmd("OptionSet", { group = group, pattern = "background", callback = define_styles })

local function is_tree(win)
  return vim.bo[api.nvim_win_get_buf(win)].filetype == "netrw"
end

-- Columns taken by the sidebar and its divider.
local function sidebar_width()
  local win = vim.fn.win_getid(1)
  if vim.t.file_tree ~= win or not is_tree(win) then return 0 end
  return api.nvim_win_get_width(win) + 1
end

local function tab_names(tabs)
  local bufs, seen, names = {}, {}, {}
  for i, tab in ipairs(tabs) do
    local win = api.nvim_tabpage_get_win(tab)
    -- Name the tab after its file while the sidebar has the focus.
    if is_tree(win) then win = api.nvim_tabpage_list_wins(tab)[2] or win end
    bufs[i] = api.nvim_win_get_buf(win)
    local path = api.nvim_buf_get_name(bufs[i])
    local name = vim.fn.fnamemodify(path, ":t")
    seen[name] = seen[name] or {}
    seen[name][path] = true
    names[i] = name
  end
  for i, name in ipairs(names) do
    -- Add the folder when different files share a name.
    if name ~= "" and vim.tbl_count(seen[name]) > 1 then
      name = vim.fn.fnamemodify(api.nvim_buf_get_name(bufs[i]), ":h:t") .. "/" .. name
    end
    names[i] = vim.fn.strtrans(name == "" and "[No Name]" or name) .. (vim.bo[bufs[i]].modified and " +" or "")
  end
  return names
end

local function shorten(name, limit)
  if vim.fn.strdisplaywidth(name) <= limit then return name end
  repeat
    name = vim.fn.strcharpart(name, 0, vim.fn.strchars(name) - 1)
  until vim.fn.strdisplaywidth(name) < limit
  return name .. "…"
end

-- Both rows are drawn from the same list of cells: { width, text, tab, active }.
local function layout()
  local tabs, left = api.nvim_list_tabpages(), sidebar_width()
  local active = api.nvim_tabpage_get_number(api.nvim_get_current_tabpage())
  local names, widths = tab_names(tabs), {}
  local room = vim.o.columns - left - close_width

  local function measure()
    local total = 0
    for i, name in ipairs(names) do
      widths[i] = vim.fn.strdisplaywidth(name) + 2 * padding + gap
      total = total + widths[i]
    end
    return total
  end

  local first, last = 1, #tabs
  if measure() > room then
    local limit = math.max(min_name, math.floor(room / #tabs) - 2 * padding - gap)
    for i, name in ipairs(names) do names[i] = shorten(name, limit) end
    if measure() > room then
      -- Still too many. Show as many as fit around the active tab.
      first, last = active, active
      local used, grown = widths[active] + 2, true
      while grown do
        grown = false
        if last < #tabs and used + widths[last + 1] <= room then
          last = last + 1
          used, grown = used + widths[last], true
        end
        if first > 1 and used + widths[first - 1] <= room then
          first = first - 1
          used, grown = used + widths[first], true
        end
      end
    end
  end

  local cells = { { width = left } }
  if first > 1 then cells[#cells + 1] = { width = 1, text = "‹" } end
  for i = first, last do
    local pad = (" "):rep(padding)
    cells[#cells + 1] = { width = widths[i] - gap, text = pad .. names[i] .. pad, tab = i, active = i == active }
    cells[#cells + 1] = { width = gap }
  end
  if last < #tabs then cells[#cells + 1] = { width = 1, text = "›" } end
  return cells
end

local function style(cell)
  if not cell.tab then return "DotfilesTabBar" end
  return cell.active and "DotfilesTabOn" or "DotfilesTabOff"
end

DotfilesTabs = {}

function DotfilesTabs.names_row()
  local out = {}
  for _, cell in ipairs(layout()) do
    local text = (cell.text or (" "):rep(cell.width)):gsub("%%", "%%%%")
    out[#out + 1] = ("%%#%s#"):format(style(cell))
      .. (cell.tab and ("%%%dT%s%%T"):format(cell.tab, text) or text)
  end
  return table.concat(out) .. "%#DotfilesTabBar#%=%#DotfilesTabOff#%999X X %X"
end

-- Each window draws the part of the row above it.
function DotfilesTabs.edge_row()
  local win = vim.g.statusline_winid
  local from = api.nvim_win_get_position(win)[2]
  local to = from + api.nvim_win_get_width(win)
  local out, col = {}, 0
  for _, cell in ipairs(layout()) do
    local width = math.min(col + cell.width, to) - math.max(col, from)
    if width > 0 then
      out[#out + 1] = cell.tab
        and ("%%#%sEdge#%%%d@v:lua.DotfilesTabs.select@%s%%X"):format(style(cell), cell.tab, ("▀"):rep(width))
        or "%#DotfilesTabBar#" .. (" "):rep(width)
    end
    col = col + cell.width
  end
  return table.concat(out) .. "%#DotfilesTabBar#%="
end

function DotfilesTabs.select(tab)
  vim.cmd(tab .. "tabnext")
end

vim.o.tabline = "%!v:lua.DotfilesTabs.names_row()"
if not has_winbar then return end -- Before 0.8 the tabs stay one row high.

-- Only windows that touch the tab line need the second row.
local function update_edges()
  local shown = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #api.nvim_list_tabpages() > 1)
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_get_config(win).relative == "" then
      local top = api.nvim_win_get_position(win)[1] <= 1
      local bar = shown and top and "%!v:lua.DotfilesTabs.edge_row()" or ""
      if api.nvim_get_option_value("winbar", { scope = "local", win = win }) ~= bar then
        -- Resizing the window for its bar would also scroll the text.
        api.nvim_win_call(win, function()
          local view = vim.fn.winsaveview()
          api.nvim_set_option_value("winbar", bar, { scope = "local", win = win })
          vim.fn.winrestview(view)
          vim.fn.line("w0") -- Scrolls only if the cursor would be out of view.
        end)
      end
    end
  end
end

api.nvim_create_autocmd({ "VimEnter", "TabEnter", "WinNew", "BufWinEnter" }, { group = group, callback = update_edges })
-- The layout only settles after these events.
api.nvim_create_autocmd({ "WinNew", "WinClosed", "TabClosed", "VimResized" }, {
  group = group,
  callback = function() vim.schedule(update_edges) end,
})
