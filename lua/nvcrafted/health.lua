-- ******************************************************************
-- * lua/nvcrafted/health.lua                                       *
-- *                                                                *
-- * Bilan de santé de NvCrafted, exécuté par :                     *
-- *   :checkhealth nvcrafted                                       *
-- * (Neovim détecte automatiquement lua/<nom>/health.lua)          *
-- *                                                                *
-- * Vérifications réalisées :                                      *
-- * - Compare la version installée avec la dernière version stable *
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

local function other_check()
	health.start(display_submodule("Autres vérifications à venir..."))
	health.info("Présence ou non d'outils externes, outils optionnels, serveurs LSP...")
end

-- ===============================================================
-- = Point d'entrée appelé par :checkhealth nvcrafted
-- ===============================================================
function M.check()
	check_neovim_version()
	other_check()
end

return M
