-- Neovim bundles highlighting rules for most languages, but several leave
-- function calls and type names plain. Add both on top of the bundled rules.
local call = [[syntax match DotfilesCall /\<[a-z_]\w*\ze(/]]
local method = [[syntax match DotfilesCall /\.\@1<=\u\w*\ze(/]] -- Capitalised, as in Go and C#.
local type_name = [[syntax match DotfilesType /\<\u\w*\l\w*\>/]] -- Skips constants such as MAX_SIZE.

local rules = {
  c = { call },
  cs = { type_name, call, method },
  go = { type_name, call, method },
}
for _, name in ipairs({
  "cpp", "dart", "java", "javascript", "javascriptreact", "kotlin", "python",
  "rust", "scala", "swift",
}) do
  rules[name] = { type_name, call }
end
-- The TypeScript rules wrap every name in a group of its own, so match inside those too.
local inside = " containedin=typescriptIdentifierName,typescriptProp,typescriptTypeReference,typescriptClassHeritage"
rules.typescript = { type_name .. inside, call .. inside }
rules.typescriptreact = rules.typescript

-- The default SQL dialect is Oracle's, which misses LIMIT, BIGINT and PRIMARY KEY.
vim.g.sql_type_default = vim.g.sql_type_default or "mysql"

-- Load the bundled rules first. Later matches take priority over earlier ones.
vim.cmd("syntax enable")
vim.api.nvim_create_autocmd("Syntax", {
  group = vim.api.nvim_create_augroup("DotfilesSyntax", {}),
  callback = function(event)
    -- Older releases lack rules for some languages. Alone, these would colour comments too.
    if not vim.b.current_syntax then return end
    for _, rule in ipairs(rules[event.match] or {}) do vim.cmd(rule) end
    vim.cmd("highlight default link DotfilesCall Function")
    vim.cmd("highlight default link DotfilesType Type")
    -- The Java rules also recolour comments in HTML files opened afterwards.
    vim.cmd("highlight! link htmlComment Comment")
  end,
})
