-- *****************************************************************
-- * lua/plugins/editing/todo_comments.lu                          *
-- * Github: https://github.com/folke/todo-comments.nvim/tree/main *
-- *                                                               *
-- * Permet de mettre en évidence et de rechercher dans la base de *
-- * code les commentaires de type `TODO`, `HACK` ou `BUG`.        *
-- *****************************************************************

return {
	{
		"folke/todo-comments.nvim",
		event = "VimEnter", -- A l'ouverture de Neovim
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = function()
			return require("core.todo_comments").opts()
		end,
	},
}
