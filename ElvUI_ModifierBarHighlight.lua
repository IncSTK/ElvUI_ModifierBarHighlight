local E, L, V, P, G = unpack(ElvUI)
local AB = E:GetModule("ActionBars")
local EP = LibStub("LibElvUIPlugin-1.0", true)
local addonName = ...

local Mod = E:NewModule("ModifierBarHighlight", "AceEvent-3.0")

-- Default Configuration
P.modifierBarHighlight = {
    enabled = true,
    borderThickness = 2,
    mappings = {
        SHIFT = { bar = "3", color = { r = 0.0, g = 0.8, b = 1.0, a = 1.0 } },
        ALT   = { bar = "2", color = { r = 1.0, g = 0.8, b = 0.0, a = 1.0 } },
        CTRL  = { bar = "0", color = { r = 0.2, g = 1.0, b = 0.2, a = 1.0 } }, -- "0" = None, "PET" = Pet Bar
    },
}

local overlayFrames = {}

-- Creates or retrieves a custom border frame around an ElvUI bar or Pet Bar
local function GetBarOverlay(barKey)
    if overlayFrames[barKey] then
        return overlayFrames[barKey]
    end

    local frameName = (barKey == "PET") and "ElvUI_BarPet" or ("ElvUI_Bar" .. barKey)
    local barFrame = _G[frameName]
    if not barFrame then return nil end

    local overlay = CreateFrame("Frame", nil, barFrame, "BackdropTemplate")
    overlay:SetAllPoints(barFrame)
    overlay:SetFrameLevel(barFrame:GetFrameLevel() + 5)
    overlay:Hide()

    overlayFrames[barKey] = overlay
    return overlay
end

-- Applies border thickness and color to the overlay
local function UpdateOverlayStyle(overlay, color)
    local size = E.db.modifierBarHighlight.borderThickness or 2
    overlay:SetBackdrop({
        edgeFile = E.media.blankTex,
        edgeSize = size,
    })
    overlay:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
end

-- Evaluates currently held modifiers and updates bar highlights
function Mod:UpdateHighlights()
    -- Hide all overlays first
    for _, overlay in pairs(overlayFrames) do
        overlay:Hide()
    end

    local db = E.db.modifierBarHighlight
    if not db or not db.enabled then return end

    local activeMods = {
        SHIFT = IsShiftKeyDown(),
        ALT   = IsAltKeyDown(),
        CTRL  = IsControlKeyDown(),
    }

    for modKey, isDown in pairs(activeMods) do
        if isDown then
            local cfg = db.mappings[modKey]
            -- Support legacy numeric saved variables seamlessly
            local targetBar = cfg and tostring(cfg.bar)
            if targetBar and targetBar ~= "0" then
                local overlay = GetBarOverlay(targetBar)
                if overlay then
                    UpdateOverlayStyle(overlay, cfg.color)
                    overlay:Show()
                end
            end
        end
    end
end

function Mod:MODIFIER_STATE_CHANGED()
    self:UpdateHighlights()
end

-- Builds the options menu inside /ec -> Modifier Bar Highlight
local function InsertOptions()
    local barValues = {
        ["0"]   = "None (Disabled)",
        ["1"]   = "Bar 1",
        ["2"]   = "Bar 2",
        ["3"]   = "Bar 3",
        ["4"]   = "Bar 4",
        ["5"]   = "Bar 5",
        ["6"]   = "Bar 6",
        ["7"]   = "Bar 7",
        ["8"]   = "Bar 8",
        ["9"]   = "Bar 9",
        ["10"]  = "Bar 10",
        ["PET"] = "Pet Bar",
    }

    local function CreateModGroup(modKey, label, order)
        return {
            order = order,
            type = "group",
            name = label .. " Key",
            guiInline = true,
            args = {
                bar = {
                    order = 1,
                    type = "select",
                    name = "Target Action Bar",
                    desc = "Select which ElvUI action bar highlights while holding " .. label .. ".",
                    values = barValues,
                    get = function() return tostring(E.db.modifierBarHighlight.mappings[modKey].bar) end,
                    set = function(_, value)
                        E.db.modifierBarHighlight.mappings[modKey].bar = value
                        Mod:UpdateHighlights()
                    end,
                },
                color = {
                    order = 2,
                    type = "color",
                    name = "Highlight Color",
                    hasAlpha = true,
                    get = function()
                        local c = E.db.modifierBarHighlight.mappings[modKey].color
                        return c.r, c.g, c.b, c.a
                    end,
                    set = function(_, r, g, b, a)
                        E.db.modifierBarHighlight.mappings[modKey].color = { r = r, g = g, b = b, a = a }
                        Mod:UpdateHighlights()
                    end,
                },
            },
        }
    end

    E.Options.args.modifierBarHighlight = {
        order = 100,
        type = "group",
        name = "|cff1784d1Modifier Bar Highlight|r",
        args = {
            enabled = {
                order = 1,
                type = "toggle",
                name = "Enable",
                get = function() return E.db.modifierBarHighlight.enabled end,
                set = function(_, value)
                    E.db.modifierBarHighlight.enabled = value
                    Mod:UpdateHighlights()
                end,
            },
            borderThickness = {
                order = 2,
                type = "range",
                name = "Border Thickness",
                min = 1, max = 6, step = 1,
                get = function() return E.db.modifierBarHighlight.borderThickness end,
                set = function(_, value)
                    E.db.modifierBarHighlight.borderThickness = value
                    Mod:UpdateHighlights()
                end,
            },
            shiftGroup = CreateModGroup("SHIFT", "SHIFT", 3),
            altGroup   = CreateModGroup("ALT", "ALT", 4),
            ctrlGroup  = CreateModGroup("CTRL", "CTRL", 5),
        },
    }
end

function Mod:Initialize()
    if EP then
        EP:RegisterPlugin(addonName, InsertOptions)
    else
        InsertOptions()
    end

    self:RegisterEvent("MODIFIER_STATE_CHANGED")
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "UpdateHighlights")
end

E:RegisterModule(Mod:GetName())
