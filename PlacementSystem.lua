-- Discord = zyxlif | Roblox = RexXnge
-- Tree placement 

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local cam = Workspace.CurrentCamera
local treeModel = ReplicatedStorage:WaitForChild("Tree")

local MAX_DIST = 60
local ROT = 45

local Placement = {}
Placement.__index = Placement

function Placement.new()
	local self = setmetatable({}, Placement)

	self.active = false
	self.ghost = nil
	self.rot = 0
	self.placed = {}
	self.lastPlace = 0

	return self
end

function Placement:MakeGhost()
	local ghost = treeModel:Clone()
	ghost.Name = "Ghost"

	for _, part in ipairs(ghost:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Transparency = 0.45
			part.Color = Color3.new(1, 0, 0)
			part.Material = Enum.Material.ForceField
			part.CanCollide = false
			part.CanQuery = false
			part.Anchored = true
		end
	end

	ghost.Parent = Workspace
	return ghost
end

local function getOffset(mdl)
	local _, size = mdl:GetBoundingBox()
	return size.Y/2
end

function Placement:Ray()
	local mouse = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mouse.X, mouse.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {self.ghost, player.Character or {}}

	return Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
end

function Placement:Update()
	if not self.ghost then return end

	local hit = self:Ray()
	if not hit then 
		self.ghost.Color = Color3.new(1,0,0) -- lazy but works
		return 
	end

	local cf = hit.Position + hit.Normal * getOffset(self.ghost)
	local surface = CFrame.fromMatrix(cf, Vector3.new(1,0,0), hit.Normal)
	local final = surface * CFrame.Angles(0, math.rad(self.rot), 0)

	self.ghost:PivotTo(final)

	-- validity
	self.canPlace = hit.Instance.Name == "Baseplate" 
		and (player.Character and player.Character.HumanoidRootPart and (hit.Position - player.Character.HumanoidRootPart.Position).Magnitude <= MAX_DIST)

	if self.canPlace then
		-- quick overlap check
		local _, sz = self.ghost:GetBoundingBox()
		local overlaps = Workspace:GetPartBoundsInBox(self.ghost:GetPivot(), sz - Vector3.new(1,0,1))
		for _, v in overlaps do
			if v:FindFirstAncestorWhichIsA("Model") and table.find(self.placed, v:FindFirstAncestorWhichIsA("Model")) then
				self.canPlace = false
				break
			end
		end
	end

	for _, p in ipairs(self.ghost:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Color = self.canPlace and Color3.new(0,1,0) or Color3.new(1,0,0)
		end
	end
end

function Placement:Grow(tree)
	tree:ScaleTo(0.05)
	local v = Instance.new("NumberValue")
	v.Value = 0.05

	v:GetPropertyChangedSignal("Value"):Connect(function()
		tree:ScaleTo(v.Value)
	end)

	TS:Create(v, TweenInfo.new(0.65, Enum.EasingStyle.Back), {Value = 1}):Play()

	task.delay(1, function()
		v:Destroy()
	end)
end

function Placement:Place()
	if tick() - self.lastPlace < 0.2 then return end
	if not self.canPlace then return end

	self.lastPlace = tick()

	local newTree = treeModel:Clone()
	for _, p in ipairs(newTree:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = true
		end
	end

	newTree:PivotTo(self.ghost:GetPivot())
	newTree.Parent = Workspace

	table.insert(self.placed, newTree)
	self:Grow(newTree)
end

function Placement:Start()
	if self.active then return end
	self.active = true
	self.rot = 0
	self.ghost = self:MakeGhost()

	RunService.RenderStepped:Connect(function()
		self:Update()
	end)
end

function Placement:Stop()
	if self.ghost then
		self.ghost:Destroy()
		self.ghost = nil
	end
	self.active = false
end

-- Input
local sys = Placement.new()

UIS.InputBegan:Connect(function(inp, gp)
	if gp then return end

	if inp.KeyCode == Enum.KeyCode.One then
		if sys.active then sys:Stop() else sys:Start() end
	elseif inp.KeyCode == Enum.KeyCode.R then
		sys.rot = (sys.rot + ROT) % 360
	elseif inp.KeyCode == Enum.KeyCode.Escape then
		sys:Stop()
	elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
		sys:Place()
	end
end)

player.CharacterRemoving:Connect(function()
	sys:Stop()
end)
