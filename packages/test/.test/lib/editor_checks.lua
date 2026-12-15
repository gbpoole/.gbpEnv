-- Checks on the Editor, for test_nvim.sh: run in it after its config has
-- loaded, they write 'name<TAB>value' lines to $CHECK_OUT, then quit.

local out = {}
local function result(name, value) table.insert(out, name .. '\t' .. tostring(value)) end

-- Treesitter attaches to a file in each language: it highlights it, and
-- (where the language has an indent query) sets its indentexpr
for _, file in ipairs { { 'py', { 'def f(a):', '    return a' } }, { 'lua', { 'local function f(a)', '  return a', 'end' } } } do
  local path = vim.fn.tempname() .. '.' .. file[1]
  vim.fn.writefile(file[2], path)
  vim.cmd.edit(path)
  local buf = vim.api.nvim_get_current_buf()
  vim.wait(5000, function() return vim.treesitter.highlighter.active[buf] ~= nil end, 50)
  result('treesitter ' .. file[1], vim.treesitter.highlighter.active[buf] ~= nil)
  result('indentexpr ' .. file[1], vim.bo[buf].indentexpr)
  -- ... and its language server attaches
  local server = ({ py = 'basedpyright', lua = 'lua_ls' })[file[1]]
  vim.wait(60000, function() return #vim.lsp.get_clients { bufnr = buf, name = server } > 0 end, 200)
  result('lsp ' .. file[1], #vim.lsp.get_clients { bufnr = buf, name = server } > 0 and server or 'none')
end

-- A cold start installed everything: each plugin at its locked revision,
-- each Mason tool, each parser
local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath 'config' .. '/nvim-pack-lock.json'), '\n'))
local installed, wrong = {}, {}
for _, p in ipairs(vim.pack.get()) do
  installed[p.spec.name] = p.rev
end
for name, entry in pairs(lock.plugins) do
  if installed[name] ~= entry.rev then table.insert(wrong, name) end
end
table.sort(wrong)
result('plugins not at their locked revision', #wrong == 0 and 'none' or table.concat(wrong, ' '))

local registry, to_package = require 'mason-registry', require('mason-lspconfig').get_mappings().lspconfig_to_package
local tools = vim.tbl_filter(function(t) return not registry.is_installed(to_package[t] or t) end, vim.g.gbp_mason_tools or { 'gbp_mason_tools unset' })
result('Mason tools missing', #tools == 0 and 'none' or table.concat(tools, ' '))

local have = require('nvim-treesitter').get_installed 'parsers'
local parsers = vim.tbl_filter(function(p) return not vim.list_contains(have, p) end, vim.g.gbp_parsers or { 'gbp_parsers unset' })
result('parsers missing', #parsers == 0 and 'none' or table.concat(parsers, ' '))

-- The Agents' plugins load
local agents = vim.tbl_filter(function(m) return not pcall(require, m) end, { 'claudecode', 'opencode' })
result('agent plugins failing', #agents == 0 and 'none' or table.concat(agents, ' '))

-- Every leader map says what it does (which-key and :h gbp rely on it)
local missing = {}
for _, mode in ipairs { 'n', 'x', 'o' } do
  for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
    if map.lhs:match '^ ' and (map.desc or '') == '' then table.insert(missing, mode .. ':' .. vim.fn.keytrans(map.lhs)) end
  end
end
result('leader maps without desc', #missing == 0 and 'none' or table.concat(missing, ' '))

-- :help gbp opens the Editor's own help
local ok = pcall(vim.cmd.help, 'gbp-loop')
result('help gbp', ok and vim.fn.expand '%:t' or 'missing')
vim.cmd 'only'

-- :checkhealth: no errors, but for Neovim's own checks of the terminal and
-- environment (vim.health), which depend on where the test runs
vim.cmd 'checkhealth'
local health = vim.api.nvim_get_current_buf()
local count, stable = -1, 0
vim.wait(120000, function()
  local n = vim.api.nvim_buf_line_count(health)
  stable = n == count and stable + 1 or 0
  count = n
  return stable >= 6
end, 500)
local errors, section = {}, ''
for _, line in ipairs(vim.api.nvim_buf_get_lines(health, 0, -1, false)) do
  section = line:match '^([%w_.-]+):%s' or section
  if line:match 'ERROR' and section ~= 'vim.health' then table.insert(errors, section .. ': ' .. vim.trim(line)) end
end
result('health errors', #errors == 0 and 'none' or table.concat(errors, ' | '))

vim.fn.writefile(out, vim.env.CHECK_OUT)
vim.cmd 'qa!'
