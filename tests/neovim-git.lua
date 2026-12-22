-- Run with nvim --headless -u NONE -i NONE -c 'luafile tests/neovim-git.lua'
-- Synthetic files exercise real Git and Netrw without touching the user's index.
local root = vim.fn.resolve(vim.fn.tempname())
local dir = root .. "/sample files"
vim.fn.mkdir(dir .. "/nested/deeper", "p")
vim.fn.mkdir(dir .. "/nest", "p")
local child
local function git(args, input)
  local cmd = { "git", "-C", root, "-c", "core.hooksPath=/dev/null", "-c", "commit.gpgSign=false",
    "-c", "user.name=Test", "-c", "user.email=test@example.invalid" }
  local result = vim.fn.system(vim.list_extend(cmd, args), input or "")
  assert(vim.v.shell_error == 0, result)
  return result
end

local function request(method, ...)
  return vim.rpcrequest(child, method, ...)
end

local function check()
  git({ "init", "-q" })
  for _, path in ipairs({ "same.lua", "nested/same.lua", "nested/deeper/other.lua",
      "nest/clean", "old name", "conflict", "clean" }) do
    vim.fn.writefile({ path }, dir .. "/" .. path)
  end
  git({ "add", "." })
  git({ "commit", "-qm", "Test files" })
  git({ "mv", "sample files/old name", "sample files/new name" })
  vim.fn.writefile({}, dir .. "/added")
  git({ "add", "sample files/added" })
  vim.fn.writefile({}, dir .. "/untracked file")
  vim.fn.writefile({ "changed" }, dir .. "/nested/same.lua")
  vim.fn.writefile({ "changed" }, dir .. "/nested/deeper/other.lua")
  vim.fn.writefile({}, dir .. "/nested/deeper/new file")
  local path = "sample files/conflict"
  local blob = vim.trim(git({ "rev-parse", "HEAD:" .. path }))
  git({ "update-index", "--index-info" }, "0 " .. blob .. "\t" .. path .. "\n"
    .. "100644 " .. blob .. " 2\t" .. path .. "\n100644 " .. blob .. " 3\t" .. path .. "\n")

  child = vim.fn.jobstart({
    vim.v.progpath, "--embed", "-n", "-i", "NONE", "-u", "neovim/init.lua", "--", dir .. "/same.lua",
  }, { rpc = true, env = {
    XDG_CONFIG_HOME = root, XDG_DATA_HOME = root, XDG_STATE_HOME = root, XDG_CACHE_HOME = root,
  } })
  request("nvim_ui_attach", 120, 30, { rgb = true })
  assert(vim.wait(3000, function() return request("nvim_eval", "v:vim_did_enter") == 1 end))
  local function cmd(s) request("nvim_command", s) end
  local function expect(wanted)
    local found
    -- Keep RPC calls out of vim.wait's predicate. On 0.7 each reply wakes it.
    for _ = 1, 100 do
      vim.wait(40)
      local buf = request("nvim_eval", "winbufnr(1)")
      local ns = request("nvim_get_namespaces").DotfilesTreeGit
      assert(ns, "missing Git namespace")
      local lines = request("nvim_buf_get_lines", buf, 0, -1, false)
      found = {}
      for _, mark in ipairs(request("nvim_buf_get_extmarks", buf, ns, 0, -1, { details = true })) do
        assert(mark[4].virt_text_pos == "right_align")
        local symbols = {}
        for _, chunk in ipairs(mark[4].virt_text) do
          symbols[#symbols + 1] = vim.trim(chunk[1])
        end
        found[lines[mark[2] + 1]:gsub("│", "|")] = table.concat(symbols, " ")
      end
      if vim.deep_equal(found, wanted) then return end
    end
    error("expected " .. vim.inspect(wanted) .. " got " .. vim.inspect(found)
      .. request("nvim_command_output", "messages"))
  end
  local wanted = { ["| added"] = "A", ["| new name"] = "R", ["| conflict"] = "U", ["| untracked file"] = "?" }
  -- Two modified files at different depths produce a single M. The clean
  -- sibling named "nest" must not match changes under "nested".
  wanted["| nested/"] = "M ?"
  expect(wanted)
  cmd("redraw")
  local pos = request("nvim_eval", "screenpos(win_getid(1), 1, 1)")
  local lines = request("nvim_buf_get_lines", request("nvim_eval", "winbufnr(1)"), 0, -1, false)
  for row, line in ipairs(lines) do
    local status = wanted[line:gsub("│", "|")]
    if status then
      for i = 1, #status do
        local cell = request("nvim_call_function", "screenstring", { pos.row + row - 1, 29 - #status + i })
        assert(cell == status:sub(i, i), "missing visible status for " .. line)
      end
    end
  end
  cmd("wincmd h")
  cmd("call search('nested/$')")
  cmd("normal \r")
  wanted["| nested/"] = nil
  wanted["| | deeper/"] = "M ?"
  wanted["| | same.lua"] = "M"
  expect(wanted)
  cmd("call search('deeper/$')")
  cmd("normal \r")
  wanted["| | deeper/"] = nil
  wanted["| | | other.lua"] = "M"
  wanted["| | | new file"] = "?"
  expect(wanted)
  cmd("call search('nested/$')")
  cmd("normal \r")
  wanted["| | same.lua"], wanted["| | | other.lua"], wanted["| | | new file"] = nil, nil, nil
  wanted["| nested/"] = "M ?"
  expect(wanted)
  cmd("wincmd l")
  request("nvim_set_current_line", "changed")
  cmd("write")
  wanted["| same.lua"] = "M"
  expect(wanted)
  git({ "add", "sample files/untracked file", "sample files/nested/deeper/new file" })
  cmd("doautocmd FocusGained")
  wanted["| untracked file"] = "A"
  wanted["| nested/"] = "M A"
  expect(wanted)
  git({ "add", "." })
  git({ "commit", "-qm", "Clean working tree" })
  cmd("doautocmd FocusGained")
  vim.wait(300)
  expect({})
  vim.fn.writefile({}, dir .. "/more")
  cmd("doautocmd FocusGained")
  cmd("let $PATH = ''")
  cmd("doautocmd FocusGained")
  vim.wait(300)
  expect({})
  assert(not request("nvim_command_output", "messages"):match("E%d+:"))
end

local ok, err = pcall(check)
if child then vim.fn.jobstop(child) end
vim.fn.delete(root, "rf")
if not ok then print(err) vim.cmd("cquit") end
print("Neovim Git checks passed.")
vim.cmd("qa!")
