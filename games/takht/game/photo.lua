-- Your own pictures, picked from the phone (photopicker native extension) and kept as JPEGs in the save folder.
-- key "me" is your main photo (the header ring, the Me page); the others are your profile photos by kind (gym, travel...).
local M = {}
local loaded, tried = {}, {}
local waiting, waiting_key

function M.path(key) return sys.get_save_file("takht", "photo_" .. key .. ".jpg") end
local function tex_id(key) return "up_" .. key end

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

function M.load(key, force)
	if loaded[key] and not force then return tex_id(key) end
	if tried[key] and not force then return nil end
	tried[key] = true
	local data = read(M.path(key))
	if not data or #data < 100 then return nil end
	local img = image.load(data)
	if not img then return nil end
	if loaded[key] then pcall(gui.delete_texture, tex_id(key)); loaded[key] = false end
	if gui.new_texture(tex_id(key), img.width, img.height, img.type, img.buffer, false) then loaded[key] = true; require("game.ui").set_dims(tex_id(key), img.width, img.height) end
	return loaded[key] and tex_id(key) or nil
end

-- the texture id if that photo exists, else nil
function M.tex(key) return M.load(key or "me", false) end
function M.has(key) return M.tex(key) ~= nil end

-- open the phone's photo chooser; on_done(ok) runs when the player comes back
function M.pick(key, on_done)
	if not M.available() then if on_done then on_done(false, "unavailable") end return end
	if photopicker.pick(M.path(key)) then waiting, waiting_key = (on_done or function() end), key
	elseif on_done then on_done(false) end
end

function M.remove(key)
	os.remove(M.path(key))
	if loaded[key] then pcall(gui.delete_texture, tex_id(key)) end
	loaded[key], tried[key] = false, true
end

-- called every frame
function M.update()
	if not waiting then return end
	local s = photopicker.poll()
	if s == "done" then
		local cb, key = waiting, waiting_key
		waiting = nil
		cb(M.load(key, true) ~= nil)
	elseif s == "failed" or s == "idle" then
		local cb = waiting
		waiting = nil
		cb(false)
	end
end
return M
