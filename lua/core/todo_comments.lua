-- core/todo_comments.lua
local M = {}

function M.opts()
	return {
		-- signs, sign_priority, keywords, gui_style, merge_keywords, highlight :
		-- à copier depuis l'ancien todo_comments_hl.lua
		colors = {
			error = { "DiagnosticError" },
			warning = { "DiagnosticWarn" },
			info = { "DiagnosticInfo" },
			hint = { "DiagnosticHint" },
			default = { "NvCraftedTodoDefault" },
			test = { "NvCraftedTodoTest" },
		},
		-- search : à copier depuis l'ancien todo_comments_hl.lua
	}
end

return M
