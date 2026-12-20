-- ******************************************************************
-- * lua/nvcrafted/health.lua                                       *
-- *                                                                *
-- * Bilan de santé de NvCrafted, exécuté par :                     *
-- *   :checkhealth nvcrafted                                       *
-- * (Neovim détecte automatiquement lua/<nom>/health.lua)          *
-- *                                                                *
-- * Vérifications réalisées :                                      *
-- * - Compare la version installée avec la dernière version stable *
-- * - Lance lua_ls sur l'ensemble des fichiers dans 'lua/'         *
-- *   (prend quelques secondes pour une vérification complète)     *
-- ******************************************************************

local M = {}

local health = vim.health

-- ===============================================================
-- = Fonctions utilitaires
-- ===============================================================

--- Affiche les titres soulignés des sous-modules
--- 'strchars' pour compter les caractères
--- @param title string : Le titre du sous-module
--- @return string
local function display_submodule(title)
	return title .. "\n" .. string.rep("=", vim.fn.strchars(title))
end

--- Formate une version en chaîne
--- @param v table : table avec les champs major, minor, patch
--- @return string : ex. "v0.12.2"
local function format_version(v)
	return string.format("v%d.%d.%d", v.major, v.minor, v.patch)
end

--- Récupère uniquement la dernière version stable de Neovim depuis GitHub
--- Utilisation de 'curl' (cf. man curl pour les options '-s', '-L', '-m')
--- @return table|nil : version {major, minor, patch}, ou nil en cas d'erreur
local function get_latest_version_from_github()
	local api_url = "https://api.github.com/repos/neovim/neovim/releases/latest"
	local timeout_s = 5
	local ok, version = pcall(function()
		local result = vim.system({ "curl", "-s", "-L", "-m", tostring(timeout_s), api_url }, { text = true })
			:wait((timeout_s + 1) * 1000)
		return vim.version.parse(vim.json.decode(result.stdout).tag_name)
	end)
	return ok and version or nil
end

--- Liste les fichiers .lua de la configuration contenant erreurs ou avertissements
--- (un seul lancement de lua_ls en mode --check sur tout le dossier lua/)
--- @return string[]|nil : chemins relatifs à lua/, triés ; nil si l'analyse a échoué
local function get_files_with_issues()
	-- Chemin du répertoire Lua (chemin logique) :
	local lua_dir = vim.fn.stdpath("config") .. "/lua"
	-- liens symboliques éventuels résolus ou chemin logique :
	local root = (vim.uv.fs_realpath(lua_dir) or lua_dir) .. "/"
	-- Générer un fichier temporaire (à la racine de nvim) pour l'analyse :
	local tmp = vim.fn.tempname()
	vim.fn.mkdir(tmp, "p")
	local luarc, report = tmp .. "/luarc.json", tmp .. "/check.json"
	-- Ecriture du fichier de configuration 'luarc' (lu par lua_ls en mode 'check') :
	vim.fn.writefile({
		vim.json.encode({ -- Cf. https://luals.github.io/wiki/configuration/
			runtime = { version = "LuaJIT" }, -- vise Lua 5.1
			diagnostics = { globals = { "vim", "Snacks" } }, -- variables globales utilisées
			workspace = {
				library = { vim.env.VIMRUNTIME }, -- ajoute le RUNTIME de Neovim
				checkThirdParty = false,
			}, -- Evite les bibliothèques tierces
		}),
	}, luarc)
	-- Lancement de Lua_ls :
	local ok, result = pcall(function()
		return vim.system({
			"lua-language-server",
			"--check", -- Active le mode 'analyse'
			root, -- sur lua/
			"--checklevel=Warning", -- Niveau 'warning' et 'error'
			"--configpath=" .. luarc,
			"--logpath=" .. tmp, -- Redirige vers le fichier temporaire
			"--check_out_path=" .. report, -- Rapport json
		}, { text = true }):wait(60000) -- Stop si > 1mn
	end)
	-- Lecture du rapport d'analyse :
	local data
	if vim.fn.filereadable(report) == 1 then -- si fichier existe et lisible
		local decoded, parsed = pcall(vim.json.decode, table.concat(vim.fn.readfile(report), "\n")) -- liste de lignes recollée en une chaîne
		data = decoded and parsed or nil
	elseif ok and result.code == 0 then
		data = {} -- pas de rapport et code 0 : rien à signaler
	end
	vim.fn.delete(tmp, "rf") -- Supprime le fichier temporaire
	-- Si échec de l'analyse :
	if not data then
		return nil
	end
	-- Rapport transformé en une liste de chemins relatifs triés :
	local files = {}
	for local_file in pairs(data) do
		-- !! 'vim.uri.to_fname' à partir de nvim 0.13
		local relative_path = vim.uri.to_fname(local_file):sub(#root + 1)
		table.insert(files, relative_path)
	end
	table.sort(files)
	return files -- string[]
end

-- ===============================================================
-- = Vérifications à réaliser
-- ===============================================================

local function check_neovim_version()
	health.start(display_submodule("Version de Neovim"))
	local installed = vim.version()
	local latest = get_latest_version_from_github()
	if not latest then -- Impossibilité d'accéder à la dernière version stable
		local advice = {
			"Problème reséau",
			"Problème API GitHub",
			"Autre",
			"Réessayer ou tester plus tard",
		}
		health.warn("Impossible de récupérer la dernière version stable", advice)
		return
	end
	local installed_str = format_version(installed)
	local latest_str = format_version(latest)
	local cmp = vim.version.cmp(
		{ installed.major, installed.minor, installed.patch },
		{ latest.major, latest.minor, latest.patch }
	)
	if cmp == 0 then
		health.ok("Neovim à jour (" .. installed_str .. ")")
	elseif cmp < 0 then
		local advice = {
			"Version installée de Neovim : " .. installed_str,
			"Dernière version stable : " .. latest_str,
		}
		health.warn("Mettre à jour Neovim", advice)
	else
		health.info(
			"Version installée ("
				.. installed_str
				.. ") plus récente que la dernière version stable ("
				.. latest_str
				.. ")"
		)
	end
end

local function check_config_warnings()
	health.start(display_submodule("Analyse de la configuration (lua_ls)"))
	local files = get_files_with_issues() -- string[]
	if not files then
		health.warn("L'analyse de la configuration a échoué")
	elseif #files == 0 then
		health.ok("Aucun avertissement ni erreur dans la configuration")
	else
		health.warn("Fichiers contenant des avertissements ou des erreurs", files)
	end
end

-- ===============================================================
-- = Point d'entrée appelé par :checkhealth nvcrafted
-- ===============================================================
function M.check()
	check_neovim_version()
	check_config_warnings()
end

return M
