
local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/7GrandDadPGN/VapeV4ForRoblox/'..readfile('newvape/profiles/commit.txt')..'/'..select(1, path:gsub('newvape/', '')), true)
		end)
		if not suc or res == '404: Not Found' then
			error(res)
		end
		if path:find('.lua') then
			res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..res
		end
		writefile(path, res)
	end
	return (func or readfile)(path)
end
local run = function(func)
	func()
end
local queue_on_teleport = queue_on_teleport or function() end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local lightingService = cloneref(game:GetService('Lighting'))
local marketplaceService = cloneref(game:GetService('MarketplaceService'))
local teleportService = cloneref(game:GetService('TeleportService'))
local httpService = cloneref(game:GetService('HttpService'))
local guiService = cloneref(game:GetService('GuiService'))
local groupService = cloneref(game:GetService('GroupService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local contextService = cloneref(game:GetService('ContextActionService'))
local coreGui = cloneref(game:GetService('CoreGui'))

local isnetworkowner = identifyexecutor and table.find({'AWP', 'Nihon'}, ({identifyexecutor()})[1]) and isnetworkowner or function()
	return true
end
local gameCamera = workspace.CurrentCamera or workspace:FindFirstChildWhichIsA('Camera')
local lplr = playersService.LocalPlayer
local assetfunction = getcustomasset

local vape = shared.vape
local tween = vape.Libraries.tween
local targetinfo = vape.Libraries.targetinfo
local getfontsize = vape.Libraries.getfontsize
local getcustomasset = vape.Libraries.getcustomasset

local TargetStrafeVector, SpiderShift, WaypointFolder
local Spider = {Enabled = false}
local Phase = {Enabled = false}

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getcustomasset('newvape/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function calculateMoveVector(vec)
	local c, s
	local _, _, _, R00, R01, R02, _, _, R12, _, _, R22 = gameCamera.CFrame:GetComponents()
	if R12 < 1 and R12 > -1 then
		c = R22
		s = R02
	else
		c = R00
		s = -R01 * math.sign(R12)
	end
	vec = Vector3.new((c * vec.X + s * vec.Z), 0, (c * vec.Z - s * vec.X)) / math.sqrt(c * c + s * s)
	return vec.Unit == vec.Unit and vec.Unit or Vector3.zero
end

local function isFriend(plr, recolor)
	if vape.Categories.Friends.Options['Use friends'].Enabled then
		local friend = table.find(vape.Categories.Friends.ListEnabled, plr.Name) and true
		if recolor then
			friend = friend and vape.Categories.Friends.Options['Recolor visuals'].Enabled
		end
		return friend
	end
	return nil
end

local function isTarget(plr)
	return table.find(vape.Categories.Targets.ListEnabled, plr.Name) and true
end

local function canClick()
	local mousepos = (inputService:GetMouseLocation() - guiService:GetGuiInset())
	for _, v in lplr.PlayerGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	for _, v in coreGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
		local obj = v:FindFirstAncestorOfClass('ScreenGui')
		if v.Active and v.Visible and obj and obj.Enabled then
			return false
		end
	end
	return (not vape.gui.ScaledGui.ClickGui.Visible) and (not inputService:GetFocusedTextBox())
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do ind += 1 end
	return ind
end

local function getTool()
	return lplr.Character and lplr.Character:FindFirstChildWhichIsA('Tool', true) or nil
end

local function notif(...)
	return vape:CreateNotification(...)
end

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end

local function rakNetCheck(module)
	if not (raknet and raknet.add_send_hook and pcall(raknet.add_send_hook, function() end)) then
		notif(module, 'This feature requires raknet! (risky feature, please do not use on mains.)', 10, 'warning')
		return false
	end

	return true
end

run(function()
	local runService = game:GetService("RunService")
	local connection

	local AutoKey = vape.Categories.World:CreateModule({
		Name = "AutoKey",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						local backKey = workspace:FindFirstChild("BackKey")
						if not backKey then return end

						local clickDetector = backKey:FindFirstChildWhichIsA("ClickDetector")
						if not clickDetector then return end

						pcall(function()
							fireclickdetector(clickDetector)
						end)
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Automatically clicks the BackKey"
	})
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local rs = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")

	local makePlank = rs:WaitForChild("RemoteEvents"):WaitForChild("makePlank")
	local connection

	local AutoPlank = vape.Categories.World:CreateModule({
		Name = "AutoPlank",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						local char = lp.Character
						local cam = workspace.CurrentCamera
						local house = workspace:FindFirstChild("TheHouse")

						if not (char and cam and house) then return end

						local origin = cam.CFrame.Position
						local direction = cam.CFrame.LookVector * 100

						local params = RaycastParams.new()
						params.FilterDescendantsInstances = {char}
						params.FilterType = Enum.RaycastFilterType.Blacklist

						local result = workspace:Raycast(origin, direction, params)

						if result and result.Instance:IsDescendantOf(house) then
							local cf = CFrame.lookAt(result.Position, result.Position + result.Normal)

							makePlank:FireServer(cf, result.Instance)
						end
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Places planks where you're looking"
	})
end)

run(function()
	local rs = game:GetService("ReplicatedStorage")
	local remoteEvents = rs:WaitForChild("RemoteEvents")

	local giveToolEvent = remoteEvents:WaitForChild("GiveTool")
	local energyEvent = remoteEvents:WaitForChild("Energy")

	local Invincibility

	local function start()
		task.spawn(function()
			while Invincibility.Enabled do
				-- Give Apple
				giveToolEvent:FireServer("Apple")
				task.wait(0.1)

				-- Heal
				energyEvent:FireServer(15, "Apple")

				task.wait(0.1)
			end
		end)
	end

	Invincibility = vape.Categories.Combat:CreateModule({
		Name = "Invincibility",
		Tooltip = "Constantly gives health",
		
		Function = function(callback)
			if callback then
				start()
			end
		end,

		ExtraText = function()
			return "Heal"
		end
	})
end)

run(function()
	local AutoMoney
	local connection
	local runService = game:GetService("RunService")

	local function getMoneyParts()
		local list = {}

		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("BasePart") and obj.Name:find("Money") then
				local cd = obj:FindFirstChildWhichIsA("ClickDetector")
				if cd then
					table.insert(list, cd)
				end
			end
		end

		return list
	end

	local AutoMoney = vape.Categories.World:CreateModule({
		Name = "AutoMoney",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						for _, clickDetector in ipairs(getMoneyParts()) do
							pcall(function()
								fireclickdetector(clickDetector)
							end)
						end
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Automatically clicks Money objects",
	})
end)

run(function()
	local rs = game:GetService("ReplicatedStorage")
	local skipRemote = rs:WaitForChild("RemoteEvents"):WaitForChild("SkipTele")

	local runService = game:GetService("RunService")
	local connection

	local AutoSkip = vape.Categories.World:CreateModule({
		Name = "AutoSkip",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						task.wait(0.3)
						pcall(function()
							skipRemote:FireServer()
						end)
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Automatically skips television",
		ExtraText = function()
			return "Television"
		end
	})
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local rs = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")

	local remote = rs:WaitForChild("RemoteEvents"):WaitForChild("BasementWeapon")
	local connection

	local AlwaysWeapon = vape.Categories.Combat:CreateModule({
		Name = "AlwaysWeapon",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						local char = lp.Character
						local backpack = lp:FindFirstChild("Backpack")

						if not (char and backpack) then return end

						local hasCrowbar = char:FindFirstChild("Crowbar") or backpack:FindFirstChild("Crowbar")

						if not hasCrowbar then
							pcall(function()
								remote:FireServer(true, "Crowbar")
							end)
						end
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Ensures you always have a Crowbar",
		ExtraText = function()
			return "Crowbar"
		end
	})
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local rs = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")

	local hitBadguyEvent = rs:WaitForChild("RemoteEvents"):WaitForChild("HitBadguy")
	local connection
	local lastHit = 0

	local Killaura = vape.Categories.Combat:CreateModule({
		Name = "Killaura",
		Function = function(callback)
			if callback then
				connection = runService.RenderStepped:Connect(function()
					task.spawn(function()
						local char = lp.Character
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						local badGuys = workspace:FindFirstChild("BadGuys")

						if not (hrp and badGuys) then return end

						local range = RangeSlider.Value

						for _, badGuy in ipairs(badGuys:GetChildren()) do
							-- no name checks, just ensure it's a model with a part
							local part = badGuy:FindFirstChildWhichIsA("BasePart")

							if part then
								if (part.Position - hrp.Position).Magnitude <= range then
									-- small global delay to prevent spam overload
									if tick() - lastHit > 0.08 then
										lastHit = tick()
										pcall(function()
											hitBadguyEvent:FireServer(badGuy, 8)
										end)
									end
								end
							end
						end
					end)
				end)
			else
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end
		end,
		Tooltip = "Automatically hits all bad guys in range"
	})

	local RangeSlider = Killaura:CreateSlider({
		Name = "Range",
		Min = 5,
		Max = 18,
		Default = 10,
	})
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local rs = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")

	local hitBadguyEvent = rs:WaitForChild("RemoteEvents"):WaitForChild("HitBadguy")
	local connection
	local lastHit = 0

	local Killaura = vape.Categories.Combat:CreateModule({
		Name = "Killaura",
		Tooltip = "Automatically hits all bad guys in range"
	})

	-- ✅ CREATE SLIDER FIRST
	local RangeSlider = Killaura:CreateSlider({
		Name = "Range",
		Min = 5,
		Max = 18,
		Default = 10,
	})

	-- ✅ THEN DEFINE FUNCTION
	Killaura.Function = function(callback)
		if callback then
			connection = runService.RenderStepped:Connect(function()
				task.spawn(function()
					local char = lp.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local badGuys = workspace:FindFirstChild("BadGuys")

					if not (hrp and badGuys) then return end

					local range = RangeSlider.Value -- ✅ always exists now

					for _, badGuy in ipairs(badGuys:GetChildren()) do
						local part = badGuy:FindFirstChildWhichIsA("BasePart")

						if part and (part.Position - hrp.Position).Magnitude <= range then
							if tick() - lastHit > 0.08 then
								lastHit = tick()
								pcall(function()
									hitBadguyEvent:FireServer(badGuy, 8)
								end)
							end
						end
					end
				end)
			end)
		else
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end
	end
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local Sprint
	local SpeedSlider

	local function applySpeed()
		local char = lp.Character
		local humanoid = char and char:FindFirstChild("Humanoid")

		if humanoid then
			humanoid.WalkSpeed = Sprint.Enabled and SpeedSlider.Value or 16
		end
	end

	local function start()
		task.spawn(function()
			while Sprint.Enabled do
				applySpeed()
				task.wait(0.1)
			end
			applySpeed() -- reset when turned off
		end)
	end

	Sprint = vape.Categories.Blatant:CreateModule({
		Name = 'Sprint',
		Tooltip = 'Sets your walkspeed',
		Function = function(callback)
			if callback then
				start()
			else
				applySpeed()
			end
		end
	})

	SpeedSlider = Sprint:CreateSlider({
		Name = 'Speed',
		Min = 16,
		Max = 100,
		Default = 16,
	})
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local players = game:GetService("Players")
	local rs = game:GetService("ReplicatedStorage")
	local runService = game:GetService("RunService")

	local healEvent = rs:WaitForChild("RemoteEvents"):WaitForChild("HealPlayer")

	local connection
	local lastHeal = 0

	local HealAura = vape.Categories.Combat:CreateModule({
		Name = "HealAura",
		Tooltip = "Automatically heals nearest player in range"
	})

	local RangeSlider = HealAura:CreateSlider({
		Name = "Range",
		Min = 5,
		Max = 18,
		Default = 10,
	})

	local function getClosestTarget(hrp, range)
		local closest = nil
		local closestDist = range

		for _, plr in ipairs(players:GetPlayers()) do
			if plr ~= lp then
				local char = plr.Character
				local targetHRP = char and char:FindFirstChild("HumanoidRootPart")

				if targetHRP then
					local dist = (targetHRP.Position - hrp.Position).Magnitude

					if dist <= closestDist then
						closestDist = dist
						closest = plr
					end
				end
			end
		end

		return closest
	end

	HealAura.Function = function(callback)
		if callback then
			connection = runService.RenderStepped:Connect(function()
				task.spawn(function()
					local char = lp.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if not hrp then return end

					local range = RangeSlider.Value
					local target = getClosestTarget(hrp, range)

					if target then
						if tick() - lastHeal > 0.3 then
							lastHeal = tick()
							pcall(function()
								healEvent:FireServer(target)
							end)
						end
					end
				end)
			end)
		else
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end
	end
end)

run(function()
	local lp = game:GetService("Players").LocalPlayer
	local rs = game:GetService("ReplicatedStorage")

	local giveToolEvent = rs:WaitForChild("RemoteEvents"):WaitForChild("GiveTool")

	local activeRoles = {}

	local roleStates = {
		The_Hungry = false,
		The_Stealthy = false,
		The_Protector = false,
		The_Medic = false,
	}

	local roleItems = {
		The_Hungry = "Chips",
		The_Stealthy = "TeddyBloxpin",
		The_Protector = "Bat",
		The_Medic = "MedKit",
	}

	local roleNames = {
		The_Hungry = "The Hungry",
		The_Stealthy = "The Stealthy",
		The_Protector = "The Protector",
		The_Medic = "The Medic",
	}

	local function hasItem(itemName)
		local char = lp.Character
		local backpack = lp:FindFirstChildOfClass("Backpack")

		return (char and char:FindFirstChild(itemName))
			or (backpack and backpack:FindFirstChild(itemName))
	end

	local function giveItem(itemName)
		if not hasItem(itemName) then
			pcall(function()
				giveToolEvent:FireServer(itemName)
			end)
		end
	end

	local function getActiveRoles()
		local list = {}

		for key, enabled in pairs(roleStates) do
			if enabled then
				table.insert(list, roleNames[key])
			end
		end

		return list
	end

	local Role = vape.Categories.World:CreateModule({
		Name = "Role",

		ExtraText = function()
			local active = getActiveRoles()
			if #active == 0 then
				return "No Roles"
			end
			return table.concat(active, ", ")
		end,

		Function = function(callback)
			if not callback then return end

			task.spawn(function()
				while callback do
					task.wait(0.2)

					activeRoles = {}

					for key, enabled in pairs(roleStates) do
						if enabled then
							local item = roleItems[key]

							if item then
								if not hasItem(item) then
									giveItem(item)
								else
									table.insert(activeRoles, roleNames[key])
								end
							end
						end
					end
				end
			end)
		end
	})

	-- TOGGLES (unchanged system)
	Role:CreateToggle({
		Name = "The Hungry",
		Function = function(v)
			roleStates.The_Hungry = v
		end
	})

	Role:CreateToggle({
		Name = "The Stealthy",
		Function = function(v)
			roleStates.The_Stealthy = v
		end
	})

	Role:CreateToggle({
		Name = "The Protector",
		Function = function(v)
			roleStates.The_Protector = v
		end
	})

	Role:CreateToggle({
		Name = "The Medic",
		Function = function(v)
			roleStates.The_Medic = v
		end
	})
end)
