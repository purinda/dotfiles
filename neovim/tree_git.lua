-- Read Git's NUL-delimited porcelain without involving a shell or locking the index.
local api = vim.api
local ns = api.nvim_create_namespace("DotfilesTreeGit")
local status_order = { "U", "M", "A", "R", "?" }
local styles = {
  M = { "Modified", "#ffc874", 222 }, A = { "Added", "#9ce3a3", 114 },
  ["?"] = { "Untracked", "#8dcaff", 117 }, R = { "Renamed", "#cba6f7", 183 },
  U = { "Conflict", "#ff8080", 210 },
}

local function define_styles()
  for _, style in pairs(styles) do
    api.nvim_set_hl(0, "DotfilesTreeGit" .. style[1], { fg = style[2], ctermfg = style[3], bold = true })
  end
end

define_styles()
api.nvim_create_autocmd("ColorScheme", { group = "FileTree", callback = define_styles })

local function parse(data, prefix)
  local result = {}
  local record = data:gmatch("[^%z]+")
  for entry in record do
    local xy, path = entry:sub(1, 2), entry:sub(4)
    -- With -z the destination comes first, followed by a separate source path.
    if xy:find("[RC]") then record() end
    if vim.startswith(path, prefix) then
      local status
      if xy:find("U") or xy == "AA" or xy == "DD" then status = "U"
      elseif xy == "??" then status = "?"
      elseif xy:find("R") then status = "R"
      elseif xy:find("[AC]") then status = "A"
      elseif xy:find("[MT]") then status = "M" end
      result[path:sub(#prefix + 1)] = status
    end
  end
  return result
end

local function render(buf, entries, changes)
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local folders = {}
  for _, path in pairs(entries) do
    if path:sub(-1) == "/" then folders[path] = {} end
  end
  -- Only collapsed directories are in entries. Match whole path components
  -- so a change belongs to at most one visible folder, even deep in the tree.
  for path, status in pairs(changes) do
    for slash in path:gmatch("()/") do
      local folder = folders[path:sub(1, slash)]
      if folder then
        folder[status] = true
        break
      end
    end
  end
  for row, path in pairs(entries) do
    local folder = folders[path]
    local single = changes[path] or changes[path:gsub("[*@]$", "")]
    local text = {}
    for _, status in ipairs(status_order) do
      if single == status or (folder and folder[status]) then
        text[#text + 1] = { status .. " ", "DotfilesTreeGit" .. styles[status][1] }
      end
    end
    if #text > 0 then
      api.nvim_buf_set_extmark(buf, ns, row - 1, 0, {
        virt_text = text,
        virt_text_pos = "right_align", hl_mode = "combine",
      })
    end
  end
end

-- A new listing supersedes any pending request, even when the same Netrw
-- buffer has been reused for a different directory in another tab.
local pending = {}
local function cancel(buf)
  local request = pending[buf]
  pending[buf] = nil
  if request and request.job then pcall(vim.fn.jobstop, request.job) end
end

local function refresh(buf, root, entries)
  cancel(buf)
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if not root or not next(entries) or vim.fn.executable("git") == 0 then return end

  local request = { tick = api.nvim_buf_get_changedtick(buf) }
  pending[buf] = request
  local function current()
    return pending[buf] == request and api.nvim_buf_is_loaded(buf)
      and api.nvim_buf_get_changedtick(buf) == request.tick
  end
  local function run(args, callback)
    local output = ""
    local ok, id = pcall(vim.fn.jobstart, vim.list_extend({ "git", "--no-optional-locks" }, args), {
      cwd = root, stdout_buffered = true,
      on_stdout = function(_, chunks)
        -- jobstart represents NUL as a newline inside each line.
        for i, chunk in ipairs(chunks) do chunks[i] = chunk:gsub("\n", "\0") end
        output = table.concat(chunks, "\n")
      end,
      on_exit = function(_, code)
        if not current() then return end
        request.job = nil
        if code == 0 then callback(output) end
      end,
    })
    if ok and id > 0 then request.job = id end
  end

  vim.defer_fn(function()
    if not current() then return end
    -- Porcelain paths start at the repository root, even for a nested sidebar.
    run({ "rev-parse", "--show-prefix" }, function(prefix)
      prefix = prefix:gsub("\n$", "")
      run({ "status", "--porcelain=v1", "-z", "--untracked-files=all", "--renames", "--", "." }, function(data)
        render(buf, entries, parse(data, prefix))
      end)
    end)
  end, 80)
end

api.nvim_create_autocmd("BufUnload", {
  group = "FileTree", callback = function(event) cancel(event.buf) end,
})

return refresh
