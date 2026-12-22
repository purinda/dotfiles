-- Colours, line numbers and the current line.
local api = vim.api
local group = api.nvim_create_augroup("DotfilesAppearance", {})

-- True colours with 256-colour fallbacks, from the Catppuccin palettes.
local palettes = {
  dark = { row = { "#313244", 237 }, current = { "#f9e2af", 222 }, number = { "#7f849c", 102 }, divider = { "#585b70", 240 } },
  light = { row = { "#dce0e8", 254 }, current = { "#9a5b00", 94 }, number = { "#7c7f93", 102 }, divider = { "#9ca0b0", 247 } },
}

local function define_styles()
  local p = palettes[vim.o.background]
  local row = { bg = p.row[1], ctermbg = p.row[2] }
  api.nvim_set_hl(0, "CursorLine", row)
  api.nvim_set_hl(0, "CursorLineSign", row)
  -- Extend the highlighted row across the number column.
  api.nvim_set_hl(0, "CursorLineNr", {
    fg = p.current[1], ctermfg = p.current[2], bg = p.row[1], ctermbg = p.row[2], bold = true,
  })
  api.nvim_set_hl(0, "LineNr", { fg = p.number[1], ctermfg = p.number[2] })
  api.nvim_set_hl(0, "WinSeparator", { fg = p.divider[1], ctermfg = p.divider[2] })
end

api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_styles })
-- Older dark-only schemes unload when the background changes, without a ColorScheme event.
api.nvim_create_autocmd("OptionSet", { group = group, pattern = "background", callback = define_styles })

-- Catppuccin ships with recent releases. Older ones have the other two.
for _, name in ipairs({ "catppuccin", "habamax", "desert" }) do
  if pcall(vim.cmd, "colorscheme " .. name) then break end
end

vim.o.number = true
vim.o.cursorline = true

-- Netrw turns line numbers off in its own window, and a file opened from
-- there would inherit that. Leave help, terminals and other tools alone.
api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
  group = group,
  callback = function(event)
    local buf = vim.bo[event.buf]
    if event.buf == api.nvim_get_current_buf() and buf.buftype == "" and buf.filetype ~= "netrw" then
      vim.wo.number = true
      vim.wo.cursorline = true
    end
  end,
})
