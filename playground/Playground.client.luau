local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local OPC = require(script.OPC)
local decode = require(script.Json)
local Stage = require(script.Stage)

local function color(hex)
	return Color3.fromHex(hex)
end

local palette = {
	canvas = color("0C1020"),
	panel = color("161D33"),
	raised = color("26324D"),
	line = color("354363"),
	text = color("F3F6FF"),
	muted = color("AFBDD8"),
	mint = color("86F4CA"),
	ink = color("102B27"),
	warning = color("FFB8A8"),
}
local catalog = decode(script.Catalog.Value)
local example = catalog.cards or catalog
local cards = example
local selected, card = 1, nil
for i, value in cards do
	if value.id == "pennyfriends/auroraalien" then selected = i break end
end
local worn, dyes = {}, {}
local renderCards, renderControls, select

local function make(class, parent, props)
	local gui = Instance.new(class)
	for key, value in props do gui[key] = value end
	gui.Parent = parent
	return gui
end

local function round(parent, radius)
	make("UICorner", parent, { CornerRadius = UDim.new(0, radius) })
end

local function surface(parent, background, radius)
	local frame = make("Frame", parent, { BackgroundColor3 = background, BorderSizePixel = 0 })
	round(frame, radius)
	return frame
end

local function label(parent, text, size, tint, font, height)
	return make("TextLabel", parent, {
		Size = UDim2.new(1, 0, 0, height or size + 8),
		BackgroundTransparency = 1, Font = font or Enum.Font.Gotham,
		Text = text, TextColor3 = tint or palette.text, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

local function pad(parent, x, y)
	make("UIPadding", parent, {
		PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y),
	})
end

local function stack(parent, gap, horizontal)
	return make("UIListLayout", parent, {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

local function button(parent, text, width, onClick, active)
	local b = make("TextButton", parent, {
		Size = UDim2.new(if width then 0 else 1, width or 0, 0, 36),
		BackgroundColor3 = if active then palette.mint else palette.raised,
		TextColor3 = if active then palette.ink else palette.text,
		AutoButtonColor = true, Text = text, TextSize = 13, Font = Enum.Font.GothamMedium,
	})
	round(b, 9)
	b.Activated:Connect(onClick)
	return b
end

local function row(parent)
	local frame = make("Frame", parent, { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	stack(frame, 6, true)
	return frame
end

local function scroll(parent)
	return make("ScrollingFrame", parent, {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5,
		ScrollBarImageColor3 = palette.line,
	})
end

local function textbox(parent, placeholder, height)
	local input = make("TextBox", parent, {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = palette.canvas, BorderSizePixel = 0,
		Font = Enum.Font.RobotoMono, TextSize = 13, TextColor3 = palette.text,
		PlaceholderColor3 = palette.muted, PlaceholderText = placeholder, Text = "",
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	})
	round(input, 9)
	pad(input, 10, 8)
	return input
end

local player = Players.LocalPlayer
local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "OpenPetPlayground", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 10,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
})
local root = surface(gui, palette.canvas, 0)
root.Size = UDim2.fromScale(1, 1)
local inkGradient = make("UIGradient", root, { Rotation = 34 })
inkGradient.Color = ColorSequence.new(color("141B34"), color("080C18"))
local page = scroll(root)
local layout = make("Frame", page, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(.5, 0) })
local header = make("Frame", layout, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76) })
label(header, "OPEN PET CARD  /  v0.1", 12, palette.mint, Enum.Font.GothamBold)
local heading = label(header, "Pet Playground", 37, palette.text, Enum.Font.GothamBold, 50)
heading.Position = UDim2.fromOffset(0, 17)

local stagePanel = surface(layout, palette.panel, 18)
local backdrop = surface(stagePanel, color("212B50"), 18)
backdrop.Size = UDim2.fromScale(1, 1)
local glow = make("UIGradient", backdrop, { Rotation = 118 })
glow.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, color("382E61")),
	ColorSequenceKeypoint.new(.55, color("1A294C")),
	ColorSequenceKeypoint.new(1, color("0E1730")),
})
local viewport = make("ViewportFrame", stagePanel, {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 3),
})
local stage = Stage.new(viewport)
RunService.RenderStepped:Connect(function(dt) stage:update(dt) end)

local identity = make("Frame", stagePanel, {
	Size = UDim2.new(1, -38, 0, 74), Position = UDim2.fromOffset(19, 15), BackgroundTransparency = 1,
})
local petName = label(identity, "", 29, palette.text, Enum.Font.GothamBold, 37)
petName.TextTruncate = Enum.TextTruncate.AtEnd
local metadata = label(identity, "", 13, palette.mint, Enum.Font.GothamMedium)
metadata.Position = UDim2.fromOffset(0, 36)
metadata.TextTruncate = Enum.TextTruncate.AtEnd

local stageFooter = make("Frame", stagePanel, {
	Size = UDim2.new(1, -32, 0, 56), Position = UDim2.new(0, 16, 1, -67), BackgroundTransparency = 1,
})
label(stageFooter, "Procedural preview", 12, palette.muted, Enum.Font.GothamMedium, 18)
local motion = row(stageFooter)
motion.Position = UDim2.fromOffset(0, 21)
for _, pose in { "Idle", "Run", "Jump", "Spin" } do
	button(motion, pose, 44, function() stage:animate(pose) end)
end
button(motion, "↶", 28, function() stage.angle -= math.pi / 4 end)
button(motion, "↷", 28, function() stage.angle += math.pi / 4 end)

local nav = row(layout)
button(nav, "‹", 38, function() select((selected - 2) % #cards + 1) end)
button(nav, "›", 38, function() select(selected % #cards + 1) end)
local count = label(nav, "", 13, palette.muted, Enum.Font.GothamMedium, 36)
count.Size = UDim2.new(1, -90, 0, 36)
count.TextTruncate = Enum.TextTruncate.AtEnd

local panel = surface(layout, palette.panel, 18)
make("UIStroke", panel, { Color = palette.line, Transparency = .45 })
local tabs = row(panel)
tabs.Position = UDim2.fromOffset(12, 12)
local paneHost = make("Frame", panel, {
	Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -70), BackgroundTransparency = 1,
})
local panes, tabButtons = {}, {}
local activeTab
local function showTab(name)
	activeTab = name
	for key, pane in panes do
		local active = key == name
		pane.Visible = active
		tabButtons[key].BackgroundColor3 = if active then palette.mint else palette.raised
		tabButtons[key].TextColor3 = if active then palette.ink else palette.text
	end
	if name == "Cards" then renderCards() end
end
local tabNames = { "Cards", "Try pet", "JSON" }
for i, name in tabNames do
	local pane = make("Frame", paneHost, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	panes[name] = pane
	local b = button(tabs, name, nil, function() showTab(name) end)
	b.Size = UDim2.new(1 / #tabNames, -4, 0, 36)
	b.LayoutOrder = i
	tabButtons[name] = b
end

local search = textbox(panes.Cards, "Search by name, species or ID", 37)
local results = scroll(panes.Cards)
results.Position = UDim2.fromOffset(0, 46)
results.Size = UDim2.new(1, 0, 1, -46)
local function clear(frame)
	for _, child in frame:GetChildren() do child:Destroy() end
	frame.CanvasPosition = Vector2.zero
	stack(frame, 7)
	pad(frame, 2, 2)
end

function renderCards()
	clear(results)
	local query = string.lower(search.Text)
	local found = 0
	for i, entry in cards do
		local haystack = string.lower(entry.name .. " " .. entry.species .. " " .. entry.id)
		if string.find(haystack, query, 1, true) then
			found += 1
			local b = button(results, entry.name .. "  ·  " .. entry.species, nil, function()
				select(i)
				showTab("Try pet")
			end, i == selected)
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.TextTruncate = Enum.TextTruncate.AtEnd
			pad(b, 12, 0)
		end
	end
	if found == 0 then label(results, "No matching cards", 14, palette.muted) end
end
search:GetPropertyChangedSignal("Text"):Connect(renderCards)

local controls = scroll(panes["Try pet"])
local moveActions = { moonwalk = "Run", gravityglitch = "Jump", starcatch = "Jump", cometride = "Spin" }
local slotNames = { head = "Hat", face = "Glasses", neck = "Scarf", back = "Wings", body = "Coat", paws = "Booties" }
local function multiline(parent, message, tint)
	local text = label(parent, message, 13, tint or palette.muted, nil, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	return text
end

function renderControls()
	local lastPosition = controls.CanvasPosition
	clear(controls)
	local subtitle = card.blurb or card.id
	multiline(controls, subtitle)
	label(controls, "Wear slots", 15, palette.text, Enum.Font.GothamBold, 22)
	if #card.wear == 0 then multiline(controls, "This card declares no wear slots.") end
	for _, slot in card.wear do
		local b = button(controls, slotNames[slot] .. (if worn[slot] then "  ✓" else ""), nil, function()
			worn[slot] = not worn[slot]
			stage:show(card, dyes, worn)
			renderControls()
		end, worn[slot])
		b.TextXAlignment = Enum.TextXAlignment.Left
		pad(b, 12, 0)
	end
	if #(card.dyeSlots or {}) > 0 then
		label(controls, "Dye", 15, palette.text, Enum.Font.GothamBold, 22)
	end
	for _, slot in card.dyeSlots or {} do
		local colors = row(controls)
		local swatches = { "FF9DBB", "86F4CA", "87C8FF", "F4C467" }
		local dyeLabel = label(colors, slot, 13, palette.muted, nil, 36)
		dyeLabel.Size = UDim2.fromOffset(48, 36)
		for _, hex in swatches do
			local b = button(colors, if dyes[slot] == hex then "✓" else "", 27, function()
				dyes[slot] = hex
				stage:show(card, dyes, worn)
				renderControls()
			end)
			b.BackgroundColor3 = color(hex)
			b.TextColor3 = palette.ink
			b.Name = slot .. " dye " .. hex
		end
		button(colors, "Reset", 52, function()
			dyes[slot] = nil
			stage:show(card, dyes, worn)
			renderControls()
		end)
	end
	label(controls, "Moves", 15, palette.text, Enum.Font.GothamBold, 22)
	if #(card.moves or {}) == 0 then multiline(controls, "This card declares no moves.") end
	for _, move in card.moves or {} do
		local pose = moveActions[move.id]
		if pose then
			button(controls, move.name .. "  ·  " .. pose, nil, function() stage:animate(pose) end)
		else
			multiline(controls, move.name .. "  ·  no demo animation")
		end
	end
	label(controls, "Visiting pet simulation", 15, palette.text, Enum.Font.GothamBold, 22)
	multiline(controls, card.acquire .. "  ·  " .. card.portable .. "  ·  proof " .. card.proof.kind)
	local outcome
	local function simulate(hasProof)
		if card.portable == "none" then
			outcome.Text = "Stays in its home game."
		elseif card.acquire == "free" and card.proof.kind == "none" then
			outcome.Text = "Visitor allowed as a cosmetic pet. Everyone gets it free."
		elseif hasProof then
			outcome.Text = "Visitor allowed as a cosmetic pet with simulated proof."
		else
			outcome.Text = "Visitor declined because proof is missing."
		end
	end
	local proof = row(controls)
	button(proof, "Proof absent", 114, function() simulate(false) end)
	button(proof, "Proof present", 114, function() simulate(true) end)
	outcome = multiline(controls, "Choose a proof state to simulate a visit.", palette.mint)
	controls.CanvasPosition = lastPosition
end

local editorPane = panes.JSON
local editorScroll = scroll(editorPane)
stack(editorScroll, 9)
pad(editorScroll, 2, 2)
multiline(editorScroll, "Paste a card, a list, or a catalog with a cards array.")
local editor = textbox(editorScroll, "{ … }", 224)
editor.MultiLine = true
editor.TextWrapped = true
editor.TextYAlignment = Enum.TextYAlignment.Top
editor.AutomaticSize = Enum.AutomaticSize.Y
editor.LayoutOrder = 4
local actions = row(editorScroll)
actions.LayoutOrder = 1
local status
local function report(message, valid)
	status.TextColor3 = if valid then palette.mint else palette.warning
	status.Text = message
end
local function checkAndLoad()
	if #editor.Text > 190_000 then
		report("Paste up to 190 KB of JSON.", false)
		return
	end
	local ok, data = pcall(decode, editor.Text)
	if not ok then
		report("Invalid JSON. " .. tostring(data):gsub("^.-:%d+: ", ""), false)
		return
	end
	if type(data) == "table" and data.cards ~= nil then
		if not OPC.isArray(data.cards) then report("cards must be an array.", false) return end
		data = data.cards
	end
	local list = if OPC.isArray(data) then data else { data }
	if #list == 0 or #list > 500 then report("Load between 1 and 500 cards.", false) return end
	local errors = OPC.checkAll(list)
	if #errors > 0 then
		local lines = table.concat(errors, "\n", 1, math.min(15, #errors))
		if #errors > 15 then lines ..= "\n… " .. (#errors - 15) .. " more errors" end
		report(lines, false)
		return
	end
	cards = list
	search.Text = ""
	select(1)
	report(string.format("%d valid %s loaded into the playground.", #list, if #list == 1 then "card" else "cards"), true)
end
button(actions, "Check & load", 108, checkAndLoad, true)
local function editCurrent()
	editor.Text = OPC.encode(card, "card")
	report("Current card copied into the editor.", true)
end
button(actions, "Edit current", 94, editCurrent)
local function restoreSamples()
	cards = example
	search.Text = ""
	select(1)
	report(string.format("Sample catalog restored. %d cards available.", #cards), true)
end
local restore = button(editorScroll, "Restore sample catalog", nil, restoreSamples)
restore.LayoutOrder = 2
status = multiline(editorScroll, "Validation results appear here.")
status.LayoutOrder = 3

function select(index)
	selected, card = index, cards[index]
	worn, dyes = {}, {}
	petName.Text = card.name
	metadata.Text = table.concat({ string.upper(card.rarity or card.body), card.species, card.model and card.model.rig or card.body }, "  ·  ")
	count.Text = string.format("%d / %d  ·  %s", index, #cards, card.id)
	stage:show(card, dyes, worn)
	stage:animate("Idle")
	renderControls()
	if activeTab == "Cards" then renderCards() end
	controls.CanvasPosition = Vector2.zero
end

local function resize()
	local width = math.clamp(root.AbsoluteSize.X - 30, 270, 1160)
	local compact = width < 750
	local gap = 14
	local stageWidth = if compact then width else math.floor(width * .62)
	local height = if compact then math.clamp(math.floor(stageWidth * .93), 320, 485)
		else math.clamp(root.AbsoluteSize.Y - 180, 372, 660)
	layout.Position = UDim2.new(.5, 0, 0, 46)
	layout.Size = UDim2.fromOffset(width, if compact then height + 565 else height + 126)
	stagePanel.Position = UDim2.fromOffset(0, 76)
	stagePanel.Size = UDim2.fromOffset(stageWidth, height)
	nav.Position = UDim2.fromOffset(0, height + 84)
	nav.Size = UDim2.fromOffset(stageWidth, 36)
	panel.Position = UDim2.fromOffset(if compact then 0 else stageWidth + gap, if compact then height + 130 else 76)
	panel.Size = UDim2.fromOffset(if compact then width else width - stageWidth - gap, if compact then 420 else height + 44)
	heading.TextSize = if compact then 32 else 37
end

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
showTab("Try pet")
select(selected)
renderCards()
