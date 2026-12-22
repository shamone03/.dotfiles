local M = {}

---@alias OsPlatform "windows" | "linux"

---@param platform OsPlatform
M.home_dir = function(platform)
	if platform == "windows" then
		return os.getenv("HOMEDRIVE") .. os.getenv("HOMEPATH") .. "/"
	elseif platform == "linux" then
		return os.getenv("HOME") .. "/"
	else
		return "~/"
	end
end

---@param platform OsPlatform
M.cache_dir = function(platform)
	if platform == "windows" then
		return M.home_dir(platform) .. "/.cache"
	elseif platform == "linux" then
		return M.home_dir(platform) .. "/.cache"
	else
		return "~/.cache"
	end
end

---@param platform OsPlatform
M.projects_dir = function(platform)
	return os.getenv("projects") or M.home_dir(platform) .. "/Projects"
end

return M
