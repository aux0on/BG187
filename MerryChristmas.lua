local Maid = {}
Maid.__index = Maid

function Maid.new() 
	return setmetatable({_tasks = {}, _destroyed = false}, Maid) 
end

function Maid:GiveTask(task)
	if self._destroyed then
		self:_cleanupTask(task)
		return
	end
	table.insert(self._tasks, task)
	return task
end

function Maid:GiveTasks(...)
	for _, task in ipairs({...}) do
		self:GiveTask(task)
	end
end

function Maid:_cleanupTask(task)
	local taskType = typeof(task)
	if taskType == "RBXScriptConnection" then
		task:Disconnect()
	elseif taskType == "Instance" then
		task:Destroy()
	elseif taskType == "function" then
		task()
	elseif taskType == "table" and type(task.Destroy) == "function" then
		task:Destroy()
	end
end

function Maid:DoCleaning()
	if self._destroyed then return end
	self._destroyed = true
	for _, task in ipairs(self._tasks) do
		self:_cleanupTask(task)
	end
	self._tasks = {}
end

function Maid:Destroy() 
	self:DoCleaning() 
end

local RootMaid = Maid.new()

local shared = odh_shared_plugins
task.spawn(function()
	shared.load_from_github_url("/aux0on/CrashHandler/refs/heads/main/Prevention.lua")
end)

if shared.game_name ~= "Murder Mystery 2" and shared.game_name ~= "Murder Mystery Modded" then return end

local Services = {
	Players = game:GetService("Players"),
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	RunService = game:GetService("RunService"),
	UserInputService = game:GetService("UserInputService"),
	TeleportService = game:GetService("TeleportService"),
	HttpService = game:GetService("HttpService"),
	Lighting = game:GetService("Lighting"),
	MarketplaceService = game:GetService("MarketplaceService"),
	StarterGui = game:GetService("StarterGui"),
	CoreGui = game:GetService("CoreGui"),
	Debris = game:GetService("Debris"),
	VirtualUser = game:GetService("VirtualUser"),
	Stats = game:GetService("Stats"),
	Workspace = game:GetService("Workspace"),
	TweenService = game:GetService("TweenService")
}

local LocalPlayer = Services.Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local PlaceId, JobId = game.PlaceId, game.JobId

local __INSERT = table.insert
local __PCLR = Color3.new
local __RGB = Color3.fromRGB
local __UD2 = UDim2.new
local __UD = UDim.new
local __V2 = Vector2.new

local function getfserv(s)
	local ok, svc = pcall(function() return game:GetService(s) end)
	if ok and svc then return svc end
	ok, svc = pcall(function() return game:FindService(s) end)
	if ok and svc then return svc end
	return game[s]
end

local __RS  = getfserv("RunService")
local __UIS  = getfserv("UserInputService")
local __PLRS = getfserv("Players")
local __TS  = getfserv("TweenService")

local SAVE_FILE = "187BG_BP.json"

local function savePositions(data)
	pcall(function()
		if writefile then
			writefile(SAVE_FILE, Services.HttpService:JSONEncode(data))
		end
	end)
end

local function loadPositions()
	local ok, result = pcall(function()
		if readfile and isfile and isfile(SAVE_FILE) then
			return Services.HttpService:JSONDecode(readfile(SAVE_FILE))
		end
	end)
	if ok and type(result) == "table" then return result end
	return {}
end

local savedPositions = loadPositions()

local muteButtonSounds = false
local bg187ButtonsLocked = false

local BindableButtons = {Buttons = {}, Maids = {}, Count = 0}

local function UpdateAllButtonSounds()
	local volume = muteButtonSounds and 0 or 0.5
	for _, btn in pairs(BindableButtons.Buttons) do
		local sound = btn:FindFirstChild("Sound")
		if sound then
			sound.Volume = volume
		end
	end
end

local __SHAPES = {
	[0] = "rbxassetid://86221076925479",
	[1] = "rbxassetid://96242665417546",
	[2] = "rbxassetid://97129189935336",
	[3] = "rbxassetid://76165862027868",
	[4] = "rbxassetid://125868092127496"
}

local __NORMAL_COLOR = ColorSequence.new({
	ColorSequenceKeypoint.new(0,   __PCLR(0.133333, 0.827451, 0.494118)),
	ColorSequenceKeypoint.new(0.6, __PCLR(0.231373, 0.509804, 0.498039)),
	ColorSequenceKeypoint.new(1,   __PCLR(0.501961, 0.501961, 0.501961))
})

local function bind_safecallback(callback)
	if not callback then return end
	local ok, err = xpcall(callback, function(e) return debug.traceback(e) end)
	if not ok then warn("[BIND ERROR] " .. tostring(err)) end
end

local function Bind_GetStorage()
	local parent = gethui and gethui()
	if not parent or typeof(parent) ~= "Instance" then
		parent = getfserv("CoreGui")
	end
	if not parent or typeof(parent) ~= "Instance" then
		parent = __PLRS.LocalPlayer:WaitForChild("PlayerGui", 5)
	end
	if typeof(parent) ~= "Instance" then
		parent = __PLRS.LocalPlayer:WaitForChild("PlayerGui")
	end

	local sg = parent:FindFirstChild("@bindstorage")
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = "@bindstorage"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 999999
		pcall(function() sg.ScreenInsets = Enum.ScreenInsets.None end)
		sg.Parent = parent
	end
	return sg
end

local function Bind_MakeDraggable(gui, maid, ripple, sound, clickFunc)
	local dragging, dragStart, startPos
	local wasDragged = false

	maid:GiveTask(gui.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragStart = input.Position
			startPos = gui.Position
			dragging = true
			wasDragged = false

			sound:Play()
			local absPos = gui.AbsolutePosition
			ripple.Position = __UD2(0, input.Position.X - absPos.X, 0, input.Position.Y - absPos.Y)
			ripple.Size = __UD2(0, 0, 0, 0)
			ripple.BackgroundTransparency = 0.5
			ripple.Visible = true
			__TS:Create(ripple, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				Size = __UD2(0, 45, 0, 45),
				BackgroundTransparency = 1
			}):Play()

			local moveConn, endConn
			moveConn = __UIS.InputChanged:Connect(function(moveInput)
				if not dragging then return end
				if moveInput.UserInputType == input.UserInputType or moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch then
					local delta = moveInput.Position - dragStart
					if delta.Magnitude > 5 then
						wasDragged = true
					end
					if not bg187ButtonsLocked and wasDragged then
						local parentGui = gui.Parent
						local screen = (parentGui and parentGui.AbsoluteSize) or workspace.CurrentCamera.ViewportSize
						gui.Position = __UD2(
							startPos.X.Scale + (delta.X / math.max(screen.X, 1)),
							startPos.X.Offset,
							startPos.Y.Scale + (delta.Y / math.max(screen.Y, 1)),
							startPos.Y.Offset
						)
					end
				end
			end)

			endConn = __UIS.InputEnded:Connect(function(endInput)
				if endInput.UserInputType == input.UserInputType then
					dragging = false
					if moveConn then moveConn:Disconnect() end
					if endConn then endConn:Disconnect() end
					if not bg187ButtonsLocked and wasDragged then
						savedPositions[gui.Name] = {
							xs = gui.Position.X.Scale, xo = gui.Position.X.Offset,
							ys = gui.Position.Y.Scale, yo = gui.Position.Y.Offset
						}
						savePositions(savedPositions)
					elseif not wasDragged then
						bind_safecallback(clickFunc)
					end
				end
			end)
		end
	end))
end

function BindableButtons.AddBButton(id, text, clickFunc)
	if BindableButtons.Buttons[id] then return end
	
	local buttonMaid = Maid.new()
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local buttonSizeY = 0.11
	local widthScale = buttonSizeY * (screen.Y / screen.X)
	
	local sp = savedPositions[id]
	local xPos, yPos
	if sp then
		xPos = sp.xs
		yPos = sp.ys
	else
		xPos = 0.1 + ((BindableButtons.Count % 8) * (widthScale + 0.005))
		yPos = 0.9 - (math.floor(BindableButtons.Count / 8) * (buttonSizeY + 0.015))
	end

	local ImageButton = Instance.new("ImageButton")
	ImageButton.Name = id
	ImageButton.Size = __UD2(widthScale, 0, buttonSizeY, 0)
	if sp then
		ImageButton.Position = __UD2(sp.xs, sp.xo or 0, sp.ys, sp.yo or 0)
	else
		ImageButton.Position = __UD2(xPos, 0, yPos, 0)
	end
	ImageButton.AnchorPoint = __V2(0.5, 0.5)
	ImageButton.Image = __SHAPES[0]
	ImageButton.BackgroundTransparency = 1
	ImageButton.BorderSizePixel = 0
	ImageButton.ClipsDescendants = false
	ImageButton.AutoButtonColor = false
	ImageButton.Active = true
	ImageButton.Parent = Bind_GetStorage()
	buttonMaid:GiveTask(ImageButton)

	local TextLabel = Instance.new("TextLabel", ImageButton)
	TextLabel.Name = "@Text"
	TextLabel.Size = __UD2(0.8, 0, 0.8, 0)
	TextLabel.Position = __UD2(0.5, 0, 0.5, 0)
	TextLabel.AnchorPoint = __V2(0.5, 0.5)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.Jura
	TextLabel.Text = text
	TextLabel.TextColor3 = __PCLR(1, 1, 1)
	TextLabel.TextSize = 10
	TextLabel.TextWrapped = true
	TextLabel.ZIndex = 3

	local Aspect = Instance.new("UIAspectRatioConstraint", ImageButton)
	Aspect.AspectRatio = 1
	Aspect.AspectType = Enum.AspectType.ScaleWithParentSize

	local Stroke = Instance.new("UIGradient", ImageButton)
	Stroke.Name = "@Stroke"
	Stroke.Color = __NORMAL_COLOR

	local ripple = Instance.new("Frame")
	ripple.Name = "@ripple"
	ripple.BackgroundColor3 = __RGB(0, 155, 255)
	ripple.BackgroundTransparency = 0.5
	ripple.Size = __UD2(0, 0, 0, 0)
	ripple.AnchorPoint = __V2(0.5, 0.5)
	ripple.Visible = false
	ripple.ZIndex = 2
	ripple.Parent = ImageButton
	Instance.new("UICorner", ripple).CornerRadius = __UD(1, 0)

	local sound = Instance.new("Sound")
	sound.Name = "Sound"
	sound.SoundId = "rbxassetid://3868133279"
	sound.Volume = muteButtonSounds and 0 or 0.5
	sound.Parent = ImageButton

	Bind_MakeDraggable(ImageButton, buttonMaid, ripple, sound, clickFunc)
	buttonMaid:GiveTask(__RS.RenderStepped:Connect(function()
		Stroke.Rotation = (Stroke.Rotation + 1) % 360
	end))

	BindableButtons.Buttons[id] = ImageButton
	BindableButtons.Maids[id] = buttonMaid
	BindableButtons.Count = BindableButtons.Count + 1
	return ImageButton
end

function BindableButtons.DeleteBButton(id)
	if BindableButtons.Maids[id] then
		BindableButtons.Maids[id]:Destroy()
		BindableButtons.Maids[id] = nil
		BindableButtons.Buttons[id] = nil
	end
end

local function GetSafeGuiRoot()
	local success, result = pcall(function() 
		return gethui() 
	end)
	if success and result and typeof(result) == "Instance" then
		return result
	end
	return Services.CoreGui
end

local function Notify(title, text, duration)
	if shared.Notify then
		shared.Notify(text, duration or 2)
	else
		Services.StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = duration or 2})
	end
end

local hiddenGui = Instance.new("ScreenGui")
hiddenGui.Name = "HiddenGui"
hiddenGui.ResetOnSpawn = false
hiddenGui.IgnoreGuiInset = true
hiddenGui.Parent = GetSafeGuiRoot()
RootMaid:GiveTask(hiddenGui)

local BG187 = shared.CreateTab("Break Gun V0.1a", "/aux0on/BG187/refs/heads/main/Untitled187_20261225180537")

local aboutSection = BG187:AddSection("About", "Info")
aboutSection:AddParagraph("Break Gun", "Made by @lzzzx")

aboutSection:AddToggle("Mute Button SFX", function(bool)
	muteButtonSounds = bool
	UpdateAllButtonSounds()
end)

aboutSection:AddToggle("Lock Bindable Buttons", function(bool)
	bg187ButtonsLocked = bool
end)

do
	local bgSection = BG187:AddSection("Break Gun", "MM2/MMV")
	local whitelistSet = {}
	local bg187ButtonSize = 0.11
	local autoBreakGunEnabled = false
	local bgButtonEnabled = false
	local customResetDuration = 1
	local bg187Maids = {
		autoBreakGun = nil,
		autoBreakGunGrab = nil,
		bgButton = nil,
		bgButtonGrab = nil
	}

	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")

	local lastResetAttempt = 0
	local RESET_COORDINATE_COOLDOWN = 0.4

	local function normName(name)
		if type(name) ~= "string" then return nil end
		return string.lower(name)
	end

	local function addWhitelistUsername(name)
		local key = normName(name)
		if not key then return end
		whitelistSet[key] = name
	end

	local function clearWhitelistUsernames()
		table.clear(whitelistSet)
	end

	local function isWhitelisted(player)
		if not player then return false end
		local key = normName(player.Name)
		return key ~= nil and whitelistSet[key] ~= nil
	end

	local roleCache = {
		data = nil,
		timestamp = 0,
		TTL = 0.5,
		refreshing = false,
	}

	local function refreshRoleCache()
		if roleCache.refreshing then return roleCache.data end
		roleCache.refreshing = true
		local ok, result = pcall(function()
			local remote = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
			if remote and remote:IsA("RemoteFunction") then
				return remote:InvokeServer()
			end
		end)
		roleCache.refreshing = false
		roleCache.timestamp = tick()
		if ok and result then
			roleCache.data = result
		end
		return roleCache.data
	end

	task.spawn(function()
		while true do
			pcall(refreshRoleCache)
			task.wait(0.5)
		end
	end)

	local function getCachedRoleData()
		if roleCache.data and (tick() - roleCache.timestamp) < roleCache.TTL then
			return roleCache.data
		end
		return refreshRoleCache()
	end

	local function setRootReference(root, target)
		pcall(function()
			sethiddenproperty(root, "PhysicsRepRootRef", InstanceHandle.new(target))
			sethiddenproperty(root, "PhysicsRepRootPart", target)
		end)
	end

	local function clearRootReference(root)
		pcall(function()
			sethiddenproperty(root, "PhysicsRepRootRef", nil)
			sethiddenproperty(root, "PhysicsRepRootPart", nil)
		end)
	end

	local function touch(a, b)
		pcall(function()
			firetouchinterest(a, b, 0)
			firetouchinterest(a, b, 1)
		end)
	end

	local function fullyRestoreCharacter(character, savedData)
		if not character or not savedData then return end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local rootPart = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not rootPart then return end
		humanoid.PlatformStand = false
		for _, track in ipairs(humanoid:GetPlayingAnimationTracks()) do track:Stop() end
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
		rootPart.Velocity = Vector3.zero
		rootPart.RotVelocity = Vector3.zero
		rootPart.CFrame = savedData.cframe
		clearRootReference(rootPart)
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then part.CanCollide = true end
		end
	end

	local function isToolKnife(tool)
		if not tool or not tool:IsA("Tool") then return false end
		local n = tool.Name:lower()
		return n:find("knife") ~= nil or n == "theknife"
	end

	local function isToolGun(tool)
		if not tool or not tool:IsA("Tool") then return false end
		local n = tool.Name:lower()
		return n:find("gun") ~= nil or n:find("revolver") ~= nil
	end

	local function hasKnife(player)
		local character = player.Character
		if not character then return false end
		for _, tool in ipairs(player.Backpack:GetChildren()) do
			if isToolKnife(tool) then return true end
		end
		for _, tool in ipairs(character:GetChildren()) do
			if isToolKnife(tool) then return true end
		end
		return false
	end

	local function hasGun(player)
		local character = player.Character
		if not character then return false end
		for _, tool in ipairs(player.Backpack:GetChildren()) do
			if isToolGun(tool) then return true end
		end
		for _, tool in ipairs(character:GetChildren()) do
			if isToolGun(tool) then return true end
		end
		return false
	end

	local function localHasGun()
		local character = LocalPlayer.Character
		if not character then return false end
		for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
			if isToolGun(tool) then return true end
		end
		for _, tool in ipairs(character:GetChildren()) do
			if isToolGun(tool) then return true end
		end
		return false
	end

	local function isLocalPlayerRole(roleName)
		local roleData = getCachedRoleData()
		if roleData then
			for playerName, data in pairs(roleData) do
				if playerName == LocalPlayer.Name and data.Role == roleName then
					return true
				end
			end
		end
		return false
	end

	local function localIsMurderer()
		if isLocalPlayerRole("Murderer") then
			return true
		end
		return hasKnife(LocalPlayer)
	end

	local function isLocalPlayerAliveInRound()
		local char = LocalPlayer.Character
		if not char or not char.Parent then return false end
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		if not humanoid or not rootPart or humanoid.Health <= 0 then return false end

		local roleData = roleCache.data
		if roleData and roleData[LocalPlayer.Name] then
			local entry = roleData[LocalPlayer.Name]
			if entry.Dead or entry.Killed then return false end
			if entry.Role == nil or entry.Role == "" or entry.Role == "None" or entry.Role == "Spectator" then
				return false
			end
		end
		return true
	end

	local activeGunDrops = {}
	local activeGunDropSet = {}
	local grabbingGunNow = false

	local function addGunDropTarget(obj)
		if not obj or not obj.Parent then return end
		if obj:IsA("BasePart") and obj.Name == "GunDrop" then
			if not activeGunDropSet[obj] then
				activeGunDropSet[obj] = true
				table.insert(activeGunDrops, obj)
			end
		elseif obj.Name == "GunDrop" then
			for _, d in ipairs(obj:GetDescendants()) do
				if d:IsA("BasePart") and not activeGunDropSet[d] then
					activeGunDropSet[d] = true
					table.insert(activeGunDrops, d)
				end
			end
		elseif obj:IsA("BasePart") and obj.Parent.Name == "GunDrop" then
			if not activeGunDropSet[obj] then
				activeGunDropSet[obj] = true
				table.insert(activeGunDrops, obj)
			end
		end
	end

	local function removeGunDropTarget(obj)
		if activeGunDropSet[obj] then
			activeGunDropSet[obj] = nil
			for i = #activeGunDrops, 1, -1 do
				if activeGunDrops[i] == obj then
					table.remove(activeGunDrops, i)
				end
			end
		end
	end

	local function seedExistingGunDrops()
		table.clear(activeGunDrops)
		table.clear(activeGunDropSet)
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj.Name == "GunDrop" then
				addGunDropTarget(obj)
			end
		end
	end

	local function attemptInstantGunGrab(gunDrop)
		if grabbingGunNow or localHasGun() or not isLocalPlayerAliveInRound() then return end
		local character = LocalPlayer.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not rootPart then return end
		if not gunDrop or not gunDrop.Parent or not gunDrop:IsA("BasePart") then return end

		grabbingGunNow = true
		local savedCF = rootPart.CFrame

		pcall(function()
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart.AssemblyAngularVelocity = Vector3.zero
			rootPart.CFrame = gunDrop.CFrame
			touch(rootPart, gunDrop)
			rootPart.CFrame = savedCF
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart.AssemblyAngularVelocity = Vector3.zero
		end)

		grabbingGunNow = false
	end

	local function findRoleFromCache(roleName)
		local roleData = roleCache.data
		if roleData then
			for playerName, data in pairs(roleData) do
				if data.Role == roleName and not data.Killed and not data.Dead then
					local p = Players:FindFirstChild(playerName)
					if p and p ~= LocalPlayer and not isWhitelisted(p) then
						return p
					end
				end
			end
		end
		return nil
	end

	local function findSheriffWithFallback()
		local p = findRoleFromCache("Sheriff")
		if p then return p end
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and not isWhitelisted(player) and hasGun(player) then
				return player
			end
		end
		local roleData = getCachedRoleData()
		if roleData then
			for playerName, data in pairs(roleData) do
				if data.Role == "Sheriff" and not data.Killed and not data.Dead then
					local plr = Players:FindFirstChild(playerName)
					if plr and plr ~= LocalPlayer and not isWhitelisted(plr) then return plr end
				end
			end
		end
		return nil
	end

	local function resetPlayer(TargetPlayer, onComplete)
		if not TargetPlayer then return false end
		if tick() - lastResetAttempt < RESET_COORDINATE_COOLDOWN then return false end
		if isWhitelisted(TargetPlayer) then return false end
		if TargetPlayer == LocalPlayer then return false end

		lastResetAttempt = tick()

		local Character = LocalPlayer.Character
		if not Character then return false end
		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		local RootPart = Humanoid and Humanoid.RootPart
		local TCharacter = TargetPlayer.Character
		if not (Character and Humanoid and RootPart and TCharacter) then return false end

		local TRootPart = TCharacter:FindFirstChild("HumanoidRootPart")
		local THead = TCharacter:FindFirstChild("Head")
		if not TRootPart then return false end

		local savedData = { cframe = RootPart.CFrame }
		Humanoid.PlatformStand = true

		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		bv.Velocity = Vector3.new(0, -6e9, 0)
		bv.Parent = RootPart

		local bg = Instance.new("BodyGyro")
		bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
		bg.P = 1000000
		bg.Parent = RootPart

		local previousDestroyHeight = Workspace.FallenPartsDestroyHeight
		Workspace.FallenPartsDestroyHeight = 0/0

		local startTime = tick()
		local resetDuration = tonumber(customResetDuration) or 1
		if resetDuration <= 0 then resetDuration = 0.1 end

		local completed = false
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local tChar = TargetPlayer.Character
			local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
			local tHead = tChar and tChar:FindFirstChild("Head")
			local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")

			if tick() - startTime > resetDuration or not tChar or not tRoot or not tRoot.Parent or (tHum and tHum.Health <= 0) then
				Workspace.FallenPartsDestroyHeight = previousDestroyHeight
				if bv and bv.Parent then bv:Destroy() end
				if bg and bg.Parent then bg:Destroy() end
				clearRootReference(RootPart)
				fullyRestoreCharacter(Character, savedData)
				if conn then conn:Disconnect() end
				completed = true
				return
			end

			if tRoot and tRoot.Parent and Character and Character.Parent and RootPart and RootPart.Parent then
				RootPart.CFrame = tRoot.CFrame
				RootPart.AssemblyLinearVelocity = Vector3.zero
				RootPart.AssemblyAngularVelocity = Vector3.zero
				RootPart.Velocity = Vector3.zero
				RootPart.RotVelocity = Vector3.zero

				for i = 1, 6 do
					touch(RootPart, tRoot)
					if tHead then touch(RootPart, tHead) end
				end
				setRootReference(RootPart, tRoot)
			end
		end)

		while not completed and TargetPlayer.Parent do
			task.wait(0.05)
		end

		if not completed then
			Workspace.FallenPartsDestroyHeight = previousDestroyHeight
			if bv and bv.Parent then bv:Destroy() end
			if bg and bg.Parent then bg:Destroy() end
			clearRootReference(RootPart)
			fullyRestoreCharacter(Character, savedData)
			if conn then conn:Disconnect() end
		end

		if onComplete then
			pcall(onComplete)
		end

		return true
	end

	local function runGunGrabWindow(maidSlot, expiresAt, isActiveCheck)
		if bg187Maids[maidSlot] then
			bg187Maids[maidSlot]:Destroy()
			bg187Maids[maidSlot] = nil
		end
		if localHasGun() or tick() >= expiresAt then return end
		local lifeChar = LocalPlayer.Character
		if not lifeChar then return end
		local hum = lifeChar:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end

		local winMaid = Maid.new()
		bg187Maids[maidSlot] = winMaid
		seedExistingGunDrops()

		local function cleanupWindow()
			if bg187Maids[maidSlot] == winMaid then
				bg187Maids[maidSlot] = nil
			end
			winMaid:Destroy()
		end

		winMaid:GiveTask(hum.Died:Connect(cleanupWindow))
		winMaid:GiveTask(LocalPlayer.CharacterAdded:Connect(cleanupWindow))

		winMaid:GiveTask(Workspace.DescendantAdded:Connect(function(desc)
			if tick() >= expiresAt or (isActiveCheck and not isActiveCheck()) or not localIsMurderer() or LocalPlayer.Character ~= lifeChar then
				cleanupWindow()
				return
			end
			if desc.Name == "GunDrop" or (desc:IsA("BasePart") and desc.Parent and desc.Parent.Name == "GunDrop") then
				addGunDropTarget(desc)
				if not localHasGun() and desc:IsA("BasePart") then
					attemptInstantGunGrab(desc)
					if localHasGun() then
						cleanupWindow()
					end
				end
			end
		end))

		winMaid:GiveTask(Workspace.DescendantRemoving:Connect(function(desc)
			removeGunDropTarget(desc)
		end))

		winMaid:GiveTask(RunService.Heartbeat:Connect(function()
			if tick() >= expiresAt or (isActiveCheck and not isActiveCheck()) or not localIsMurderer() or LocalPlayer.Character ~= lifeChar or localHasGun() then
				cleanupWindow()
				return
			end
			if grabbingGunNow or #activeGunDrops == 0 or not isLocalPlayerAliveInRound() then return end

			for i = #activeGunDrops, 1, -1 do
				local part = activeGunDrops[i]
				if not part or not part.Parent then
					removeGunDropTarget(part)
				else
					attemptInstantGunGrab(part)
					if localHasGun() then
						cleanupWindow()
						break
					end
				end
			end
		end))
	end

	local function executeBreakGunSheriffAndGrab(maidSlot, expiresAt, isActiveCheck, notifyIfNotMurderer)
		if isActiveCheck and not isActiveCheck() then return end
		if not localIsMurderer() then
			if notifyIfNotMurderer then
				Notify("Break Gun", "You are not the murderer", 3)
			end
			return
		end
		local sheriff = findSheriffWithFallback()
		if sheriff and not isWhitelisted(sheriff) then
			task.spawn(function()
				if isActiveCheck and not isActiveCheck() then return end
				if not localIsMurderer() then return end
				local didFling = resetPlayer(sheriff, function()
					if tick() < expiresAt and not localHasGun() and localIsMurderer() and (not isActiveCheck or isActiveCheck()) then
						runGunGrabWindow(maidSlot, expiresAt, isActiveCheck)
					end
				end)
				if didFling and tick() < expiresAt and not localHasGun() and localIsMurderer() and (not isActiveCheck or isActiveCheck()) then
					runGunGrabWindow(maidSlot, expiresAt, isActiveCheck)
				end
			end)
		end
	end

	RootMaid:GiveTask(function()
		for _, m in pairs(bg187Maids) do if m then m:Destroy() end end
		pcall(function()
			local char = LocalPlayer.Character
			local rp = char and char:FindFirstChild("HumanoidRootPart")
			if rp then clearRootReference(rp) end
			Workspace.FallenPartsDestroyHeight = -500
		end)
	end)

	bgSection:AddToggle("Auto Break Gun", function(enabled)
		autoBreakGunEnabled = enabled
		if bg187Maids.autoBreakGun then
			bg187Maids.autoBreakGun:Destroy()
			bg187Maids.autoBreakGun = nil
		end
		if bg187Maids.autoBreakGunGrab then
			bg187Maids.autoBreakGunGrab:Destroy()
			bg187Maids.autoBreakGunGrab = nil
		end

		if enabled then
			local m = Maid.new()
			bg187Maids.autoBreakGun = m
			local handledCurrentMurdererStint = false
			local wasMurderer = false
			local accum = 0

			m:GiveTask(LocalPlayer.CharacterAdded:Connect(function()
				handledCurrentMurdererStint = false
				wasMurderer = false
				if bg187Maids.autoBreakGunGrab then
					bg187Maids.autoBreakGunGrab:Destroy()
					bg187Maids.autoBreakGunGrab = nil
				end
			end))

			m:GiveTask(RunService.Heartbeat:Connect(function(dt)
				if not autoBreakGunEnabled then return end
				accum += dt
				if accum < 0.15 then return end
				accum = 0

				local nowMurderer = localIsMurderer()
				if not nowMurderer then
					wasMurderer = false
					handledCurrentMurdererStint = false
					return
				end

				if not wasMurderer then
					wasMurderer = true
					handledCurrentMurdererStint = false
				end

				if not handledCurrentMurdererStint and not localHasGun() then
					handledCurrentMurdererStint = true
					local deadline = tick() + 18
					executeBreakGunSheriffAndGrab("autoBreakGunGrab", deadline, function()
						return autoBreakGunEnabled
					end, false)
				end
			end))
		end
	end)

	bgSection:AddToggle("Enable BG Bindable Button", function(enabled)
		bgButtonEnabled = enabled
		if bg187Maids.bgButton then
			bg187Maids.bgButton:Destroy()
			bg187Maids.bgButton = nil
		end
		if bg187Maids.bgButtonGrab then
			bg187Maids.bgButtonGrab:Destroy()
			bg187Maids.bgButtonGrab = nil
		end

		if enabled then
			local bMaid = Maid.new()
			bg187Maids.bgButton = bMaid
			local activeDeadline = 0

			BindableButtons.AddBButton("bg187_btn", "BG", function()
				if not bgButtonEnabled then return end
				if not localIsMurderer() then
					Notify("Break Gun", "You are not the murderer", 3)
					return
				end
				local now = tick()
				if now >= activeDeadline then
					activeDeadline = now + 18
				end
				executeBreakGunSheriffAndGrab("bgButtonGrab", activeDeadline, function()
					return bgButtonEnabled
				end, true)
			end)

			local btn = BindableButtons.Buttons["bg187_btn"]
			if btn then
				local screen = workspace.CurrentCamera.ViewportSize
				btn.Size = __UD2(bg187ButtonSize * (screen.Y / screen.X), 0, bg187ButtonSize, 0)
			end

			bMaid:GiveTask(function()
				if bg187Maids.bgButtonGrab then
					bg187Maids.bgButtonGrab:Destroy()
					bg187Maids.bgButtonGrab = nil
				end
				BindableButtons.DeleteBButton("bg187_btn")
			end)
		else
			BindableButtons.DeleteBButton("bg187_btn")
		end
	end)

	bgSection:AddSlider("BG Button Size", 5, 25, 11, function(value)
		bg187ButtonSize = value / 100
		local btn = BindableButtons.Buttons["bg187_btn"]
		if btn then
			local screen = workspace.CurrentCamera.ViewportSize
			btn.Size = __UD2(bg187ButtonSize * (screen.Y / screen.X), 0, bg187ButtonSize, 0)
		end
	end)

	bgSection:AddButton("Reset BG Button Position", function()
		savedPositions["bg187_btn"] = nil
		savePositions(savedPositions)
		local btn = BindableButtons.Buttons["bg187_btn"]
		if btn then
			local camera = workspace.CurrentCamera
			local screen = camera.ViewportSize
			local buttonSizeY = 0.11
			local widthScale = buttonSizeY * (screen.Y / screen.X)
			local xPos = 0.1 + (0 * (widthScale + 0.005))
			local yPos = 0.9 - (0 * (buttonSizeY + 0.015))
			btn.Position = __UD2(xPos, 0, yPos, 0)
		end
		Notify("Info", "BG button position reset", 2)
	end)

	bgSection:AddSlider("Reset Player Duration", 0.1, 5, 1, function(value)
		customResetDuration = value
	end)

	bgSection:AddPlayerDropdown("Add to Whitelist", function(p)
		if p and p ~= LocalPlayer then
			addWhitelistUsername(p.Name)
		end
	end)

	bgSection:AddButton("Clear Whitelist", function()
		clearWhitelistUsernames()
	end)
end

shared.Notify("Break Gun Successfully Loaded!", 1)

RootMaid:GiveTasks(
	function()
		for id, _ in pairs(BindableButtons.Buttons) do
			BindableButtons.DeleteBButton(id)
		end
	end
)
