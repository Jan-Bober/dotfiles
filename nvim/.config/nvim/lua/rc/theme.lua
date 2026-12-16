-- Follows the system-wide theme set with the `theme` command.
-- The command writes ~/.local/state/theme/nvim.json; this module applies it at startup and
-- watches the file, so every running Neovim instance switches live.
local M = {}

local uv = vim.uv or vim.loop
local state_dir = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/theme"
local state_file = state_dir .. "/nvim.json"
local applied -- slug of the scheme currently applied

local function read_state()
  local ok, lines = pcall(vim.fn.readfile, state_file)
  if not ok then return nil end
  local decoded, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not decoded or type(data) ~= "table" then return nil end
  return data
end

function M.apply(force)
  local data = read_state()
  if not data then
    if not applied then -- no `theme set` has happened yet: keep the old default look
      vim.o.background = "dark"
      pcall(vim.cmd.colorscheme, "gruvbox")
      applied = "fallback"
    end
    return
  end
  if not force and data.slug == applied then return end

  vim.o.background = data.variant == "light" and "light" or "dark"
  local name = data.colorscheme
  local ok, err
  if name == "gruvbox" then
    ok, err = pcall(function()
      require("gruvbox").setup({ terminal_colors = true, contrast = data.contrast or "" })
      vim.cmd.colorscheme("gruvbox")
    end)
  elseif type(name) == "string" and name ~= "" then
    ok, err = pcall(vim.cmd.colorscheme, name)
  else
    ok, err = pcall(function()
      require("base16-colorscheme").setup(data.palette)
      vim.g.colors_name = "base16-" .. tostring(data.slug)
    end)
  end
  if not ok then
    vim.notify("theme: could not apply '" .. tostring(data.slug) .. "': " .. tostring(err), vim.log.levels.WARN)
    return
  end
  applied = data.slug
  vim.api.nvim_exec_autocmds("User", { pattern = "ThemeChanged", modeline = false })
end

function M.setup()
  M.apply(true)
  vim.fn.mkdir(state_dir, "p")
  -- Watch the directory, not the file: `theme` replaces the file atomically (rename),
  -- which would orphan a watcher attached to the old inode.
  local handle, timer = uv.new_fs_event(), uv.new_timer()
  handle:start(state_dir, {}, function(err, filename)
    if err or filename ~= "nvim.json" then return end
    timer:stop()
    timer:start(60, 0, vim.schedule_wrap(function() M.apply() end)) -- debounce
  end)
  M._handle, M._timer = handle, timer -- keep references alive
end

return M
