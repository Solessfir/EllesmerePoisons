-- Ellesmere Poisons. The dock: one button that opens a flyout of the weapon buffs in your bags.
-- Left-click applies to the main hand, right-click to the off hand.
-- Styled through EllesmereUI's skinning API, moved in its Unlock Mode, configured on its plugin page.
local ADDON, ns = ...
local EUI = ns.EUI
-- eUI translates the text its widgets show; text set here goes through its translator by hand (see Localization.lua).
local L = EUI.L

-- Default order; items lowest rank first. Item IDs follow EllesmereUIAuraBuffReminders' EABR.FV_WEAPON_BUFFS.
-- ponytail: a hand-kept copy, since the module only exposes it as an underscore (internal) global.
-- This add-on avoids EllesmereUI internals beyond the one Element Options hook in RegisterUnlock.
-- Update both if Forever adds ranks.
-- The name doubles as the saved key for the custom order and hidden types.
local GROUPS = {
    { name = "Instant Poison", kind = "poison", 6947, 6949, 6950, 8926, 8927, 8928 },
    { name = "Deadly Poison", kind = "poison", 2892, 2893, 8984, 8985, 20844 },
    { name = "Crippling Poison", kind = "poison", 3775, 3776 },
    { name = "Mind-numbing Poison", kind = "poison", 5237, 6951, 9186 },
    { name = "Wound Poison", kind = "poison", 10918, 10920, 10921, 10922 },
    { name = "Sharpening Stone", kind = "stone", weapon = "bladed", 2862, 287978, 2863, 2871, 7964, 12404 },
    { name = "Weightstone", kind = "stone", weapon = "blunt", 3239, 3240, 3241, 7965, 12643 },
    { name = "Elemental Sharpening Stone", kind = "stone", 18262, 287980 },
    { name = "Wizard Oil", kind = "stone", 20744, 20746, 287979, 20750, 20749 },
    { name = "Mana Oil", kind = "stone", 20745, 20747, 20748 },
    { name = "Shadow Oil", kind = "stone", 3824 },
    { name = "Frost Oil", kind = "stone", 3829 },
    { name = "Blessed Wizard Oil", kind = "stone", 23123 },
    { name = "Consecrated Sharpening Stone", kind = "stone", 23122 },
}
local GROUP_BY_NAME, GROUP_OF_ITEM = {}, {}
for _, g in ipairs(GROUPS) do
    GROUP_BY_NAME[g.name] = g
    for i = 1, #g do GROUP_OF_ITEM[g[i]] = g end
end

local DEFAULTS = {
    enabled = true, size = 36, itemSize = 32, spacing = 2, direction = "LEFT",
    showCount = true, highestOnly = true, hideEmpty = true, shape = "cropped", tooltip = "full",
    background = false,
    openMode = "hover", clickClose = "stay", openDelay = 0, closeDelay = 0.3, closeOnUse = false,
    animation = "fadeslide", easing = "out", duration = 0.15,
    mainIcon = select(2, UnitClass("player")) == "ROGUE" and "brew" or "stone", customIcon = "", mouseover = false, opacity = 1, stagger = 0.04,
    fx = true, bubbleColor = { r = 0.45, g = 1, b = 0.25, a = 0.9 }, splashAlpha = 0.9, bubblesOnHover = false, bubblesOnApplied = true, appliedHand = "any", applied = true,
    sparkleColor = { r = 1, g = 0.95, b = 0.75, a = 0.9 },
    glowStyle = "static", glowSpeed = 0.8,
    countSize = 11, countPoint = "BOTTOMRIGHT", countColor = { r = 1, g = 1, b = 1 },
    countOutline = "OUTLINE", countX = 0, countY = 0, glowColor = { r = 0.45, g = 1, b = 0.25, a = 0.8 },
    weaponBars = true, barSwapSides = false, barStyle = "progress", barLowMinutes = 5,
    barPoisonColor = { r = 0.45, g = 1, b = 0.25 }, barStoneColor = { r = 1, g = 1, b = 1 },
    barBgColor = { r = 0.08, g = 0.08, b = 0.08, a = 0.65 },
    barOutlineColor = { r = 0, g = 0, b = 0, a = 1 },
}
local BAR_STYLES = { progress = "Progress", solid = "Solid" }
local BAR_STYLE_ORDER = { "progress", "solid" }
local DIRECTIONS = { UP = "Up", DOWN = "Down", LEFT = "Left", RIGHT = "Right" }
local DIRECTION_ORDER = { "UP", "DOWN", "LEFT", "RIGHT" }
-- The shapes EllesmereUI's own icon pickers offer; masked ones use its shape art (EllesmereUI.SHAPE_MASKS).
local SHAPES = {
    none = "None", cropped = "Cropped", square = "Square", circle = "Circle", csquare = "Curved Square",
    diamond = "Diamond", hexagon = "Hexagon", portrait = "Portrait", shield = "Shield",
}
-- Standalone there is no shape art, so only the unmasked shapes are offered.
local SHAPE_ORDER = ns.standalone and { "none", "cropped" }
    or { "none", "cropped", "---", "square", "circle", "csquare", "diamond", "hexagon", "portrait", "shield" }
local COUNT_POINTS = {
    BOTTOMRIGHT = "Bottom Right", BOTTOMLEFT = "Bottom Left", BOTTOM = "Bottom", CENTER = "Center",
    TOPRIGHT = "Top Right", TOPLEFT = "Top Left", TOP = "Top",
}
local COUNT_POINT_ORDER = { "BOTTOMRIGHT", "BOTTOMLEFT", "BOTTOM", "CENTER", "TOPRIGHT", "TOPLEFT", "TOP" }
local COUNT_INSET = 2   -- count text distance from the icon's edge
local OUTLINES = { NONE = "None", OUTLINE = "Outline", THICKOUTLINE = "Thick Outline", SHADOW = "Drop Shadow" }
local OUTLINE_ORDER = { "NONE", "OUTLINE", "THICKOUTLINE", "SHADOW" }
local TOOLTIPS = { full = "Full", name = "Name Only", off = "Off" }
local APPLIED_HANDS = { any = "Any Weapon", main = "Main Hand Only" }
local APPLIED_HAND_ORDER = { "any", "main" }
local TOOLTIP_ORDER = { "full", "name", "off" }
local ZOOM = 0.07   -- trims the bevel baked into icon art
local SIZE_MIN, SIZE_MAX = 20, 64   -- Button Size range, shared by the slider and the Unlock Mode resize
local OPEN_MODES = { hover = "Hover", click = "Click" }
local OPEN_MODE_ORDER = { "hover", "click" }
local CLICK_CLOSES = { stay = "Stay Open", auto = "Hide After Leaving" }
local CLICK_CLOSE_ORDER = { "stay", "auto" }
local ANIMATIONS = {
    instant = "Instant", fade = "Fade", slide = "Slide", fadeslide = "Fade and Slide", grow = "Grow", cascade = "Cascade",
}
local ANIMATION_ORDER = { "instant", "fade", "slide", "fadeslide", "grow", "cascade" }
local SLIDE_DISTANCE = 12   -- how far a sliding flyout travels, in UI units
local GROW_FROM = 0.6       -- the scale a growing flyout starts at
local BACK = 1.70158        -- overshoot of the Back easing
local EASINGS = {
    linear = function(t) return t end,
    out = function(t) return 1 - (1 - t) ^ 3 end,
    ["in"] = function(t) return t ^ 3 end,
    inout = function(t) return t < 0.5 and 4 * t ^ 3 or 1 - (-2 * t + 2) ^ 3 / 2 end,
    back = function(t) return 1 + (BACK + 1) * (t - 1) ^ 3 + BACK * (t - 1) ^ 2 end,
}
local EASING_NAMES = { linear = "Linear", out = "Ease Out", ["in"] = "Ease In", inout = "Ease In Out", back = "Overshoot" }
local EASING_ORDER = { "linear", "out", "in", "inout", "back" }
local ICON_PATH = "Interface\\Icons\\"
local MAIN_ICONS = {
    brew = "Poisons Skill", poisons = "Envenomed Blade", dualwield = "Dual Wield", stone = "Sharpening Stone",
    last = "Last Applied", custom = "Custom",
}
local MAIN_ICON_ORDER = { "brew", "poisons", "dualwield", "stone", "---", "last", "custom" }
local MAIN_ICON_FILES = {
    brew = ICON_PATH .. "Trade_BrewPoison", poisons = ICON_PATH .. "Ability_Poisons",
    dualwield = ICON_PATH .. "Ability_DualWield", stone = ICON_PATH .. "INV_Stone_SharpeningStone_01",
}

local db, main, fly, skin
local TrackApplied   -- defined with the applied highlight below; opening the flyout calls it
-- Joined weapon-status bars state & methods (scoped in a do-block below to stay well under Lua's 200-local limit).
local bars = {
    sides = {}, anyActive = false, tick = 0,
    enchants = { MainHand = {}, OffHand = {} },
    maxDur = { MainHand = {}, OffHand = {} },
}
local buttons, items = {}, {}
local spellItem = {}   -- use spell -> item, for every item seen in your bags
local itemSpell = {}   -- item -> use spell, the same pairs the other way
local shown = 0   -- flyout buttons placed by the last Layout; `items` can run ahead of it in combat
local pending = false

local function Get(key)
    local v = db and db[key]
    if v == nil then return DEFAULTS[key] end
    return v
end

-- A masked shape's art keeps a transparent margin around its opening.
-- The icon, mask and border are drawn larger than the button until the opening fills it, as EllesmereUI's own icons do.
-- `shape` defaults to the dock's Icon Shape; the restock buttons pass their own.
local function ApplyShape(b, shape)
    shape = shape or Get("shape")
    local mask = EUI.SHAPE_MASKS[shape]
    local icon, w = b.icon, b:GetWidth()
    icon:ClearAllPoints()
    if mask then
        local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
        icon:SetPoint("CENTER")
        icon:SetSize(w / visible, w / visible)
        if not b.mask then
            b.mask = b:CreateMaskTexture()
            b.mask:SetAllPoints(icon)
        end
        b.mask:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        if not b.masked then
            icon:AddMaskTexture(b.mask)
            b.hl:AddMaskTexture(b.mask)
            b.masked = true
        end
        local half = (0.5 - ZOOM) / visible
        icon:SetTexCoord(0.5 - half, 0.5 + half, 0.5 - half, 0.5 + half)
        b.shapeBorder:SetTexture(EUI.SHAPE_BORDERS[shape])
        b.shapeBorder:Show()
        b.edge:SetBackdropBorderColor(0, 0, 0, 0)
    else
        if b.masked then
            icon:RemoveMaskTexture(b.mask)
            b.hl:RemoveMaskTexture(b.mask)
            b.masked = false
        end
        icon:SetAllPoints()
        local z = shape == "cropped" and ZOOM or 0
        icon:SetTexCoord(z, 1 - z, z, 1 - z)
        b.shapeBorder:Hide()
        b.edge:SetBackdropBorderColor(0, 0, 0, shape == "cropped" and 1 or 0)
    end
end

-- Icon, masked highlight, shape border, and a 1px edge frame that also carries the count text.
local function Decorate(b, texture)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    if texture then b.icon:SetTexture(texture) end
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints(b.icon)
    b.hl:SetColorTexture(1, 1, 1, 0.15)
    b.shapeBorder = b:CreateTexture(nil, "OVERLAY")
    b.shapeBorder:SetAllPoints(b.icon)
    b.shapeBorder:SetVertexColor(0, 0, 0)
    b.edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.edge:SetAllPoints()
    b.edge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    -- Unsnapped, so animated icons glide instead of stepping whole pixels.
    for _, tex in ipairs({ b.icon, b.hl, b.shapeBorder }) do
        tex:SetSnapToPixelGrid(false)
        tex:SetTexelSnappingBias(0)
    end
end

-- The saved order, minus unknown names, with any type it lacks appended in default order.
local orderedCache   -- cleared whenever db.order changes (InvalidateOrder)
local function InvalidateOrder() orderedCache = nil end

local function Ordered()
    if orderedCache then return orderedCache end
    local out, seen = {}, {}
    for _, name in ipairs(db and db.order or {}) do
        local g = GROUP_BY_NAME[name]
        if g and not seen[name] then out[#out + 1], seen[name] = g, true end
    end
    for _, g in ipairs(GROUPS) do
        if not seen[g.name] then out[#out + 1] = g end
    end
    if db then orderedCache = out end   -- the saved order is only known once settings load
    return out
end

local function IsHidden(g)
    return db and db.hidden and db.hidden[g.name] or false
end

local ownedGroup = {}   -- type name -> true while any of its ranks is in the bags (set by Collect)
local requested = {}    -- items whose data was asked for once already

-- The count text on every shown flyout button: amount, the user's eUI font, size, outline, color and place.
-- textOnly rewrites just the amounts (a bag change).
-- FontStrings are not protected, so this also runs in combat.
local function StyleCounts(textOnly)
    local showCount = Get("showCount")
    local font = skin and skin.GetFont() or STANDARD_TEXT_FONT
    local point, color, outline = Get("countPoint"), Get("countColor"), Get("countOutline")
    local flags = (outline == "OUTLINE" or outline == "THICKOUTLINE") and outline or ""
    local shadow = outline == "SHADOW" and 1 or 0
    local x = (point:find("LEFT") and COUNT_INSET or point:find("RIGHT") and -COUNT_INSET or 0) + Get("countX")
    local y = (point:find("TOP") and -COUNT_INSET or point:find("BOTTOM") and COUNT_INSET or 0) + Get("countY")
    for i = 1, shown do
        local b = buttons[i]
        b.count:SetText(showCount and C_Item.GetItemCount(b.itemID) or "")
        if showCount and not textOnly then
            b.count:SetFont(font, Get("countSize"), flags)
            b.count:SetShadowColor(0, 0, 0, 1)
            b.count:SetShadowOffset(shadow, -shadow)
            b.count:SetTextColor(color.r, color.g, color.b)
            b.count:ClearAllPoints()
            b.count:SetPoint(point, b, point, x, y)
        end
    end
end

-- Equipped melee weapon categories (for sharpening stone = bladed vs weightstone = blunt filtering).
local function EquippedWeaponKinds()
    local bladed, blunt = false, false
    local W = Enum and Enum.ItemWeaponSubclass
    local weaponClass = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
    for slot = 16, 17 do
        local id = GetInventoryItemID("player", slot)
        if id then
            local _, _, _, equipLoc, _, classID, sub = C_Item.GetItemInfoInstant(id)
            if classID == weaponClass and equipLoc ~= "INVTYPE_SHIELD" and equipLoc ~= "INVTYPE_HOLDABLE" and sub then
                if W then
                    if sub == W.Axe1H or sub == W.Axe2H or sub == W.Sword1H or sub == W.Sword2H
                        or sub == W.Dagger or sub == W.Polearm or sub == W.Warglaive then
                        bladed = true
                    elseif sub == W.Mace1H or sub == W.Mace2H or sub == W.Staff or sub == W.Unarmed then
                        blunt = true
                    end
                elseif sub == 0 or sub == 1 or sub == 6 or sub == 7 or sub == 8 or sub == 9 or sub == 15 then
                    bladed = true
                elseif sub == 4 or sub == 5 or sub == 10 or sub == 13 then
                    blunt = true
                end
            end
        end
    end
    return bladed, blunt
end

local function Collect()
    wipe(items)
    wipe(ownedGroup)
    local highest = Get("highestOnly")
    local hasBladed, hasBlunt = EquippedWeaponKinds()
    for _, group in ipairs(Ordered()) do
        local listed, hidden = false, IsHidden(group)
        local fitsWeapon = not group.weapon
            or (group.weapon == "bladed" and hasBladed)
            or (group.weapon == "blunt" and hasBlunt)
        for i = #group, 1, -1 do
            local id = group[i]
            if C_Item.GetItemCount(id) > 0 then
                ownedGroup[group.name] = true
                local _, spellID = C_Item.GetItemSpell(id)
                if spellID then
                    spellItem[spellID], itemSpell[id] = id, spellID
                elseif not requested[id] then
                    requested[id] = true
                    C_Item.RequestLoadItemDataByID(id)
                end
                if not hidden and fitsWeapon and not (highest and listed) then
                    items[#items + 1] = id
                    listed = true
                end
            end
        end
    end
end

-- The flyout's anchor, pulled back toward the button by `back` units (the slide animation).
-- Per flyout direction: the edge facing the button, the button's edge it attaches to, and the unit step outward.
local DIR = {
    UP = { near = "BOTTOM", far = "TOP", x = 0, y = 1 },
    DOWN = { near = "TOP", far = "BOTTOM", x = 0, y = -1 },
    LEFT = { near = "RIGHT", far = "LEFT", x = -1, y = 0 },
    RIGHT = { near = "LEFT", far = "RIGHT", x = 1, y = 0 },
}

local curDir = "LEFT"   -- the direction in use: the setting, flipped when the screen edge is too close (Layout)

-- The setting, or its opposite when the flyout (`length` long) would not fit between the button and the screen edge.
local OPPOSITE = { UP = "DOWN", DOWN = "UP", LEFT = "RIGHT", RIGHT = "LEFT" }
local function FittingDirection(length)
    local dir = Get("direction")
    local l, r, b, t = main:GetLeft(), main:GetRight(), main:GetBottom(), main:GetTop()
    if not l then return dir end
    local opp = OPPOSITE[dir]
    local room = { LEFT = l, RIGHT = UIParent:GetWidth() - r, DOWN = b, UP = UIParent:GetHeight() - t }
    local need = length + Get("spacing") + bars.Outset(dir)
    local needOpp = length + Get("spacing") + bars.Outset(opp)
    if room[dir] < need and room[opp] >= needOpp then return opp end
    return dir
end

local function PlaceFlyout(back)
    local d, dist = DIR[curDir], Get("spacing") + bars.Outset(curDir) - back
    fly:ClearAllPoints()
    fly:SetPoint(d.near, main, d.far, d.x * dist, d.y * dist)
end

-- Open/close state, animated by the main button's OnUpdate.
-- The flyout holds secure buttons, so this code only animates it out of combat; in combat secure snippets show and hide it.
local progress, target = 0, 0
local readApplied = true      -- read weapon enchants on the next frame (an enchant event, opening, a setting)
local overTime, outTime = 0, 0
local closeAfterCombat = false   -- Close After Use fired in combat; the flyout closes when it ends
local dockClickedAt = -math.huge -- when a flyout item was last clicked (Close After Use answers only those casts)
local dockClickedSpell           -- that item's use spell; the next start of it is the dock's cast
local dockCastGUID               -- the dock's cast in progress; only its success closes, only its failure disarms
local CLICK_WINDOW = 2           -- seconds from a flyout click to its cast starting (latency, a replace-enchant prompt)
local holdClosed = false   -- Close After Use closed it; hover does not reopen until the mouse leaves
local emptiedAt = -math.huge -- when the bags last ran out of everything the dock lists

-- A flyout icon at its slot, pulled back toward the main button by `back` units.
local function PlaceButton(b, back)
    local d, off = DIR[curDir], b.off - back
    b:ClearAllPoints()
    b:SetPoint(d.near, fly, d.near, d.x * off, d.y * off)
end

-- Cascade: each icon fades in and slides one slot outward, `stagger` seconds after the one before.
local function ItemDuration() return math.max(Get("duration"), 0.01) end

local function TotalDuration()
    local d = ItemDuration()
    if Get("animation") ~= "cascade" then return d end
    return d + math.max(shown - 1, 0) * Get("stagger")
end

local function ApplyCascade(e)
    local d, stagger, now = ItemDuration(), Get("stagger"), progress * TotalDuration()
    local step = Get("itemSize") + Get("spacing")
    for i = 1, shown do
        local b = buttons[i]
        local t = e(Saturate((now - (i - 1) * stagger) / d))
        b:SetAlpha(Saturate(t))
        PlaceButton(b, (1 - t) * step)
    end
end

local function ApplyProgress()
    local anim = Get("animation")
    local e = EASINGS[Get("easing")] or EASINGS.out
    if anim == "cascade" then
        fly:SetAlpha(1)
        fly.bg:SetAlpha(Saturate(e(progress)))
        PlaceFlyout(0)
        fly:SetScale(1)
        ApplyCascade(e)
        return
    end
    fly.bg:SetAlpha(1)
    local t = e(progress)
    local fade = anim == "fade" or anim == "fadeslide"
    fly:SetAlpha(fade and Saturate(t) or 1)
    PlaceFlyout((anim == "slide" or anim == "fadeslide") and (1 - t) * SLIDE_DISTANCE or 0)
    fly:SetScale(anim == "grow" and math.max(0.01, GROW_FROM + (1 - GROW_FROM) * t) or 1)
end

-- Puts the flyout at the end of its open or close: fully shown, or hidden.
local function FinishAnimation()
    progress = target
    ApplyProgress()
    if target == 0 then fly:Hide() end
end

-- Out of combat only, since the flyout holds secure buttons; in combat the snippets below (SetupCombatOpen) open it.
local function SetOpen(open)
    if InCombatLockdown() or (open and shown == 0) then return end
    target = open and 1 or 0
    if open then
        fly:Show()
        TrackApplied()   -- now, so an instant open never shows the last glow for a frame
    end
    if Get("animation") == "instant" then FinishAnimation() end
end

-- Poison effects. Particles are tiny frames animated by AnimationGroups (no per-frame Lua).
-- The bubble art is EllesmereUI's circle shape, tinted; standalone, the game's round portrait mask.
local BUBBLES, DROPLETS, SPARKLES = 6, 10, 5
local SPLASH_TIME = 0.5   -- seconds the splash plays
local TIMER_SLACK = 0.05  -- keeps a timer from landing on the edge of the window it ends
local SPARKLE_ART = "Interface\\Cooldown\\star4"
local CIRCLE_ART = EUI.SHAPE_MASKS.circle or "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local fx = { bubbles = {}, droplets = {}, sparkles = {} }

local function Particle(parent, size, art)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    f:SetAlpha(0)
    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints()
    t:SetTexture(art or CIRCLE_ART)
    t:SetBlendMode("ADD")
    f.tex = t
    local ag = f:CreateAnimationGroup()
    f.ag = ag
    f.move = ag:CreateAnimation("Translation")
    f.fadeIn = ag:CreateAnimation("Alpha")
    f.fadeIn:SetFromAlpha(0)
    f.fadeIn:SetToAlpha(1)
    f.fadeOut = ag:CreateAnimation("Alpha")
    f.fadeOut:SetFromAlpha(1)
    f.fadeOut:SetToAlpha(0)
    f.scale = ag:CreateAnimation("Scale")
    return f
end

-- One bubble rise from a random spot along the bottom edge of `anchor` (the dock button unless given).
-- Restock.lua raises them from its buttons too.
local function LaunchBubble(f, anchor)
    anchor = anchor or main
    local w = anchor:GetWidth()
    local life = 1.2 + math.random() * 1.2
    f:ClearAllPoints()
    f:SetPoint("CENTER", anchor, "BOTTOM", (math.random() - 0.5) * w * 0.8, w * 0.2)
    f.move:SetOffset((math.random() - 0.5) * 8, w * (0.6 + math.random() * 0.5))
    f.move:SetDuration(life)
    f.move:SetSmoothing("OUT")
    f.fadeIn:SetDuration(life * 0.25)
    f.fadeOut:SetStartDelay(life * 0.5)
    f.fadeOut:SetDuration(life * 0.5)
    f.scale:SetScaleFrom(0.4, 0.4)
    f.scale:SetScaleTo(1, 1)
    f.scale:SetDuration(life)
    f.ag:Play()
end

-- One sparkle: a star twinkling up and spinning at a random spot around the button.
local function LaunchSparkle(f)
    local w = main:GetWidth()
    local life = 0.6 + math.random() * 0.5
    local angle, dist = math.random() * 2 * math.pi, w * (0.2 + math.random() * 0.4)
    f:ClearAllPoints()
    f:SetPoint("CENTER", main, "CENTER", math.cos(angle) * dist, math.sin(angle) * dist)
    f.move:SetOffset(0, 3)
    f.move:SetDuration(life)
    f.fadeIn:SetDuration(life * 0.3)
    f.fadeOut:SetStartDelay(life * 0.5)
    f.fadeOut:SetDuration(life * 0.5)
    f.scale:SetScaleFrom(0.2, 0.2)
    f.scale:SetScaleTo(1, 1)
    f.scale:SetDuration(life * 0.5)
    f.spin:SetDegrees(math.random() < 0.5 and -90 or 90)
    f.spin:SetDuration(life)
    f.ag:Play()
    f.spinAg:Stop()
    f.spinAg:Play()
end

local hovering = false    -- mouse over the dock, or the flyout open (Tick keeps it current)
local anyPoison = false   -- a poison on either weapon (Tick keeps it current)
local anyStone = false    -- a stone or oil on either weapon (Tick keeps it current)

local function DockShown() return main and main:IsShown() end

-- An effect runs while the dock shows, effects are on, its color is visible, and the hover and applied conditions allow it.
local function EffectOn(colorKey, applied)
    local needHover = Get("bubblesOnHover") or Get("mouseover")
    return DockShown() and Get("fx") and (Get(colorKey).a or 1) > 0 and (hovering or not needHover)
        and (applied or not Get("bubblesOnApplied"))
end

local function BubblesOn() return EffectOn("bubbleColor", anyPoison) end

local function SparklesOn() return EffectOn("sparkleColor", anyStone) end

-- Launches a particle after `delay` if its effect is still on; a particle already waiting is left alone.
-- f.launch and f.isOn are set when the particle is made; f.relaunch is its one timer callback.
local function Schedule(f, delay)
    if f.scheduled then return end
    f.scheduled = true
    if not f.relaunch then
        f.relaunch = function()
            f.scheduled = false
            if f.isOn() and not f.ag:IsPlaying() then f.launch(f) end
        end
    end
    C_Timer.After(delay, f.relaunch)
end

-- Starts each idle particle of a pool after a random pause while its effect is on.
-- Turning effects off or the color invisible stops them at once; the hover and applied conditions let running ones finish.
local function SyncPool(pool, colorKey, isOn)
    local c, on = Get(colorKey), isOn()
    for _, f in ipairs(pool) do
        f.tex:SetVertexColor(c.r, c.g, c.b)
        f.tex:SetAlpha(c.a or 1)
        if on and not f.ag:IsPlaying() then
            Schedule(f, math.random() * (Get("bubblesOnHover") and 0.5 or 2))
        elseif not Get("fx") or (c.a or 1) <= 0 then
            f.ag:Stop()
            if f.spinAg then f.spinAg:Stop() end
        end
    end
end

local function SyncBubbles()
    SyncPool(fx.bubbles, "bubbleColor", BubblesOn)
    SyncPool(fx.sparkles, "sparkleColor", SparklesOn)
end

-- A ring of droplets from `pool` (DROPLETS particles) bursting out of `anchor`, in color `c` at `alpha`.
-- `size` (default 1) scales its reach and droplets; `x`, `y` offset its center. Restock.lua bursts its buttons with its own pool.
local function Burst(pool, anchor, c, alpha, size, x, y)
    size = size or 1
    local reach = anchor:GetWidth() * 0.9 * size
    for i = 1, DROPLETS do
        local f = pool[i]
        local angle = (i / DROPLETS + math.random() * 0.05) * 2 * math.pi
        local dist = reach * (0.7 + math.random() * 0.5)
        f:ClearAllPoints()
        f:SetPoint("CENTER", anchor, "CENTER", x or 0, y or 0)
        f.ag:Stop()
        f.tex:SetVertexColor(c.r, c.g, c.b)
        f.tex:SetAlpha(alpha)
        f.move:SetOffset(math.cos(angle) * dist, math.sin(angle) * dist)
        f.move:SetDuration(0.45)
        f.move:SetSmoothing("OUT")
        f.fadeIn:SetDuration(0.05)
        f.fadeOut:SetStartDelay(0.15)
        f.fadeOut:SetDuration(0.3)
        f.scale:SetScaleFrom(size, size)
        f.scale:SetScaleTo(0.3 * size, 0.3 * size)
        f.scale:SetDuration(0.45)
        f.ag:Play()
    end
end

-- A ring of droplets bursting out of the applied item's flyout icon, else out of an icon of its type (Highest Rank
-- Only lists one rank), else out of the button. It is pinned to the button at the icon's spot, so a flyout closing
-- during the burst (Close After Use, Hide Delay) leaves it where it began.
local function Splash(itemID)
    if not Get("fx") or Get("splashAlpha") <= 0 then return end
    local group, from = GROUP_OF_ITEM[itemID], nil
    if target == 1 then
        for i = 1, shown do
            local b = buttons[i]
            if b.itemID == itemID then
                from = b
                break
            elseif not from and GROUP_OF_ITEM[b.itemID] == group then
                from = b
            end
        end
    end
    local c, alpha = Get(group and group.kind == "stone" and "sparkleColor" or "bubbleColor"), Get("splashAlpha")
    local fx0, fy0
    if from then fx0, fy0 = from:GetCenter() end
    local mx, my = main:GetCenter()
    if fx0 and mx then
        local k = from:GetEffectiveScale() / main:GetEffectiveScale()   -- the Grow animation scales the flyout
        Burst(fx.droplets, main, c, alpha, from:GetWidth() * k / main:GetWidth(), fx0 * k - mx, fy0 * k - my)
    else
        Burst(fx.droplets, main, c, alpha)
    end
end

local function CreateFx()
    fx.layer = CreateFrame("Frame", nil, main)
    fx.layer:SetAllPoints()
    fx.layer:SetFrameLevel(main:GetFrameLevel() + 5)
    for i = 1, BUBBLES do
        local f = Particle(fx.layer, 3 + math.random() * 3)
        f.launch, f.isOn = LaunchBubble, BubblesOn
        f.ag:SetScript("OnFinished", function()
            if BubblesOn() then Schedule(f, math.random() * 1.5) end
        end)
        fx.bubbles[i] = f
    end
    for i = 1, DROPLETS do fx.droplets[i] = Particle(fx.layer, 3 + math.random() * 2) end
    for i = 1, SPARKLES do
        local f = Particle(fx.layer, 8 + math.random() * 5, SPARKLE_ART)
        f.spinAg = f.tex:CreateAnimationGroup()
        f.spin = f.spinAg:CreateAnimation("Rotation")
        f.launch, f.isOn = LaunchSparkle, SparklesOn
        f.ag:SetScript("OnFinished", function()
            if SparklesOn() then Schedule(f, 0.2 + math.random() * 1.2) end
        end)
        fx.sparkles[i] = f
    end
    SyncBubbles()
end

-- Applied enchants: while the flyout is open, the icons of the types on a weapon carry a glow in the icon's shape.
-- The enchant's icon names its type.
local GLOW_OUTSET = 1.12      -- glow art size relative to the icon art
local GLOW_STYLES = { static = "Static", pulse = "Pulse" }
local GLOW_STYLE_ORDER = { "static", "pulse" }
local GLOW_LOW = 0.35                             -- share of the glow's opacity at the bottom of a pulse
-- Standalone: the action bar's quality border, which Blizzard draws at 62 units around a 36 unit button.
local GLOW_FALLBACK, GLOW_FALLBACK_VISIBLE = "Interface\\Buttons\\UI-ActionButton-Border", 36 / 62

-- The secret-value guard: restricted enchant info reads as nothing applied.
local function Readable(v) return not (issecretvalue and issecretvalue(v)) end

-- Built on first use and cleared when one of our items' data arrives.
-- A build that missed some icons is retried on a later miss, at most every ICON_RETRY seconds, so a late icon still gets its kind.
local ICON_RETRY = 30
local iconKind, iconKindPartial, iconKindAt   -- iconKind: item icon -> the types (groups) that use it
local function GroupsOfIcon(icon)
    if not iconKind or (iconKindPartial and iconKind[icon] == nil and GetTime() - iconKindAt >= ICON_RETRY) then
        iconKind, iconKindPartial, iconKindAt = {}, false, GetTime()
        for _, g in ipairs(GROUPS) do
            for i = 1, #g do
                local tex = C_Item.GetItemIconByID(g[i])
                if not tex then
                    iconKindPartial = true
                else
                    local list = iconKind[tex]
                    if not list then
                        list = {}
                        iconKind[tex] = list
                    end
                    if list[#list] ~= g then list[#list + 1] = g end
                end
            end
        end
    end
    return iconKind[icon]
end

-- The kinds an icon stands for, as text, for the debug command.
local function KindsOfIcon(icon)
    local kinds = {}
    for _, g in ipairs(GroupsOfIcon(icon) or {}) do kinds[#kinds + 1] = g.kind end
    return #kinds > 0 and table.concat(kinds, "/") or "nil"
end

local SLOTS = { "MainHand", "OffHand" }

-- C_Item.GetWeaponEnchantInfo is WoW Forever's API (wow-ui-source, forever branch, ItemDocumentation.lua):
-- it returns a list of { hasEnchant, enchantType, timeLeft, charges, enchantID, enchantIconID } per weapon slot.
-- Calls fn(slot, entry) for each enchant entry on both hands, or fn(slot, nil, why) when a hand cannot be read.
-- Returns false when the client has no weapon enchant info at all.
local function EachEnchant(fn)
    if not (C_Item.GetWeaponEnchantInfo and Enum.WeaponSlot) then return false end
    for _, slot in ipairs(SLOTS) do
        local list = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot[slot])
        if not Readable(list) then
            fn(slot, nil, "restricted")
        elseif type(list) == "table" then
            for _, e in ipairs(list) do fn(slot, e) end
        end
    end
    return true
end

local expiryTimer, expiryAt
local EXPIRY_SLACK = 0.2   -- seconds past the soonest expiry for the follow-up read

local appliedGroups = {}   -- type name -> true while something of that type is on a weapon
local appliedMain = {}     -- the same for the main hand alone (Effects Only When Applied: Main Hand Only)

-- Reads which types are on both hands into appliedGroups and per-hand timers into bars.enchants.
-- Restricted slots in combat keep their last known timers so bars keep counting down smoothly.
local function ReadApplied()
    wipe(appliedGroups)
    wipe(appliedMain)
    local now = GetTime()
    local restricted = {}
    local fresh = { MainHand = {}, OffHand = {} }
    local soonest
    EachEnchant(function(slot, e, why)
        if not e then
            if why == "restricted" then restricted[slot] = true end
            return
        end
        if not (Readable(e.hasEnchant) and Readable(e.timeLeft)) then
            restricted[slot] = true
            return
        end
        if e.hasEnchant and type(e.timeLeft) == "number" and e.timeLeft > 0 then
            local sec = e.timeLeft / 1000
            local matchedKind
            if Readable(e.enchantIconID) and e.enchantIconID then
                for _, g in ipairs(GroupsOfIcon(e.enchantIconID) or {}) do
                    appliedGroups[g.name] = true
                    if slot == "MainHand" then appliedMain[g.name] = true end
                    if not matchedKind then matchedKind = g.kind end
                end
            end
            if not matchedKind and Enum.ItemEnchantType and Readable(e.enchantType) then
                if e.enchantType == Enum.ItemEnchantType.Imbue then
                    matchedKind = "poison"
                elseif e.enchantType == Enum.ItemEnchantType.Temporary then
                    matchedKind = "stone"
                end
            end
            if matchedKind then
                local prevMax = bars.maxDur[slot][matchedKind]
                local tier = sec <= 1805 and 1800 or (sec <= 3605 and 3600 or sec)
                local maxDur = (prevMax and sec <= prevMax + 2) and prevMax or tier
                bars.maxDur[slot][matchedKind] = maxDur
                local cur = fresh[slot][matchedKind]
                if not cur or now + sec > cur.expireAt then
                    fresh[slot][matchedKind] = { expireAt = now + sec, maxDur = maxDur }
                end
            end
            soonest = math.min(soonest or e.timeLeft, e.timeLeft)
        end
    end)
    for _, slot in ipairs(SLOTS) do
        if restricted[slot] then
            for kind, info in pairs(bars.enchants[slot]) do
                if info.expireAt <= now then bars.enchants[slot][kind] = nil end
            end
        else
            wipe(bars.enchants[slot])
            for kind, info in pairs(fresh[slot]) do bars.enchants[slot][kind] = info end
            for kind in pairs(bars.maxDur[slot]) do
                if not fresh[slot][kind] then bars.maxDur[slot][kind] = nil end
            end
        end
    end
    local at = soonest and now + soonest / 1000 + EXPIRY_SLACK
    if expiryTimer and at and expiryAt and math.abs(at - expiryAt) < EXPIRY_SLACK then return end
    if expiryTimer then expiryTimer:Cancel() end
    expiryAt = at
    expiryTimer = at and C_Timer.NewTimer(at - now, function()
        expiryTimer = nil
        readApplied = true
    end) or nil
end

-- Joined weapon-status bars on the main button: right = main hand, left = off hand (reversed when barSwapSides is set).
-- Straight welded lines on square shapes, curved/contour art on circular and masked shapes.
do
    local FISHING_POLE = 20
    local LOW_COLOR = { r = 1, g = 0.34, b = 0.34 }
    local TEX_DIR = "Interface\\AddOns\\EllesmerePoisons\\Textures\\bar_"
    local TEX_SCALE = 1.25
    -- Welded contour art per masked shape: radial shapes use Cooldown GPU radial sweep; csquare uses vertical slice.
    local SHAPE_BARS = {
        circle  = { tex = "circle",  radial = true, outer = 66.9, pTop = 0.0028, pBot = 0.4972 },
        csquare = { tex = "csquare", yBot = 0.1914, yTop = 0.8086, outer = 66.2 },
        diamond = { tex = "diamond", radial = true, outer = 68.8, pTop = 0.0325, pBot = 0.4675 },
        hexagon = { tex = "hexagon", radial = true, outer = 75.0, pTop = 0.0970, pBot = 0.4030 },
        shield  = { tex = "shield",  radial = true, outer = 60.6, pTop = 0.1390, pBot = 0.4610 },
    }

    local function HasWeapon(slot)
        local id = GetInventoryItemID("player", slot)
        if not id then return false end
        local _, _, _, equipLoc, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
        if classID ~= Enum.ItemClass.Weapon or subClassID == FISHING_POLE then return false end
        return equipLoc ~= "INVTYPE_RANGED" and equipLoc ~= "INVTYPE_RANGEDRIGHT" and equipLoc ~= "INVTYPE_THROWN"
    end
    bars.HasWeapon = HasWeapon

    local function ShapeBarSpec(isRight)
        local shape = Get("shape")
        if not EUI.SHAPE_MASKS[shape] then return nil end
        if shape == "portrait" then return not isRight and SHAPE_BARS.circle or nil end
        return SHAPE_BARS[shape]
    end

    local function StraightBarWidth(w)
        return Clamp(math.floor(w * 0.095 + 0.5), 3, 5)
    end

    -- Outward protrusion past `main`'s edge on `dir`, so the flyout never covers the joined bar.
    function bars.Outset(dir)
        if not Get("weaponBars") then return 0 end
        local w, shape = Get("size"), Get("shape")
        local mask = EUI.SHAPE_MASKS[shape]
        if dir == "UP" or dir == "DOWN" then
            if shape ~= "circle" or not mask then return 0 end
            if not EUI:IsUnlockModeActive() and not (HasWeapon(16) or HasWeapon(17)) then return 0 end
            local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
            return math.max(0, (SHAPE_BARS.circle.outer / 128) * (w / visible) - w / 2)
        end
        if dir ~= "LEFT" and dir ~= "RIGHT" then return 0 end
        local isRight = dir == "RIGHT"
        -- Default: Right = Main Hand (slot 16), Left = Off Hand (slot 17); reversed when barSwapSides is set.
        if not EUI:IsUnlockModeActive() and not HasWeapon((isRight ~= Get("barSwapSides")) and 16 or 17) then return 0 end
        local spec = ShapeBarSpec(isRight)
        if spec then
            local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
            return math.max(0, (spec.outer / 128) * (w / visible) - w / 2)
        end
        local bw = StraightBarWidth(w)
        if mask then
            local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
            local edge = (shape == "portrait" and 53 or 54) / 128 * (w / visible)
            return math.max(0, edge + bw + 1 - w / 2)
        end
        return bw + 1
    end

    local function MakePulse(target)
        local ag = target:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")
        local a = ag:CreateAnimation("Alpha")
        a:SetFromAlpha(1)
        a:SetToAlpha(0.25)
        a:SetDuration(0.55)
        a:SetSmoothing("IN_OUT")
        return ag
    end

    local function MakeBarSegment(parent, cdLevel)
        local seg = {}
        seg.track = parent:CreateTexture(nil, "BORDER")
        seg.fill = parent:CreateTexture(nil, "ARTWORK")
        for _, tex in ipairs({ seg.track, seg.fill }) do
            tex:SetSnapToPixelGrid(false)
            tex:SetTexelSnappingBias(0)
        end
        seg.pulseAnim = MakePulse(seg.fill)

        local cd = CreateFrame("Cooldown", nil, parent, "CooldownFrameTemplate")
        cd:SetFrameLevel(cdLevel)
        cd:SetDrawBling(false)
        cd:SetDrawEdge(false)
        cd:SetDrawSwipe(true)
        cd:SetHideCountdownNumbers(true)
        cd.noCooldownCount = true
        cd:EnableMouse(false)
        cd:Hide()
        seg.cd = cd
        seg.cdPulseAnim = MakePulse(cd)
        return seg
    end

    -- Physical bar sides: 1 = left, 2 = right; which weapon each side tracks depends on barSwapSides.
    local BAR_SIDES = {
        { isRight = false },
        { isRight = true },
    }

    function bars.Create()
        local f = CreateFrame("Frame", nil, main)
        f:SetAllPoints()
        -- Below main (20) so the icon and its shape border sit cleanly over the inner weld, yet above fly (10).
        local cdLevel = main:GetFrameLevel() - 1
        f:SetFrameLevel(cdLevel - 1)
        f:EnableMouse(false)
        bars.frame = f
        for i, def in ipairs(BAR_SIDES) do
            local side = { isRight = def.isRight, segs = {} }
            side.bg = f:CreateTexture(nil, "BACKGROUND")
            side.bg:SetSnapToPixelGrid(false)
            side.bg:SetTexelSnappingBias(0)
            side.outlineBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
            side.outlineBox:SetFrameLevel(cdLevel)
            side.outlineBox:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            side.outlineBox:EnableMouse(false)
            side.outlineBox:Hide()
            side.seam = f:CreateTexture(nil, "OVERLAY")
            side.seam:SetSnapToPixelGrid(false)
            side.seam:SetTexelSnappingBias(0)
            side.seam:Hide()
            side.segs[1] = MakeBarSegment(f, cdLevel)
            side.segs[2] = MakeBarSegment(f, cdLevel)
            bars.sides[i] = side
        end
    end

    local function HideSeg(seg)
        seg.pulseAnim:Stop()
        seg.cdPulseAnim:Stop()
        seg.track:Hide()
        seg.fill:Hide()
        seg.cd:Clear()
        seg.cd:Hide()
    end

    local function HideSide(side)
        side.bg:Hide()
        side.outlineBox:Hide()
        side.seam:Hide()
        HideSeg(side.segs[1])
        HideSeg(side.segs[2])
    end

    -- Radial GPU sweep segment for circle, diamond, hexagon, shield (true circular progress, no horizontal cut).
    local function PaintRadialSegment(seg, kind, info, now, solid, lowSec, bgC, texPath, texW, isRight, pStart, pEnd)
        local left = info and (info.expireAt - now) or 0
        local active = left > 0
        local low = active and lowSec > 0 and left <= lowSec
        local frac = active and (solid and 1 or Clamp(left / (info.maxDur or 1800), 0.04, 1)) or 0
        local c = low and LOW_COLOR or Get(kind == "stone" and "barStoneColor" or "barPoisonColor")
        local bgAlpha = bgC.a or 1

        if bgAlpha > 0 then
            seg.track:SetTexture(texPath, nil, nil, "TRILINEAR")
            seg.track:SetVertexColor(bgC.r, bgC.g, bgC.b, bgAlpha)
            seg.track:SetTexCoord(0, 1, 0, 1)
            seg.track:ClearAllPoints()
            seg.track:SetPoint("CENTER", main, "CENTER")
            seg.track:SetSize(texW, texW)
            seg.track:Show()
        else
            seg.track:Hide()
        end

        if active and frac >= 1 then
            -- Full / Solid: plain texture avoids any Cooldown end-cap boundary.
            seg.cdPulseAnim:Stop()
            seg.cd:Clear()
            seg.cd:Hide()
            seg.fill:SetTexture(texPath, nil, nil, "TRILINEAR")
            seg.fill:SetVertexColor(c.r, c.g, c.b, 1)
            seg.fill:SetTexCoord(0, 1, 0, 1)
            seg.fill:ClearAllPoints()
            seg.fill:SetPoint("CENTER", main, "CENTER")
            seg.fill:SetSize(texW, texW)
            seg.fill:Show()
            if low then
                if not seg.pulseAnim:IsPlaying() then seg.pulseAnim:Play() end
            else
                seg.pulseAnim:Stop()
                seg.fill:SetAlpha(1)
            end
        elseif active then
            -- Draining: true radial sweep draining downward toward 6 o'clock on both left and right sides.
            seg.pulseAnim:Stop()
            seg.fill:Hide()
            local cd = seg.cd
            if seg.cdTex ~= texPath then
                seg.cdTex = texPath
                cd:SetSwipeTexture(texPath)
            end
            cd:ClearAllPoints()
            cd:SetPoint("CENTER", main, "CENTER")
            cd:SetSize(texW, texW)
            cd:SetReverse(not isRight)
            cd:SetSwipeColor(c.r, c.g, c.b, 1)
            local pct
            if isRight then
                pct = Clamp(pStart + (1 - frac) * (pEnd - pStart), 0.001, 0.998)
            else
                pct = Clamp((1 - pEnd) + frac * (pEnd - pStart), 0.001, 0.998)
            end
            cd:Show()
            cd:Pause()
            cd:SetCooldown(now - 100 * pct, 100)
            if low then
                if not seg.cdPulseAnim:IsPlaying() then seg.cdPulseAnim:Play() end
            else
                seg.cdPulseAnim:Stop()
                cd:SetAlpha(1)
            end
        else
            seg.pulseAnim:Stop()
            seg.cdPulseAnim:Stop()
            seg.fill:Hide()
            seg.cd:Clear()
            seg.cd:Hide()
        end
        return active
    end

    -- Vertical segment for straight bars (none, cropped, square, portrait-right) and csquare.
    local function PaintVerticalSegment(seg, kind, info, now, solid, lowSec, bgC, isShaped, texPath, u1, u2, x1, x2, y1, y2, texW, f1, f2)
        seg.cdPulseAnim:Stop()
        seg.cd:Clear()
        seg.cd:Hide()
        local left = info and (info.expireAt - now) or 0
        local active = left > 0
        local low = active and lowSec > 0 and left <= lowSec
        local frac = active and (solid and 1 or Clamp(left / (info.maxDur or 1800), 0.06, 1)) or 0
        local c = low and LOW_COLOR or Get(kind == "stone" and "barStoneColor" or "barPoisonColor")
        local bgAlpha = bgC.a or 1

        if isShaped then
            if bgAlpha > 0 then
                seg.track:SetTexture(texPath, nil, nil, "TRILINEAR")
                seg.track:SetVertexColor(bgC.r, bgC.g, bgC.b, bgAlpha)
                seg.track:ClearAllPoints()
                seg.track:SetPoint("BOTTOMLEFT", main, "CENTER", -texW / 2, -texW / 2 + f1 * texW)
                seg.track:SetPoint("TOPRIGHT", main, "CENTER", texW / 2, -texW / 2 + f2 * texW)
                seg.track:SetTexCoord(u1, u2, 1 - f2, 1 - f1)
                seg.track:Show()
            else
                seg.track:Hide()
            end
            if active then
                local fTop = f1 + (f2 - f1) * frac
                seg.fill:SetTexture(texPath, nil, nil, "TRILINEAR")
                seg.fill:SetVertexColor(c.r, c.g, c.b, 1)
                seg.fill:ClearAllPoints()
                seg.fill:SetPoint("BOTTOMLEFT", main, "CENTER", -texW / 2, -texW / 2 + f1 * texW)
                seg.fill:SetPoint("TOPRIGHT", main, "CENTER", texW / 2, -texW / 2 + fTop * texW)
                seg.fill:SetTexCoord(u1, u2, 1 - fTop, 1 - f1)
                seg.fill:Show()
            else
                seg.fill:Hide()
            end
        else
            if bgAlpha > 0 then
                seg.track:SetColorTexture(bgC.r, bgC.g, bgC.b, bgAlpha)
                seg.track:SetVertexColor(1, 1, 1, 1)
                seg.track:SetTexCoord(0, 1, 0, 1)
                seg.track:ClearAllPoints()
                seg.track:SetPoint("BOTTOMLEFT", main, "CENTER", x1, y1)
                seg.track:SetPoint("TOPRIGHT", main, "CENTER", x2, y2)
                seg.track:Show()
            else
                seg.track:Hide()
            end
            if active then
                local fillTop = y1 + math.max(2, (y2 - y1) * frac)
                seg.fill:SetColorTexture(1, 1, 1, 1)
                seg.fill:SetVertexColor(c.r, c.g, c.b, 1)
                seg.fill:SetTexCoord(0, 1, 0, 1)
                seg.fill:ClearAllPoints()
                seg.fill:SetPoint("BOTTOMLEFT", main, "CENTER", x1, y1)
                seg.fill:SetPoint("TOPRIGHT", main, "CENTER", x2, math.min(y2, fillTop))
                seg.fill:Show()
            else
                seg.fill:Hide()
            end
        end

        if low then
            if not seg.pulseAnim:IsPlaying() then seg.pulseAnim:Play() end
        else
            seg.pulseAnim:Stop()
            seg.fill:SetAlpha(1)
        end
        return active
    end

    function bars.Update()
        if not bars.frame then return end
        if not Get("weaponBars") or not main:IsShown() then
            bars.frame:Hide()
            bars.anyActive = false
            for i = 1, 2 do HideSide(bars.sides[i]) end
            return
        end
        bars.frame:Show()
        local unlock = EUI:IsUnlockModeActive()
        local realMH, realOH = HasWeapon(16), HasWeapon(17)
        bars.lastMH, bars.lastOH = realMH, realOH
        local hasMH, hasOH = unlock or realMH, unlock or realOH
        local solid = Get("barStyle") == "solid"
        local lowSec = Get("barLowMinutes") * 60
        local bgC, outC = Get("barBgColor"), Get("barOutlineColor")
        local outAlpha = outC.a or 1
        local w, shape = main:GetWidth(), Get("shape")
        if not w or w <= 0 then w = Get("size") end
        local mask = EUI.SHAPE_MASKS[shape]
        local now = GetTime()
        local swap = Get("barSwapSides")
        local anyActive = false

        for i = 1, 2 do
            local side = bars.sides[i]
            local isRight = side.isRight
            local slot = (isRight ~= swap) and "MainHand" or "OffHand"
            local showSide = slot == "MainHand" and hasMH or (slot == "OffHand" and hasOH)
            if not showSide then
                HideSide(side)
            else
                local spec = ShapeBarSpec(isRight)
                local ench = bars.enchants[slot]
                -- Per-hand split: only split a side into 2 when BOTH a poison and a stone/oil are on that weapon.
                local hasP, hasS = ench.poison ~= nil, ench.stone ~= nil
                local split = hasP and hasS
                local singleKind = (hasS and not hasP) and "stone" or "poison"

                if spec and spec.radial then
                    side.outlineBox:Hide()
                    local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
                    local texW = (w / visible) * TEX_SCALE
                    local u1, u2 = isRight and 1 or 0, isRight and 0 or 1
                    local sideKey = isRight and "r" or "l"
                    if outAlpha > 0 then
                        side.bg:SetTexture(TEX_DIR .. spec.tex .. "_bg.png", nil, nil, "TRILINEAR")
                        side.bg:SetVertexColor(outC.r, outC.g, outC.b, outAlpha)
                        side.bg:SetTexCoord(u1, u2, 0, 1)
                        side.bg:ClearAllPoints()
                        side.bg:SetPoint("CENTER", main, "CENTER")
                        side.bg:SetSize(texW, texW)
                        side.bg:Show()
                    else
                        side.bg:Hide()
                    end
                    if split then
                        local topTex = TEX_DIR .. spec.tex .. "_fill_t" .. sideKey .. ".png"
                        local botTex = TEX_DIR .. spec.tex .. "_fill_b" .. sideKey .. ".png"
                        if PaintRadialSegment(side.segs[1], "stone", ench.stone, now, solid, lowSec, bgC,
                            botTex, texW, isRight, 0.25, spec.pBot) then anyActive = true end
                        if PaintRadialSegment(side.segs[2], "poison", ench.poison, now, solid, lowSec, bgC,
                            topTex, texW, isRight, spec.pTop, 0.25) then anyActive = true end
                        if outAlpha > 0 then
                            side.seam:SetTexture(TEX_DIR .. spec.tex .. "_seam.png", nil, nil, "TRILINEAR")
                            side.seam:SetVertexColor(outC.r, outC.g, outC.b, outAlpha)
                            side.seam:SetTexCoord(u1, u2, 0, 1)
                            side.seam:ClearAllPoints()
                            side.seam:SetPoint("CENTER", main, "CENTER")
                            side.seam:SetSize(texW, texW)
                            side.seam:Show()
                        else
                            side.seam:Hide()
                        end
                    else
                        side.seam:Hide()
                        local fullTex = TEX_DIR .. spec.tex .. "_fill_" .. sideKey .. ".png"
                        if PaintRadialSegment(side.segs[1], singleKind, ench[singleKind], now, solid, lowSec, bgC,
                            fullTex, texW, isRight, spec.pTop, spec.pBot) then anyActive = true end
                        HideSeg(side.segs[2])
                    end
                elseif spec then
                    side.outlineBox:Hide()
                    local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
                    local texW = (w / visible) * TEX_SCALE
                    local u1, u2 = isRight and 1 or 0, isRight and 0 or 1
                    local fillTex = TEX_DIR .. spec.tex .. "_fill.png"
                    if outAlpha > 0 then
                        side.bg:SetTexture(TEX_DIR .. spec.tex .. "_bg.png", nil, nil, "TRILINEAR")
                        side.bg:SetVertexColor(outC.r, outC.g, outC.b, outAlpha)
                        side.bg:SetTexCoord(u1, u2, 0, 1)
                        side.bg:ClearAllPoints()
                        side.bg:SetPoint("CENTER", main, "CENTER")
                        side.bg:SetSize(texW, texW)
                        side.bg:Show()
                    else
                        side.bg:Hide()
                    end
                    if split then
                        local yMid = (spec.yBot + spec.yTop) / 2
                        local halfSeam = math.max(0.55, texW * 0.0075) / texW
                        if PaintVerticalSegment(side.segs[1], "stone", ench.stone, now, solid, lowSec, bgC, true, fillTex, u1, u2,
                            0, 0, 0, 0, texW, spec.yBot, yMid - halfSeam) then anyActive = true end
                        if PaintVerticalSegment(side.segs[2], "poison", ench.poison, now, solid, lowSec, bgC, true, fillTex, u1, u2,
                            0, 0, 0, 0, texW, yMid + halfSeam, spec.yTop) then anyActive = true end
                        if outAlpha > 0 then
                            local f1, f2 = yMid - halfSeam, yMid + halfSeam
                            side.seam:SetTexture(fillTex, nil, nil, "TRILINEAR")
                            side.seam:SetVertexColor(outC.r, outC.g, outC.b, outAlpha)
                            side.seam:ClearAllPoints()
                            side.seam:SetPoint("BOTTOMLEFT", main, "CENTER", -texW / 2, -texW / 2 + f1 * texW)
                            side.seam:SetPoint("TOPRIGHT", main, "CENTER", texW / 2, -texW / 2 + f2 * texW)
                            side.seam:SetTexCoord(u1, u2, 1 - f2, 1 - f1)
                            side.seam:Show()
                        else
                            side.seam:Hide()
                        end
                    else
                        side.seam:Hide()
                        if PaintVerticalSegment(side.segs[1], singleKind, ench[singleKind], now, solid, lowSec, bgC, true, fillTex, u1, u2,
                            0, 0, 0, 0, texW, spec.yBot, spec.yTop) then anyActive = true end
                        HideSeg(side.segs[2])
                    end
                else
                    side.bg:Hide()
                    local bw = StraightBarWidth(w)
                    local edge, yHalf
                    if mask then
                        local visible = (128 - 2 * (EUI.SHAPE_INSETS[shape] or 17)) / 128
                        local iconW = w / visible
                        edge = (shape == "portrait" and 53 or 54) / 128 * iconW
                        yHalf = edge
                    else
                        edge = w / 2
                        yHalf = w / 2
                    end
                    local x1 = isRight and edge or -(edge + bw)
                    local x2 = isRight and (edge + bw) or -edge
                    if outAlpha > 0 then
                        side.outlineBox:ClearAllPoints()
                        side.outlineBox:SetPoint("BOTTOMLEFT", main, "CENTER", x1 - 1, -yHalf)
                        side.outlineBox:SetPoint("TOPRIGHT", main, "CENTER", x2 + 1, yHalf)
                        side.outlineBox:SetBackdropBorderColor(outC.r, outC.g, outC.b, outAlpha)
                        side.outlineBox:Show()
                    else
                        side.outlineBox:Hide()
                    end
                    local yBot, yTop = -yHalf + 1, yHalf - 1
                    if split then
                        if PaintVerticalSegment(side.segs[1], "stone", ench.stone, now, solid, lowSec, bgC, false, nil, 0, 1,
                            x1, x2, yBot, -0.5) then anyActive = true end
                        if PaintVerticalSegment(side.segs[2], "poison", ench.poison, now, solid, lowSec, bgC, false, nil, 0, 1,
                            x1, x2, 0.5, yTop) then anyActive = true end
                        if outAlpha > 0 then
                            side.seam:SetColorTexture(outC.r, outC.g, outC.b, outAlpha)
                            side.seam:SetVertexColor(1, 1, 1, 1)
                            side.seam:SetTexCoord(0, 1, 0, 1)
                            side.seam:ClearAllPoints()
                            side.seam:SetPoint("BOTTOMLEFT", main, "CENTER", x1, -0.5)
                            side.seam:SetPoint("TOPRIGHT", main, "CENTER", x2, 0.5)
                            side.seam:Show()
                        else
                            side.seam:Hide()
                        end
                    else
                        side.seam:Hide()
                        if PaintVerticalSegment(side.segs[1], singleKind, ench[singleKind], now, solid, lowSec, bgC, false, nil, 0, 1,
                            x1, x2, yBot, yTop) then anyActive = true end
                        HideSeg(side.segs[2])
                    end
                end
            end
        end
        bars.anyActive = anyActive
    end
end

-- Its own glow rather than EllesmereUI.Glows, which is not part of EllesmereUI's plugin API.
local function UpdateApplied()
    local shape = Get("shape")
    local artKey = EUI.SHAPE_BORDERS[shape] and shape or "square"
    local art = EUI.SHAPE_BORDERS[artKey]
    local visible = (128 - 2 * (EUI.SHAPE_INSETS[artKey] or 17)) / 128
    if not art then art, visible = GLOW_FALLBACK, GLOW_FALLBACK_VISIBLE end   -- standalone: no eUI shape art
    for i = 1, shown do
        local b = buttons[i]
        -- ponytail: by type, so every listed rank of the applied type glows, and types sharing an icon glow together.
        -- The enchant ID per item would tell ranks and look-alike types apart.
        local group = GROUP_OF_ITEM[b.itemID]
        local on = Get("applied") and group and appliedGroups[group.name] or false
        if on then
            local w = b:GetWidth() / visible * GLOW_OUTSET
            local c, style = Get("glowColor"), Get("glowStyle")
            local period = style ~= "static" and Get("glowSpeed") or nil
            b.glow:SetTexture(art)
            b.glow:SetSize(w, w)
            b.glow:SetVertexColor(c.r, c.g, c.b)
            b.glow:SetAlpha(c.a or 1)
            b.glow:Show()
            if period then
                -- Our own key, not the animation getters: those return rounded floats and would restart it every read.
                local key = period .. ":" .. (c.a or 1)
                if b.glowKey ~= key then
                    b.glowKey = key
                    b.glowAnim:Stop()
                    b.glowPulse:SetFromAlpha(c.a or 1)
                    b.glowPulse:SetToAlpha((c.a or 1) * GLOW_LOW)
                    b.glowPulse:SetDuration(period)
                end
                if not b.glowAnim:IsPlaying() then b.glowAnim:Play() end
            else
                b.glowAnim:Stop()
            end
        else
            b.glowAnim:Stop()
            b.glow:Hide()
        end
    end
end

-- Over the button or the flyout; while it is open, anywhere in the box spanning both counts.
-- Crossing the spacing, even beside a narrower button, then never starts the hide delay.
local BRIDGE_SLACK = 2   -- extra units past the spacing, for the edge pixels
local function OverDock()
    if not fly:IsShown() then return main:IsMouseOver() end
    if main:IsMouseOver() or fly:IsMouseOver() then return true end
    local ms, fs = main:GetEffectiveScale(), fly:GetEffectiveScale()
    local ml, mr, mb, mt = main:GetLeft(), main:GetRight(), main:GetBottom(), main:GetTop()
    local fl, fr, fb, ft = fly:GetLeft(), fly:GetRight(), fly:GetBottom(), fly:GetTop()
    if not (ml and fl) then return false end
    local slack = BRIDGE_SLACK * ms
    local x, y = GetCursorPosition()
    return x >= math.min(ml * ms, fl * fs) - slack and x <= math.max(mr * ms, fr * fs) + slack
        and y >= math.min(mb * ms, fb * fs) - slack and y <= math.max(mt * ms, ft * fs) + slack
end

local ALPHA_EPSILON = 0.002   -- GetAlpha returns a rounded value
local MOUSEOVER_FADE = 0.2   -- seconds for the mouseover-only button to fade in or out

-- Returns false when nothing reads the result right now.
TrackApplied = function()
    if not (fly:IsShown() or Get("weaponBars") or (Get("fx") and Get("bubblesOnApplied"))) then return false end
    ReadApplied()
    if fly:IsShown() then UpdateApplied() end
    bars.Update()
    local poison, stone = false, false
    for name in pairs(Get("appliedHand") == "main" and appliedMain or appliedGroups) do
        if GROUP_BY_NAME[name].kind == "poison" then poison = true else stone = true end
    end
    if poison ~= anyPoison or stone ~= anyStone then
        anyPoison, anyStone = poison, stone
        SyncBubbles()
    end
    return true
end

-- ponytail: polls every frame (a few table lookups and two IsMouseOver calls).
-- Drive it from OnEnter/OnLeave and only run while animating if this ever shows up in a profile.
local function Tick(_, elapsed)
    if readApplied then
        readApplied = false
        bars.tick = 0
        TrackApplied()
    elseif bars.anyActive and Get("weaponBars") then
        bars.tick = bars.tick + elapsed
        if bars.tick >= 1 then
            bars.tick = 0
            bars.Update()
        end
    end
    local over = OverDock()
    -- Alpha is not protected, so the mouseover fade keeps working in combat.
    local want = (not Get("mouseover") or over or progress > 0 or EUI:IsUnlockModeActive()) and Get("opacity") or 0
    local alpha = main:GetAlpha()
    if math.abs(alpha - want) > ALPHA_EPSILON then
        local step = elapsed / MOUSEOVER_FADE
        main:SetAlpha(want > alpha and math.min(want, alpha + step) or math.max(want, alpha - step))
    end
    local nowHovering = over or progress > 0
    if nowHovering ~= hovering then
        hovering = nowHovering
        if Get("bubblesOnHover") or Get("mouseover") then SyncBubbles() end
    end
    if InCombatLockdown() then return end
    if over then
        overTime, outTime = overTime + elapsed, 0
    else
        overTime, outTime, holdClosed = 0, outTime + elapsed, false
    end
    local hover = Get("openMode") == "hover"
    if target == 0 and hover and not holdClosed and (main:IsMouseOver() or (progress > 0 and over))
        and overTime >= Get("openDelay")
        and not EUI:IsUnlockModeActive() then
        SetOpen(true)
    elseif target == 1 and outTime >= Get("closeDelay") and (hover or Get("clickClose") == "auto") then
        SetOpen(false)
    end
    if progress ~= target then
        local step = elapsed / TotalDuration()
        progress = target > progress and math.min(target, progress + step) or math.max(target, progress - step)
        if progress == target then FinishAnimation() else ApplyProgress() end
    end
end

-- Custom accepts a file ID, an icon name ("Ability_Rogue_Sprint") or a full texture path.
local function MainIconTexture()
    local mode = Get("mainIcon")
    if mode == "last" and db and db.lastIcon then
        return db.lastIcon
    elseif mode == "custom" then
        local v = strtrim(Get("customIcon") or "")
        if v ~= "" then return tonumber(v) or (v:find("[\\/]") and v or ICON_PATH .. v) end
    end
    return MAIN_ICON_FILES[mode] or MAIN_ICON_FILES.brew
end

local function MakeButton(i)
    local b = CreateFrame("Button", nil, fly, "SecureActionButtonTemplate")
    -- Add-on clicks count as key presses: they act on down or up per ActionButtonUseKeyDown, so take both.
    b:RegisterForClicks("AnyUp", "AnyDown")
    -- The secure item action aims at target-slotN only when the item asks for a weapon to coat.
    b:SetAttribute("*type1", "item")
    b:SetAttribute("*type2", "item")
    b:SetAttribute("*target-slot1", 16)
    b:SetAttribute("*target-slot2", 17)
    Decorate(b)
    b.glow = b:CreateTexture(nil, "OVERLAY", nil, 7)
    b.glow:SetPoint("CENTER")
    b.glow:SetBlendMode("ADD")
    b.glow:Hide()
    b.glowAnim = b.glow:CreateAnimationGroup()
    b.glowAnim:SetLooping("BOUNCE")
    b.glowPulse = b.glowAnim:CreateAnimation("Alpha")
    b.glowPulse:SetSmoothing("IN_OUT")
    b.count = b.edge:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b:SetScript("OnEnter", function(self)
        local mode = Get("tooltip")
        if mode == "off" then return end
        GameTooltip:SetOwner(self, (curDir == "LEFT" or curDir == "RIGHT") and "ANCHOR_TOP" or "ANCHOR_RIGHT")
        if mode == "name" then
            local name, _, quality = C_Item.GetItemInfo(self.itemID)
            local r, g, bl = C_Item.GetItemQualityColor(quality or 1)
            if name then GameTooltip:SetText(name, r, g, bl) else GameTooltip:SetItemByID(self.itemID) end
        else
            GameTooltip:SetItemByID(self.itemID)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("PostClick", function(_, button)
        if button == "LeftButton" or button == "RightButton" then
            dockClickedAt, dockClickedSpell = GetTime(), itemSpell[b.itemID]
        end
    end)
    buttons[i] = b
    return b
end

-- An item's use spell finished: splash in its kind's color, and it becomes Last Applied.
-- Close After Use: shut the flyout and keep hover from reopening it until the mouse leaves.
local function CloseAfterUse()
    if target ~= 1 then return end
    SetOpen(false)
    holdClosed = true
end

local function OnApplied(itemID, castGUID)
    local icon = C_Item.GetItemIconByID(itemID)
    if icon then db.lastIcon = icon end
    if Get("mainIcon") == "last" and icon then main.icon:SetTexture(icon) end
    Splash(itemID)
    if Get("closeOnUse") and target == 1 and castGUID and castGUID == dockCastGUID then
        dockCastGUID = nil
        if InCombatLockdown() then closeAfterCombat = true else CloseAfterUse() end
    end
end

-- Whether the dock shows with `n` items listed.
-- With Hide When None in Bags, it stays up for one splash after the last stack is used.
local function DockVisible(n)
    local landing = n == 0 and GetTime() - emptiedAt < SPLASH_TIME
    local carried = next(ownedGroup) ~= nil   -- every listed item is carried, so this covers n > 0 too
    return Get("enabled") and (EUI:IsUnlockModeActive() or carried or not Get("hideEmpty") or landing)
end

-- The main button's look, and while it may change (out of combat, or nothing protected yet) its size and visibility.
local notifiedSize   -- the button size Unlock Mode was last told about

local function ApplyMain(n)
    main.icon:SetTexture(MainIconTexture())
    if InCombatLockdown() and main:IsProtected() then
        ApplyShape(main)
        bars.Update()
        return
    end
    main:SetSize(Get("size"), Get("size"))
    if notifiedSize ~= Get("size") and EUI.NotifyElementResized and not InCombatLockdown() then
        notifiedSize = Get("size")
        EUI.NotifyElementResized(ADDON)
    end
    ApplyShape(main)
    local wasShown = main:IsShown()
    main:SetShown(DockVisible(n))
    if not main:IsShown() then hovering = false end
    bars.Update()
    if main:IsShown() == wasShown then return end
    SyncBubbles()
    if main:IsShown() then readApplied = true end
end

local inLayout = false   -- Layout is running; a position re-apply it triggers does not start another

-- Secure buttons can only be changed out of combat; a change in combat waits for it to end.
local function LayoutBody()
    if not main then return end
    if InCombatLockdown() then
        pending = true
        ApplyMain(#items)
        return
    end
    pending = false
    local n, shownBefore = #items, shown
    ApplyMain(n)
    -- An empty or hidden dock drops any open or closing flyout, so nothing resumes half-faded later.
    if (n == 0 or not main:IsShown()) and (target ~= 0 or progress ~= 0) then
        target, progress = 0, 0
        fly:Hide()
    end
    local size, gap = Get("itemSize"), Get("spacing")
    local long = math.max(n, 1) * (size + gap) - gap
    curDir = FittingDirection(long)
    PlaceFlyout(0)
    if curDir == "UP" or curDir == "DOWN" then fly:SetSize(size, long) else fly:SetSize(long, size) end
    for i = 1, n do
        local b = buttons[i] or MakeButton(i)
        local id = items[i]
        b.itemID = id
        b:SetSize(size, size)
        ApplyShape(b)
        b.off = (i - 1) * (size + gap)
        b:SetAlpha(1)
        PlaceButton(b, 0)
        b.icon:SetTexture(C_Item.GetItemIconByID(id))
        -- ponytail: in combat a used-up stack keeps its button until combat ends, since secure buttons are locked then.
        -- The next rank waits until then.
        b:SetAttribute("item", "item:" .. id)
        b:Show()
    end
    for i = n + 1, #buttons do buttons[i]:Hide() end
    shown = n
    StyleCounts()
    if progress ~= target and n ~= shownBefore then FinishAnimation() end
    fly.bg:SetShown(Get("background"))
    if fly:IsShown() then UpdateApplied() end
end

local function Layout()
    inLayout = true
    LayoutBody()
    inLayout = false
end

local previous = {}

-- Recollects the list; a full Layout only when it changed (or one is owed, or forced), else just the counts.
local function Refresh(force)
    wipe(previous)
    for i, id in ipairs(items) do previous[i] = id end
    Collect()
    -- Settings and editor changes pass force, so only a bag change counts as running out.
    if not force and #previous > 0 and #items == 0 then
        emptiedAt = GetTime()
        if Get("hideEmpty") then C_Timer.After(SPLASH_TIME + TIMER_SLACK, Layout) end
    end
    local same = #previous == #items
    for i = 1, #items do
        if previous[i] ~= items[i] then same = false end
    end
    if InCombatLockdown() then
        if force or not same then Layout() end
        StyleCounts(true)
    elseif force or not same or pending then
        Layout()
    else
        StyleCounts(true)
    end
end

local positionPending = false

local function SavedPoint()
    if InCombatLockdown() and main:IsProtected() then
        positionPending = true
        return
    end
    positionPending = false
    local p = Get("position")
    main:ClearAllPoints()
    if type(p) == "table" and p.point then
        main:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
    else
        main:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
    end
end

-- In combat the add-on's code may not show the flyout, since it holds secure buttons, so the button carries
-- restricted snippets that do: a click toggles it, and in Hover mode hovering opens it. The game's secure auto-hide
-- closes it once the mouse has left both for the Hide Delay, unless a clicked flyout is set to stay open.
-- It opens instantly, with the list as combat found it. Out of combat the snippets do nothing and the animated
-- code above runs. Attributes are set out of combat (ArmCombatOpen), as protected frames require.
local EndDrag   -- Shift-drag's end, defined with ShiftDrag below
local AUTOHIDE_MIN = 0.25   -- seconds; the gap between the button and the flyout is outside both, so never 0

local COMBAT_OPEN = [[
    local fly = self:GetFrameRef("fly")
    if fly:IsShown() or (self:GetAttribute("count") or 0) == 0 then return end
    fly:Show()
    local ttl = self:GetAttribute("autoHide")
    if ttl then
        fly:RegisterAutoHide(ttl)
        fly:AddToAutoHide(self)
    end
]]

local function SetupCombatOpen()
    SecureHandlerSetFrameRef(main, "fly", fly)
    SecureHandlerWrapScript(main, "OnClick", main, [[
        if not self:GetAttribute("combat") or button ~= "LeftButton" then return end
        local fly = self:GetFrameRef("fly")
        if fly:IsShown() then
            if self:GetAttribute("hoverOpen") then return end   -- hovering keeps it open, as out of combat
            fly:UnregisterAutoHide()
            fly:Hide()
            return
        end
    ]] .. COMBAT_OPEN)
    SecureHandlerWrapScript(main, "OnEnter", main, [[
        if not self:GetAttribute("combat") or not self:GetAttribute("hoverOpen") then return end
    ]] .. COMBAT_OPEN)
    -- The open state follows the snippets in combat, so the mouseover fade, Close After Use and the end of combat
    -- see what is on screen. Out of combat SetOpen sets it and animates. Whatever opened it, the glow rereads the
    -- weapons on the next frame.
    fly:HookScript("OnShow", function()
        readApplied = true
        if InCombatLockdown() then progress, target = 1, 1 end
    end)
    -- Its own Hide only, not its parent hiding with it.
    fly:HookScript("OnHide", function()
        if not fly:IsShown() then progress, target = 0, 0 end
    end)
end

local function AutoHideDelay()
    if Get("openMode") == "click" and Get("clickClose") == "stay" then return nil end
    return math.max(Get("closeDelay"), AUTOHIDE_MIN)
end

-- Just before combat locks the dock: hands the snippets what they need, and leaves the flyout fully open or hidden
-- with its open look, since nothing may animate it once the fight starts.
local function ArmCombatOpen()
    local delay = AutoHideDelay()
    main:SetAttribute("combat", true)
    main:SetAttribute("count", shown)
    main:SetAttribute("hoverOpen", Get("openMode") == "hover")
    main:SetAttribute("autoHide", delay)
    EndDrag()   -- a move that is ending would re-lay the dock after the auto-hide below took its rect
    progress = 1
    ApplyProgress()
    -- The secure auto-hide tracks just the button and the open flyout, and only counts down once the cursor has
    -- been inside them, so an open flyout the cursor is not over closes now.
    local over = main:IsMouseOver() or fly:IsMouseOver()
    if target == 1 and delay and not over then target = 0 end
    -- Hover mode with the cursor already resting on the button: no OnEnter is coming, so it opens now.
    if target == 0 and Get("openMode") == "hover" and shown > 0 and not holdClosed and main:IsVisible()
        and main:IsMouseOver() then
        target = 1
    end
    local open = target == 1
    if open then
        fly:Show()
        if delay then
            RegisterAutoHide(fly, delay)
            AddToAutoHide(fly, main)
        end
    else
        fly:Hide()
        progress = 0   -- a flyout already hidden fires no OnHide
    end
end

-- Combat over: the hooks kept the open state in step, so the add-on's code just takes the flyout back.
local function DisarmCombatOpen()
    main:SetAttribute("combat", false)
    UnregisterAutoHide(fly)
    if target == 0 then ApplyProgress() end   -- back to the closed look the next opening animates from
end

local function CreateDock()
    main = CreateFrame("Button", "EllesmerePoisonsButton", UIParent, "SecureHandlerBaseTemplate")
    main:SetFrameStrata("MEDIUM")
    main:SetClampedToScreen(true)
    Decorate(main)

    -- The flyout (and the icons it creates later, one level above it) stays under the main button.
    -- Icons sliding out of it then pass behind the button.
    main:SetFrameLevel(20)
    fly = CreateFrame("Frame", nil, main, "SecureFrameTemplate")
    fly:SetFrameLevel(10)
    fly:Hide()
    fly.bg = CreateFrame("Frame", nil, fly)
    fly.bg:SetAllPoints()
    fly.bg:SetFrameLevel(fly:GetFrameLevel())
    fly.bg.plain = fly.bg:CreateTexture(nil, "BACKGROUND")
    fly.bg.plain:SetAllPoints()
    fly.bg.plain:SetColorTexture(0.05, 0.05, 0.05, 0.85)
    if skin then
        skin.Panel(fly.bg)
        fly.bg.plain:Hide()
    end

    main:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    main:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            ns.OpenSettings(nil, "Dock")
        elseif Get("openMode") == "click" and not EUI:IsUnlockModeActive() then
            SetOpen(target == 0)
        end
    end)
    main:SetScript("OnUpdate", Tick)   -- runs exactly while the dock shows
    SetupCombatOpen()
    bars.Create()
    CreateFx()
    SavedPoint()
    Refresh(true)   -- forced: an empty first list would otherwise leave the button unsized
end

local function SetButtonSize(v)
    local size = Clamp(math.floor(v + 0.5), SIZE_MIN, SIZE_MAX)
    if size == Get("size") then return end
    db.size = size
    Layout()
end

-- Standalone stand-in for Unlock Mode: Shift-drag a handle to move its frame, out of combat; onStop saves the spot.
-- Handles take drags only while Shift is held, so a click that wobbles a few pixels still clicks.
-- Not user-placed, so the game's layout cache never fights the saved position.
local dragHandles = {}   -- handle -> { frame = frame to move, onStop = saves where it landed }
local dragging           -- the handle whose frame is moving
local dragEvents         -- made on the first ShiftDrag, so it never runs with eUI

-- Lets the handles take drags while Shift is held; never in combat, when a protected dock cannot change it.
local function SyncDrag(shift)
    for handle in pairs(dragHandles) do
        if shift then handle:RegisterForDrag("LeftButton") else handle:RegisterForDrag() end
    end
end

EndDrag = function()
    local d = dragging and dragHandles[dragging]
    dragging = nil
    if not d then return end
    d.frame:StopMovingOrSizing()
    d.frame:SetUserPlaced(false)
    d.onStop()   -- SavedPoint and Layout wait for combat to end themselves
    if not InCombatLockdown() then SyncDrag(IsShiftKeyDown()) end   -- Shift may have been let go mid-drag
end

local function ShiftDrag(handle, frame, onStop)
    if not dragEvents then
        dragEvents = CreateFrame("Frame")
        dragEvents:RegisterEvent("MODIFIER_STATE_CHANGED")
        -- Fires before the lockdown starts, while a protected dock can still be stopped and have its drag turned off.
        dragEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
        dragEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
        dragEvents:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_REGEN_DISABLED" then
                EndDrag()
                SyncDrag(false)
            elseif not dragging and not InCombatLockdown() then
                SyncDrag(IsShiftKeyDown())
            end
        end)
    end
    frame:SetMovable(true)
    dragHandles[handle] = { frame = frame, onStop = onStop }
    if IsShiftKeyDown() and not InCombatLockdown() then handle:RegisterForDrag("LeftButton") end
    handle:SetScript("OnDragStart", function()
        if InCombatLockdown() or dragging then return end
        dragging = handle
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", function()
        if dragging == handle then EndDrag() end
    end)
    -- A frame hidden mid-drag (the vendor closing, Hide When None in Bags) may never see its drag stop.
    frame:HookScript("OnHide", function()
        if dragging and dragHandles[dragging].frame == frame then EndDrag() end
    end)
end
ns.ShiftDrag = ShiftDrag

-- Opens a settings module (Dock when nil) and scrolls eUI's sidebar to its row, which sits low in a long list.
-- ponytail: eUI exposes the sidebar's scroll frame but no way to reveal a row, so the row is found by its title.
function ns.OpenSettings(moduleKey, title)
    if not EUI.OpenPlugin(ADDON, moduleKey) or ns.standalone then return end
    C_Timer.After(0.1, function()   -- the first open builds the panel a frame late
        local frame = EUI._addonScrollFrame
        local child = frame and frame:GetScrollChild()
        if not child then return end
        local want = { [title] = true, [L(title)] = true }
        for _, row in ipairs({ child:GetChildren() }) do
            local label = row._label
            if label and want[label:GetText() or ""] and row:IsShown() then
                local top, rowTop, rowH = child:GetTop(), row:GetTop(), row:GetHeight()
                if not (top and rowTop) then return end
                local at, cur, view = top - rowTop, frame:GetVerticalScroll() or 0, frame:GetHeight()
                if at < cur or at + rowH > cur + view then
                    -- From the list's own height: the frame's scroll range is still 0 right after the panel opens.
                    local max = math.max(0, (child:GetHeight() or 0) - view)
                    frame:SetVerticalScroll(math.max(0, math.min(max, at - (view - rowH) / 2)))
                end
                return
            end
        end
    end)
end

-- Back to the default spot. Options.lua offers it, since standalone there is no Unlock Mode to reset in.
function ns.ResetPosition()
    db.position = nil
    SavedPoint()
    Layout()
end

local function RegisterUnlock()
    if ns.standalone then
        ShiftDrag(main, main, function()
            local x, y = main:GetCenter()
            db.position = { point = "CENTER", relPoint = "BOTTOMLEFT", x = x, y = y }
            SavedPoint()
            Layout()   -- the flyout direction depends on where the button is
        end)
        return
    end
    EUI:RegisterUnlockElements({
        EUI.MakeUnlockElement({
            key = ADDON, label = "Dock", group = "Poisons", order = 900,
            isHidden = function() return not Get("enabled") end,
            getFrame = function() return Get("enabled") and main or nil end,
            getSize = function() return Get("size"), Get("size") end,
            setWidth = function(_, w) SetButtonSize(w) end,
            setHeight = function(_, h) SetButtonSize(h) end,
            savePos = function(_, point, relPoint, x, y)
                if not point then return end
                db.position = { point = point, relPoint = relPoint or point, x = x, y = y }
            end,
            loadPos = function()
                local p = Get("position")
                if type(p) == "table" and p.point then
                    return { point = p.point, relPoint = p.relPoint, x = p.x, y = p.y }
                end
            end,
            clearPos = function()
                db.position = nil
                SavedPoint()
                Layout()   -- the flyout direction depends on where the button is
            end,
            applyPos = function()
                SavedPoint()
                if not inLayout then Layout() end
            end,
        }),
    }, ADDON)
    EUI:RegisterUnlockModeListener(ADDON, function(active)
        if active and not InCombatLockdown() then
            SetOpen(false)
            FinishAnimation()
        end
        Layout()
    end)
    ns.ElementOptions(ADDON, "General", "General", "GENERAL")
end

-- Points a mover's "Element Options" entry at a page of one of this plugin's modules.
-- ponytail: it writes eUI's internal settings map (no public API yet).
-- Creating the table when absent is safe: eUI merges entries made before its own map loads.
function ns.ElementOptions(key, moduleKey, page, section)
    local map = EUI._ELEMENT_SETTINGS_MAP or {}
    EUI._ELEMENT_SETTINGS_MAP = map
    map[key] = { module = EUI.GetPluginModuleKey(ADDON, moduleKey), page = page, sectionName = section }
end

-- An icon row for a settings page: drag to reorder, click to hide or show. Restock.lua makes one for its buttons too.
-- spec: list() -> keys in order, icon(key), label(key), isHidden(key), toggle(key), move(key, slot), hint, empty,
-- and optionally shape() for an icon shape other than the dock's.
local EDIT_SIZE, EDIT_GAP = 32, 6
local EDITOR_HEIGHT = EDIT_SIZE + 36

local function NewEditor(spec)
    local ed = { icons = {} }

    local function Icon(key)
        local b = CreateFrame("Button", nil, ed.row)
        Decorate(b)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnClick", function()
            spec.toggle(key)
            ed.Refresh()
        end)
        b:SetScript("OnDragStart", function(self) self:SetAlpha(0.5) end)
        -- The drop slot is the icon column under the cursor.
        b:SetScript("OnDragStop", function()
            local x = GetCursorPosition() / ed.row:GetEffectiveScale()
            local left = ed.row:GetLeft() + ed.row:GetWidth() / 2 - ed.width / 2
            spec.move(key, math.floor((x - left) / (EDIT_SIZE + EDIT_GAP)) + 1)
            ed.Refresh()
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L(spec.label(key)), 1, 1, 1)
            if spec.isHidden(key) then GameTooltip:AddLine(L("Hidden"), 0.6, 0.6, 0.6) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        ed.icons[key] = b
        return b
    end

    function ed.Refresh()
        if not ed.frame then return end
        local list = spec.list()
        local width = #list * (EDIT_SIZE + EDIT_GAP) - EDIT_GAP
        for _, b in pairs(ed.icons) do b:Hide() end
        ed.hint:SetText(L(#list > 0 and spec.hint or spec.empty))
        for i, key in ipairs(list) do
            local b = ed.icons[key] or Icon(key)
            local hidden = spec.isHidden(key)
            b.icon:SetTexture(spec.icon(key))
            b:SetSize(EDIT_SIZE, EDIT_SIZE)
            ApplyShape(b, spec.shape and spec.shape())
            b:ClearAllPoints()
            b:SetPoint("LEFT", ed.row, "CENTER", -width / 2 + (i - 1) * (EDIT_SIZE + EDIT_GAP), 0)
            b.icon:SetDesaturated(hidden)
            b:SetAlpha(hidden and 0.35 or 1)
            b:Show()
        end
        ed.width = width
    end

    -- Places the row at `y` on a page being built and returns its height. Built once, then moved to each new page.
    function ed.Build(parent, y)
        if not ed.frame then
            ed.frame = CreateFrame("Frame", nil, parent)
            ed.frame:SetHeight(EDITOR_HEIGHT)
            ed.row = CreateFrame("Frame", nil, ed.frame)
            ed.row:SetPoint("TOPLEFT", 0, -4)
            ed.row:SetPoint("TOPRIGHT", 0, -4)
            ed.row:SetHeight(EDIT_SIZE)
            ed.hint = ed.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            ed.hint:SetPoint("TOP", ed.row, "BOTTOM", 0, -8)
        end
        ed.frame:SetParent(parent)
        ed.frame:ClearAllPoints()
        ed.frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
        ed.frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
        ed.frame:Show()
        ed.Refresh()
        return EDITOR_HEIGHT
    end

    return ed
end
ns.NewEditor, ns.EDITOR_HEIGHT = NewEditor, EDITOR_HEIGHT

-- The type editor: only the types in your bags, in dock order.
local function EditorList()
    local list = {}
    for _, g in ipairs(Ordered()) do
        if ownedGroup[g.name] then list[#list + 1] = g.name end
    end
    return list
end

-- `to` is a slot among the shown types; types not in your bags keep their places in the full order.
local function MoveGroup(name, to)
    if not ownedGroup[name] then return end
    local visibleNames = {}
    for _, g in ipairs(Ordered()) do
        if ownedGroup[g.name] and g.name ~= name then visibleNames[#visibleNames + 1] = g.name end
    end
    table.insert(visibleNames, Clamp(to, 1, #visibleNames + 1), name)
    local names, k = {}, 0
    for _, g in ipairs(Ordered()) do
        if ownedGroup[g.name] then
            k = k + 1
            names[#names + 1] = visibleNames[k]
        else
            names[#names + 1] = g.name
        end
    end
    db.order = names
    InvalidateOrder()
    Refresh(true)
end

local editor = NewEditor({
    list = EditorList,
    icon = function(name)
        local g = GROUP_BY_NAME[name]
        return C_Item.GetItemIconByID(g[#g])
    end,
    label = function(name) return name end,
    isHidden = function(name) return IsHidden(GROUP_BY_NAME[name]) end,
    toggle = function(name) ns.Dock.SetHidden(name, not IsHidden(GROUP_BY_NAME[name])) end,
    move = MoveGroup,
    hint = "Drag to reorder, click to hide or show",
    empty = "No poisons, stones or oils in your bags",
})

local function RefreshEditor() editor.Refresh() end
local function BuildEditor(parent, y) return editor.Build(parent, y) end

local LAYOUT_KEYS = {
    enabled = true, hideEmpty = true, size = true, itemSize = true, spacing = true, direction = true, shape = true,
    background = true, mainIcon = true, customIcon = true, animation = true, weaponBars = true, barSwapSides = true,
}
local COUNT_KEYS = {
    showCount = true, countSize = true, countPoint = true, countColor = true, countOutline = true, countX = true, countY = true,
}
local FX_KEYS = {
    fx = true, bubblesOnHover = true, bubblesOnApplied = true, appliedHand = true, bubbleColor = true, sparkleColor = true, mouseover = true,
}
local GLOW_KEYS = { applied = true, glowColor = true, glowStyle = true, glowSpeed = true }
local BAR_KEYS = {
    weaponBars = true, barSwapSides = true, barStyle = true, barLowMinutes = true,
    barPoisonColor = true, barStoneColor = true, barBgColor = true, barOutlineColor = true,
}

local function Set(key, value)
    if not main then return end   -- not built yet: a reload in combat builds the dock once combat ends
    db[key] = value
    if key == "highestOnly" then Refresh(true) elseif LAYOUT_KEYS[key] then Layout() elseif COUNT_KEYS[key] then StyleCounts() end
    if key == "shape" then RefreshEditor() end
    if FX_KEYS[key] or key == "enabled" then
        readApplied = true
        SyncBubbles()
    end
    if BAR_KEYS[key] then
        if key == "weaponBars" and value then readApplied = true end
        bars.Update()
    end
    if GLOW_KEYS[key] and fly:IsShown() then UpdateApplied() end
end

local function BuildPage(_, parent, yOffset)
    local W = EUI.Widgets
    local y = yOffset
    local function Header(text)
        local _, h = W:SectionHeader(parent, text, y)
        y = y - h
    end
    local function Row(left, right)
        local _, h = W:DualRow(parent, y, left, right)
        y = y - h
    end
    local function Toggle(text, key, tip, disabled, why)
        return { type = "toggle", text = text, tooltip = tip, disabled = disabled, disabledTooltip = why,
            getValue = function() return Get(key) end, setValue = function(v) Set(key, v); EUI:RefreshPage() end }
    end
    local function Slider(text, key, min, max, step, tip, disabled, why)
        return { type = "slider", text = text, min = min, max = max, step = step or 1, tooltip = tip,
            disabled = disabled, disabledTooltip = why,
            getValue = function() return Get(key) end, setValue = function(v) Set(key, v) end }
    end
    local function Dropdown(text, key, values, order, tip, disabled, why)
        return { type = "dropdown", text = text, values = values, order = order, tooltip = tip,
            disabled = disabled, disabledTooltip = why,
            getValue = function() return Get(key) end, setValue = function(v) Set(key, v); EUI:RefreshPage() end }
    end
    -- A color swatch; with alpha it stores { r, g, b, a }.
    local function Color(text, key, hasAlpha, tip, disabled, why)
        return { type = "colorpicker", text = text, hasAlpha = hasAlpha, tooltip = tip,
            disabled = disabled, disabledTooltip = why,
            getValue = function()
                local c = Get(key)
                return c.r, c.g, c.b, c.a or 1
            end,
            setValue = function(r, g, b, a)
                Set(key, { r = r, g = g, b = b, a = hasAlpha and (a or 1) or nil })
            end }
    end

    Header("GENERAL")
    Row(Toggle("Enable", "enabled", "Shows the dock. Move it in EllesmereUI's Unlock Mode."),
        Toggle("Hide When None in Bags", "hideEmpty", "Hides the button while you carry no poisons, stones or oils."))
    Row(Toggle("Highest Rank Only", "highestOnly", "Shows one icon per type: the best rank you carry."),
        Dropdown("Tooltips", "tooltip", TOOLTIPS, TOOLTIP_ORDER,
            "Full: the item's tooltip. Name Only: just the item's name."))
    Row(Dropdown("Icon Shape", "shape", SHAPES, SHAPE_ORDER, "The shape of the button and every flyout icon."), nil)

    Header("POISONS, STONES AND OILS")
    if EUI.IsSearchPrebuild and EUI.IsSearchPrebuild() then
        y = y - EDITOR_HEIGHT
    else
        y = y - BuildEditor(parent, y)
    end

    Header("BUTTON")
    local notCustom = function() return Get("mainIcon") ~= "custom" end
    Row(Dropdown("Button Icon", "mainIcon", MAIN_ICONS, MAIN_ICON_ORDER, "Last Applied shows whatever you last put on a weapon."),
        { type = "input", text = "Custom Icon", inputStyle = "popup", placeholder = "Icon name or file ID", inputWidth = 170,
          disabled = notCustom, disabledTooltip = "Button Icon: Custom",
          tooltip = "An icon name such as Ability_Rogue_Sprint, or a file ID.",
          getValue = function() return Get("customIcon") end, setValue = function(v) Set("customIcon", v or "") end })
    Row(Slider("Button Size", "size", SIZE_MIN, SIZE_MAX),
        Slider("Opacity", "opacity", 0.1, 1, 0.05, "Opacity of the button and flyout. Show Only on Mouseover fades up to this value."))
    Row(Toggle("Show Only on Mouseover", "mouseover", "Keeps the button invisible until the mouse is over it."), nil)

    Header("WEAPON BARS")
    local barsOff = function() return not Get("weaponBars") end
    local barsWhy = "Weapon Bars"
    Row(Toggle("Weapon Bars", "weaponBars",
            "Shows off-hand (left) and main-hand (right) weapon buff bars joined to the button."),
        Dropdown("Bar Style", "barStyle", BAR_STYLES, BAR_STYLE_ORDER,
            "Progress: bars drain as time runs out. Solid: lit while applied, dim when missing.", barsOff, barsWhy))
    Row(Toggle("Swap Sides", "barSwapSides",
            "Puts the main-hand bar on the left and the off-hand bar on the right.", barsOff, barsWhy),
        Slider("Low Warning (min)", "barLowMinutes", 0, 15, 1,
            "Turns red and pulses below this many minutes left. 0 turns it off.", barsOff, barsWhy))
    Row(Color("Poison Bar Color", "barPoisonColor", false, nil, barsOff, barsWhy),
        Color("Stone / Oil Bar Color", "barStoneColor", false, nil, barsOff, barsWhy))
    Row(Color("Bar Background Color", "barBgColor", true,
            "Background behind the weapon bars. Alpha 0 makes it transparent.", barsOff, barsWhy),
        Color("Bar Outline Color", "barOutlineColor", true,
            "Outline around the weapon bars. Alpha 0 hides it.", barsOff, barsWhy))

    Header("FLYOUT")
    Row(Dropdown("Flyout Direction", "direction", DIRECTIONS, DIRECTION_ORDER),
        Slider("Item Size", "itemSize", 16, 64))
    Row(Slider("Spacing", "spacing", 0, 10),
        Toggle("Flyout Background", "background", "Draws a themed panel behind the flyout's icons."))

    Header("BEHAVIOR")
    local notClick = function() return Get("openMode") ~= "click" end
    Row(Dropdown("Open On", "openMode", OPEN_MODES, OPEN_MODE_ORDER),
        Dropdown("After a Click", "clickClose", CLICK_CLOSES, CLICK_CLOSE_ORDER,
            "Stay Open: click the button again to close. Hide After Leaving: closes once the mouse leaves.",
            notClick, "Open On: Click"))
    Row(Slider("Open Delay (sec)", "openDelay", 0, 1, 0.05, nil,
            function() return Get("openMode") ~= "hover" end, "Open On: Hover"),
        Slider("Hide Delay (sec)", "closeDelay", 0, 2, 0.05, nil,
            function() return Get("openMode") == "click" and Get("clickClose") == "stay" end,
            "Open On: Hover, or After a Click: Hide After Leaving"))
    Row(Toggle("Close After Use", "closeOnUse", "Closes the flyout once you apply something."), nil)

    Header("ANIMATION")
    local instant = function() return Get("animation") == "instant" end
    Row(Dropdown("Animation", "animation", ANIMATIONS, ANIMATION_ORDER),
        Dropdown("Easing", "easing", EASING_NAMES, EASING_ORDER, nil, instant, "Animation"))
    Row(Slider("Duration (sec)", "duration", 0.05, 0.6, 0.05, nil, instant, "Animation"),
        Slider("Cascade Delay (sec)", "stagger", 0.01, 0.2, 0.01, "How long each icon waits after the one before it.",
            function() return Get("animation") ~= "cascade" end, "Animation: Cascade"))

    Header("HIGHLIGHT APPLIED")
    local glowOff = function() return not Get("applied") end
    Row(Toggle("Highlight Applied", "applied", "Makes whatever is on your weapons glow in the open flyout."),
        Color("Highlight Color", "glowColor", true, nil, glowOff, "Highlight Applied"))
    Row(Dropdown("Highlight Animation", "glowStyle", GLOW_STYLES, GLOW_STYLE_ORDER, nil, glowOff, "Highlight Applied"),
        Slider("Pulse Speed (sec)", "glowSpeed", 0.2, 3, 0.1, "Seconds for each fade, out or back. Higher is slower.",
            function() return not Get("applied") or Get("glowStyle") == "static" end, "Highlight Animation: Pulse"))

    Header("ITEM COUNT")
    local countOff = function() return not Get("showCount") end
    local why = "Show Item Counts"
    Row(Toggle("Show Item Counts", "showCount"),
        Dropdown("Count Position", "countPoint", COUNT_POINTS, COUNT_POINT_ORDER, nil, countOff, why))
    Row(Slider("Count Size", "countSize", 6, 24, 1, nil, countOff, why),
        Dropdown("Count Outline", "countOutline", OUTLINES, OUTLINE_ORDER, nil, countOff, why))
    Row(Slider("Count X Offset", "countX", -20, 20, 1, nil, countOff, why),
        Slider("Count Y Offset", "countY", -20, 20, 1, nil, countOff, why))
    Row(Color("Count Color", "countColor", false, nil, countOff, why), nil)

    Header("EFFECTS")
    local fxOff = function() return not Get("fx") end
    local fxWhy = "Enable Effects"
    Row(Toggle("Enable Effects", "fx"),
        Toggle("Effects Only on Hover", "bubblesOnHover", "Bubbles and sparkles show only while the mouse is over the dock.",
            fxOff, fxWhy))
    Row(Toggle("Effects Only When Applied", "bubblesOnApplied",
            "Bubbles show only while a poison is on a weapon, sparkles only while a stone or oil is.", fxOff, fxWhy),
        Dropdown("Applied On", "appliedHand", APPLIED_HANDS, APPLIED_HAND_ORDER,
            "Which weapon Effects Only When Applied looks at.",
            function() return not Get("fx") or not Get("bubblesOnApplied") end, "Effects Only When Applied"))
    Row(Slider("Splash Opacity", "splashAlpha", 0, 1, 0.05,
            "Droplets bursting from the button when you apply something. 0 turns it off.", fxOff, fxWhy), nil)
    Row(Color("Bubbles Color", "bubbleColor", true, "Venom bubbles rising from the button. Alpha 0 turns them off.",
            fxOff, fxWhy),
        Color("Sparkles Color", "sparkleColor", true, "Stars twinkling around the button. Alpha 0 turns them off.",
            fxOff, fxWhy))
    return math.abs(y)
end

-- What Restock.lua (loaded first) uses at run time.
ns.Decorate, ns.ApplyShape = Decorate, ApplyShape
ns.Particle, ns.Burst, ns.DROPLETS = Particle, Burst, DROPLETS
ns.LaunchBubble, ns.BUBBLES = LaunchBubble, BUBBLES
ns.GROUP_BY_NAME, ns.GROUP_OF_ITEM = GROUP_BY_NAME, GROUP_OF_ITEM
ns.SHAPES, ns.SHAPE_ORDER, ns.OUTLINES, ns.OUTLINE_ORDER = SHAPES, SHAPE_ORDER, OUTLINES, OUTLINE_ORDER
ns.db = function() return db end
ns.Skin = function() return skin end

-- What Options.lua builds the game's settings panel from.
ns.Dock = {
    Get = Get, Set = Set, DEFAULTS = DEFAULTS, GROUPS = GROUPS, IsHidden = IsHidden,
    SetHidden = function(name, hidden)
        db.hidden = db.hidden or {}
        db.hidden[name] = hidden or nil
        Refresh(true)
        RefreshEditor()
    end,
    SIZE_MIN = SIZE_MIN, SIZE_MAX = SIZE_MAX,
    TOOLTIPS = TOOLTIPS, TOOLTIP_ORDER = TOOLTIP_ORDER, SHAPES = SHAPES, SHAPE_ORDER = SHAPE_ORDER,
    MAIN_ICONS = MAIN_ICONS, MAIN_ICON_ORDER = MAIN_ICON_ORDER, DIRECTIONS = DIRECTIONS, DIRECTION_ORDER = DIRECTION_ORDER,
    OPEN_MODES = OPEN_MODES, OPEN_MODE_ORDER = OPEN_MODE_ORDER, CLICK_CLOSES = CLICK_CLOSES, CLICK_CLOSE_ORDER = CLICK_CLOSE_ORDER,
    ANIMATIONS = ANIMATIONS, ANIMATION_ORDER = ANIMATION_ORDER, EASING_NAMES = EASING_NAMES, EASING_ORDER = EASING_ORDER,
    GLOW_STYLES = GLOW_STYLES, GLOW_STYLE_ORDER = GLOW_STYLE_ORDER, COUNT_POINTS = COUNT_POINTS,
    COUNT_POINT_ORDER = COUNT_POINT_ORDER, OUTLINES = OUTLINES, OUTLINE_ORDER = OUTLINE_ORDER,
    APPLIED_HANDS = APPLIED_HANDS, APPLIED_HAND_ORDER = APPLIED_HAND_ORDER,
    BAR_STYLES = BAR_STYLES, BAR_STYLE_ORDER = BAR_STYLE_ORDER,
}

EUI.RegisterPlugin(ADDON, {
    label = "Poisons",
    modules = { {
        key = "General", title = "Dock",
        description = "Hover or click the button to list your poisons, stones and oils. Left-click an item for your main hand, right-click for your off hand. Right-click the button to open these settings.",
        pages = { "General" },
        buildPage = BuildPage,
        onPageCacheRestore = function() RefreshEditor() end,
        onReset = function()
            local restock = db.restock   -- Restock.lua's settings; its own page resets them
            wipe(db)
            db.restock = restock
            InvalidateOrder()
            if main then SavedPoint() end
            readApplied = true
            Refresh(true)
            RefreshEditor()
            SyncBubbles()
        end,
    }, ns.RestockModule },   -- nil for non-rogues, which leaves just the General module
})

if EUI.RegisterSkin then
    EUI.RegisterSkin(ADDON, function(S)
        skin = S
        -- ponytail: OnLooksChanged fires on accent changes only; an eUI font change reaches the counts at the next Layout.
        if S.OnLooksChanged then
            S.OnLooksChanged(function()
                if main then StyleCounts() end
                if ns.RestockLayout then ns.RestockLayout() end   -- its counts use the eUI font too
            end)
        end
        if fly then
            S.Panel(fly.bg)
            fly.bg.plain:Hide()
            Layout()
        end
    end)
end

SLASH_ELLESMEREPOISONS1 = "/epoisons"
-- "/epoisons debug": what the dock sees in bags and on each weapon, for matching problems.
local function Show(v) return Readable(v) and tostring(v) or "secret" end

local function Debug()
    print("|cff74ff40Ellesmere Poisons|r bags:")
    for _, g in ipairs(GROUPS) do
        for i = 1, #g do
            local n = C_Item.GetItemCount(g[i])
            if n > 0 then print(("  %s  item %d  x%d  icon %s"):format(g.name, g[i], n, tostring(C_Item.GetItemIconByID(g[i])))) end
        end
    end
    local available = EachEnchant(function(slot, e, why)
        if not e then
            print("  " .. slot .. ": " .. why)
            return
        end
        print(("  %s: has %s  type %s  enchant %s  icon %s  left %s  kind %s"):format(slot, Show(e.hasEnchant),
            Show(e.enchantType), Show(e.enchantID), Show(e.enchantIconID), Show(e.timeLeft),
            Readable(e.enchantIconID) and KindsOfIcon(e.enchantIconID) or "secret"))
    end)
    if not available then print("  weapon enchant info is not available") end
end

SlashCmdList.ELLESMEREPOISONS = function(msg)
    if strtrim(msg or ""):lower() == "debug" then Debug() else ns.OpenSettings(nil, "Dock") end
end

local events = CreateFrame("Frame")
local infoQueued = false   -- one Layout per burst of item data
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("UI_SCALE_CHANGED")
events:RegisterEvent("DISPLAY_SIZE_CHANGED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
events:RegisterEvent("WEAPON_ENCHANT_CHANGED")
events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
events:SetScript("OnEvent", function(_, event, arg, castGUID, spellID)
    -- The dock is protected, so a login under combat lockdown (a reload mid-fight) builds it once combat ends.
    local login = event == "PLAYER_LOGIN" or (event == "PLAYER_REGEN_ENABLED" and not main)
    if login and InCombatLockdown() then
        return
    elseif login then
        EllesmerePoisonsDB = EllesmerePoisonsDB or {}
        db = EllesmerePoisonsDB
        CreateDock()
        RegisterUnlock()
        if ns.RestockLogin then ns.RestockLogin() end
        ns.RegisterOptions()
    elseif not main then
        return
    elseif event == "PLAYER_REGEN_DISABLED" then
        ArmCombatOpen()
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        Layout()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if GROUP_OF_ITEM[arg] and (requested[arg] or iconKindPartial ~= false) and not infoQueued then
            infoQueued = true
            C_Timer.After(0, function()
                infoQueued = false
                if iconKindPartial then iconKind = nil end
                readApplied = true
                RefreshEditor()
                for i = 1, shown do buttons[i].icon:SetTexture(C_Item.GetItemIconByID(buttons[i].itemID)) end
                main.icon:SetTexture(MainIconTexture())
                Refresh()
            end)
        end
    elseif event == "WEAPON_ENCHANT_CHANGED" or event == "UNIT_INVENTORY_CHANGED" then
        readApplied = true
        if event == "UNIT_INVENTORY_CHANGED" then
            local weaponsChanged = Get("weaponBars")
                and (bars.HasWeapon(16) ~= bars.lastMH or bars.HasWeapon(17) ~= bars.lastOH)
            Refresh(weaponsChanged)
        end
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
        if Readable(castGUID) and castGUID == dockCastGUID then dockCastGUID = nil end
        if Readable(spellID) and spellID == dockClickedSpell then dockClickedAt, dockClickedSpell = -math.huge, nil end
    elseif event == "UNIT_SPELLCAST_START" then
        if Readable(spellID) and Readable(castGUID) and spellID == dockClickedSpell
            and GetTime() - dockClickedAt < CLICK_WINDOW then
            dockCastGUID = castGUID
            dockClickedAt, dockClickedSpell = -math.huge, nil
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- ponytail: while casts are restricted the spell ID reads as secret, and nothing else names the cast then.
        -- Such an application gets no splash, Last Applied or Close After Use.
        local itemID = Readable(spellID) and spellItem[spellID]
        if itemID and spellID == dockClickedSpell and GetTime() - dockClickedAt < CLICK_WINDOW then
            dockCastGUID = Readable(castGUID) and castGUID or nil   -- instant: no START came first
            dockClickedAt, dockClickedSpell = -math.huge, nil
        end
        if itemID then OnApplied(itemID, Readable(castGUID) and castGUID or nil) end
    else
        if event == "PLAYER_REGEN_ENABLED" then
            DisarmCombatOpen()
            if positionPending then
                SavedPoint()
                pending = true   -- the Refresh below redoes the layout, flyout direction included
            end
            if closeAfterCombat then
                closeAfterCombat = false
                CloseAfterUse()
            end
        end
        if event == "BAG_UPDATE_DELAYED" or pending then
            Refresh()
            if editor.frame and editor.frame:IsVisible() then RefreshEditor() end
        end
    end
end)
