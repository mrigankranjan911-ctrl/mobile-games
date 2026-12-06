-- The player's own portrait: picked from the phone (photopicker native extension), kept as a JPEG
-- in the save folder, shown round in the header and on the Me page.
local M = {}
local TEX = "player_photo"
M.PATH = sys.get_save_file("rainmaker", "player_photo.jpg")
local loaded, tried = false, false
local waiting

function M.available()
	return photopicker ~= nil and photopicker.available() == true
end

local function read(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local d = f:read("*a")
	f:close()
	return d
end

function M.load(force)
	if loaded and not force then return TEX end
	if tried and not force then return nil end
	tried = true
	local data = read(M.PATH)
	if not data or #data < 100 then return nil end
	local img = image.load(data)
	if not img then return nil end
	if loaded then pcall(gui.delete_texture, TEX); loaded = false end
	if gui.new_texture(TEX, img.width, img.height, img.type, img.buffer, false) then loaded = true end
	return loaded and TEX or nil
end

-- the texture id if the player has a photo, else nil
function M.tex() return M.load(false) end
function M.has() return loaded or M.load(false) ~= nil end

-- open the phone's photo chooser; on_done(ok) runs when the player comes back
function M.pick(on_done)
	if not M.available() then if on_done then on_done(false, "unavailable") end return end
	if photopicker.pick(M.PATH) then waiting = on_done or function() end
	elseif on_done then on_done(false) end
end

function M.remove()
	os.remove(M.PATH)
	if loaded then pcall(gui.delete_texture, TEX) end
	loaded, tried = false, true
end

-- called every frame
function M.update()
	if not waiting then return end
	local s = photopicker.poll()
	if s == "done" then
		local cb = waiting; waiting = nil
		cb(M.load(true) ~= nil)
	elseif s == "failed" or s == "idle" then
		local cb = waiting; waiting = nil
		cb(false)
	end
end
return M
