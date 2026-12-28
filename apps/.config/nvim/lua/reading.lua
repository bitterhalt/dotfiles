local M = {}

-- Window-local options applied while reading prose. Previous values are
-- restored per window when reading mode is toggled off.
local options = {
  wrap = true,
  linebreak = true,
  breakindent = true,
  showbreak = "  ↳ ",
  number = false,
  relativenumber = false,
  cursorline = false,
  conceallevel = 3,
  concealcursor = "n",
  scrolloff = 6,
  -- spell = true, -- enable once you have a dictionary for your language
}

local filetypes = { markdown = true, text = true }
local auto_lines = 300

---@param win integer
---@return boolean
function M.is_enabled(win)
  return vim.w[win].slimline_reading == true
end

---@param win integer
local function enable(win)
  if M.is_enabled(win) then
    return
  end

  local prev = {}
  for name, value in pairs(options) do
    prev[name] = vim.api.nvim_get_option_value(name, { scope = "local", win = win })
    vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
  end
  vim.w[win].slimline_reading = true
  vim.w[win].slimline_reading_prev = prev
end

---@param win integer
local function disable(win)
  if not M.is_enabled(win) then
    return
  end

  local prev = vim.w[win].slimline_reading_prev or {}
  for name, value in pairs(prev) do
    vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
  end
  vim.w[win].slimline_reading = nil
  vim.w[win].slimline_reading_prev = nil
end

-- Called from prose ftplugins: long documents start in reading mode.
function M.auto()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  if
    filetypes[vim.bo[buf].filetype]
    and vim.bo[buf].buftype == ""
    and vim.api.nvim_buf_line_count(buf) >= auto_lines
  then
    enable(win)
  else
    disable(win)
  end
end

function M.toggle()
  local win = vim.api.nvim_get_current_win()
  if M.is_enabled(win) then
    disable(win)
    vim.notify("Reading mode: off", vim.log.levels.INFO)
  else
    enable(win)
    vim.notify("Reading mode: on", vim.log.levels.INFO)
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("slimline_reading", { clear = true }),
    callback = function(args)
      if not filetypes[args.match] then
        disable(vim.api.nvim_get_current_win())
      end
    end,
  })
end

return M
