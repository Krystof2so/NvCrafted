-- *******************************************************************
-- * core/highlights/todo_comments.lua                               *
-- *                                                                 *
-- * Highlights de todo-comments.nvim pour NvCrafted.                *
-- * Consomme core/highlights/palettes.lua                           *
-- *                                                                 *
-- * Appelé depuis plugins/editing/todo_comments.lua                 *
-- *******************************************************************

local M = {}

function M.setup()
	local p = require("core.highlights.themes").get()
	local hl = vim.api.nvim_set_hl

	-- Groupes dédiés aux mots-clés sans équivalent natif
	hl(0, "NvCraftedTodoDefault", { fg = p.default.hex })
	hl(0, "NvCraftedTodoTest", { fg = p.test.hex })
end

return M
