--// Cache
local pcall, getgenv, next, mathclamp = pcall, getgenv, next, math.clamp

--// Preventing Multiple Processes
pcall(function()
	getgenv().FakePosAimbot.Functions:Exit()
end)

--// Environment
getgenv().FakePosAimbot = {}
local Environment = getgenv().FakePosAimbot

--// Services
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

--// Variables
local Typing, ServiceConnections = false, {}
local hrp, humanoid, char
local OrbitEnabled = false
local AimbotEnabled = false
local AimbotForceOff = false -- Forcefully turns off aimbot

--// Script Settings
Environment.Settings = {
	OrbitSpeed = 5,
	OrbitRadius = 3,
	Smoothness = 0.2,
	LockPart = "Head",
	TeamCheck = false,
	AliveCheck = true,
	MaxDistance = 2000
}

Environment.Locked = nil

--// Refresh Character
local function RefreshChar()
    char = LocalPlayer.Character
    if char then
        hrp = char:FindFirstChild("HumanoidRootPart")
        humanoid = char:FindFirstChildOfClass("Humanoid")
    end
end

--// Functions
local function CancelLock()
	Environment.Locked = nil
end

local function GetClosestPlayer()
	Environment.Locked = nil
	local RequiredDistance = Environment.Settings.MaxDistance
	
	for _, v in next, Players:GetPlayers() do
		if v ~= LocalPlayer and v.Character then
			local targetPart = v.Character:FindFirstChild(Environment.Settings.LockPart)
			local targetHumanoid = v.Character:FindFirstChildOfClass("Humanoid")
			
			if targetPart and targetHumanoid then
				if Environment.Settings.TeamCheck and v.Team == LocalPlayer.Team then continue end
				if Environment.Settings.AliveCheck and targetHumanoid.Health <= 0 then continue end
				
                local myPos = hrp and hrp.Position or Vector3.new(0,0,0)
				local Distance = (myPos - targetPart.Position).Magnitude
				
				if Distance < RequiredDistance then
					RequiredDistance = Distance
					Environment.Locked = v
				end
			end
		end
	end
end

--// Typing Check
ServiceConnections.TypingStartedConnection = UserInputService.TextBoxFocused:Connect(function()
	Typing = true
end)

ServiceConnections.TypingEndedConnection = UserInputService.TextBoxFocusReleased:Connect(function()
	Typing = false
end)

--// Main Loop
local function Load()
	ServiceConnections.RenderSteppedConnection = RunService.RenderStepped:Connect(function()
		RefreshChar()
		
		if not hrp or not humanoid then return end
		if humanoid.Health <= 0 then return end
		
		-- Get closest target if needed
		if (OrbitEnabled or (AimbotEnabled and not AimbotForceOff)) and (not Environment.Locked or not Environment.Locked.Character) then
			GetClosestPlayer()
		end
		
		if Environment.Locked and Environment.Locked.Character then
			local targetRoot = Environment.Locked.Character:FindFirstChild(Environment.Settings.LockPart)
			if targetRoot then
				
				-- ========================================
				-- ORBIT (Toggled with U)
				-- ========================================
				if OrbitEnabled then
					local angle = tick() * Environment.Settings.OrbitSpeed
					local radius = Environment.Settings.OrbitRadius
					
					local fakeX = targetRoot.Position.X + radius * math.cos(angle)
					local fakeZ = targetRoot.Position.Z + radius * math.sin(angle)
					local fakePos = Vector3.new(fakeX, targetRoot.Position.Y, fakeZ)
					
					local targetCFrame = CFrame.new(fakePos, targetRoot.Position)
					hrp.CFrame = hrp.CFrame:Lerp(targetCFrame, Environment.Settings.Smoothness)
				end
				
				-- ========================================
				-- AIMBOT (Hold RMB) - Check Force Off
				-- ========================================
				if AimbotEnabled and not AimbotForceOff then
					local Smoothness = 1 - 0.2
					Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, targetRoot.Position), Smoothness)
				end
				
				humanoid.AutoRotate = false
			end
		end
	end)

	-- ========================================
	-- KEYBINDS
	-- ========================================
	
	-- Orbit Toggle: U
	UserInputService.InputBegan:Connect(function(Input, gpe)
		if gpe then return end
		if not Typing then
			if Input.KeyCode == Enum.KeyCode.U then
				OrbitEnabled = not OrbitEnabled
				warn("Orbit:", OrbitEnabled)
				if not OrbitEnabled and not AimbotEnabled then CancelLock() end
			end
		end
	end)

	-- Aimbot Hold: MouseButton2 (RMB)
	UserInputService.InputBegan:Connect(function(Input, gpe)
		if gpe then return end
		if not Typing then
			if Input.UserInputType == Enum.UserInputType.MouseButton2 then
				AimbotEnabled = true
				warn("Aimbot Active")
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(Input, gpe)
		if gpe then return end
		if not Typing then
			if Input.UserInputType == Enum.UserInputType.MouseButton2 then
				AimbotEnabled = false
				warn("Aimbot Deactivated")
				if not OrbitEnabled then CancelLock() end
			end
		end
	end)
	
	-- ========================================
	-- FULL TURN OFF AIMBOT: Y
	-- ========================================
	UserInputService.InputBegan:Connect(function(Input, gpe)
		if gpe then return end
		if not Typing then
			if Input.KeyCode == Enum.KeyCode.Y then
				AimbotForceOff = not AimbotForceOff
				if AimbotForceOff then
					warn("Aimbot FORCE OFF (Press Y to re-enable)")
					AimbotEnabled = false
				else
					warn("Aimbot Force Off Released")
				end
			end
		end
	end)
end

--// Functions
Environment.Functions = {}

function Environment.Functions:Exit()
	for _, v in next, ServiceConnections do
		v:Disconnect()
	end

	getgenv().FakePosAimbot.Functions = nil
	getgenv().FakePosAimbot = nil
	
	Load = nil
	GetClosestPlayer = nil
	CancelLock = nil
    RefreshChar = nil
end

function Environment.Functions:Restart()
	for _, v in next, ServiceConnections do
		v:Disconnect()
	end
	Load()
end

--// Initialization
RefreshChar()
Load()

warn("=========================================")
warn("[FakePos + Aimbot] Loaded!")
warn("Press U to toggle Orbit Mode")
warn("Hold RMB to activate Aimbot")
warn("Press Y to FULLY TURN OFF Aimbot")
warn("=========================================")
