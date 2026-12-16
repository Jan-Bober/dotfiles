-- Colorscheme plugins are lazy: lua/rc/theme.lua picks and applies the right one for the
-- active `theme` scheme (see ~/.config/theme). lazy.nvim loads a plugin the moment it is
-- required or its colorscheme is requested, so unused ones cost nothing.
return {
  { "ellisonleao/gruvbox.nvim", lazy = true }, -- used by the gruvbox-* schemes
  { "RRethy/base16-nvim", lazy = true },       -- fallback: renders any base16 scheme from its palette
}
