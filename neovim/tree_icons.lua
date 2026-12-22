-- Each entry defines a Nerd Font glyph, true colour and a 256-colour fallback.
local icons = {
  Folder = { "", "#8cbef7", 111 },
  Open = { "", "#8cbef7", 111 },
  File = { "", "#c4c6cd", 250 },
  Lua = { "", "#81b5ff", 111 },
  Python = { "", "#f7cd64", 221 },
  Swift = { "", "#ff9770", 209 },
  Rust = { "", "#efa779", 215 },
  Go = { "", "#67d9ef", 81 },
  JavaScript = { "", "#f7df70", 221 },
  TypeScript = { "", "#80bfff", 111 },
  React = { "", "#61dafb", 81 },
  PHP = { "", "#b6acf5", 147 },
  HTML = { "", "#ff9770", 209 },
  CSS = { "", "#80bfff", 111 },
  Shell = { "", "#9ce3a3", 114 },
  Docker = { "", "#69bcff", 75 },
  Git = { "", "#fa896c", 209 },
  Markdown = { "", "#91baff", 111 },
  Config = { "", "#bfc9dc", 251 },
  Json = { "", "#f7cd64", 221 },
}

local filenames = {
  [".gitconfig"] = "Git", [".gitignore"] = "Git", [".gitmodules"] = "Git",
  [".gitattributes"] = "Git", [".dockerignore"] = "Docker", dockerfile = "Docker",
  ["compose.yaml"] = "Docker", ["compose.yml"] = "Docker",
  ["docker-compose.yaml"] = "Docker", ["docker-compose.yml"] = "Docker",
  install = "Shell", zshrc = "Shell", [".zshrc"] = "Shell", [".bashrc"] = "Shell",
}

local extensions = {
  lua = "Lua", py = "Python", swift = "Swift", rs = "Rust", go = "Go",
  js = "JavaScript", mjs = "JavaScript", cjs = "JavaScript", ts = "TypeScript",
  jsx = "React", tsx = "React", php = "PHP", html = "HTML", css = "CSS",
  sh = "Shell", bash = "Shell", zsh = "Shell", md = "Markdown", markdown = "Markdown",
  conf = "Config", ini = "Config", toml = "Config", yaml = "Config", yml = "Config",
  json = "Json", jsonc = "Json", env = "Config",
}

local api = vim.api
local group = "DotfilesTree"
local inline = vim.fn.has("nvim-0.10") == 1
local icon_ns = api.nvim_create_namespace(group)
local guide_ns = api.nvim_create_namespace(group .. "Guides")

local function define_icons()
  for name, icon in pairs(icons) do
    local sign = group .. name
    api.nvim_set_hl(0, sign, { fg = icon[2], ctermfg = icon[3] })
    if not inline then
      vim.fn.sign_define(sign, { text = icon[1], texthl = sign })
    end
  end
end

-- Netrw uses either ASCII or box-drawing branches depending on the UI.
local function icon_for(line, following)
  local branch = vim.startswith(line, "│ ") and "│ " or "| "
  local start = 1
  while line:sub(start, start + #branch - 1) == branch do
    start = start + #branch
  end
  local name = line:sub(start)
  if name:sub(-1) == "/" then
    -- Top-level entries and folders with visible children get the open glyph.
    local expanded = start == 1 or vim.startswith(following, line:sub(1, start - 1) .. branch)
    return expanded and "Open" or "Folder", start - 1
  end
  name = name:gsub("%*$", ""):lower()
  return filenames[name] or extensions[name:match("%.([^.]+)$")] or "File", start - 1
end

local function refresh(buf)
  if not api.nvim_buf_is_loaded(buf) then return end
  api.nvim_buf_clear_namespace(buf, guide_ns, 0, -1)
  if inline then
    api.nvim_buf_clear_namespace(buf, icon_ns, 0, -1)
  else
    vim.fn.sign_unplace(group, { buffer = buf })
  end
  if vim.bo[buf].filetype ~= "netrw" or vim.b[buf].netrw_liststyle ~= 3 then return end

  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  local signs = {}
  for row, line in ipairs(lines) do
    local name, col = icon_for(line, lines[row + 1] or "")
    -- Netrw parses its ASCII pipes when resolving paths. Only change their display.
    if col > 0 and line:sub(1, 1) == "|" then
      api.nvim_buf_set_extmark(buf, guide_ns, row - 1, 0, {
        virt_text = { { ("│ "):rep(col / 2), "Directory" } }, virt_text_pos = "overlay",
      })
    end
    if inline then
      api.nvim_buf_set_extmark(buf, icon_ns, row - 1, col, {
        virt_text = { { icons[name][1] .. " ", group .. name } }, virt_text_pos = "inline",
      })
    else
      signs[row] = { buffer = buf, group = group, lnum = row, name = group .. name }
    end
  end
  if not inline then vim.fn.sign_placelist(signs) end
end

define_icons()
api.nvim_create_autocmd("ColorScheme", { group = "FileTree", callback = define_icons })

local function attach(buf)
  if vim.b[buf].dotfiles_tree_icons then return end
  -- Netrw rebuilds a listing in many edits. Render once after the last edit.
  local pending = false
  local function changed()
    if pending then return end
    pending = true
    vim.schedule(function()
      pending = false
      refresh(buf)
    end)
  end
  vim.b[buf].dotfiles_tree_icons = api.nvim_buf_attach(buf, false, {
    on_lines = changed, on_reload = changed,
  })
  changed()
end

-- Cover Netrw trees opened directly with :Explore as well as the sidebar.
api.nvim_create_autocmd("FileType", {
  group = "FileTree",
  pattern = "netrw",
  callback = function(event) attach(event.buf) end,
})

return attach
