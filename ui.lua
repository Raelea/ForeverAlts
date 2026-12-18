-- ============================================================================
-- ForeverAlts: Retro Alt Tracker
-- File: ui.lua
-- Pure Monospace ASCII / TUI Terminal Interface with data-driven columns,
-- single FontString rows, VT323 CRT terminal typography, and SetScale support.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or {}

-- ----------------------------------------------------------------------------
-- Constants & Terminal Configuration
-- ----------------------------------------------------------------------------
local MEDIA_PATH = "Interface\\AddOns\\" .. (addonName or "ForeverAlts") .. "\\media\\"
local FONT_MONO = MEDIA_PATH .. "VT323-Regular.ttf"
local FONT_NORMAL = _G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF"
local DEFAULT_FONT_SIZE = 18

local ROWS_COUNT = 12
local rowFrames = {}
local headerButtons = {}
local currentPage = 1
local totalPages = 1
local mainFrame = nil
local dossierPopup = nil
local customRolePopup = nil
local confirmPopup = nil
local helpPopup = nil
local whatsNewPopup = nil
local exportPopup = nil
local settingsDialog = nil
local probeString = nil
local renderDirty = false

-- ----------------------------------------------------------------------------
-- CRT Theme Definitions (With Syntax Coloring Hex Codes)
-- ----------------------------------------------------------------------------
ForeverAlts.THEMES = {
    ["DEFAULT"] = {
        name = "Default",
        tag = "DEF",
        bg = { 0.039, 0.055, 0.090, 0.96 }, -- near-black navy #0A0E17
        panelBg = { 0.075, 0.102, 0.149, 0.92 }, -- dark slate #131A26
        border = { 0.149, 0.200, 0.290, 0.85 }, -- subdued slate #26334A
        primary = { 0.133, 0.827, 0.933 }, -- cyan selection and interactive #22D3EE
        dim = { 0.533, 0.588, 0.671 }, -- muted grey secondary text #8896AB
        highlight = { 0.984, 0.749, 0.141 }, -- amber/yellow recommendations #FBBF24
        accent = { 0.133, 0.827, 0.933 }, -- cyan #22D3EE
        ready = { 0.204, 0.827, 0.600 }, -- green ready/available #34D399
        pending = { 0.961, 0.620, 0.043 }, -- amber warnings/capped XP #F59E0B
        blocked = { 0.937, 0.267, 0.267 }, -- red errors/critical #EF4444
        text = { 0.886, 0.910, 0.941 }, -- light grey primary text #E2E8F0
        muted = { 0.533, 0.588, 0.671 }, -- muted grey secondary text #8896AB
        rowOdd = { 0.075, 0.102, 0.149, 0.40 },
        rowEven = { 0.106, 0.141, 0.212, 0.60 },
        rowHover = { 0.149, 0.200, 0.290, 0.75 },
        borderHex = "26334a",
        primaryHex = "22d3ee",
        dimHex = "8896ab",
        highlightHex = "fbbf24",
        textHex = "e2e8f0",
        mutedHex = "8896ab",
        accentHex = "22d3ee",
        readyHex = "34d399",
        pendingHex = "f59e0b",
        blockedHex = "ef4444",
        barFill = "|cff22d3ee",
        barEmpty = "|cff1b2436",
    },
    ["BLIZZARD"] = {
        name = "World of Warcraft Best Practice",
        tag = "WOW",
        bg = { 0.043, 0.055, 0.078, 0.96 }, -- deep neutral charcoal slate #0B0E14
        panelBg = { 0.075, 0.090, 0.133, 0.92 }, -- elevated slate panel #131722
        border = { 0.165, 0.200, 0.278, 0.85 }, -- clean 1px border #2A3347
        primary = { 1.0, 0.820, 0.0 }, -- Blizzard Gold (NORMAL_FONT_COLOR) #FFD100
        dim = { 0.690, 0.722, 0.784 }, -- high-contrast readable cool silver #B0B8C8
        highlight = { 1.0, 0.90, 0.40 }, -- bright gold highlight #FFE566
        accent = { 0.20, 0.85, 1.0 }, -- Blizzard cyan #33D9FF
        ready = { 0.20, 1.0, 0.40 }, -- Blizzard green (GREEN_FONT_COLOR) #33FF66
        pending = { 1.0, 0.69, 0.20 }, -- Blizzard orange (ORANGE_FONT_COLOR) #FFB033
        blocked = { 1.0, 0.27, 0.27 }, -- Blizzard red (RED_FONT_COLOR) #FF4444
        rowOdd = { 0.071, 0.082, 0.122, 0.40 },
        rowEven = { 0.094, 0.114, 0.161, 0.60 },
        rowHover = { 0.145, 0.176, 0.239, 0.75 },
        borderHex = "2a3347",
        primaryHex = "ffd100", -- Blizzard Gold
        dimHex = "b0b8c8", -- readable cool silver
        highlightHex = "ffe566",
        textHex = "ffffff", -- crisp pure white
        mutedHex = "b0b8c8", -- secondary text silver
        accentHex = "33d9ff",
        readyHex = "33ff66",
        pendingHex = "ffb033",
        blockedHex = "ff4444",
        barFill = "|cff33d9ff",
        barEmpty = "|cff1c2230",
    },
    ["DARK"] = {
        name = "Dark Slate (Phase 1)",
        tag = "DRK",
        bg = { 0.059, 0.075, 0.102, 0.96 }, -- #0F131A
        panelBg = { 0.090, 0.110, 0.149, 0.92 }, -- #171C26
        border = { 0.169, 0.204, 0.271, 0.85 }, -- #2B3445
        primary = { 0.910, 0.714, 0.290 }, -- #E8B64A
        dim = { 0.604, 0.651, 0.722 }, -- #9AA6B8
        highlight = { 1.0, 0.85, 0.40 },
        accent = { 0.30, 0.76, 0.84 }, -- #4CC2D6
        ready = { 0.20, 1.0, 0.40 },
        pending = { 0.95, 0.72, 0.29 }, -- #F2B84B
        blocked = { 1.0, 0.27, 0.27 },
        rowOdd = { 0.090, 0.110, 0.149, 0.40 },
        rowEven = { 0.137, 0.169, 0.227, 0.60 },
        rowHover = { 0.169, 0.204, 0.271, 0.75 },
        borderHex = "2b3445",
        primaryHex = "e8b64a",
        dimHex = "9aa6b8",
        highlightHex = "ffd966",
        textHex = "f3f5f8",
        mutedHex = "9aa6b8",
        accentHex = "4cc2d6",
        readyHex = "33ff66",
        pendingHex = "f2b84b",
        blockedHex = "ff4444",
        barFill = "|cff4cc2d6",
        barEmpty = "|cff1a2230",
    },
    ["AMBER"] = {
        name = "VT220 Amber",
        tag = "AMB",
        bg = { 0.063, 0.055, 0.031, 0.96 }, -- near-black brown #100E08
        panelBg = { 0.098, 0.082, 0.047, 0.90 }, -- panel background #19150C
        border = { 0.949, 0.788, 0.298, 0.85 }, -- primary amber #F2C94C
        primary = { 0.949, 0.788, 0.298 }, -- #F2C94C
        dim = { 0.663, 0.627, 0.549 }, -- secondary text #A9A08C
        highlight = { 1.0, 0.827, 0.306 }, -- bright amber #FFD34E
        accent = { 0.341, 0.839, 0.910 }, -- cyan #57D6E8
        ready = { 0.333, 0.890, 0.604 }, -- green #55E39A
        pending = { 1.0, 0.710, 0.278 }, -- orange #FFB547
        blocked = { 1.0, 0.420, 0.420 }, -- red #FF6B6B
        rowOdd = { 0.098, 0.082, 0.047, 0.12 },
        rowEven = { 0.098, 0.082, 0.047, 0.32 },
        rowHover = { 0.949, 0.788, 0.298, 0.25 },
        borderHex = "f2c94c",
        primaryHex = "f2c94c",
        dimHex = "a9a08c",
        highlightHex = "ffd34e",
        textHex = "f4ead2", -- primary text #F4EAD2
        mutedHex = "a9a08c", -- secondary text #A9A08C
        accentHex = "57d6e8", -- cyan #57D6E8
        readyHex = "55e39a", -- green #55E39A
        pendingHex = "ffb547", -- orange #FFB547
        blockedHex = "ff6b6b", -- red #FF6B6B
        barFill = "|cfff2c94c",
        barEmpty = "|cff4d3d19",
    },
    ["GREEN"] = {
        name = "Phosphor CRT",
        tag = "GRN",
        bg = { 0.02, 0.05, 0.03, 0.96 },
        panelBg = { 0.04, 0.08, 0.05, 0.90 },
        border = { 0.0, 1.0, 0.4, 0.85 },
        primary = { 0.0, 1.0, 0.4 },
        dim = { 0.25, 0.65, 0.35 },
        highlight = { 0.6, 1.0, 0.7 },
        accent = { 0.341, 0.839, 0.910 },
        ready = { 0.333, 0.890, 0.604 },
        pending = { 1.0, 0.710, 0.278 },
        blocked = { 1.0, 0.420, 0.420 },
        rowOdd = { 0.04, 0.08, 0.05, 0.12 },
        rowEven = { 0.04, 0.08, 0.05, 0.32 },
        rowHover = { 0.0, 0.35, 0.15, 0.35 },
        borderHex = "00ff66",
        primaryHex = "00ff66",
        dimHex = "3fa859",
        highlightHex = "99ffb2",
        textHex = "e8ffe8",
        mutedHex = "5da671",
        accentHex = "57d6e8",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        blockedHex = "ff6b6b",
        barFill = "|cff00ff66",
        barEmpty = "|cff1a6633",
    },
    ["CYAN"] = {
        name = "Cyberdeck Cyan",
        tag = "CYN",
        bg = { 0.02, 0.05, 0.07, 0.96 },
        panelBg = { 0.03, 0.08, 0.11, 0.90 },
        border = { 0.0, 0.85, 1.0, 0.85 },
        primary = { 0.2, 0.9, 1.0 },
        dim = { 0.2, 0.55, 0.75 },
        highlight = { 0.7, 1.0, 1.0 },
        accent = { 0.341, 0.839, 0.910 },
        ready = { 0.333, 0.890, 0.604 },
        pending = { 1.0, 0.710, 0.278 },
        blocked = { 1.0, 0.420, 0.420 },
        rowOdd = { 0.03, 0.08, 0.11, 0.12 },
        rowEven = { 0.03, 0.08, 0.11, 0.32 },
        rowHover = { 0.05, 0.25, 0.35, 0.35 },
        borderHex = "00d9ff",
        primaryHex = "33e6ff",
        dimHex = "338cbf",
        highlightHex = "b3ffff",
        textHex = "e0f7fc",
        mutedHex = "5695ab",
        accentHex = "57d6e8",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        blockedHex = "ff6b6b",
        barFill = "|cff00e5ff",
        barEmpty = "|cff004f66",
    },
    ["MONO"] = {
        name = "VT100 Monochrome",
        tag = "MON",
        bg = { 0.04, 0.04, 0.04, 0.96 },
        panelBg = { 0.08, 0.08, 0.08, 0.90 },
        border = { 0.8, 0.8, 0.8, 0.85 },
        primary = { 0.9, 0.9, 0.9 },
        dim = { 0.5, 0.5, 0.5 },
        highlight = { 1.0, 1.0, 1.0 },
        accent = { 0.85, 0.85, 0.85 },
        ready = { 0.8, 0.95, 0.8 },
        pending = { 0.95, 0.85, 0.7 },
        blocked = { 0.95, 0.7, 0.7 },
        rowOdd = { 0.08, 0.08, 0.08, 0.12 },
        rowEven = { 0.08, 0.08, 0.08, 0.32 },
        rowHover = { 0.25, 0.25, 0.25, 0.35 },
        borderHex = "cccccc",
        primaryHex = "e6e6e6",
        dimHex = "808080",
        highlightHex = "ffffff",
        textHex = "f0f0f0",
        mutedHex = "999999",
        accentHex = "d9d9d9",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        blockedHex = "ff6b6b",
        barFill = "|cffd8d8d8",
        barEmpty = "|cff555555",
    },
    ["COLORBLIND"] = {
        name = "Phosphor Safe",
        tag = "SAFE",
        bg = { 0.02, 0.04, 0.08, 0.96 },
        panelBg = { 0.04, 0.07, 0.14, 0.90 },
        border = { 0.25, 0.65, 1.0, 0.85 },
        primary = { 0.35, 0.75, 1.0 },
        dim = { 0.40, 0.58, 0.78 },
        highlight = { 1.0, 0.85, 0.2 },
        accent = { 1.0, 0.85, 0.2 },
        ready = { 0.35, 0.75, 1.0 },
        pending = { 1.0, 0.85, 0.2 },
        blocked = { 0.95, 0.45, 0.2 },
        rowOdd = { 0.04, 0.07, 0.14, 0.12 },
        rowEven = { 0.04, 0.07, 0.14, 0.32 },
        rowHover = { 0.08, 0.20, 0.38, 0.35 },
        borderHex = "40a6ff",
        primaryHex = "59bfff",
        dimHex = "6694c7",
        highlightHex = "ffd933",
        textHex = "e6f2ff",
        mutedHex = "7aa3cc",
        accentHex = "ffd933",
        readyHex = "59bfff",
        pendingHex = "ffd933",
        blockedHex = "f27333",
        barFill = "|cff40a6ff",
        barEmpty = "|cff14334d",
    },
    ["SYNTHWAVE"] = {
        name = "Synthwave CRT",
        tag = "SYN",
        bg = { 0.06, 0.02, 0.08, 0.96 },
        panelBg = { 0.10, 0.03, 0.13, 0.90 },
        border = { 1.0, 0.20, 0.60, 0.85 },
        primary = { 1.0, 0.35, 0.70 },
        dim = { 0.65, 0.25, 0.65 },
        highlight = { 0.20, 0.95, 1.0 },
        accent = { 0.20, 0.95, 1.0 },
        ready = { 0.20, 0.95, 1.0 },
        pending = { 1.0, 0.75, 0.20 },
        blocked = { 1.0, 0.25, 0.35 },
        rowOdd = { 0.10, 0.03, 0.13, 0.12 },
        rowEven = { 0.10, 0.03, 0.13, 0.32 },
        rowHover = { 0.35, 0.12, 0.35, 0.35 },
        borderHex = "ff3399",
        primaryHex = "ff59b2",
        dimHex = "a640a6",
        highlightHex = "33f2ff",
        textHex = "ffe6f2",
        mutedHex = "b36b9e",
        accentHex = "33f2ff",
        readyHex = "33f2ff",
        pendingHex = "ffc033",
        blockedHex = "ff4059",
        barFill = "|cffff3399",
        barEmpty = "|cff4d1433",
    },
    ["DRACULA"] = {
        name = "Dracula Terminal",
        tag = "DRA",
        bg = { 0.05, 0.05, 0.08, 0.96 },
        panelBg = { 0.09, 0.09, 0.14, 0.90 },
        border = { 0.74, 0.58, 0.98, 0.85 },
        primary = { 0.95, 0.95, 0.96 },
        dim = { 0.38, 0.44, 0.64 },
        highlight = { 0.31, 0.98, 0.48 },
        accent = { 0.55, 0.91, 0.99 },
        ready = { 0.31, 0.98, 0.48 },
        pending = { 1.0, 0.72, 0.42 },
        blocked = { 1.0, 0.33, 0.33 },
        rowOdd = { 0.09, 0.09, 0.14, 0.12 },
        rowEven = { 0.09, 0.09, 0.14, 0.32 },
        rowHover = { 0.28, 0.30, 0.42, 0.35 },
        borderHex = "bd93f9",
        primaryHex = "f8f8f2",
        dimHex = "6272a4",
        highlightHex = "50fa7b",
        textHex = "f8f8f2",
        mutedHex = "6272a4",
        accentHex = "8be9fd",
        readyHex = "50fa7b",
        pendingHex = "ffb86c",
        blockedHex = "ff5555",
        barFill = "|cffbd93f9",
        barEmpty = "|cff382b4a",
    },
}

ForeverAlts.THEME_MAP = {
    default = "DEFAULT",
    def = "DEFAULT",
    blizzard = "BLIZZARD",
    blizz = "BLIZZARD",
    wow = "BLIZZARD",
    dark = "DARK",
    drk = "DARK",
    amber = "AMBER",
    amb = "AMBER",
    green = "GREEN",
    grn = "GREEN",
    cyan = "CYAN",
    cyn = "CYAN",
    mono = "MONO",
    safe = "COLORBLIND",
    colorblind = "COLORBLIND",
    cb = "COLORBLIND",
    synthwave = "SYNTHWAVE",
    syn = "SYNTHWAVE",
    dracula = "DRACULA",
    dra = "DRACULA",
}

local THEME_ORDER = { "DEFAULT", "BLIZZARD", "AMBER", "GREEN", "CYAN", "MONO", "COLORBLIND", "SYNTHWAVE", "DRACULA" }
local SCALES = { 0.8, 0.9, 1.0, 1.15, 1.3, 1.45 }

function ForeverAlts:GetTheme()
    local key = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "DEFAULT"
    local t = self.THEMES[key] or self.THEMES["DEFAULT"] or self.THEMES["BLIZZARD"] or self.THEMES["AMBER"]
    -- Ensure non-nil fallbacks for design tokens
    t.text = t.text or { 0.886, 0.910, 0.941 }
    t.muted = t.muted or t.dim or { 0.533, 0.588, 0.671 }
    t.textHex = t.textHex or "e2e8f0"
    t.mutedHex = t.mutedHex or t.dimHex or "8896ab"
    t.dimHex = t.dimHex or "8896ab"
    t.accentHex = t.accentHex or "22d3ee"
    t.readyHex = t.readyHex or "34d399"
    t.pendingHex = t.pendingHex or "f59e0b"
    t.blockedHex = t.blockedHex or "ef4444"
    t.panelBg = t.panelBg or { 0.075, 0.102, 0.149, 0.92 }
    t.rowOdd = t.rowOdd or { 0.075, 0.102, 0.149, 0.40 }
    t.rowEven = t.rowEven or { 0.106, 0.141, 0.212, 0.60 }
    t.rowHover = t.rowHover or { 0.149, 0.200, 0.290, 0.75 }
    return t
end

function ForeverAlts:CycleTheme()
    local current = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "DEFAULT"
    local nextTheme = "DEFAULT"
    for i, name in ipairs(THEME_ORDER) do
        if name == current then
            nextTheme = THEME_ORDER[(i % #THEME_ORDER) + 1]
            break
        end
    end
    ForeverAltsDB.settings.theme = nextTheme
    ForeverAltsDB.settings.themeExplicit = true
    self:ApplyTheme()
    self:Render()
end

-- ----------------------------------------------------------------------------
-- Typography & Monospace Helpers
-- ----------------------------------------------------------------------------
function ForeverAlts:GetFontPath(isMono)
    if isMono then
        return FONT_MONO
    end
    return _G["STANDARD_TEXT_FONT"] or FONT_NORMAL or "Fonts\\FRIZQT__.TTF"
end

function ForeverAlts:SetMonoFont(fontString, size, flags)
    self:SetWidgetFont(fontString, size, flags, "mono")
end

function ForeverAlts:SetWidgetFont(fontString, size, flags, fontType)
    if not fontString or not fontString.SetFont then return end
    size = size or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or DEFAULT_FONT_SIZE
    if not flags or type(flags) ~= "string" or flags == "BOLD" then
        flags = ""
    end

    local useMono = false
    if fontType == "mono" or fontType == true then
        useMono = true
    end

    local fontFile = self:GetFontPath(useMono)
    local setOk = false
    pcall(function()
        setOk = fontString:SetFont(fontFile, size, flags)
    end)
    if not setOk then
        pcall(function()
            local fallback = useMono and FONT_MONO or (_G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF")
            setOk = fontString:SetFont(fallback, size, flags)
        end)
    end
    if not setOk then
        pcall(function()
            local fallback = _G["STANDARD_TEXT_FONT"] or "Fonts\\FRIZQT__.TTF"
            fontString:SetFont(fallback, size, "")
        end)
    end
    local hasFont = false
    pcall(function()
        if fontString.GetFont and fontString:GetFont() then
            hasFont = true
        end
    end)
    if not hasFont and fontString.SetFontObject then
        pcall(function()
            fontString:SetFontObject("GameFontHighlight")
        end)
    end
end

function ForeverAlts:GetCharWidth(fontSize)
    local sz = fontSize or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or DEFAULT_FONT_SIZE
    if not probeString and mainFrame then
        probeString = mainFrame:CreateFontString(nil, "BACKGROUND")
        probeString:Hide()
    end
    if probeString then
        self:SetWidgetFont(probeString, sz, "", "mono")
        probeString:SetText("==================================================")
        local w = probeString:GetStringWidth()
        if w and w > 0 then
            local perChar = w / 50
            if perChar >= 4 and perChar <= 25 then
                return perChar
            end
        end
    end
    return sz * 0.54
end

function ForeverAlts:GetBarString(charPattern, targetPixelWidth, fontSize)
    targetPixelWidth = targetPixelWidth or (mainFrame and (mainFrame:GetWidth() - 24)) or 1126
    local sz = fontSize or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or DEFAULT_FONT_SIZE
    local charW = self:GetCharWidth(sz)
    if not charW or charW < 4 or charW > 25 then
        charW = sz * 0.54
    end
    local count = math.floor(targetPixelWidth / charW)
    if count < 10 then count = 10 end
    return "+" .. string.rep(charPattern, math.max(2, count - 2)) .. "+"
end

-- ----------------------------------------------------------------------------
-- Audio & Button Helpers
-- ----------------------------------------------------------------------------
local function PlayRetroSound()
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.soundDisabled then return end
    pcall(function()
        if SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        elseif PlaySound then
            pcall(PlaySound, 856)
        end
    end)
end

local function CreateRetroButton(parent, text, width, height, onClick, fontSz)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(width or 80, height or 20)

    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    local t = ForeverAlts:GetTheme()
    local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
    if btn.SetBackdropColor then
        btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75)
    end
    if btn.SetBackdropBorderColor then
        btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.8)
    end

    local label = btn:CreateFontString(nil, "OVERLAY")
    ForeverAlts:SetWidgetFont(label, fontSz or 12, "")
    label:SetPoint("CENTER", 0, 0)
    label:SetText(text or "")
    label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    btn.label = label

    btn:SetScript("OnEnter", function(self)
        local curT = ForeverAlts:GetTheme()
        if self.SetBackdropColor then
            self:SetBackdropColor(curT.border[1], curT.border[2], curT.border[3], 0.25)
        end
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(curT.primary[1], curT.primary[2], curT.primary[3], 1)
        end
        self.label:SetTextColor(curT.highlight[1], curT.highlight[2], curT.highlight[3])
    end)

    btn:SetScript("OnLeave", function(self)
        local curT = ForeverAlts:GetTheme()
        local curBg = curT.panelBg or { 0.098, 0.082, 0.047, 0.90 }
        if self.isSelected then
            if self.SetBackdropColor then
                self:SetBackdropColor(curT.border[1], curT.border[2], curT.border[3], 0.35)
            end
            if self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(curT.primary[1], curT.primary[2], curT.primary[3], 1)
            end
            self.label:SetTextColor(curT.highlight[1], curT.highlight[2], curT.highlight[3])
        else
            if self.SetBackdropColor then
                self:SetBackdropColor(curBg[1], curBg[2], curBg[3], 0.75)
            end
            if self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(curT.dim[1], curT.dim[2], curT.dim[3], 0.8)
            end
            self.label:SetTextColor(curT.primary[1], curT.primary[2], curT.primary[3])
        end
    end)

    if onClick then
        btn:SetScript("OnClick", function(self, button)
            PlayRetroSound()
            onClick(self, button)
        end)
    end

    return btn
end
ForeverAlts.CreateRetroButton = CreateRetroButton

-- ----------------------------------------------------------------------------
-- Circular Progress Meter / Speedometer Widget
-- Uses CooldownFrameTemplate for hardware-accelerated radial swipe with
-- inner dark disc cutout and centered numeric percentage readout.
-- ----------------------------------------------------------------------------
function ForeverAlts:CreateCircleMeter(parent, size, labelText)
    size = size or 44
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)

    -- Background Ring Texture
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(MEDIA_PATH .. "ring_bg.tga")
    bg:SetVertexColor(0.18, 0.22, 0.28, 0.75)
    f.bg = bg

    -- Radial Cooldown Swipe Widget
    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cd:SetAllPoints(f)
    if cd.SetSwipeTexture then
        cd:SetSwipeTexture(MEDIA_PATH .. "ring_swipe.tga")
    end
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    if cd.SetDrawSwipe then cd:SetDrawSwipe(true) end
    if cd.SetReverse then cd:SetReverse(true) end
    if cd.EnableMouse then cd:EnableMouse(false) end
    f.cd = cd

    -- Center Container for the numeric readout (clean hollow donut center)
    local innerDisc = CreateFrame("Frame", nil, f)
    innerDisc:SetAllPoints(f)
    if innerDisc.EnableMouse then innerDisc:EnableMouse(false) end
    f.innerDisc = innerDisc

    -- Centered Percentage Value String (enlarged font size 13-15pt, monospaced)
    local valText = innerDisc:CreateFontString(nil, "OVERLAY")
    local valFontSize = (size >= 42) and 15 or math.max(9, math.floor(size * 0.28))
    self:SetWidgetFont(valText, valFontSize, "OUTLINE", "mono")
    valText:SetPoint("CENTER", innerDisc, "CENTER", 0, 0)
    valText:SetText("")
    f.valText = valText

    -- Optional Sub-Label (below the gauge)
    if labelText then
        local label = f:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(label, 9, "OUTLINE", "normal")
        label:SetPoint("TOP", f, "BOTTOM", 0, -1)
        label:SetText(labelText)
        label:SetTextColor(0.55, 0.60, 0.68)
        f.label = label
    end

    function f:SetProgress(ratio, r, g, b, textStr)
        ratio = math.min(1.0, math.max(0.0, ratio or 0))
        if self.cd then
            if ratio <= 0.005 then
                if self.cd.Clear then self.cd:Clear() end
                if self.cd.Hide then self.cd:Hide() end
            else
                if self.cd.Show then self.cd:Show() end
                if self.cd.SetSwipeColor then
                    self.cd:SetSwipeColor(r or 1, g or 1, b or 1, 1.0)
                end
                local now = (GetTime and GetTime()) or 100000
                if self.cd.SetCooldown then
                    self.cd:SetCooldown(now - (ratio * 100000), 100000)
                end
                if self.cd.Pause then
                    self.cd:Pause()
                end
            end
        end
        if self.valText then
            local str = textStr or string.format("%d%%", math.floor(ratio * 100))
            if #str >= 6 then
                ForeverAlts:SetWidgetFont(self.valText, 12, "OUTLINE", "mono")
            elseif #str == 5 then
                ForeverAlts:SetWidgetFont(self.valText, 13, "OUTLINE", "mono")
            elseif #str == 4 then
                ForeverAlts:SetWidgetFont(self.valText, 14, "OUTLINE", "mono")
            else
                ForeverAlts:SetWidgetFont(self.valText, 15, "OUTLINE", "mono")
            end
            self.valText:SetText(str)
            if r and g and b then
                self.valText:SetTextColor(r, g, b)
            end
        end
    end

    return f
end

-- ----------------------------------------------------------------------------
-- UTF-8 Initial Extraction Helper
-- Handles multi-byte characters such as Å in Åse, ö in östen
-- ----------------------------------------------------------------------------
function ForeverAlts:GetFirstLetter(name)
    if not name or name == "" then return "?" end
    local b = name:byte(1)
    if not b then return "?" end
    if b < 128 then
        return name:sub(1, 1):upper()
    elseif b >= 192 and b <= 223 then
        return name:sub(1, 2)
    elseif b >= 224 and b <= 239 then
        return name:sub(1, 3)
    elseif b >= 240 then
        return name:sub(1, 4)
    end
    return name:sub(1, 1):upper()
end

-- ----------------------------------------------------------------------------
-- Status Pill Formatter (Phase 2/3 Modern Rows)
-- Returns text and style ("warn_fill", "info_outline", "muted_outline", "dashed_muted")
-- ----------------------------------------------------------------------------
function ForeverAlts:FmtStatus(char, t)
    -- Allow call with either dot or colon syntax
    if self ~= ForeverAlts and char == nil and type(self) == "table" and (self.name or self.level) then
        char = self
        self = ForeverAlts
    end
    if not char then return "---", "muted_outline" end
    local maxLevel = self.GetMaxLevel and self:GetMaxLevel() or 60
    local level = char.level or 1
    if level >= maxLevel then
        return "No rest XP", "muted_outline"
    end

    local now = time()
    local lastSeen = char.lastUpdate or char.logoutTime or char.lastSeen or now
    local unseenDays = math.floor((now - lastSeen) / 86400)
    local staleDays = (ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.staleDays)) or 30

    if unseenDays >= staleDays or char.isStale then
        return string.format("Unseen %dd", math.max(unseenDays, 1)), "dashed_muted"
    end

    local wastedSec, wastedXP, _, timeStr = self:GetRestedWaste(char, now)
    local rested = self:GetRestedData(char, false, now)

    if (wastedSec and wastedSec > 0) or (rested and rested.isFull) then
        local dur = timeStr or "0m"
        dur = dur:gsub(" 0h$", ""):gsub(" 0m$", "")
        if dur == "Just capped" then dur = "0m" end
        if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
            return string.format("Capped %s ago (≈%s wasted)", dur, self:FormatNumber(wastedXP)), "warn_fill"
        else
            return string.format("Capped %s ago", dur), "warn_fill"
        end
    end

    if rested and not rested.isMaxLevel then
        local sec = rested.timeToFull or rested.timeLeftSec or 0
        local dur
        if sec > 0 then
            local days = math.floor(sec / 86400)
            local hours = math.floor((sec % 86400) / 3600)
            local mins = math.floor((sec % 3600) / 60)
            if days > 0 then
                dur = string.format("%dd", days)
            elseif hours > 0 then
                dur = string.format("%dh", hours)
            elseif mins > 0 then
                dur = string.format("%dm", mins)
            else
                dur = "<1m"
            end
        else
            dur = rested.timeLeftStr or "---"
        end

        if sec > 0 and sec < 86400 then
            return "Cap in " .. dur, "info_outline"
        elseif sec >= 86400 then
            return "Cap in " .. dur, "muted_outline"
        end
    end

    return "No rest XP", "muted_outline"
end

-- ----------------------------------------------------------------------------
-- Rows Per Page Helper
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRowsPerPage()
    local activeTab = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
    if activeTab > 1 then
        return 10
    end
    return 8
end

function ForeverAlts:GetRowFrames()
    if (not rowFrames or #rowFrames == 0) and mainFrame and mainFrame.rowFrames and #mainFrame.rowFrames > 0 then
        rowFrames = mainFrame.rowFrames
    end
    return rowFrames
end

-- ----------------------------------------------------------------------------
-- Play Next Banner (Phase 4 Modern Overview)
-- ----------------------------------------------------------------------------
function ForeverAlts:UpdatePlayNextBanner()
    local banner = mainFrame and mainFrame.nextBanner
    if not banner or not banner:IsShown() then return end

    local brandR, brandG, brandB = self:Hex("brand")
    local mutedR, mutedG, mutedB = self:Hex("muted")

    local bannerW = banner:GetWidth() or 700
    local cardW = math.floor((bannerW - 28 - 20) / 3)
    if cardW < 120 then cardW = 120 end

    local priorityList = self:GetNextAltsPriority()
    local cappedCount = 0
    local readyCdCount = 0
    local allChars = self:GetCharactersList()
    for _, c in ipairs(allChars) do
        if not c.hidden then
            if not (self.IsRestedIgnored and self:IsRestedIgnored(c)) then
                local rested = self:GetRestedData(c)
                if rested and rested.isFull then
                    cappedCount = cappedCount + 1
                end
            end
            if self.GetCharacterCooldownSummary then
                local cdSum = self:GetCharacterCooldownSummary(c)
                if cdSum and cdSum.readyCount > 0 then
                    readyCdCount = readyCdCount + cdSum.readyCount
                end
            end
        end
    end

    if banner.title then
        banner.title:SetText("NEXT SESSION")
        banner.title:SetTextColor(brandR, brandG, brandB)
    end

    if banner.subtitle then
        banner.subtitle:SetText("Recommended characters based on XP waste, rested bonus, cooldowns, and mail.")
        banner.subtitle:SetTextColor(mutedR, mutedG, mutedB)
    end

    -- 1. Capped / Ready CD Badge ("2 capped" or "2 capped · 1 CD ready")
    if banner.cappedBadge and banner.headline then
        if cappedCount > 0 or readyCdCount > 0 then
            local parts = {}
            if cappedCount > 0 then
                table.insert(parts, string.format("%d capped", cappedCount))
            end
            if readyCdCount > 0 then
                table.insert(parts, string.format("%d CD ready", readyCdCount))
            end
            banner.headline:SetText(table.concat(parts, " · "))
            local textW = (banner.headline.GetStringWidth and banner.headline:GetStringWidth()) or 48
            banner.cappedBadge:SetWidth(math.max(68, textW + 16))
            banner.cappedBadge:Show()
            banner.headline:Show()
        else
            banner.cappedBadge:Hide()
            banner.headline:Hide()
        end
    end

    -- 2. Cards & Empty State ("Nothing is being wasted")
    if #priorityList == 0 then
        if banner.emptyText then
            banner.emptyText:SetText("Nothing is being wasted")
            banner.emptyText:SetTextColor(mutedR, mutedG, mutedB)
            banner.emptyText:Show()
        end
        if banner.cards then
            for i = 1, 3 do
                banner.cards[i]:Hide()
            end
        end
        if banner.planLine then
            banner.planLine:Hide()
        end
        return
    else
        if banner.emptyText then
            banner.emptyText:Hide()
        end
    end

    for i = 1, 3 do
        local card = banner.cards and banner.cards[i]
        local item = priorityList[i]
        if card then
            card:SetWidth(cardW)
            if item and item.char then
                local char = item.char
                card.charData = char

                -- 1. Tag (e.g. 01 · URGENT, 02 · NEXT, 03 · OPTIONAL)
                local tagNum = string.format("%02d", i)
                local tagLabel, tagR, tagG, tagB
                local statusText, statR, statG, statB

                if i == 1 and item.wastedSec and item.wastedSec > 0 then
                    tagLabel = "URGENT"
                    tagR, tagG, tagB = 0.98, 0.45, 0.15 -- warm orange/red
                    statusText = "XP currently wasted"
                    statR, statG, statB = 0.98, 0.65, 0.15 -- amber
                elseif i == 2 then
                    tagLabel = "NEXT"
                    tagR, tagG, tagB = 0.22, 0.75, 0.98 -- cyan/blue
                    statusText = item.isCapped and "Rested XP available" or "Low urgency"
                    statR, statG, statB = item.isCapped and 0.60 or 0.50, item.isCapped and 0.78 or 0.55, item.isCapped and 0.90 or 0.62
                elseif i == 3 then
                    tagLabel = "OPTIONAL"
                    tagR, tagG, tagB = 0.58, 0.64, 0.72 -- muted slate
                    statusText = item.isCapped and "Rested XP available" or "Low urgency"
                    statR, statG, statB = item.isCapped and 0.60 or 0.50, item.isCapped and 0.78 or 0.55, item.isCapped and 0.90 or 0.62
                else
                    tagLabel = "NEXT"
                    tagR, tagG, tagB = 0.22, 0.75, 0.98
                    statusText = item.isCapped and "Rested XP available" or "Low urgency"
                    statR, statG, statB = item.isCapped and 0.60 or 0.50, item.isCapped and 0.78 or 0.55, item.isCapped and 0.90 or 0.62
                end

                if card.tag then
                    card.tag:SetText(string.format("%s · %s", tagNum, tagLabel))
                    card.tag:SetTextColor(tagR, tagG, tagB)
                end

                -- 2. Character Name
                if card.title then
                    card.title:SetText(char.name or "Unknown")
                    card.title:SetTextColor(1, 1, 1)
                end

                -- 3. Metric 1 (Time / Cap State)
                local metricText
                if item.wastedSec and item.wastedSec > 0 then
                    local dur = item.timeStr or "0m"
                    dur = dur:gsub(" 0h$", ""):gsub(" 0m$", "")
                    if dur == "Just capped" then
                        metricText = "Just capped"
                    else
                        metricText = string.format("%s capped", dur)
                    end
                elseif item.isCapped then
                    local dur = item.timeStr or ""
                    dur = dur:gsub(" 0h$", ""):gsub(" 0m$", "")
                    if dur ~= "" and dur ~= "0m" and dur ~= "Just capped" then
                        metricText = string.format("%s capped", dur)
                    else
                        metricText = "Just capped"
                    end
                else
                    local rested = self:GetRestedData(char)
                    local timeLeftStr = (rested and rested.timeLeftStr) or "---"
                    metricText = string.format("Caps in %s", timeLeftStr)
                end

                if card.metric then
                    card.metric:SetText(metricText)
                    card.metric:SetTextColor(0.85, 0.88, 0.92)
                end

                -- 4. Metric 2 (Secondary Status)
                if card.subText then
                    card.subText:SetText(statusText)
                    card.subText:SetTextColor(statR, statG, statB)
                end

                -- Backward compatibility properties
                if card.reason then
                    card.reason:SetText(string.format("%s · %s", metricText, statusText))
                end
                if card.meta then
                    local class = char.class or char.className or char.classFile or "Warrior"
                    card.meta:SetText(string.format("%d %s", char.level or 1, class))
                end

                card:Show()
            else
                card.charData = nil
                card:Hide()
            end
        end
    end
end

-- ----------------------------------------------------------------------------
-- Sidebar Badges Engine (Phase 5)
-- ----------------------------------------------------------------------------
local sidebarBadgeScratch = {}

function ForeverAlts:GetSidebarBadgeCounts(nowOverride)
    if self._cachedSidebarBadges then
        return self._cachedSidebarBadges
    end
    local now = nowOverride or time()
    local digest = self.GetLoginDigestItems and self:GetLoginDigestItems(now)
    local chars = self.GetCharactersList and self:GetCharactersList() or {}
    local mailSummary = self._cachedMailReadySummary or (self.GetMailReadySummary and self:GetMailReadySummary())
    local bagMetrics = self.GetRosterBagMetrics and self:GetRosterBagMetrics(chars)
    local visibleOverviewCount = 0
    for _, c in ipairs(chars) do
        if not c.hidden then
            visibleOverviewCount = visibleOverviewCount + 1
        end
    end
    wipe(sidebarBadgeScratch)
    sidebarBadgeScratch.overview = visibleOverviewCount
    sidebarBadgeScratch.rested = (digest and digest.losingAlts) or 0
    sidebarBadgeScratch.cooldowns = (digest and ((digest.readyCooldowns or 0) + (digest.unlockedRaids or 0))) or 0
    sidebarBadgeScratch.mail = (mailSummary and mailSummary.totalPackages) or 0
    sidebarBadgeScratch.bags = (bagMetrics and bagMetrics.emptyBagSlots) or 0
    self._cachedSidebarBadges = sidebarBadgeScratch
    return sidebarBadgeScratch
end

-- ----------------------------------------------------------------------------
-- Filter Chips & Sort Engine (Phase 5)
-- ----------------------------------------------------------------------------
local SORT_CYCLE = { "rested", "level", "name", "timetocap", "gold" }

function ForeverAlts:CycleSort()
    local cur = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy) or "rested"
    if cur == "waste" or cur == "time" or cur == "ttc" then cur = "timetocap" end
    local nextKey = "rested"
    for i, k in ipairs(SORT_CYCLE) do
        if k == cur then
            nextKey = SORT_CYCLE[(i % #SORT_CYCLE) + 1]
            break
        end
    end
    self:ToggleSortKey(nextKey)
end

function ForeverAlts:UpdateFilterChips()
    if not mainFrame or not mainFrame.filterChips then return end

    local activeTab = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
    if activeTab == 7 then
        if mainFrame.filterChipsBar then mainFrame.filterChipsBar:Hide() end
        if mainFrame.mailActionBar then mainFrame.mailActionBar:Show() end
        if mainFrame.btnShowHidden then mainFrame.btnShowHidden:Hide() end
        if mainFrame.btnRulesetFilter then mainFrame.btnRulesetFilter:Hide() end
        return
    else
        if mainFrame.mailActionBar then mainFrame.mailActionBar:Hide() end
        if mainFrame.filterChipsBar then mainFrame.filterChipsBar:Show() end
    end

    local brandR, brandG, brandB = self:Hex("brand")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local panelR, panelG, panelB = self:Hex("panel")
    local lineR, lineG, lineB = self:Hex("line")
    local mutedR, mutedG, mutedB = self:Hex("muted")

    -- Character counts for each filter chip
    local allChars = self.GetCharactersList and self:GetCharactersList(nil, nil, nil) or {}
    local countAll = #allChars
    local countHorde = 0
    local countAlliance = 0
    local countCapped = 0
    local countUnder60 = 0
    local countHasNote = 0
    local maxLvl = self.GetMaxLevel and self:GetMaxLevel() or 60

    for _, c in ipairs(allChars) do
        if c.faction == "Horde" then countHorde = countHorde + 1 end
        if c.faction == "Alliance" then countAlliance = countAlliance + 1 end
        local r = self.GetRestedData and self:GetRestedData(c)
        if r and r.isFull then countCapped = countCapped + 1 end
        if (c.level or 1) < maxLvl then countUnder60 = countUnder60 + 1 end
        if c.note and c.note ~= "" and c.note:match("%S") then countHasNote = countHasNote + 1 end
    end

    local counts = {
        [1] = countAll,
        [2] = countHorde,
        [3] = countAlliance,
        [4] = countCapped,
        [5] = countUnder60,
        [6] = countHasNote,
    }

    local curFilter = self.activeFilter
    local q = curFilter and curFilter:lower():match("^%s*(.-)%s*$") or ""

    for i, chip in ipairs(mainFrame.filterChips) do
        local count = counts[i] or 0
        local chipLabel = string.format("%s %d", chip.baseLabel, count)
        chip.label:SetText(chipLabel)
        local strW = (chip.label.GetStringWidth and chip.label:GetStringWidth()) or 40
        chip:SetWidth(math.max(48, math.floor(strW + 16)))

        -- Determine if this chip is active
        local isActive = false
        if i == 1 then
            isActive = (q == "" or curFilter == nil)
        elseif i == 2 then
            isActive = (q == "horde" or q == "h")
        elseif i == 3 then
            isActive = (q == "alliance" or q == "ally" or q == "a")
        elseif i == 4 then
            isActive = (q == "capped" or q == "cap")
        elseif i == 5 then
            isActive = (q == "under 60" or q == "under60" or q == "<60")
        elseif i == 6 then
            isActive = (q == "has note" or q == "hasnote" or q == "with note")
        end
        chip.isActive = isActive

        if isActive then
            if chip.SetBackdropColor then chip:SetBackdropColor(raisedR, raisedG, raisedB, 1.0) end
            if chip.SetBackdropBorderColor then chip:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
            chip.label:SetTextColor(brandR, brandG, brandB)
        else
            if chip.SetBackdropColor then chip:SetBackdropColor(panelR, panelG, panelB, 0.8) end
            if chip.SetBackdropBorderColor then chip:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end
            chip.label:SetTextColor(mutedR, mutedG, mutedB)
        end
    end

    -- Update Sort Button Text
    if mainFrame.btnSort and mainFrame.btnSort.label then
        local curSort = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy) or "rested"
        local sortNames = {
            rested = "Rested %",
            pool = "Rested XP",
            timetocap = "Time to Cap",
            waste = "Time to Cap",
            level = "Level",
            name = "Name",
            gold = "Wealth",
            rotation = "Priority",
            cohort = "Role",
            xp = "Lvl XP",
            cooldown = "Cooldown",
        }
        local sortTitle = sortNames[curSort:lower()] or (curSort:sub(1,1):upper() .. curSort:sub(2))
        mainFrame.btnSort.label:SetText(string.format("Sort: %s ▾", sortTitle))
    end

    -- Update Show/Hide Hidden Alts & Ruleset Filter buttons (Overview Tab 1)
    if mainFrame.btnShowHidden then
        if activeTab == 1 then
            local showH = self.GetShowHiddenAlts and self:GetShowHiddenAlts()
            local hiddenCnt = self.GetHiddenAltsCount and self:GetHiddenAltsCount() or 0
            mainFrame.btnShowHidden.label:SetText(string.format("%s (%d)", showH and "Hide Hidden" or "Show Hidden", hiddenCnt))
            if showH then
                if mainFrame.btnShowHidden.SetBackdropColor then mainFrame.btnShowHidden:SetBackdropColor(raisedR, raisedG, raisedB, 1.0) end
                if mainFrame.btnShowHidden.SetBackdropBorderColor then mainFrame.btnShowHidden:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
                mainFrame.btnShowHidden.label:SetTextColor(brandR, brandG, brandB)
            else
                if mainFrame.btnShowHidden.SetBackdropColor then mainFrame.btnShowHidden:SetBackdropColor(panelR, panelG, panelB, 0.8) end
                if mainFrame.btnShowHidden.SetBackdropBorderColor then mainFrame.btnShowHidden:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end
                mainFrame.btnShowHidden.label:SetTextColor(mutedR, mutedG, mutedB)
            end
            mainFrame.btnShowHidden:Show()
        else
            mainFrame.btnShowHidden:Hide()
        end
    end

    if mainFrame.btnRulesetFilter then
        local activeRS = self.GetActiveRulesets and self:GetActiveRulesets() or {}
        local curRF = self.GetOverviewRulesetFilter and self:GetOverviewRulesetFilter() or "ALL"
        if activeTab == 1 and (#activeRS > 1 or curRF ~= "ALL") then
            mainFrame.btnRulesetFilter.label:SetText("Rules: " .. curRF)
            if curRF ~= "ALL" then
                if mainFrame.btnRulesetFilter.SetBackdropColor then mainFrame.btnRulesetFilter:SetBackdropColor(raisedR, raisedG, raisedB, 1.0) end
                if mainFrame.btnRulesetFilter.SetBackdropBorderColor then mainFrame.btnRulesetFilter:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
                mainFrame.btnRulesetFilter.label:SetTextColor(brandR, brandG, brandB)
            else
                if mainFrame.btnRulesetFilter.SetBackdropColor then mainFrame.btnRulesetFilter:SetBackdropColor(panelR, panelG, panelB, 0.8) end
                if mainFrame.btnRulesetFilter.SetBackdropBorderColor then mainFrame.btnRulesetFilter:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end
                mainFrame.btnRulesetFilter.label:SetTextColor(mutedR, mutedG, mutedB)
            end
            mainFrame.btnRulesetFilter:Show()
        else
            mainFrame.btnRulesetFilter:Hide()
        end
    end
end

-- ----------------------------------------------------------------------------
-- Window Position Persistence
-- ----------------------------------------------------------------------------
function ForeverAlts:SaveWindowPosition(frame)
    frame = frame or mainFrame
    if not frame then return end
    if not ForeverAltsDB then return end
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}

    local point, _, relPoint, x, y = frame:GetPoint(1)
    if point and x and y then
        ForeverAltsDB.settings.windowPos = {
            point = point,
            relPoint = relPoint or point,
            x = math.floor(x + 0.5),
            y = math.floor(y + 0.5),
        }
    end
end

function ForeverAlts:RestoreWindowPosition(frame)
    frame = frame or mainFrame
    if not frame then return end

    frame:ClearAllPoints()
    local pos = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.windowPos
    local valid = false
    if pos and type(pos) == "table" and pos.point and type(pos.x) == "number" and type(pos.y) == "number" then
        if pos.x == pos.x and pos.y == pos.y and math.abs(pos.x) < 5000 and math.abs(pos.y) < 5000 then
            local ok = pcall(function()
                frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x, pos.y)
            end)
            if ok then valid = true end
        end
    end
    if not valid then
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- ----------------------------------------------------------------------------
-- ----------------------------------------------------------------------------
-- Scale & Font Size API
-- ----------------------------------------------------------------------------
local FONT_TO_SCALE = {
    [12] = 0.80,
    [14] = 0.90,
    [16] = 1.00,
    [18] = 1.00,
    [20] = 1.15,
    [22] = 1.30,
    [24] = 1.45,
}

local SCALE_TO_FONT = {
    [0.80] = 12,
    [0.90] = 14,
    [1.00] = 18,
    [1.15] = 20,
    [1.30] = 22,
    [1.45] = 24,
}

function ForeverAlts:GetScaleForFontSize(size)
    size = tonumber(size) or DEFAULT_FONT_SIZE
    size = math.min(24, math.max(12, size))
    if FONT_TO_SCALE[size] then
        return FONT_TO_SCALE[size]
    end
    if size <= 18 then
        return 0.8 + ((size - 12) / (18 - 12)) * (1.0 - 0.8)
    else
        return 1.0 + ((size - 18) / (24 - 18)) * (1.45 - 1.0)
    end
end

function ForeverAlts:GetFontSizeForScale(scale)
    scale = tonumber(scale) or 1.0
    scale = math.min(1.45, math.max(0.8, scale))
    local bestFont = 18
    local bestDiff = 999
    for sc, sz in pairs(SCALE_TO_FONT) do
        local diff = math.abs(sc - scale)
        if diff < bestDiff then
            bestDiff = diff
            bestFont = sz
        end
    end
    return bestFont
end

function ForeverAlts:SetScale(scale, skipFont)
    scale = tonumber(scale) or 1.0
    scale = math.min(1.8, math.max(0.7, scale))
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.scale = scale
    end
    if not skipFont then
        local matchedFont = self:GetFontSizeForScale(scale)
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.fontSize = matchedFont
        end
    end
    if mainFrame then
        mainFrame:SetScale(scale)
        if mainFrame.btnScale and mainFrame.btnScale.label then
            mainFrame.btnScale.label:SetText(string.format("[ SCALE: %d%% ]", math.floor(scale * 100 + 0.5)))
        end
    end
end

function ForeverAlts:CycleScale()
    local cur = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
    local nextScale = 1.0
    for i, s in ipairs(SCALES) do
        if math.abs(s - cur) < 0.05 then
            nextScale = SCALES[(i % #SCALES) + 1]
            break
        end
    end
    self:SetScale(nextScale)
    self:Render()
end

function ForeverAlts:SetFontSize(size, skipScale)
    size = tonumber(size) or DEFAULT_FONT_SIZE
    size = math.min(24, math.max(12, size))
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.fontSize = size
    end
    if not skipScale then
        local targetScale = self:GetScaleForFontSize(size)
        self:SetScale(targetScale, true)
    end
    if mainFrame then
        self:UpdateAllFonts(size)
        self:Render()
    end
end

function ForeverAlts:UpdateAllFonts(_)
    if not mainFrame then return end

    -- Modern UI: Keep fonts proportional and bound within column widths
    for _, row in ipairs(rowFrames) do
        if row.cells then
            for _, cell in ipairs(row.cells) do
                self:SetWidgetFont(cell, 13, "", "normal")
            end
        end
        if row.nameLine then self:SetWidgetFont(row.nameLine, 16, "OUTLINE", "normal") end
        if row.subLine then self:SetWidgetFont(row.subLine, 13, "", "normal") end
        if row.goldText then self:SetWidgetFont(row.goldText, 16, "OUTLINE", "mono") end
        if row.restLabel then self:SetWidgetFont(row.restLabel, 13, "OUTLINE", "mono") end
        if row.colRestLabel then self:SetWidgetFont(row.colRestLabel, 12, "OUTLINE", "mono") end
        if row.statusPillText then self:SetWidgetFont(row.statusPillText, 12, "OUTLINE", "mono") end
        if row.betaPoolText then self:SetWidgetFont(row.betaPoolText, 13, "OUTLINE", "mono") end
        if row.betaRateText then self:SetWidgetFont(row.betaRateText, 15, "", "mono") end
        if row.classRingInitial then self:SetWidgetFont(row.classRingInitial, 15, "OUTLINE", "mono") end
    end
end

-- ----------------------------------------------------------------------------
-- Data-Driven Column Formatters (fmt)
-- ----------------------------------------------------------------------------
local function FmtFaction(char, t)
    t = t or ForeverAlts:GetTheme()
    local fac = char.faction or "Neutral"
    if fac == "Alliance" then
        return string.format("|cff%s[A]|r", t.accentHex or "57d6e8")
    elseif fac == "Horde" then
        return string.format("|cff%s[H]|r", t.blockedHex or "ff6b6b")
    else
        return string.format("|cff%s[-]|r", t.mutedHex or "a9a08c")
    end
end

local function FmtName(char, t)
    t = t or ForeverAlts:GetTheme()
    local name = char.name or char.fullName or "Unknown"
    local _, _, _, hex = ForeverAlts:GetClassColor(char.classFile)
    local isStale = ForeverAlts.IsCharStale and ForeverAlts:IsCharStale(char)
    local isCur = (char.fullName and char.fullName == ForeverAlts.curPlayerFullName) or (char.name and char.name == ForeverAlts.curPlayerName)
    local curPrefix = isCur and string.format("|cff%s*|r", t.accentHex or "57d6e8") or ""
    local classTag = ""
    if char.class and char.class ~= "" and (#name + #char.class <= 15) then
        classTag = string.format(" |cff%s%s|r", t.mutedHex or "a9a08c", char.class:sub(1, 4))
    end
    if isStale then
        return string.format("%s|cff%s%s|r%s |cff%s[S]|r", curPrefix, hex, name, classTag, t.blockedHex or "ff6b6b")
    end
    return string.format("%s|cff%s%s|r%s", curPrefix, hex, name, classTag)
end

local function FmtLevel(char, t)
    t = t or ForeverAlts:GetTheme()
    local lvl = char.level or 1
    local isMax = lvl >= ForeverAlts:GetMaxLevel()
    if isMax then
        return string.format("|cff%s%d|r", t.highlightHex or "ffd34e", lvl)
    end
    return string.format("|cff%s%d|r", t.textHex or "f4ead2", lvl)
end

local function FmtGold(char)
    local gold = math.floor((char.money or 0) / 10000)
    return "|cffffd700" .. ForeverAlts:FormatNumber(gold) .. "g|r"
end
ForeverAlts.FmtGold = FmtGold

local function FmtRested(char, t)
    t = t or ForeverAlts:GetTheme()
    local rested = ForeverAlts:GetRestedData(char)
    if not rested then return string.format("|cff%s---|r", t.mutedHex or "a9a08c") end
    if rested.isMaxLevel then return string.format("|cff%sMAX|r", t.mutedHex or "a9a08c") end

    local est = rested.isEstimate and "~" or ""
    if rested.isFull then
        return string.format("|cff%s%d%%* [CAP]|r", t.highlightHex, rested.percent)
    else
        return string.format("|cff%s%d%%%s|r", t.primaryHex, rested.percent, est)
    end
end

local function FmtETA(char, t)
    t = t or ForeverAlts:GetTheme()
    local text, style = ForeverAlts:FmtStatus(char, t)
    if style == "warn_fill" or style == "warn" then
        return string.format("|cff%s%s|r", t.pendingHex or "ffb547", text)
    elseif style == "info_outline" or style == "info" then
        return string.format("|cff%s%s|r", t.accentHex or "7fdbff", text)
    else -- muted_outline or dashed_muted
        return string.format("|cff%s%s|r", t.mutedHex or "a9a08c", text)
    end
end
ForeverAlts.FmtETA = FmtETA

-- Tab 2 Forever Route & Rotation Formatters
local function FmtRouteOrder(char, t)
    t = t or ForeverAlts:GetTheme()
    local priorityList = ForeverAlts._cachedPriorityList or ForeverAlts:GetNextAltsPriority()
    local charKey = char.fullName or char.name
    for idx, item in ipairs(priorityList) do
        local k = item.char and (item.char.fullName or item.char.name)
        if k == charKey then
            if idx == 1 then
                return string.format("|cff%s[#1]|r", t.highlightHex or "ffd34e")
            elseif idx <= 3 then
                return string.format("|cff%s#%d|r", t.primaryHex or "f2c94c", idx)
            else
                return string.format("|cff%s#%d|r", t.textHex or "f4ead2", idx)
            end
        end
    end
    if char.tier == "BANK" then
        return string.format("|cff%s[B]|r", t.dimHex or "736953")
    end
    local maxLvl = ForeverAlts:GetMaxLevel()
    local tgt = char.target_level or (char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or maxLvl
    if (char.level or 1) >= tgt then
        return string.format("|cff%s[OK]|r", t.readyHex or "55e39a")
    end
    return string.format("|cff%s[-]|r", t.mutedHex or "a9a08c")
end

local function FmtRotationScore(char, t)
    t = t or ForeverAlts:GetTheme()
    if char.tier == "BANK" then
        return string.format("|cff%sEXCLUDED|r", t.dimHex or "736953")
    end
    local score = ForeverAlts:CalculateRotationScore(char)
    if score < -400000 and score > -600000 then
        return string.format("|cff%sTARGET HIT|r", t.readyHex or "55e39a")
    elseif score < -900000 then
        return string.format("|cff%sBANK MULE|r", t.dimHex or "736953")
    elseif score >= 1000000 then
        local kScore = math.floor(score / 1000)
        return string.format("|cff%s+%sk|r", t.highlightHex or "ffd34e", ForeverAlts:FormatNumber(kScore))
    elseif score > 0 then
        local kScore = math.floor(score / 1000)
        return string.format("|cff%s+%sk|r", t.primaryHex or "f2c94c", ForeverAlts:FormatNumber(kScore))
    else
        return string.format("|cff%s%d|r", t.mutedHex or "a9a08c", score)
    end
end

local function FmtRouteReason(char, t)
    t = t or ForeverAlts:GetTheme()
    if char.tier == "BANK" then
        return string.format("|cff%sBank Mule (Excluded)|r", t.dimHex or "736953")
    end
    local maxLvl = ForeverAlts:GetMaxLevel()
    local defaultTgt = (char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or maxLvl
    local tgt = char.target_level or defaultTgt
    if (char.level or 1) >= tgt then
        return string.format("|cff%sTarget Level Reached (L%d >= %d)|r", t.readyHex or "55e39a", char.level or 1, tgt)
    end

    local rested = ForeverAlts:GetRestedData(char)
    local _, wastedXP = ForeverAlts:GetRestedWaste(char, nil, rested)
    if rested and rested.isFull then
        if wastedXP and wastedXP > 0 then
            return string.format("|cff%s! CAPPED: +%s XP waste!|r", t.pendingHex or "ffb547", ForeverAlts:FormatNumber(wastedXP))
        else
            return string.format("|cff%s* CAPPED: %d%% Rested pool ready|r", t.highlightHex or "ffd34e", rested.maxPercent or 150)
        end
    elseif char.tier == "CORE" then
        local xpStr = rested and ForeverAlts:FormatNumber(rested.currentRested) or "0"
        return string.format("|cff%sCORE: ~%s Rested (Caps: %s)|r", t.primaryHex or "f2c94c", xpStr, rested and rested.timeLeftStr or "---")
    else
        local xpStr = rested and ForeverAlts:FormatNumber(rested.currentRested) or "0"
        return string.format("|cff%sRESERVE: ~%s Rested XP|r", t.mutedHex or "a9a08c", xpStr)
    end
end

-- Tab 3 Rested Monitor Formatters
local function ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local char, t
    if charOrSelf == ForeverAlts or (type(charOrSelf) == "table" and (charOrSelf.GetColumns or charOrSelf.GetTheme or charOrSelf.RunSelfTest)) then
        char = charOrTheme
        t = maybeTheme
    else
        char = charOrSelf
        t = charOrTheme
    end
    if type(t) ~= "table" or (not t.textHex and not t.primaryHex and not t.dimHex) then
        t = (ForeverAlts.GetTheme and ForeverAlts:GetTheme()) or {}
    end
    return char, t
end

local function FmtCurXP(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local textHex = (t and t.textHex) or "f4ead2"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local xpData = ForeverAlts:GetLevelProgressData(char)
    if not xpData or xpData.isMaxLevel then
        return string.format("|cff%sMAX LEVEL|r", mutedHex)
    end
    local curK = (xpData.curXP or 0) >= 1000 and string.format("%.1fk", (xpData.curXP or 0) / 1000) or tostring(xpData.curXP or 0)
    local maxK = (xpData.maxXP or 0) >= 1000 and string.format("%.1fk", (xpData.maxXP or 0) / 1000) or tostring(xpData.maxXP or 0)
    return string.format("|cff%s%s/%s (%d%%)|r", textHex, curK, maxK, xpData.percent or 0)
end
ForeverAlts.FmtCurXP = FmtCurXP

local function FmtRestedPool(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local textHex = (t and (t.textHex or t.primaryHex)) or "f4ead2"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    local curK = (rested.currentRested or 0) >= 1000 and string.format("%.1fk", (rested.currentRested or 0) / 1000) or tostring(rested.currentRested or 0)
    return string.format("|cff%s%s XP|r", textHex, curK)
end
ForeverAlts.FmtRestedPool = FmtRestedPool

local function FmtRestedBonus(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local readyHex = (t and t.readyHex) or "55e39a"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    if ForeverAlts.IsRetail and ForeverAlts:IsRetail() then
        return string.format("|cff%s+0%%|r", mutedHex)
    end
    local rank = (rested and rested.perkRank) or (ForeverAlts.GetWellRestedRank and ForeverAlts:GetWellRestedRank(char)) or 0
    local pct = rank * 4
    if rank > 0 then
        return string.format("|cff%s+%d%% (R%d)|r", readyHex, pct, rank)
    else
        return string.format("|cff%s+0%% (R0)|r", mutedHex)
    end
end
ForeverAlts.FmtRestedBonus = FmtRestedBonus

local function FmtRestedCap(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local textHex = (t and (t.textHex or t.primaryHex)) or "f4ead2"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    local capPct = (rested and rested.maxPercent) or 150
    local capK = (rested.maxRested or 0) >= 1000 and string.format("%.1fk", (rested.maxRested or 0) / 1000) or tostring(rested.maxRested or 0)
    return string.format("|cff%s%s (%d%%)|r", textHex, capK, capPct)
end
ForeverAlts.FmtRestedCap = FmtRestedCap

local function FmtRestedBar(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local dimHex = (t and t.dimHex) or "8896ab"
    local highlightHex = (t and t.highlightHex) or "ffffff"
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    if not char then return string.format("|cff%s[==========]|r |cff%s---|r", dimHex, mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s[==========]|r |cff%sMAX|r", dimHex, highlightHex)
    end

    local isFull = rested.isFull
    local ratio = math.min(1.0, math.max(0, rested.ratio or 0))
    local fill = math.min(8, math.max(0, math.floor(ratio * 8)))
    local empty = 8 - fill
    local fillChar = isFull and "#" or "="
    local fillStr = string.rep(fillChar, fill)
    local emptyStr = string.rep(".", empty)
    local est = rested.isEstimate and "~" or ""
    local capPct = math.floor(ratio * 100)
    local barColor = isFull and ((t and t.pendingHex) or "f59e0b") or ((t and (t.accentHex or t.primaryHex)) or "22d3ee")
    local labelColor = isFull and ((t and t.pendingHex) or "f59e0b") or ((t and (t.textHex or t.primaryHex)) or "f4ead2")

    if isFull then
        return string.format("|cff%s[|r|cff%s%s|r|cff%s]|r |cff%s100%% (Capped)|r",
            dimHex, barColor, fillStr, dimHex, labelColor)
    end

    return string.format("|cff%s[|r|cff%s%s|r|cff%s%s|r|cff%s]|r |cff%s%s%d%% of Cap|r",
        dimHex, barColor, fillStr, dimHex, emptyStr, dimHex, labelColor, est, capPct)
end
ForeverAlts.FmtRestedBar = FmtRestedBar

local function FmtTimeToCap(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local textHex = (t and (t.textHex or t.primaryHex)) or "f4ead2"
    local pendingHex = (t and t.pendingHex) or "f59e0b"
    local blockedHex = (t and t.blockedHex) or "ef4444"

    if not char then return string.format("|cff%s---|r", mutedHex) end

    local maxLevel = ForeverAlts.GetMaxLevel and ForeverAlts:GetMaxLevel() or 60
    local level = char.level or 1
    if level >= maxLevel then
        return string.format("|cff%sMAX LEVEL|r", mutedHex)
    end

    local now = time()
    local lastSeen = char.lastUpdate or char.logoutTime or char.lastSeen or now
    local unseenDays = math.floor((now - lastSeen) / 86400)
    local staleDays = (ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.staleDays)) or 30

    if unseenDays >= staleDays or char.isStale then
        return string.format("|cff%sUnseen %dd|r", mutedHex, math.max(unseenDays, 1))
    end

    local rested = ForeverAlts:GetRestedData(char, false, now)
    local wastedSec, wastedXP = ForeverAlts:GetRestedWaste(char, now, rested)

    if rested and rested.isFull then
        if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
            local wasteStr = ForeverAlts:FormatWasteShort(wastedXP)
            return string.format("|cff%s[+%s WASTED]|r", blockedHex, wasteStr)
        else
            return string.format("|cff%s[CAPPED]|r", pendingHex)
        end
    end

    if rested and not rested.isMaxLevel then
        local est = rested.isEstimate and "~" or ""
        local sec = rested.timeToFull or rested.timeLeftSec or 0
        local dur
        if sec > 0 then
            local days = math.floor(sec / 86400)
            local hours = math.floor((sec % 86400) / 3600)
            local mins = math.floor((sec % 3600) / 60)
            if days > 0 then
                if mins > 0 then
                    dur = string.format("%dd %dh %dm", days, hours, mins)
                else
                    dur = string.format("%dd %dh", days, hours)
                end
            elseif hours > 0 then
                dur = string.format("%dh %dm", hours, mins)
            elseif mins > 0 then
                dur = string.format("%dm", mins)
            else
                dur = "<1m"
            end
        else
            dur = rested.timeLeftStr or "---"
        end
        return string.format("|cff%s%s%s|r", textHex, est, dur)
    end

    return string.format("|cff%s---|r", mutedHex)
end
ForeverAlts.FmtTimeToCap = FmtTimeToCap

local function FmtRate(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local dimHex = (t and t.dimHex) or "8896ab"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    local s = rested.isResting and "+5.0%/8h" or "+1.25%/8h"
    return string.format("|cff%s%s|r", dimHex, s)
end
ForeverAlts.FmtRate = FmtRate

local function FmtRestLoc(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local readyHex = (t and t.readyHex) or "55e39a"
    local dangerHex = (t and t.blockedHex) or "ff6b6b"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    if ForeverAlts.IsRestedIgnored and ForeverAlts:IsRestedIgnored(char) then
        return string.format("|cff%sBank|r", mutedHex)
    end
    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    local park = ForeverAlts.GetRestParkStatus and ForeverAlts:GetRestParkStatus(char)
    if park == "CITY" then
        return "|cff5aaeffCity|r"
    elseif park == "INN" then
        return string.format("|cff%sInn|r", readyHex)
    else
        return string.format("|cff%sWild!|r", dangerHex)
    end
end
ForeverAlts.FmtRestLoc = FmtRestLoc

local function FmtXPHour(charOrSelf, charOrTheme, maybeTheme)
    local char, t = ResolveCharTheme(charOrSelf, charOrTheme, maybeTheme)
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local dimHex = (t and t.dimHex) or "ffd34e"
    if not char then return string.format("|cff%s---|r", mutedHex) end

    local rested = ForeverAlts:GetRestedData(char)
    if not rested or rested.isMaxLevel then
        return string.format("|cff%s---|r", mutedHex)
    end
    local xpPerHour = math.floor((rested.ratePerSec or 0) * 3600 + 0.5)
    if xpPerHour <= 0 then
        return string.format("|cff%s---|r", mutedHex)
    end
    return string.format("|cff%s+%s/h|r", dimHex, ForeverAlts:FormatNumber(xpPerHour))
end
ForeverAlts.FmtXPHour = FmtXPHour

-- Tab 4 Profession Formatters
local function FmtProf1(char, t)
    t = t or ForeverAlts:GetTheme()
    local profs = char.professions and char.professions.primary
    local p = profs and profs[1]
    if not p then return string.format("|cff%s---|r", t.mutedHex or "a9a08c") end
    local m = ForeverAlts:GetProfessionMilestoneInfo(char, p)
    if m and m.canTrainNext and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d / %d [TRAIN]|r", t.readyHex or "55e39a", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and m.levelBottleneck then
        return string.format("|cff%s%s: %d / %d [Req Lvl %d]|r", t.pendingHex or "ffb547", p.name or "Prof", p.rank or 0, p.maxRank or 0, m.nextReqLevel or 20)
    elseif m and m.nearLP then
        return string.format("|cff%s%s: %d / %d [LP SOON]|r", t.accentHex or "57d6e8", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and m.nearCap then
        return string.format("|cff%s%s: %d / %d [CAP SOON]|r", t.pendingHex or "ffb547", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and (m.isDone or (m.isMilestoneHit and m.rank == m.maxRank)) then
        return string.format("|cff%s%s: %d / %d [DONE]|r", t.accentHex or "57d6e8", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    else
        return string.format("|cff%s%s: %d / %d|r", t.textHex or t.primaryHex, p.name or "Prof", p.rank or 0, p.maxRank or 0)
    end
end

local function FmtProf2(char, t)
    t = t or ForeverAlts:GetTheme()
    local profs = char.professions and char.professions.primary
    local p = profs and profs[2]
    if not p then return string.format("|cff%s---|r", t.mutedHex or "a9a08c") end
    local m = ForeverAlts:GetProfessionMilestoneInfo(char, p)
    if m and m.canTrainNext and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d / %d [TRAIN]|r", t.readyHex or "55e39a", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and m.levelBottleneck then
        return string.format("|cff%s%s: %d / %d [Req Lvl %d]|r", t.pendingHex or "ffb547", p.name or "Prof", p.rank or 0, p.maxRank or 0, m.nextReqLevel or 20)
    elseif m and m.nearLP then
        return string.format("|cff%s%s: %d / %d [LP SOON]|r", t.accentHex or "57d6e8", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and m.nearCap then
        return string.format("|cff%s%s: %d / %d [CAP SOON]|r", t.pendingHex or "ffb547", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    elseif m and (m.isDone or (m.isMilestoneHit and m.rank == m.maxRank)) then
        return string.format("|cff%s%s: %d / %d [DONE]|r", t.accentHex or "57d6e8", p.name or "Prof", p.rank or 0, p.maxRank or 0)
    else
        return string.format("|cff%s%s: %d / %d|r", t.textHex or t.primaryHex, p.name or "Prof", p.rank or 0, p.maxRank or 0)
    end
end

local function FmtSecProf(char, t)
    t = t or ForeverAlts:GetTheme()
    local secs = char.professions and char.professions.secondary
    if not secs or #secs == 0 then return string.format("|cff%s---|r", t.mutedHex or "a9a08c") end
    local parts = {}
    for _, s in ipairs(secs) do
        local shortName = s.name:sub(1, 4)
        table.insert(parts, string.format("%s: %d / %d", shortName, s.rank or 0, s.maxRank or 75))
    end
    return string.format("|cff%s%s|r", t.dimHex, table.concat(parts, ", "))
end

-- Tab 5 Economy & Location Formatters
local function FmtGoldLong(char, t)
    t = t or ForeverAlts:GetTheme()
    local money = char.money or 0
    local isStale = ForeverAlts.IsCharStale and ForeverAlts:IsCharStale(char)
    local formatted = ForeverAlts:FormatMoney(money, true)
    if isStale then
        return string.format("%s |cff%s[STALE]|r", formatted, t.blockedHex or "ff6b6b")
    end
    return formatted
end

local function FmtGoldCoins(char, t)
    local money = char and char.money or 0
    return ForeverAlts:FormatCoins(money)
end
ForeverAlts.FmtGoldCoins = FmtGoldCoins

local function FmtWealthShare(char, t)
    t = t or ForeverAlts:GetTheme()
    local summary = ForeverAlts:GetAccountSummary()
    local total = summary.totalGold or 0
    local money = char.money or 0
    local pct = total > 0 and (money / total * 100) or 0
    return string.format("|cff%s%.1f%%|r", t.primaryHex, pct)
end
ForeverAlts.FmtWealthShare = FmtWealthShare

local function FmtLocation(char, t)
    t = t or ForeverAlts:GetTheme()
    local loc = char.location or "Unknown"
    return string.format("|cff%s%s|r", t.dimHex, loc)
end

local function FmtHearth(char, t)
    t = t or ForeverAlts:GetTheme()
    local bind = char.bindLocation or "Unknown"
    return string.format("|cff%s%s|r", t.textHex or t.highlightHex, bind)
end

-- Tab 6 Cooldowns & Lockouts Formatters
local function FmtTradeCooldowns(char, t)
    t = t or ForeverAlts:GetTheme()
    local cds = char.tradeCooldowns
    if not cds or not next(cds) then
        return string.format("|cff%sNO TRADE CDS|r", t.mutedHex or "a9a08c")
    end
    local parts = {}
    local now = time()
    for name, readyAt in pairs(cds) do
        local short = name:gsub("^Transmute: ", "Xm:"):gsub("^Refined ", "")
        short = short:sub(1, 10)
        local rem = readyAt - now
        if rem <= 0 then
            table.insert(parts, string.format("|cff%s%s: READY|r", t.readyHex or "55e39a", short))
        else
            local d = math.floor(rem / 86400)
            local h = math.floor((rem % 86400) / 3600)
            local m = math.floor((rem % 3600) / 60)
            local timStr
            if d > 0 then
                timStr = string.format("%dd %dh", d, h)
            elseif h > 0 then
                timStr = string.format("%dh %dm", h, m)
            else
                timStr = string.format("%dm", m)
            end
            table.insert(parts, string.format("%s: in %s", short, timStr))
        end
    end
    if #parts == 0 then return string.format("|cff%sREADY|r", t.readyHex or "55e39a") end
    return string.format("|cff%s%s|r", t.textHex or t.primaryHex, table.concat(parts, " | "))
end

local function FmtRaidLocks(char, t)
    t = t or ForeverAlts:GetTheme()
    local locks = char.lockouts
    if not locks or not next(locks) then
        return string.format("|cff%sNO ACTIVE LOCKS|r", t.mutedHex or "a9a08c")
    end
    local parts = {}
    local now = time()
    for name, data in pairs(locks) do
        local resetTime = (type(data) == "table" and data.resetTime) or data
        local rem = (resetTime or now) - now
        if rem > 0 then
            local short = name:gsub("^Molten Core", "MC"):gsub("^Blackwing Lair", "BWL"):gsub("^Onyxia's Lair", "Ony"):gsub("^Zul'Gurub", "ZG"):gsub("^Ruins of Ahn'Qiraj", "AQ20"):gsub("^Temple of Ahn'Qiraj", "AQ40"):gsub("^Naxxramas", "Naxx")
            short = short:sub(1, 8)
            local d = math.floor(rem / 86400)
            local h = math.floor((rem % 86400) / 3600)
            local tStr = (d > 0) and string.format("%dd", d) or string.format("%dh", h)
            table.insert(parts, string.format("%s: in %s", short, tStr))
        end
    end
    if #parts == 0 then return string.format("|cff%sNO ACTIVE LOCKS|r", t.mutedHex or "a9a08c") end
    return string.format("|cff%s%s|r", t.dimHex, table.concat(parts, " | "))
end

-- Tab 1 WoW Forever Route Formatters
local function FmtTier(char, t)
    t = t or ForeverAlts:GetTheme()
    local tier = char.tier or "UNASSIGNED"
    if tier == "CORE" then
        return string.format("|cff%s[CORE]|r", t.highlightHex or "ffd34e")
    elseif tier == "RESERVE" then
        return string.format("|cff%s[ALT]|r", t.accentHex or "57d6e8")
    elseif tier == "BANK" then
        return string.format("|cff%s[BANK]|r", t.pendingHex or "ffb547")
    else
        return string.format("|cff%s[---]|r", t.mutedHex or "a9a08c")
    end
end

local function FmtLevelTarget(char, t)
    t = t or ForeverAlts:GetTheme()
    local lvl = char.level or 1
    local tgt = char.target_level or ((char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or (char.tier == "BANK" and 1) or 60)
    if lvl >= tgt then
        return string.format("|cff%s%d/%d*|r", t.readyHex or "55e39a", lvl, tgt)
    else
        return string.format("|cff%s%d|r|cff%s/%d|r", t.textHex or t.primaryHex, lvl, t.dimHex, tgt)
    end
end

local function FmtProfessionsAuto(char, t)
    t = t or ForeverAlts:GetTheme()
    if char.tier == "BANK" then
        return string.format("|cff%sBank Mule|r", t.pendingHex or "ffb547")
    end

    local alertTag = ""
    local alerts = ForeverAlts:GetCharacterProfessionAlerts(char)
    if #alerts > 0 then
        for _, a in ipairs(alerts) do
            if a.type == "TRAIN" then
                alertTag = string.format(" |cff%s%s|r", t.readyHex or "55e39a", a.tag)
                break
            end
        end
    end

    if char.supply_role and char.supply_role ~= "" then
        return string.format("|cff%s%s|r%s", t.textHex or "f4ead2", char.supply_role, alertTag)
    end

    local profs = char.professions and char.professions.primary
    if profs and #profs > 0 then
        local parts = {}
        for _, p in ipairs(profs) do
            local m = ForeverAlts:GetProfessionMilestoneInfo(char, p)
            if m then
                if m.canTrainNext and m.isCappedAtCurrentRank then
                    table.insert(parts, string.format("|cff%s%s %d/%d [TRAIN]|r", t.readyHex or "55e39a", m.abbr, m.rank, m.maxRank))
                elseif m.isDone or (m.isMilestoneHit and m.rank == m.maxRank) then
                    table.insert(parts, string.format("|cff%s%s %d [DONE]|r", t.accentHex or "57d6e8", m.abbr, m.rank))
                else
                    table.insert(parts, string.format("%s %d/%d [%s]", m.abbr, m.rank, m.targetMilestone, m.targetPhase))
                end
            else
                local short = p.name:sub(1, 6)
                table.insert(parts, string.format("%s %d", short, p.rank or 0))
            end
        end
        return table.concat(parts, ", ") .. alertTag
    end
    return string.format("|cff%s---|r", t.mutedHex or "a9a08c")
end
ForeverAlts.FmtProfessionsAuto = FmtProfessionsAuto

local function FmtForeverStatus(char, t)
    t = t or ForeverAlts:GetTheme()
    if char.tier == "BANK" then
        return string.format("|cff%sBank Mule|r", t.pendingHex or "ffb547")
    end
    local lvl = char.level or 1
    local tgt = char.target_level or ((char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or 60)
    if lvl >= tgt then
        return string.format("|cff%sTarget Met (%d)|r", t.readyHex or "55e39a", tgt)
    end
    local rested = ForeverAlts:GetRestedData(char)
    if not rested then return string.format("|cff%sAccruing|r", t.mutedHex or "a9a08c") end
    if rested.isMaxLevel then return string.format("|cff%sMAX LEVEL|r", t.mutedHex or "a9a08c") end
    if rested.isFull then
        local capPct = rested.maxPercent or 150
        local _, wastedXP = ForeverAlts:GetRestedWaste(char, nil, rested)
        if wastedXP and wastedXP > 0 then
            return string.format("|cff%s%d%% Capped* (+%s)|r", t.pendingHex or "ffb547", capPct, ForeverAlts:FormatWasteShort(wastedXP))
        else
            return string.format("|cff%s%d%% Capped*|r", t.highlightHex, capPct)
        end
    end
    local pct = rested.percent or 0
    local est = rested.isEstimate and "~" or ""
    return string.format("|cff%s%d%%%s Rested|r", t.primaryHex, pct, est)
end
ForeverAlts.FmtForeverStatus = FmtForeverStatus

-- Tab 7 Mail Routing & Supply Chain Formatters
local function FmtMailProfessions(char, t)
    t = t or ForeverAlts:GetTheme()
    local profs = char.professions and char.professions.primary
    if not profs or #profs == 0 then
        return string.format("|cff%sNo Primary Skills|r", t.mutedHex or "a9a08c")
    end
    local parts = {}
    for _, p in ipairs(profs) do
        local short = p.name:sub(1, 8)
        table.insert(parts, string.format("%s %d", short, p.rank or 0))
    end
    return table.concat(parts, " · ")
end
ForeverAlts.FmtMailProfessions = FmtMailProfessions

local function FmtMailRoute(char, t)
    t = t or ForeverAlts:GetTheme()
    local role, isOverride, autoRole = ForeverAlts:GetCharacterEffectiveSupplyRole(char)
    local base = isOverride and string.format("|cff%s%s|r", t.highlightHex or "ffd34e", role) or string.format("|cff%s%s|r", t.textHex or "f4ead2", autoRole)
    local tags = {}
    if char.routeCooking then
        table.insert(tags, "|cff55e39a+Cook|r")
    end
    if char.routeFirstAid then
        table.insert(tags, "|cff55e39a+FA|r")
    end
    if char.routeMageScrolls then
        table.insert(tags, "|cff3fc7eb+Scrolls|r")
    end
    if #tags > 0 then
        return base .. " " .. table.concat(tags, " ")
    end
    return base
end
ForeverAlts.FmtMailRoute = FmtMailRoute

local function FmtMailMode(char, t)
    t = t or ForeverAlts:GetTheme()
    local _, isOverride = ForeverAlts:GetCharacterEffectiveSupplyRole(char)
    if isOverride then
        return string.format("|cff%s[OVERRIDE]|r", t.pendingHex or "ffb547")
    else
        return string.format("|cff%s[AUTO]|r", t.accentHex or "57d6e8")
    end
end
ForeverAlts.FmtMailMode = FmtMailMode

local function FmtMailPending(char, t)
    t = t or ForeverAlts:GetTheme()
    if ForeverAlts:IsCurrentPlayer(char) then
        return string.format("|cff%s(Logged In)|r", t.mutedHex or "a9a08c")
    end
    local count, detail = ForeverAlts:GetCharacterPendingMail(char)
    if count > 0 then
        return string.format("|cff%s%d items (%s)|r", t.readyHex or "55e39a", count, detail)
    else
        return string.format("|cff%s---|r", t.mutedHex or "a9a08c")
    end
end
ForeverAlts.FmtMailPending = FmtMailPending

local COLS = {
    [1] = { -- 1: OVERVIEW (Consolidated Dashboard with Dual Circular Gauges)
        { key = "name",       title = "CHARACTER",         w = 30, pw = 280, cpw = 260, mpw = 280, align = "LEFT",   sort = "level",     fmt = FmtName },
        { key = "circleXP",   title = "LVL XP",            w = 8,  pw = 78,  cpw = 70,  mpw = 78,  align = "CENTER", sort = "xp",        fmt = FmtCurXP, mono = true },
        { key = "circleRest", title = "RESTED XP",         w = 9,  pw = 76,  cpw = 70,  mpw = 76,  align = "CENTER", sort = "rested",    fmt = FmtRested, mono = true },
        { key = "details",    title = "TIME TO CAP",       w = 25, pw = 230, cpw = 200, mpw = 230, align = "LEFT",   sort = "timetocap", fmt = FmtTimeToCap },
        { key = "gold",       title = "WEALTH",            w = 15, pw = 160, cpw = 140, mpw = 160, padRight = 16, cpadRight = 12, mpadRight = 16, align = "RIGHT",  sort = "gold",     fmt = FmtGoldCoins, mono = true },
    },
    [2] = { -- 2: FOREVER ROUTE
        { key = "order",     title = "ORDER",             w = 5,  pw = 48,  cpw = 40,  mpw = 38,  align = "CENTER", sort = "rotation",  fmt = FmtRouteOrder, mono = true },
        { key = "name",      title = "CHARACTER",         w = 15, pw = 140, cpw = 125, mpw = 130, align = "LEFT",   sort = "name",      fmt = FmtName },
        { key = "tier",      title = "ROLE",              w = 8,  pw = 65,  cpw = 55,  mpw = 54,  align = "CENTER", sort = "cohort",    fmt = FmtTier },
        { key = "lvlTgt",    title = "LEVEL",             w = 8,  pw = 65,  cpw = 55,  mpw = 54,  align = "CENTER", sort = "level",     fmt = FmtLevelTarget, mono = true },
        { key = "rested",    title = "RESTED XP",         w = 11, pw = 100, cpw = 85,  mpw = 95,  align = "RIGHT",  sort = "rested",    fmt = FmtRested, mono = true },
        { key = "score",     title = "PRIORITY",          w = 9,  pw = 80,  cpw = 70,  mpw = 75,  align = "RIGHT",  sort = "rotation",  fmt = FmtRotationScore, mono = true },
        { key = "eta",       title = "ETA",               w = 8,  pw = 80,  cpw = 0,   mpw = 0,   padRight = 16, cpadRight = 0, align = "RIGHT",  sort = "timetocap", fmt = FmtETA, mono = true },
        { key = "reason",    title = "RECOMMENDATION REASON", w = 30, pw = 525, cpw = 410, mpw = 370, align = "LEFT", sort = "rotation",  fmt = FmtRouteReason },
    },
    [3] = { -- 3: RESTED XP MONITOR (Simplified Numeric Analysis Table)
        { key = "fac",       title = "FAC",         w = 3,  pw = 36,  cpw = 32,  mpw = 30,  align = "CENTER", fmt = FmtFaction },
        { key = "name",      title = "CHARACTER",   w = 15, pw = 140, cpw = 125, mpw = 130, align = "LEFT",   sort = "name",      fmt = FmtName },
        { key = "lvl",       title = "LVL",         w = 3,  pw = 40,  cpw = 35,  mpw = 35,  align = "RIGHT",  sort = "level",     fmt = FmtLevel, padRight = 6, mpadRight = 6, mono = true },
        { key = "curXP",     title = "CURRENT XP",  w = 12, pw = 120, cpw = 0,   mpw = 100, padRight = 8,  mpadRight = 8, align = "RIGHT",  sort = "xp",        fmt = FmtCurXP, mono = true },
        { key = "pool",      title = "RESTED POOL", w = 10, pw = 105, cpw = 90,  mpw = 85,  padRight = 8,  mpadRight = 8, align = "RIGHT",  sort = "pool",      fmt = FmtRestedPool, mono = true },
        { key = "bonus",     title = "XP BONUS",    w = 8,  pw = 75,  cpw = 60,  mpw = 70,  padRight = 6,  mpadRight = 6, align = "RIGHT",  sort = "bonus",     fmt = FmtRestedBonus, mono = true },
        { key = "restBar",   title = "PROGRESS",    w = 14, pw = 130, cpw = 110, mpw = 115, mpadRight = 8, align = "LEFT",   sort = "progress",  fmt = FmtRestedBar },
        { key = "cap",       title = "RESTED CAP",  w = 10, pw = 105, cpw = 90,  mpw = 85,  padRight = 8,  mpadRight = 8, align = "RIGHT",  sort = "cap",       fmt = FmtRestedCap, mono = true },
        { key = "loc",       title = "REST LOC",    w = 6,  pw = 65,  cpw = 50,  mpw = 55,  align = "CENTER", sort = "resting",   fmt = FmtRestLoc },
        { key = "timeToCap", title = "TIME TO CAP", w = 12, pw = 130, cpw = 110, mpw = 115, padRight = 8,  mpadRight = 8, align = "RIGHT",  sort = "timetocap", fmt = FmtTimeToCap, mono = true },
    },
    [4] = { -- 4: PROFESSIONS & MILESTONES
        { key = "fac",       title = "FAC",               w = 3,  pw = 40,  cpw = 36,  mpw = 30,  align = "CENTER", fmt = FmtFaction },
        { key = "name",      title = "CHARACTER",         w = 16, pw = 160, cpw = 135, mpw = 155, align = "LEFT",   sort = "name",     fmt = FmtName },
        { key = "lvl",       title = "LVL",               w = 3,  pw = 50,  cpw = 40,  mpw = 40,  align = "CENTER", sort = "level",    fmt = FmtLevel, mono = true },
        { key = "prof1",     title = "PRIMARY PROF 1",    w = 23, pw = 300, cpw = 220, mpw = 205, align = "LEFT",   sort = "prof",     fmt = FmtProf1 },
        { key = "prof2",     title = "PRIMARY PROF 2",    w = 22, pw = 295, cpw = 220, mpw = 205, align = "LEFT",   fmt = FmtProf2 },
        { key = "sec",       title = "SECONDARY SKILLS",  w = 18, pw = 250, cpw = 180, mpw = 180, align = "LEFT",   fmt = FmtSecProf },
    },
    [5] = { -- 5: ECONOMY & WEALTH
        { key = "fac",       title = "FAC",               w = 3,  pw = 40,  cpw = 36,  mpw = 30,  align = "CENTER", fmt = FmtFaction },
        { key = "name",      title = "CHARACTER",         w = 16, pw = 160, cpw = 135, mpw = 155, align = "LEFT",   sort = "name",     fmt = FmtName },
        { key = "lvl",       title = "LVL",               w = 3,  pw = 50,  cpw = 40,  mpw = 40,  align = "CENTER", sort = "level",    fmt = FmtLevel, mono = true },
        { key = "gold",      title = "GOLD & SILVER",     w = 14, pw = 200, cpw = 160, mpw = 175, padRight = 32, cpadRight = 20, align = "RIGHT",  sort = "gold",     fmt = FmtGoldLong, mono = true },
        { key = "location",  title = "LAST ZONE",         w = 18, pw = 310, cpw = 220, mpw = 205, align = "LEFT",   sort = "location", fmt = FmtLocation },
        { key = "hearth",    title = "HEARTHSTONE",       w = 18, pw = 330, cpw = 230, mpw = 210, align = "LEFT",   sort = "hearth",   fmt = FmtHearth },
    },
    [6] = { -- 6: WORLD & INSTANCE LOCKS (Consolidated Cooldowns, Locks, Zones & Hearths)
        { key = "fac",       title = "FAC",               w = 3,  pw = 36,  cpw = 32,  mpw = 30,  align = "CENTER", fmt = FmtFaction },
        { key = "name",      title = "CHARACTER",         w = 15, pw = 140, cpw = 125, mpw = 135, align = "LEFT",   sort = "name",     fmt = FmtName },
        { key = "lvl",       title = "LVL",               w = 3,  pw = 40,  cpw = 35,  mpw = 35,  align = "CENTER", sort = "level",    fmt = FmtLevel, mono = true },
        { key = "tradeCd",   title = "COOLDOWNS",         w = 18, pw = 220, cpw = 160, mpw = 175, align = "LEFT",   sort = "cooldown", fmt = FmtTradeCooldowns, mono = true },
        { key = "raidLocks", title = "RAID LOCKS",        w = 18, pw = 220, cpw = 160, mpw = 175, align = "LEFT",   sort = "cooldown", fmt = FmtRaidLocks },
        { key = "location",  title = "LAST ZONE",         w = 16, pw = 200, cpw = 150, mpw = 140, align = "LEFT",   sort = "location", fmt = FmtLocation },
        { key = "hearth",    title = "HEARTHSTONE",       w = 15, pw = 190, cpw = 140, mpw = 130, align = "LEFT",   sort = "hearth",   fmt = FmtHearth },
    },
    [7] = { -- 7: MAIL ROUTING & SUPPLY CHAIN
        { key = "fac",       title = "FAC",                 w = 3,  pw = 40,  cpw = 36,  mpw = 30,  align = "CENTER", fmt = FmtFaction },
        { key = "name",      title = "CHARACTER",           w = 16, pw = 160, cpw = 130, mpw = 150, align = "LEFT",   sort = "name",     fmt = FmtName },
        { key = "tier",      title = "ROLE",                w = 8,  pw = 65,  cpw = 55,  mpw = 54,  align = "CENTER", sort = "cohort",   fmt = FmtTier },
        { key = "profs",     title = "PROFESSIONS",         w = 20, pw = 240, cpw = 175, mpw = 160, align = "LEFT",   sort = "prof",     fmt = FmtMailProfessions },
        { key = "route",     title = "ASSIGNED MATERIALS",  w = 24, pw = 280, cpw = 210, mpw = 195, align = "LEFT",   sort = "supply",   fmt = FmtMailRoute },
        { key = "mode",      title = "MODE",                w = 8,  pw = 110, cpw = 90,  mpw = 85,  align = "CENTER", fmt = FmtMailMode },
        { key = "pending",   title = "BAGS READY",          w = 15, pw = 205, cpw = 145, mpw = 140, align = "RIGHT",  fmt = FmtMailPending, mono = true },
    },
    [8] = {}, -- 8: SETTINGS & PREFERENCES (Embedded Panel)
    [10] = {}, -- 10: BAGS & BANK (Embedded Panel)
}

local columnCache = {}

function ForeverAlts:InvalidateColumnCache()
    wipe(columnCache)
end

function ForeverAlts:GetColumns(activeTab)
    activeTab = tonumber(activeTab) or 1
    local tabCols
    if activeTab == 1 and ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode == "table" then
        tabCols = COLS[3]
    else
        tabCols = COLS[activeTab] or COLS[1]
    end
    if not self:IsCompact() and not mainFrame then
        return tabCols
    end

    local overviewSuffix = (activeTab == 1 and ("_" .. tostring(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode or "gauges"))) or ""
    local cacheKey = tostring(activeTab) .. (mainFrame and "_m" or "") .. (self:IsCompact() and "_c" or "") .. overviewSuffix
    if columnCache[cacheKey] then
        return columnCache[cacheKey]
    end

    local filtered = {}
    for _, col in ipairs(tabCols) do
        if mainFrame then
            if col.mpw and col.mpw > 0 then
                table.insert(filtered, col)
            elseif col.mpw == nil and (col.cpw == nil or col.cpw > 0) then
                table.insert(filtered, col)
            end
        elseif self:IsCompact() then
            if col.cpw and col.cpw > 0 then
                table.insert(filtered, col)
            elseif col.cpw == nil and col.key ~= "xp" and col.key ~= "curXP" and col.key ~= "eta" then
                table.insert(filtered, col)
            end
        end
    end
    columnCache[cacheKey] = filtered
    return filtered
end

function ForeverAlts:ToggleOverviewMode()
    if not (ForeverAltsDB and ForeverAltsDB.settings) then return end
    if ForeverAltsDB.settings.overviewMode == "table" then
        ForeverAltsDB.settings.overviewMode = "gauges"
    else
        ForeverAltsDB.settings.overviewMode = "table"
    end
    self:InvalidateColumnCache()
    PlayRetroSound()
    self:Render()
end

function ForeverAlts:SetOverviewMode(mode)
    if not (ForeverAltsDB and ForeverAltsDB.settings) then return end
    if mode ~= "table" and mode ~= "gauges" then
        mode = "gauges"
    end
    ForeverAltsDB.settings.overviewMode = mode
    self:InvalidateColumnCache()
    self:Render()
end

function ForeverAlts:GetLineWidth()
    local targetW = (mainFrame and (mainFrame:GetWidth() - 24)) or (self:IsCompact() and 876 or 1126)
    local charW = self:GetCharWidth()
    if not charW or charW < 4 or charW > 25 then
        charW = DEFAULT_FONT_SIZE * 0.54
    end
    return math.max(20, math.floor(targetW / charW))
end

function ForeverAlts:GetBorderLine(isDouble)
    local char = isDouble and "=" or "-"
    local targetW = (mainFrame and (mainFrame:GetWidth() - 24)) or (self:IsCompact() and 876 or 1126)
    return self:GetBarString(char, targetW)
end

function ForeverAlts:UpdateBorders()
    -- Deprecated in Modern UI v2
end

-- ----------------------------------------------------------------------------
-- Modern Frame Layout & Sizing
-- ----------------------------------------------------------------------------
function ForeverAlts:ApplyLayoutSize()
    if not mainFrame then return end
    mainFrame:SetSize(1440, 800)
end

-- ----------------------------------------------------------------------------
-- Tab 3 Rested XP Calculation Tooltip
-- ----------------------------------------------------------------------------
function ForeverAlts:ShowRestedTooltip(ownerOrChar, maybeChar)
    local owner, char
    if maybeChar ~= nil then
        owner = ownerOrChar
        char = maybeChar
    else
        owner = ownerOrChar
        char = ownerOrChar and ownerOrChar.charData
    end
    if not char then return end

    local rested = self:GetRestedData(char)
    local xpData = self:GetLevelProgressData(char)

    GameTooltip:SetOwner(owner, "ANCHOR_TOP")

    local coloredName = self:ColorizePlayerName(char.fullName or char.name, char.classFile)
    local lvlStr = string.format("Level %d %s", char.level or 1, char.className or char.class or "")
    GameTooltip:AddLine(string.format("%s |cffa9a08c(%s)|r", coloredName, lvlStr), 1, 1, 1)

    if char.location and char.location ~= "" then
        GameTooltip:AddLine(string.format("Location: |cffffffff%s|r", char.location), 0.8, 0.8, 0.8)
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cffffd34e--- LEVEL PROGRESS ---|r")
    if xpData and not xpData.isMaxLevel then
        GameTooltip:AddDoubleLine("Current XP:", string.format("|cffffffff%s / %s (%d%%)|r", self:FormatNumber(xpData.curXP), self:FormatNumber(xpData.maxXP), xpData.percent or 0))
        GameTooltip:AddDoubleLine("Needed to Level:", string.format("|cffffffff%s XP|r", self:FormatNumber(xpData.remainingXP)))
    else
        GameTooltip:AddLine("|cffa9a08cCharacter is at maximum level.|r")
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cffffd34e--- RESTED XP BREAKDOWN ---|r")
    if rested and not rested.isMaxLevel then
        GameTooltip:AddDoubleLine("Rested XP Pool:", string.format("|cffffffff%s XP|r (|cff57d6e8%d%% of level|r)", self:FormatNumber(rested.currentRested or 0), rested.percent or 0))
        GameTooltip:AddDoubleLine("Rested XP Cap:", string.format("|cffffffff%s XP|r (|cff57d6e8%d%% max cap|r)", self:FormatNumber(rested.maxRested or 0), rested.maxPercent or 150))

        local ratio = math.min(1.0, math.max(0, rested.ratio or 0))
        GameTooltip:AddDoubleLine("Cap Progress:", string.format("|cffffffff%d%% of Cap|r", math.floor(ratio * 100)))

        local rank = rested.perkRank or self:GetWellRestedRank(char)
        if not self:IsRetail() then
            local speedBonus = rank * 4
            GameTooltip:AddDoubleLine("Well Rested Perk:", string.format("|cff55e39aRank %d/5 (+%d%% speed, %d%% cap)|r", rank, speedBonus, rested.maxPercent or 150))
        end

        local locStr = (char.loggedOutInRestZone or char.isResting) and "|cff55e39aInn / City (+5.0%/8h)|r" or "|cffa9a08cWilderness (+1.25%/8h)|r"
        GameTooltip:AddDoubleLine("Rest State:", locStr)

        local xpPerHour = math.floor((rested.ratePerSec or 0) * 3600 + 0.5)
        if xpPerHour > 0 then
            GameTooltip:AddDoubleLine("Accumulation Rate:", string.format("|cffffffff+%s XP/hour|r", self:FormatNumber(xpPerHour)))
        end

        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cffffd34e--- CAP & OVERFLOW ANALYSIS ---|r")
        if rested.isFull then
            local wastedSec, wastedXP, _, timeStr = self:GetRestedWaste(char)
            if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
                GameTooltip:AddDoubleLine("Status:", "|cffff6b6b[OVERFLOWING / WASTING XP]|r")
                GameTooltip:AddDoubleLine("Time Capped:", string.format("|cffffffff%s ago|r", timeStr or "0m"))
                GameTooltip:AddDoubleLine("Wasted Rested XP:", string.format("|cffff6b6b~%s XP lost|r", self:FormatNumber(wastedXP)))
            else
                GameTooltip:AddDoubleLine("Status:", "|cffffb547[AT RESTED CAP]|r")
                GameTooltip:AddDoubleLine("Action:", "|cff55e39aReady to play! Log in to consume rested XP.|r")
            end
        else
            GameTooltip:AddDoubleLine("Status:", "|cff55e39a[ACCRUING RESTED XP]|r")
            GameTooltip:AddDoubleLine("Time to Cap:", string.format("|cffffffff%s|r", rested.timeLeftStr or "---"))
            if rested.fullDate and rested.fullDate ~= "N/A" and rested.fullDate ~= "Ready Now" then
                GameTooltip:AddDoubleLine("Cap Date & Time:", string.format("|cffffffff%s|r", rested.fullDate))
            end
            local needed = math.max(0, (rested.maxRested or 0) - (rested.currentRested or 0))
            GameTooltip:AddDoubleLine("XP Needed to Cap:", string.format("|cffffffff%s XP|r", self:FormatNumber(needed)))
        end
    else
        GameTooltip:AddLine("|cffa9a08cRested XP does not accumulate at max level.|r")
    end

    GameTooltip:Show()
end

local function SetFramePropagateKeyboard(target, propagate)
    if not target or not target.SetPropagateKeyboardInput then return end
    if InCombatLockdown and InCombatLockdown() then return end
    pcall(target.SetPropagateKeyboardInput, target, propagate and true or false)
end

local function ConsumeKeyAndRestore(target)
    SetFramePropagateKeyboard(target, false)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            SetFramePropagateKeyboard(target, true)
        end)
    end
end

-- ============================================================================
-- Modern v2 Main Frame Construction (Design System v2: 1440x800)
-- ============================================================================
function ForeverAlts:CreateModernMainFrame()
    if mainFrame and mainFrame.rowFrames and #mainFrame.rowFrames > 0 then
        rowFrames = mainFrame.rowFrames
        return mainFrame
    end
    if _G["ForeverAltsMainFrame"] and _G["ForeverAltsMainFrame"].rowFrames and #_G["ForeverAltsMainFrame"].rowFrames > 0 then
        mainFrame = _G["ForeverAltsMainFrame"]
        self.mainFrame = mainFrame
        rowFrames = mainFrame.rowFrames
        return mainFrame
    end

    local frame = _G["ForeverAltsMainFrame"] or CreateFrame("Frame", "ForeverAltsMainFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame.isLegacyUI = false
    frame:Hide()
    frame:SetSize(1440, 800)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    local foundSpecial = false
    if UISpecialFrames then
        for _, name in ipairs(UISpecialFrames) do
            if name == "ForeverAltsMainFrame" then
                foundSpecial = true
                break
            end
        end
        if not foundSpecial then
            tinsert(UISpecialFrames, "ForeverAltsMainFrame")
        end
    end

    -- Restore saved window scale & position
    local s = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
    frame:SetScale(s)
    self:RestoreWindowPosition(frame)

    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ForeverAlts:SaveWindowPosition(self)
    end)

    -- Keyboard Navigation (Phase 6: Up/Down arrow selection, Enter and Escape)
    frame:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown and InCombatLockdown() then return end
        if key == "ESCAPE" then
            local popups = {
                "ForeverAltsConfirmPopup",
                "ForeverAltsMailRouteDialog",
                "ForeverAltsCustomRolePopup",
                "ForeverAltsDossierPopup",
                "ForeverAltsHelpPopup",
                "ForeverAltsWhatsNewPopup",
                "ForeverAltsExportPopup",
                "ForeverAltsContextMenu",
                "ForeverAltsChatDropdown",
            }
            for _, pName in ipairs(popups) do
                local popup = _G[pName]
                if popup and popup:IsShown() then
                    ConsumeKeyAndRestore(self)
                    popup:Hide()
                    return
                end
            end
            if self.searchBox and self.searchBox:HasFocus() then
                local text = self.searchBox:GetText()
                if text and text ~= "" then
                    ConsumeKeyAndRestore(self)
                    self.searchBox:SetText("")
                    self.searchBox:ClearFocus()
                    if ForeverAlts.SetFilter then ForeverAlts:SetFilter("") end
                    return
                end
                self.searchBox:ClearFocus()
            end
            if self.promptBox and self.promptBox:HasFocus() then
                local text = self.promptBox:GetText()
                if text and text ~= "" then
                    ConsumeKeyAndRestore(self)
                    self.promptBox:SetText("")
                    self.promptBox:ClearFocus()
                    return
                end
                self.promptBox:ClearFocus()
            end
            ConsumeKeyAndRestore(self)
            ForeverAlts:Toggle(false)
            return
        end

        if (self.searchBox and self.searchBox:HasFocus())
            or (self.promptBox and self.promptBox:HasFocus()) then
            SetFramePropagateKeyboard(self, true)
            return
        end

        if key == "UP" or key == "DOWN" then
            ConsumeKeyAndRestore(self)
            ForeverAlts:NavigateSelection(key == "UP" and -1 or 1)
        elseif key == "ENTER" then
            local char = ForeverAlts:GetSelectedOrCurChar()
            if char and ForeverAlts:IsCompact() then
                ConsumeKeyAndRestore(self)
                ForeverAlts:ShowDossierPopup(char)
            else
                SetFramePropagateKeyboard(self, true)
                if char then
                    ForeverAlts:UpdateDetailPanel(char)
                    ForeverAlts:Render()
                end
            end
        else
            SetFramePropagateKeyboard(self, true)
        end
    end)

    frame:SetScript("OnKeyUp", function(self)
        SetFramePropagateKeyboard(self, true)
    end)
    SetFramePropagateKeyboard(frame, true)

    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    local bgR, bgG, bgB, bgA = self:Hex("bg")
    local lineR, lineG, lineB, lineA = self:Hex("line")
    local panelR, panelG, panelB, panelA = self:Hex("panel")
    local raisedR, raisedG, raisedB, raisedA = self:Hex("raised")
    local brandR, brandG, brandB = self:Hex("brand")
    local warnR, warnG, warnB = self:Hex("warn")
    local fillR, fillG, fillB = self:Hex("fill")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")

    if frame.SetBackdropColor then frame:SetBackdropColor(bgR, bgG, bgB, bgA) end
    if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

    mainFrame = frame
    self.mainFrame = frame
    _G["ForeverAltsMainFrame"] = frame

    -- 1. Top Bar (48px)
    local topBar = CreateFrame("Frame", "ForeverAltsTopBar", frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    topBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    topBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    topBar:SetHeight(48)
    topBar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if topBar.SetBackdropColor then topBar:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if topBar.SetBackdropBorderColor then topBar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    frame.topBar = topBar

    -- Logo text
    local logoText = topBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(logoText, 19, "OUTLINE")
    logoText:SetPoint("LEFT", topBar, "LEFT", 18, 0)
    logoText:SetText("ForeverAlts")
    logoText:SetTextColor(brandR, brandG, brandB)
    frame.logoText = logoText
    frame.titleText = logoText

    -- Search EditBox
    local searchBox = CreateFrame("EditBox", "ForeverAltsSearchEditBox", topBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    searchBox:SetSize(340, 28)
    searchBox:SetPoint("LEFT", logoText, "RIGHT", 24, 0)
    searchBox:SetAutoFocus(false)
    searchBox:EnableMouse(true)
    searchBox:SetTextInsets(8, 8, 2, 2)
    self:SetWidgetFont(searchBox, 13)
    searchBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if searchBox.SetBackdropColor then searchBox:SetBackdropColor(raisedR, raisedG, raisedB, raisedA) end
    if searchBox.SetBackdropBorderColor then searchBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

    local searchPlaceholder = searchBox:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(searchPlaceholder, 13, "")
    searchPlaceholder:SetPoint("LEFT", searchBox, "LEFT", 8, 0)
    searchPlaceholder:SetText("Search name, class, profession...")
    searchPlaceholder:SetTextColor(mutedR, mutedG, mutedB)
    searchBox.placeholder = searchPlaceholder

    searchBox:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        if #text > 0 then
            self.placeholder:Hide()
        else
            self.placeholder:Show()
        end
        if ForeverAlts.SetFilter then
            ForeverAlts:SetFilter(text)
        end
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        local curText = self:GetText()
        if curText and curText ~= "" then
            self:SetText("")
            self:ClearFocus()
            if ForeverAlts.SetFilter then
                ForeverAlts:SetFilter("")
            end
        else
            self:ClearFocus()
            ForeverAlts:Toggle(false)
        end
    end)
    searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    frame.searchBox = searchBox

    -- Top Bar Action Buttons
    local btnClose = CreateRetroButton(topBar, "[ X ]", 28, 22, function()
        ForeverAlts:Toggle(false)
    end)
    btnClose:SetPoint("RIGHT", topBar, "RIGHT", -14, 0)
    frame.btnClose = btnClose

    local btnHelp = CreateRetroButton(topBar, "Help", 50, 22, function()
        ForeverAlts:ShowHelpPopup()
    end)
    btnHelp:SetPoint("RIGHT", btnClose, "LEFT", -8, 0)
    frame.btnHelp = btnHelp

    local selChar = ForeverAlts:GetSelectedOrCurChar()
    local initPerkRank = ForeverAlts:GetWellRestedRank(selChar)
    local initCharLp = ForeverAlts:CalculateCharacterLP(selChar)
    local initCharLpStr = ForeverAlts.FormatLP and ForeverAlts:FormatLP(initCharLp) or tostring(initCharLp)
    local btnPerk = CreateRetroButton(topBar, string.format("[ WELL RESTED: R%d · %s LP ]", initPerkRank, initCharLpStr), 170, 22, function(self)
        local curChar = ForeverAlts:GetSelectedOrCurChar()
        ForeverAlts:CycleWellRestedPerk(curChar)
        if MouseIsOver and MouseIsOver(self) and self:GetScript("OnEnter") then
            self:GetScript("OnEnter")(self)
        end
        ForeverAlts:Render()
    end)
    btnPerk:SetPoint("RIGHT", btnHelp, "LEFT", -8, 0)
    btnPerk:SetScript("OnEnter", function(self)
        local curT = ForeverAlts:GetTheme()
        if self.SetBackdropColor then self:SetBackdropColor(curT.rowHover[1], curT.rowHover[2], curT.rowHover[3], 0.8) end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        local curChar = ForeverAlts:GetSelectedOrCurChar()
        local cName = (curChar and (curChar.fullName or curChar.name)) or "Character"
        GameTooltip:AddLine(string.format("%s: Well Rested & Legacy Points", cName), 1, 0.82, 0)
        local r = ForeverAlts:GetWellRestedRank(curChar)
        local charLP, lpReasons = ForeverAlts:CalculateCharacterLP(curChar)
        local lpData = ForeverAlts:CalculateAccountLP()
        GameTooltip:AddLine(string.format("Well Rested Perk: |cffffffffRank %d / 5|r", r), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rest Speed Bonus: |cff00ff66+%d%%|r (accumulates %d%% faster)", r * 4, r * 4), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rested XP Cap: |cff00ff66%d%%|r (standard 150%% + %d%%)", 150 + (r * 6), r * 6), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format("Character Legacy Points: |cffe8b64a%s LP|r", ForeverAlts:FormatLP(charLP)), 1, 1, 1)
        if #lpReasons > 0 then
            GameTooltip:AddLine(string.format("  Milestones: |cffffffff%s|r", table.concat(lpReasons, ", ")), 0.7, 0.7, 0.7)
        end
        GameTooltip:AddLine(string.format("Account Total LP: |cffffffff%s LP|r (Target: %s)", ForeverAlts:FormatLP(lpData.effectiveLP), lpData.tierName), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click to cycle this alt's perk rank (0-5).", 1, 0.82, 0)
        GameTooltip:AddLine("Commands: |cff00ff66/fa perk [alt] <0-5>|r  |cff00ff66/fa lp|r", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    btnPerk:SetScript("OnLeave", function(self)
        local curT = ForeverAlts:GetTheme()
        local curBg = curT.panelBg or { 0.098, 0.082, 0.047, 0.90 }
        if self.SetBackdropColor then self:SetBackdropColor(curBg[1], curBg[2], curBg[3], 0.75) end
        GameTooltip:Hide()
    end)
    if ForeverAlts:IsRetail() then
        btnPerk:Hide()
    end
    frame.btnPerk = btnPerk

    -- 2. Left Sidebar (210px)
    local sidebar = CreateFrame("Frame", "ForeverAltsSidebar", frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sidebar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -48)
    sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 34)
    sidebar:SetWidth(210)
    sidebar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if sidebar.SetBackdropColor then sidebar:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if sidebar.SetBackdropBorderColor then sidebar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    frame.sidebar = sidebar

    local navDefs = {
        { id = 1, text = "Overview", badge = "7", isOverview = true },
        { id = 4, text = "Professions", badge = nil },
        { id = 6, text = "World & Locks", badge = "3", isWarn = true },
        { id = 7, text = "Mail Routing", badge = "0", isMail = true },
        { id = 10, text = "Bags & Bank", badge = "0", isBags = true },
        { id = 8, text = "Settings", badge = nil, isSettings = true },
    }
    frame.tabButtons = {}
    frame.sidebarNavButtons = {}
    local prevNavBtn = nil
    for _, def in ipairs(navDefs) do
        local thisTabId = def.id
        local navBtn = CreateFrame("Button", nil, sidebar, BackdropTemplateMixin and "BackdropTemplate" or nil)
        navBtn:SetSize(190, 36)
        if not prevNavBtn then
            navBtn:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 10, -14)
        else
            navBtn:SetPoint("TOPLEFT", prevNavBtn, "BOTTOMLEFT", 0, -8)
        end
        navBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })

        local label = navBtn:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(label, 14, "")
        label:SetPoint("LEFT", navBtn, "LEFT", 12, 0)
        label:SetText(def.text)
        navBtn.label = label
        navBtn.tabId = thisTabId
        navBtn.baseText = def.text

        if def.badge or def.isMail or def.isBags then
            local badge = CreateFrame("Frame", nil, navBtn, BackdropTemplateMixin and "BackdropTemplate" or nil)
            local badgeW = math.max(24, (#(def.badge or "0") * 8) + 10)
            badge:SetSize(badgeW, 18)
            badge:SetPoint("RIGHT", navBtn, "RIGHT", -10, 0)
            label:SetPoint("RIGHT", badge, "LEFT", -6, 0)
            label:SetJustifyH("LEFT")
            label:SetWordWrap(false)
            badge:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 }
            })
            if badge.SetBackdropColor then
                if def.isBeta then
                    badge:SetBackdropColor(0.15, 0.45, 0.85, 0.35)
                    badge:SetBackdropBorderColor(0.35, 0.65, 1.0, 0.85)
                elseif def.isOverview or def.isMail then
                    badge:SetBackdropColor(fillR, fillG, fillB, 0.25)
                    badge:SetBackdropBorderColor(fillR, fillG, fillB, 0.6)
                else
                    badge:SetBackdropColor(warnR, warnG, warnB, 0.22)
                    badge:SetBackdropBorderColor(warnR, warnG, warnB, 0.75)
                end
            end
            local badgeText = badge:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(badgeText, 12, "OUTLINE", "mono")
            badgeText:SetPoint("CENTER", 0, 0)
            badgeText:SetText(def.badge or "0")
            if def.isBeta then
                badgeText:SetTextColor(0.45, 0.85, 1.0)
            elseif def.isOverview or def.isMail then
                badgeText:SetTextColor(fillR, fillG, fillB)
            else
                badgeText:SetTextColor(warnR, warnG, warnB)
            end
            badge.text = badgeText
            navBtn.badge = badge
        end

        navBtn:SetScript("OnClick", function()
            ForeverAlts:SwitchTab(thisTabId)
        end)
        navBtn:SetScript("OnEnter", function(self)
            if self.SetBackdropColor then self:SetBackdropColor(raisedR, raisedG, raisedB, 0.6) end
            self.label:SetTextColor(1, 1, 1)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                local bCount = self.badge and self.badge.text and self.badge.text:GetText()
                if self.tabId == 1 then
                    GameTooltip:AddLine(string.format("Overview (%s Characters)", bCount or "0"), 1, 1, 1)
                    GameTooltip:AddLine("Total active characters tracked across all realms and factions with rested XP & wealth.", 0.8, 0.8, 0.8, true)
                elseif self.tabId == 4 then
                    GameTooltip:AddLine("Professions", 1, 1, 1)
                    GameTooltip:AddLine("Track primary and secondary profession skills, skill caps, and recipe discovery.", 0.8, 0.8, 0.8, true)
                elseif self.tabId == 6 then
                    GameTooltip:AddLine(string.format("World & Locks (%s Ready)", bCount or "0"), 1, 1, 1)
                    GameTooltip:AddLine("Trade crafting cooldowns, raid lockouts, last active zones, and hearthstone binds.", 0.8, 0.8, 0.8, true)
                elseif self.tabId == 7 then
                    GameTooltip:AddLine(string.format("Mail Routing (%s Packages)", bCount or "0"), 1, 1, 1)
                    GameTooltip:AddLine("Pending mail packages and supply shipments queued across your alts.", 0.8, 0.8, 0.8, true)
                elseif self.tabId == 10 then
                    GameTooltip:AddLine(string.format("Bags & Bank (%s Empty Slots)", bCount or "0"), 1, 1, 1)
                    GameTooltip:AddLine("Inspect equipped carried bag sizes and bank storage slots across all alts.", 0.8, 0.8, 0.8, true)
                elseif self.tabId == 8 then
                    GameTooltip:AddLine("Settings & Preferences", 1, 1, 1)
                    GameTooltip:AddLine("Configure themes, display options, cohorts, and tracking filters.", 0.8, 0.8, 0.8, true)
                else
                    GameTooltip:AddLine(self.baseText or "Tab", 1, 1, 1)
                end
                GameTooltip:Show()
            end
        end)
        navBtn:SetScript("OnLeave", function(self)
            if GameTooltip then GameTooltip:Hide() end
            local curTab = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
            local active = (curTab == self.tabId)
            if self.SetBackdropColor then
                self:SetBackdropColor(active and raisedR or 0, active and raisedG or 0, active and raisedB or 0, active and 0.85 or 0)
            end
            if self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(active and lineR or 0, active and lineG or 0, active and lineB or 0, active and 0.8 or 0)
            end
            self.label:SetTextColor(active and 1 or mutedR, active and 1 or mutedG, active and 1 or mutedB)
        end)

        table.insert(frame.tabButtons, navBtn)
        table.insert(frame.sidebarNavButtons, navBtn)
        prevNavBtn = navBtn
    end

    -- Pinned Account Wealth Widget at bottom of sidebar
    local wealthWidget = CreateFrame("Frame", "ForeverAltsWealthWidget", sidebar)
    wealthWidget:SetSize(186, 68)
    wealthWidget:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMLEFT", 12, 16)
    wealthWidget:EnableMouse(true)
    frame.wealthWidget = wealthWidget

    local wealthTitle = wealthWidget:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(wealthTitle, 11, "")
    wealthTitle:SetPoint("TOPLEFT", wealthWidget, "TOPLEFT", 0, 0)
    wealthTitle:SetText("Account wealth")
    wealthTitle:SetTextColor(mutedR, mutedG, mutedB)
    wealthWidget.title = wealthTitle

    local wealthTotal = wealthWidget:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(wealthTotal, 16, "OUTLINE")
    wealthTotal:SetPoint("TOPLEFT", wealthTitle, "BOTTOMLEFT", 0, -4)
    wealthTotal:SetText("0c")
    wealthTotal:SetTextColor(textR, textG, textB)
    wealthWidget.total = wealthTotal

    local wealthDelta = wealthWidget:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(wealthDelta, 11, "")
    wealthDelta:SetPoint("TOPLEFT", wealthTotal, "BOTTOMLEFT", 0, -2)
    wealthDelta:SetText("Calculating...")
    wealthDelta:SetTextColor(mutedR, mutedG, mutedB)
    wealthWidget.delta = wealthDelta

    wealthWidget:SetScript("OnEnter", function(wSelf)
        if not GameTooltip then return end
        GameTooltip:SetOwner(wSelf, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Account Wealth Summary", 1, 0.82, 0)
        GameTooltip:AddLine("Sum of liquid currency (Gold, Silver, Copper) across all characters.", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("Does NOT include inventory or item valuation.", 0.45, 0.75, 1, true)
        GameTooltip:AddLine(" ")

        local chars = ForeverAlts:GetCharactersList()
        for _, c in ipairs(chars) do
            local cMoney = c.money or 0
            local cName = ForeverAlts:ColorizePlayerName(c.name, c.classFile)
            local moneyStr = ForeverAlts:FormatMoney(cMoney, true)
            local lvlInfo = c.level and string.format(" |cffa9a08c(L%d)|r", c.level) or ""
            GameTooltip:AddDoubleLine(cName .. lvlInfo, moneyStr, 1, 1, 1, 1, 1, 1)
        end

        GameTooltip:AddLine(" ")
        local summary = ForeverAlts:GetAccountSummary()
        GameTooltip:AddDoubleLine("Total Combined:", ForeverAlts:FormatMoney(summary.totalGold or 0, true), 1, 0.82, 0, 1, 1, 1)

        local d1, d7, d30 = ForeverAlts:GetGoldHistoryDeltas()
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Gold Trend History:", 0.85, 0.85, 0.85)

        local function formatDelta(val)
            if val > 0 then
                return string.format("|cff55e39a+%sg|r", ForeverAlts:FormatNumber(val))
            elseif val < 0 then
                return string.format("|cffff4444-%sg|r", ForeverAlts:FormatNumber(math.abs(val)))
            else
                return "|cffa9a08c±0g|r"
            end
        end

        GameTooltip:AddDoubleLine("Past 24 Hours:", formatDelta(d1), 0.7, 0.7, 0.7, 1, 1, 1)
        GameTooltip:AddDoubleLine("Past 7 Days:", formatDelta(d7), 0.7, 0.7, 0.7, 1, 1, 1)
        GameTooltip:AddDoubleLine("Past 30 Days:", formatDelta(d30), 0.7, 0.7, 0.7, 1, 1, 1)

        GameTooltip:Show()
    end)
    wealthWidget:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    -- 3. Bottom Command Bar (34px)
    local cmdBar = CreateFrame("Frame", "ForeverAltsCmdBar", frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    cmdBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    cmdBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    cmdBar:SetHeight(34)
    cmdBar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if cmdBar.SetBackdropColor then cmdBar:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if cmdBar.SetBackdropBorderColor then cmdBar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    frame.cmdBar = cmdBar

    local cmdPromptIndicator = cmdBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(cmdPromptIndicator, 12, "")
    cmdPromptIndicator:SetPoint("LEFT", cmdBar, "LEFT", 14, 0)
    cmdPromptIndicator:SetText("> Type a command, or try:")
    cmdPromptIndicator:SetTextColor(mutedR, mutedG, mutedB)
    frame.cmdPromptIndicator = cmdPromptIndicator

    local hintChips = {
        { text = "next", cmd = "next" },
        { text = "plan 2", cmd = "plan 2" },
        { text = "unlocked mc", cmd = "unlocked mc" },
        { text = "digest", cmd = "digest" },
    }
    local prevChip = nil
    frame.hintChips = {}
    for _, hc in ipairs(hintChips) do
        local chip = CreateRetroButton(cmdBar, hc.text, #hc.text * 8 + 14, 20, function()
            ForeverAlts:ExecutePromptCommand(hc.cmd)
        end)
        chip.cmd = hc.cmd
        chip.text = hc.text
        if not prevChip then
            chip:SetPoint("LEFT", cmdPromptIndicator, "RIGHT", 8, 0)
        else
            chip:SetPoint("LEFT", prevChip, "RIGHT", 6, 0)
        end
        table.insert(frame.hintChips, chip)
        prevChip = chip
    end

    local legendText = cmdBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(legendText, 11, "")
    legendText:SetPoint("RIGHT", cmdBar, "RIGHT", -14, 0)
    legendText:SetText("Capped means at the XP cap. Losing means XP is being wasted.")
    legendText:SetTextColor(mutedR, mutedG, mutedB)
    frame.legendText = legendText

    local promptBox = CreateFrame("EditBox", "ForeverAltsPromptEditBox", cmdBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    self:SetWidgetFont(promptBox, 13, "", "mono")
    promptBox:SetPoint("LEFT", prevChip, "RIGHT", 10, 0)
    promptBox:SetPoint("RIGHT", legendText, "LEFT", -14, 0)
    promptBox:SetHeight(22)
    promptBox:SetAutoFocus(false)
    promptBox:EnableMouse(true)
    promptBox:SetTextInsets(6, 6, 2, 2)
    promptBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if promptBox.SetBackdropColor then promptBox:SetBackdropColor(raisedR, raisedG, raisedB, 0.75) end
    if promptBox.SetBackdropBorderColor then promptBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    promptBox:SetTextColor(textR, textG, textB)
    frame.promptBox = promptBox

    promptBox:SetScript("OnEditFocusGained", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(brandR, brandG, brandB, 0.9)
        end
    end)
    promptBox:SetScript("OnEditFocusLost", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(lineR, lineG, lineB, lineA)
        end
    end)

    local historyIndex = 0
    promptBox:SetScript("OnEnterPressed", function(self)
        local text = self:GetText() or ""
        self:SetText("")
        historyIndex = 0
        self:ClearFocus()
        ForeverAlts:ExecutePromptCommand(text)
    end)
    promptBox:SetScript("OnEscapePressed", function(self)
        local curText = self:GetText()
        if curText and curText ~= "" then
            self:SetText("")
            self:ClearFocus()
        else
            self:ClearFocus()
            ForeverAlts:Toggle(false)
        end
    end)
    promptBox:SetScript("OnTabPressed", function(self)
        ForeverAlts:AutoCompletePrompt(self)
    end)
    promptBox:SetScript("OnArrowPressed", function(self, key)
        local hist = (ForeverAltsDB and ForeverAltsDB.commandHistory) or {}
        if #hist == 0 then return end
        if key == "UP" then
            if historyIndex == 0 then
                historyIndex = #hist
            elseif historyIndex > 1 then
                historyIndex = historyIndex - 1
            end
            self:SetText(hist[historyIndex] or "")
            self:SetCursorPosition(#self:GetText())
        elseif key == "DOWN" then
            if historyIndex > 0 and historyIndex < #hist then
                historyIndex = historyIndex + 1
                self:SetText(hist[historyIndex] or "")
                self:SetCursorPosition(#self:GetText())
            elseif historyIndex == #hist then
                historyIndex = 0
                self:SetText("")
            end
        end
    end)

    -- 4. Right Detail Panel (340px)
    local detailPanel = CreateFrame("Frame", "ForeverAltsDetailPanel", frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    detailPanel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -56)
    detailPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 42)
    detailPanel:SetWidth(340)
    detailPanel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if detailPanel.SetBackdropColor then detailPanel:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if detailPanel.SetBackdropBorderColor then detailPanel:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    frame.detailPanel = detailPanel

    local detailAvatar = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    detailAvatar:SetSize(44, 44)
    detailAvatar:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 14, -14)
    detailAvatar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if detailAvatar.SetBackdropColor then detailAvatar:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if detailAvatar.SetBackdropBorderColor then detailAvatar:SetBackdropBorderColor(brandR, brandG, brandB, 0.8) end
    local detailAvatarText = detailAvatar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(detailAvatarText, 18, "OUTLINE", "mono")
    detailAvatarText:SetPoint("CENTER", 0, 0)
    detailAvatarText:SetText("1")
    detailAvatarText:SetTextColor(brandR, brandG, brandB)
    detailAvatar.text = detailAvatarText
    detailPanel.avatar = detailAvatar

    local detailName = detailPanel:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(detailName, 20, "OUTLINE")
    detailName:SetPoint("TOPLEFT", detailAvatar, "TOPRIGHT", 10, -2)
    detailName:SetPoint("TOPRIGHT", detailPanel, "TOPRIGHT", -14, -16)
    detailName:SetJustifyH("LEFT")
    detailName:SetWordWrap(false)
    detailName:SetText("Thor")
    detailName:SetTextColor(textR, textG, textB)
    detailPanel.name = detailName

    local detailSub = detailPanel:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(detailSub, 14, "")
    detailSub:SetPoint("TOPLEFT", detailName, "BOTTOMLEFT", 0, -3)
    detailSub:SetPoint("TOPRIGHT", detailName, "BOTTOMRIGHT", 0, -3)
    detailSub:SetJustifyH("LEFT")
    detailSub:SetWordWrap(false)
    detailSub:SetText("Orc Warrior")
    detailSub:SetTextColor(mutedR, mutedG, mutedB)
    detailPanel.sub = detailSub

    local restedCard = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    restedCard:SetPoint("TOPLEFT", detailAvatar, "BOTTOMLEFT", 0, -14)
    restedCard:SetPoint("RIGHT", detailPanel, "RIGHT", -14, 0)
    restedCard:SetHeight(112)
    restedCard:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if restedCard.SetBackdropColor then restedCard:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if restedCard.SetBackdropBorderColor then restedCard:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    detailPanel.restedCard = restedCard

    local rcLP = restedCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(rcLP, 12, "OUTLINE")
    rcLP:SetPoint("TOPRIGHT", restedCard, "TOPRIGHT", -10, -8)
    rcLP:SetText("")
    rcLP:SetTextColor(brandR, brandG, brandB)
    restedCard.lpText = rcLP

    local rcHeader = restedCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(rcHeader, 12, "")
    rcHeader:SetPoint("TOPLEFT", restedCard, "TOPLEFT", 10, -8)
    rcHeader:SetPoint("RIGHT", rcLP, "LEFT", -6, 0)
    rcHeader:SetJustifyH("LEFT")
    rcHeader:SetWordWrap(false)
    rcHeader:SetText("RESTED XP")
    rcHeader:SetTextColor(mutedR, mutedG, mutedB)
    restedCard.header = rcHeader

    local rcStatus = restedCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(rcStatus, 15, "OUTLINE")
    rcStatus:SetPoint("TOPLEFT", rcHeader, "BOTTOMLEFT", 0, -3)
    rcStatus:SetPoint("RIGHT", restedCard, "RIGHT", -10, 0)
    rcStatus:SetJustifyH("LEFT")
    rcStatus:SetWordWrap(false)
    rcStatus:SetText("Capped 3d 4h, ~52k XP wasted")
    rcStatus:SetTextColor(warnR, warnG, warnB)
    restedCard.status = rcStatus

    local rcBarBg = CreateFrame("Frame", nil, restedCard, BackdropTemplateMixin and "BackdropTemplate" or nil)
    rcBarBg:SetHeight(8)
    rcBarBg:SetPoint("TOPLEFT", rcStatus, "BOTTOMLEFT", 0, -4)
    rcBarBg:SetPoint("RIGHT", restedCard, "RIGHT", -10, 0)
    rcBarBg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    if rcBarBg.SetBackdropColor then rcBarBg:SetBackdropColor(lineR, lineG, lineB, 1.0) end
    if rcBarBg.SetBackdropBorderColor then rcBarBg:SetBackdropBorderColor(0, 0, 0, 0) end
    restedCard.barBg = rcBarBg

    local rcBarFill = rcBarBg:CreateTexture(nil, "ARTWORK")
    rcBarFill:SetTexture("Interface\\Buttons\\WHITE8X8")
    rcBarFill:SetPoint("TOPLEFT", rcBarBg, "TOPLEFT", 0, 0)
    rcBarFill:SetPoint("BOTTOMLEFT", rcBarBg, "BOTTOMLEFT", 0, 0)
    rcBarFill:SetWidth(0)
    restedCard.barFill = rcBarFill

    local rcRate = restedCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(rcRate, 11, "")
    rcRate:SetPoint("TOPLEFT", rcBarBg, "BOTTOMLEFT", 0, -4)
    rcRate:SetPoint("RIGHT", restedCard, "RIGHT", -10, 0)
    rcRate:SetJustifyH("LEFT")
    rcRate:SetWordWrap(false)
    rcRate:SetText("Logging in now banks about 38k XP per hour.")
    rcRate:SetTextColor(mutedR, mutedG, mutedB)
    restedCard.rate = rcRate

    local rcPerk = restedCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(rcPerk, 11, "")
    rcPerk:SetPoint("TOPLEFT", rcRate, "BOTTOMLEFT", 0, -3)
    rcPerk:SetPoint("RIGHT", restedCard, "RIGHT", -10, 0)
    rcPerk:SetJustifyH("LEFT")
    rcPerk:SetWordWrap(false)
    rcPerk:SetText("")
    rcPerk:SetTextColor(mutedR, mutedG, mutedB)
    restedCard.perkLine = rcPerk

    restedCard:EnableMouse(true)
    restedCard:SetScript("OnEnter", function(self)
        local curT = ForeverAlts:GetTheme()
        if self.SetBackdropColor then self:SetBackdropColor(curT.rowHover[1], curT.rowHover[2], curT.rowHover[3], 0.45) end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        local selChar = ForeverAlts:GetSelectedOrCurChar()
        local cName = (selChar and (selChar.fullName or selChar.name)) or "Character"
        GameTooltip:AddLine(string.format("%s: Well Rested & Legacy Points", cName), 1, 0.82, 0)
        local r = ForeverAlts:GetWellRestedRank(selChar)
        local charLP, lpReasons = ForeverAlts:CalculateCharacterLP(selChar)
        local lpData = ForeverAlts:CalculateAccountLP()
        GameTooltip:AddLine(string.format("Well Rested Perk: |cffffffffRank %d / 5|r", r), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rest Speed Bonus: |cff00ff66+%d%%|r (accumulates %d%% faster)", r * 4, r * 4), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rested XP Cap: |cff00ff66%d%%|r (standard 150%% + %d%%)", 150 + (r * 6), r * 6), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format("Character Legacy Points: |cffe8b64a%s LP|r", ForeverAlts:FormatLP(charLP)), 1, 1, 1)
        if #lpReasons > 0 then
            GameTooltip:AddLine(string.format("  Milestones: |cffffffff%s|r", table.concat(lpReasons, ", ")), 0.7, 0.7, 0.7)
        end
        GameTooltip:AddLine(string.format("Account Total LP: |cffffffff%s LP|r (Target: %s)", ForeverAlts:FormatLP(lpData.effectiveLP), lpData.tierName), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click to cycle this alt's perk rank (0-5).", 1, 0.82, 0)
        GameTooltip:AddLine("Commands: |cff00ff66/fa perk [alt] <0-5>|r  |cff00ff66/fa lp|r", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    restedCard:SetScript("OnLeave", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
        GameTooltip:Hide()
    end)
    restedCard:SetScript("OnMouseDown", function(self)
        local selChar = ForeverAlts:GetSelectedOrCurChar()
        ForeverAlts:CycleWellRestedPerk(selChar)
        ForeverAlts:UpdateDetailPanel(selChar)
        if MouseIsOver and MouseIsOver(self) and self:GetScript("OnEnter") then
            self:GetScript("OnEnter")(self)
        end
        ForeverAlts:Render()
    end)

    -- 2b. Location, Hearth, Last Seen, Note Card (Phase 6)
    local infoCard = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    infoCard:SetPoint("TOPLEFT", restedCard, "BOTTOMLEFT", 0, -8)
    infoCard:SetPoint("RIGHT", detailPanel, "RIGHT", -14, 0)
    infoCard:SetHeight(106)
    infoCard:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if infoCard.SetBackdropColor then infoCard:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if infoCard.SetBackdropBorderColor then infoCard:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    detailPanel.infoCard = infoCard

    local icHeader = infoCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(icHeader, 12, "")
    icHeader:SetPoint("TOPLEFT", infoCard, "TOPLEFT", 10, -8)
    icHeader:SetText("LOCATION & STATUS")
    icHeader:SetTextColor(mutedR, mutedG, mutedB)
    infoCard.header = icHeader

    local icLoc = infoCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(icLoc, 13, "")
    icLoc:SetPoint("TOPLEFT", icHeader, "BOTTOMLEFT", 0, -3)
    icLoc:SetPoint("RIGHT", infoCard, "RIGHT", -10, 0)
    icLoc:SetJustifyH("LEFT")
    icLoc:SetWordWrap(false)
    icLoc:SetText("Location: Unknown")
    icLoc:SetTextColor(textR, textG, textB)
    infoCard.loc = icLoc

    local icHearth = infoCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(icHearth, 13, "")
    icHearth:SetPoint("TOPLEFT", icLoc, "BOTTOMLEFT", 0, -3)
    icHearth:SetPoint("RIGHT", infoCard, "RIGHT", -10, 0)
    icHearth:SetJustifyH("LEFT")
    icHearth:SetWordWrap(false)
    icHearth:SetText("Hearth: Unknown")
    icHearth:SetTextColor(textR, textG, textB)
    infoCard.hearth = icHearth

    local icSeen = infoCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(icSeen, 13, "")
    icSeen:SetPoint("TOPLEFT", icHearth, "BOTTOMLEFT", 0, -3)
    icSeen:SetPoint("RIGHT", infoCard, "RIGHT", -10, 0)
    icSeen:SetJustifyH("LEFT")
    icSeen:SetWordWrap(false)
    icSeen:SetText("Last seen: Unknown")
    icSeen:SetTextColor(textR, textG, textB)
    infoCard.seen = icSeen

    local icNote = infoCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(icNote, 13, "")
    icNote:SetPoint("TOPLEFT", icSeen, "BOTTOMLEFT", 0, -3)
    icNote:SetPoint("RIGHT", infoCard, "RIGHT", -10, 0)
    icNote:SetJustifyH("LEFT")
    icNote:SetWordWrap(false)
    icNote:SetText("Note: None")
    icNote:SetTextColor(textR, textG, textB)
    infoCard.note = icNote

    -- 2c. Professions & Cooldowns Card (Phase 6)
    local profCard = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    profCard:SetPoint("TOPLEFT", infoCard, "BOTTOMLEFT", 0, -8)
    profCard:SetPoint("RIGHT", detailPanel, "RIGHT", -14, 0)
    profCard:SetHeight(104)
    profCard:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if profCard.SetBackdropColor then profCard:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if profCard.SetBackdropBorderColor then profCard:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    detailPanel.profCard = profCard

    local pcHeader = profCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pcHeader, 12, "")
    pcHeader:SetPoint("TOPLEFT", profCard, "TOPLEFT", 10, -8)
    pcHeader:SetText("PROFESSIONS & COOLDOWNS")
    pcHeader:SetTextColor(mutedR, mutedG, mutedB)
    profCard.header = pcHeader

    local pcPrimary = profCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pcPrimary, 13, "")
    pcPrimary:SetPoint("TOPLEFT", pcHeader, "BOTTOMLEFT", 0, -3)
    pcPrimary:SetPoint("RIGHT", profCard, "RIGHT", -10, 0)
    pcPrimary:SetJustifyH("LEFT")
    pcPrimary:SetWordWrap(false)
    pcPrimary:SetText("Primary: None learned")
    pcPrimary:SetTextColor(textR, textG, textB)
    profCard.primary = pcPrimary

    local pcSecondary = profCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pcSecondary, 13, "")
    pcSecondary:SetPoint("TOPLEFT", pcPrimary, "BOTTOMLEFT", 0, -3)
    pcSecondary:SetPoint("RIGHT", profCard, "RIGHT", -10, 0)
    pcSecondary:SetJustifyH("LEFT")
    pcSecondary:SetWordWrap(false)
    pcSecondary:SetText("Secondary: None learned")
    pcSecondary:SetTextColor(textR, textG, textB)
    profCard.secondary = pcSecondary

    local pcCooldowns = profCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pcCooldowns, 13, "")
    pcCooldowns:SetPoint("TOPLEFT", pcSecondary, "BOTTOMLEFT", 0, -3)
    pcCooldowns:SetPoint("RIGHT", profCard, "RIGHT", -10, 0)
    pcCooldowns:SetJustifyH("LEFT")
    pcCooldowns:SetWordWrap(false)
    pcCooldowns:SetText("Cooldowns: None ready")
    pcCooldowns:SetTextColor(textR, textG, textB)
    profCard.cooldowns = pcCooldowns

    -- 2d. Saved Instances & Lockouts Card (Phase 6)
    local lockCard = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    lockCard:SetPoint("TOPLEFT", profCard, "BOTTOMLEFT", 0, -8)
    lockCard:SetPoint("RIGHT", detailPanel, "RIGHT", -14, 0)
    lockCard:SetHeight(64)
    lockCard:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if lockCard.SetBackdropColor then lockCard:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if lockCard.SetBackdropBorderColor then lockCard:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    detailPanel.lockCard = lockCard

    local lcHeader = lockCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(lcHeader, 12, "")
    lcHeader:SetPoint("TOPLEFT", lockCard, "TOPLEFT", 10, -8)
    lcHeader:SetText("SAVED INSTANCES & LOCKOUTS")
    lcHeader:SetTextColor(mutedR, mutedG, mutedB)
    lockCard.header = lcHeader

    local lcLocks = lockCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(lcLocks, 13, "")
    lcLocks:SetPoint("TOPLEFT", lockCard, "TOPLEFT", 10, -24)
    lcLocks:SetPoint("TOPRIGHT", lockCard, "TOPRIGHT", -10, -24)
    lcLocks:SetJustifyH("LEFT")
    lcLocks:SetJustifyV("TOP")
    lcLocks:SetWordWrap(true)
    if lcLocks.SetMaxLines then lcLocks:SetMaxLines(2) end
    lcLocks:SetText("Lockouts: No active locks")
    lcLocks:SetTextColor(textR, textG, textB)
    lockCard.locks = lcLocks

    -- 3. Mail & Supply Stream Card
    local mailCard = CreateFrame("Frame", nil, detailPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mailCard:SetPoint("TOPLEFT", lockCard, "BOTTOMLEFT", 0, -8)
    mailCard:SetPoint("RIGHT", detailPanel, "RIGHT", -14, 0)
    mailCard:SetHeight(114)
    mailCard:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if mailCard.SetBackdropColor then mailCard:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
    if mailCard.SetBackdropBorderColor then mailCard:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    detailPanel.mailCard = mailCard

    local mcModeBadge = mailCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mcModeBadge, 12, "OUTLINE")
    mcModeBadge:SetPoint("TOPRIGHT", mailCard, "TOPRIGHT", -10, -8)
    mcModeBadge:SetText("[AUTO]")
    mcModeBadge:SetTextColor(fillR, fillG, fillB)
    mailCard.modeBadge = mcModeBadge

    local mcHeader = mailCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mcHeader, 12, "")
    mcHeader:SetPoint("TOPLEFT", mailCard, "TOPLEFT", 10, -8)
    mcHeader:SetPoint("RIGHT", mcModeBadge, "LEFT", -6, 0)
    mcHeader:SetJustifyH("LEFT")
    mcHeader:SetWordWrap(false)
    mcHeader:SetText("MAIL & SUPPLY STREAM")
    mcHeader:SetTextColor(mutedR, mutedG, mutedB)
    mailCard.header = mcHeader

    local mcStream = mailCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mcStream, 13, "OUTLINE")
    mcStream:SetPoint("TOPLEFT", mailCard, "TOPLEFT", 10, -24)
    mcStream:SetPoint("TOPRIGHT", mailCard, "TOPRIGHT", -10, -24)
    mcStream:SetJustifyH("LEFT")
    mcStream:SetJustifyV("TOP")
    mcStream:SetWordWrap(true)
    if mcStream.SetMaxLines then mcStream:SetMaxLines(2) end
    mcStream:SetText("Cloth (Tailor)")
    mcStream:SetTextColor(brandR, brandG, brandB)
    mailCard.stream = mcStream

    local mcPending = mailCard:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mcPending, 13, "")
    mcPending:SetPoint("TOPLEFT", mcStream, "BOTTOMLEFT", 0, -3)
    mcPending:SetPoint("TOPRIGHT", mcStream, "BOTTOMRIGHT", 0, -3)
    mcPending:SetJustifyH("LEFT")
    mcPending:SetWordWrap(false)
    mcPending:SetText("No pending materials in bags")
    mcPending:SetTextColor(mutedR, mutedG, mutedB)
    mailCard.pending = mcPending

    mailCard:EnableMouse(true)
    mailCard:SetScript("OnEnter", function(self)
        local curT = ForeverAlts:GetTheme()
        if self.SetBackdropColor then self:SetBackdropColor(curT.rowHover[1], curT.rowHover[2], curT.rowHover[3], 0.45) end
        if not GameTooltip then return end
        local selChar = ForeverAlts:GetSelectedOrCurChar()
        if not selChar then return end
        local pCount, _, pItems = ForeverAlts:GetCharacterPendingMail(selChar)
        local curRole, isOverride = ForeverAlts:GetCharacterEffectiveSupplyRole(selChar)
        local cName = selChar.fullName or selChar.name or "Character"

        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(string.format("%s: Mail & Supply Stream", cName), 1, 0.82, 0)
        GameTooltip:AddLine(string.format("Assigned Stream: |cffffffff%s|r %s", curRole or "General", isOverride and "|cffffb547[OVERRIDE]|r" or "|cff57d6e8[AUTO]|r"), 0.8, 0.8, 0.8, true)

        if pCount > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(string.format("Pending Materials in Bags (|cff55e39a%d items|r):", pCount), 0.8, 0.8, 0.8)
            if pItems and #pItems > 0 then
                local maxShow = 20
                for i = 1, math.min(#pItems, maxShow) do
                    local itm = pItems[i]
                    local itmName = itm.name or (itm.link and itm.link:match("%[(.-)%]")) or "Item"
                    local itmCount = itm.count or 1
                    local itmLink = itm.link
                    if itmLink and itmLink:find("|c") then
                        GameTooltip:AddDoubleLine(itmLink, string.format("|cffffffffx%d|r", itmCount))
                    else
                        GameTooltip:AddDoubleLine(string.format("|cffffffff%s|r", itmName), string.format("|cffffffffx%d|r", itmCount))
                    end
                end
                if #pItems > maxShow then
                    GameTooltip:AddLine(string.format("|cffa9a08c... and %d more items|r", #pItems - maxShow))
                end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Open a mailbox to auto-fill these items for sending.", 0.7, 0.7, 0.7, true)
        else
            GameTooltip:AddLine("No matching trade materials currently in bags.", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end)
    mailCard:SetScript("OnLeave", function(self)
        local rR, rG, rB = ForeverAlts:Hex("raised")
        if self.SetBackdropColor then self:SetBackdropColor(rR, rG, rB, 0.8) end
        if GameTooltip then GameTooltip:Hide() end
    end)

    local btnConfigRoute = CreateRetroButton(mailCard, "Configure", 100, 22, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:ShowMailRouteDialog(char)
        end
    end)
    btnConfigRoute:SetPoint("BOTTOMLEFT", mailCard, "BOTTOMLEFT", 10, 8)
    mailCard.btnConfig = btnConfigRoute

    local btnCycleRoute = CreateRetroButton(mailCard, "Cycle", 46, 22, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:CycleCharacterSupplyRole(char)
            ForeverAlts:Render()
        end
    end)
    btnCycleRoute:SetPoint("LEFT", btnConfigRoute, "RIGHT", 5, 0)
    mailCard.btnCycle = btnCycleRoute

    local btnCookRoute = CreateRetroButton(mailCard, "Cook: OFF", 74, 22, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:ToggleCharacterCooking(char)
            ForeverAlts:Render()
        end
    end)
    btnCookRoute:SetPoint("LEFT", btnCycleRoute, "RIGHT", 5, 0)
    mailCard.btnCook = btnCookRoute

    local btnFARoute = CreateRetroButton(mailCard, "FA: OFF", 58, 22, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:ToggleCharacterFirstAid(char)
            ForeverAlts:Render()
        end
    end)
    btnFARoute:SetPoint("LEFT", btnCookRoute, "RIGHT", 5, 0)
    mailCard.btnFA = btnFARoute

    local btnRemove = CreateRetroButton(detailPanel, "Remove", 68, 24, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:ShowConfirmDelete(char)
        end
    end)
    btnRemove:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -12, 12)
    detailPanel.btnRemove = btnRemove

    local btnPlan = CreateRetroButton(detailPanel, "Plan session", 88, 24, function()
        ForeverAlts:ExecutePromptCommand("plan 2")
    end)
    btnPlan:SetPoint("RIGHT", btnRemove, "LEFT", -6, 0)
    detailPanel.btnPlan = btnPlan

    local btnEditNote = CreateRetroButton(detailPanel, "Edit note", 74, 24, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char and frame.promptBox then
            local name = char.name or char.fullName
            frame.promptBox:SetText("note " .. name .. " ")
            frame.promptBox:SetFocus()
            frame.promptBox:SetCursorPosition(#frame.promptBox:GetText())
        end
    end)
    btnEditNote:SetPoint("RIGHT", btnPlan, "LEFT", -6, 0)
    detailPanel.btnEditNote = btnEditNote

    local btnHide = CreateRetroButton(detailPanel, "Hide", 62, 24, function()
        local char = ForeverAlts:GetSelectedOrCurChar()
        if char then
            ForeverAlts:ToggleCharacterHidden(char)
            ForeverAlts:UpdateDetailPanel(char)
            ForeverAlts:Render()
        end
    end)
    btnHide:SetPoint("RIGHT", btnEditNote, "LEFT", -6, 0)
    detailPanel.btnHide = btnHide

    -- 5. Center Main Column
    local mainCol = CreateFrame("Frame", "ForeverAltsMainCol", frame)
    mainCol:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 12, -8)
    mainCol:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMLEFT", -12, 0)
    frame.mainCol = mainCol

    -- Play Next Banner (Phase 4 placeholder)
    local nextBanner = CreateFrame("Frame", "ForeverAltsPlayNextBanner", mainCol, BackdropTemplateMixin and "BackdropTemplate" or nil)
    nextBanner:SetPoint("TOPLEFT", mainCol, "TOPLEFT", 0, 0)
    nextBanner:SetPoint("TOPRIGHT", mainCol, "TOPRIGHT", 0, 0)
    nextBanner:SetHeight(146)
    nextBanner:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if nextBanner.SetBackdropColor then nextBanner:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if nextBanner.SetBackdropBorderColor then nextBanner:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    frame.nextBanner = nextBanner
    frame.recPanel = nextBanner

    -- 1. Title ("NEXT SESSION")
    local bannerTitle = nextBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(bannerTitle, 15, "OUTLINE")
    bannerTitle:SetPoint("TOPLEFT", nextBanner, "TOPLEFT", 14, -12)
    bannerTitle:SetText("NEXT SESSION")
    bannerTitle:SetTextColor(brandR, brandG, brandB)
    nextBanner.title = bannerTitle
    frame.recHeroTitle = bannerTitle

    -- 2. Capped Badge Pill ("2 capped") on TOPRIGHT
    local bannerCappedBadge = CreateFrame("Frame", "ForeverAltsPlayNextCappedBadge", nextBanner, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bannerCappedBadge:SetSize(72, 20)
    bannerCappedBadge:SetPoint("TOPRIGHT", nextBanner, "TOPRIGHT", -14, -11)
    bannerCappedBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if bannerCappedBadge.SetBackdropColor then
        bannerCappedBadge:SetBackdropColor(0.28, 0.12, 0.08, 0.90)
    end
    if bannerCappedBadge.SetBackdropBorderColor then
        bannerCappedBadge:SetBackdropBorderColor(0.70, 0.28, 0.15, 0.65)
    end
    local bannerHeadline = bannerCappedBadge:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(bannerHeadline, 11, "OUTLINE")
    bannerHeadline:SetPoint("CENTER", bannerCappedBadge, "CENTER", 0, 0)
    bannerHeadline:SetText("")
    bannerHeadline:SetTextColor(0.98, 0.52, 0.22)
    nextBanner.cappedBadge = bannerCappedBadge
    nextBanner.headline = bannerHeadline
    frame.recReasonLine = bannerHeadline

    -- 3. Subtitle ("Recommended characters based on XP waste, rested bonus and time to cap.")
    local bannerSubtitle = nextBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(bannerSubtitle, 11, "")
    bannerSubtitle:SetPoint("TOPLEFT", nextBanner, "TOPLEFT", 14, -32)
    bannerSubtitle:SetText("Recommended characters based on XP waste, rested bonus and time to cap.")
    bannerSubtitle:SetTextColor(mutedR, mutedG, mutedB)
    nextBanner.subtitle = bannerSubtitle

    -- 4. Empty State Text ("Nothing is being wasted")
    local bannerEmpty = nextBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(bannerEmpty, 13, "OUTLINE")
    bannerEmpty:SetPoint("CENTER", nextBanner, "CENTER", 0, -10)
    bannerEmpty:SetText("Nothing is being wasted")
    bannerEmpty:SetTextColor(mutedR, mutedG, mutedB)
    bannerEmpty:Hide()
    nextBanner.emptyText = bannerEmpty

    -- 5. Three Cards (01 · URGENT, Name, 2h 43m capped, XP currently wasted)
    nextBanner.cards = {}
    for i = 1, 3 do
        local card = CreateFrame("Button", "CLIAltsPlayNextCard" .. i, nextBanner, BackdropTemplateMixin and "BackdropTemplate" or nil)
        card:SetHeight(78)
        if i == 1 then
            card:SetPoint("TOPLEFT", nextBanner, "TOPLEFT", 14, -54)
        else
            card:SetPoint("TOPLEFT", nextBanner.cards[i - 1], "TOPRIGHT", 10, 0)
        end
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if card.SetBackdropColor then card:SetBackdropColor(0.08, 0.11, 0.17, 0.85) end
        if card.SetBackdropBorderColor then card:SetBackdropBorderColor(0.18, 0.24, 0.32, 0.65) end

        -- Tag: "01 · URGENT", "02 · NEXT", "03 · OPTIONAL"
        local cardTag = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cardTag, 10, "OUTLINE")
        cardTag:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
        cardTag:SetText("")
        card.tag = cardTag

        -- Character Name
        local cardTitle = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cardTitle, 14, "OUTLINE")
        cardTitle:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -24)
        cardTitle:SetText("")
        cardTitle:SetTextColor(1, 1, 1)
        card.title = cardTitle

        -- Primary Metric: "2h 43m capped" or "Caps in 3d 23h"
        local cardMetric = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cardMetric, 11, "")
        cardMetric:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -44)
        cardMetric:SetText("")
        cardMetric:SetTextColor(0.85, 0.88, 0.92)
        card.metric = cardMetric
        card.reason = cardMetric -- backward compatibility

        -- Secondary Status: "XP currently wasted" or "Rested XP available" or "Low urgency"
        local cardSubText = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cardSubText, 10, "")
        cardSubText:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -60)
        cardSubText:SetText("")
        card.subText = cardSubText

        -- Backward compat meta fontstring
        local cardMeta = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cardMeta, 10, "")
        cardMeta:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -8)
        cardMeta:SetText("")
        cardMeta:Hide()
        card.meta = cardMeta

        card:SetScript("OnClick", function(cSelf)
            if cSelf.charData then
                ForeverAlts.selectedCharKey = cSelf.charData.fullName or cSelf.charData.name
                if mainFrame and mainFrame.detailPanel then
                    mainFrame.detailPanel.currentChar = cSelf.charData
                end
                local charsList = ForeverAlts:GetCharactersList()
                local rowsPerPage = ForeverAlts:GetRowsPerPage()
                for idx, c in ipairs(charsList) do
                    if (c.fullName and c.fullName == ForeverAlts.selectedCharKey) or (c.name and c.name == ForeverAlts.selectedCharKey) then
                        currentPage = math.floor((idx - 1) / rowsPerPage) + 1
                        break
                    end
                end
                PlayRetroSound()
                ForeverAlts:UpdateDetailPanel(cSelf.charData)
                ForeverAlts:Render()
            end
        end)
        card:SetScript("OnEnter", function(cSelf)
            if cSelf.SetBackdropBorderColor then
                cSelf:SetBackdropBorderColor(0.35, 0.55, 0.85, 0.95)
            end
            if cSelf.SetBackdropColor then
                cSelf:SetBackdropColor(0.12, 0.16, 0.24, 0.95)
            end
            if cSelf.charData then
                GameTooltip:SetOwner(cSelf, "ANCHOR_TOP")
                local c = cSelf.charData
                local classFile = c.classFile or "WARRIOR"
                local cr, cg, cb = ForeverAlts:GetClassColor(classFile)
                local class = c.class or c.className or classFile
                local cName = c.fullName or c.name or "Character"
                GameTooltip:AddLine(cName, cr, cg, cb)
                GameTooltip:AddLine(string.format("Level %d %s", c.level or 1, class), 0.8, 0.8, 0.8)
                GameTooltip:AddLine(" ")

                local rested = ForeverAlts:GetRestedData(c)
                local wastedSec, wastedXP, _, timeStr = ForeverAlts:GetRestedWaste(c, nil, rested)
                local curPercent = (rested and rested.percent) or 0
                local maxPercent = (rested and rested.maxPercent) or 150
                local currentRested = (rested and rested.currentRested) or 0

                GameTooltip:AddDoubleLine("Rested XP:", string.format("%s (%d%% / %d%%)", ForeverAlts:FormatNumber(currentRested), curPercent, maxPercent), 0.8, 0.8, 0.8, 1, 1, 1)

                if wastedSec and wastedSec > 0 then
                    local dur = timeStr or "0m"
                    GameTooltip:AddDoubleLine("Time Capped:", dur, 1, 0.4, 0.2, 1, 0.4, 0.2)
                    GameTooltip:AddDoubleLine("Wasted XP:", string.format("~%s XP lost", ForeverAlts:FormatNumber(wastedXP or 0)), 1, 0.4, 0.2, 1, 0.4, 0.2)
                elseif rested and rested.isFull then
                    GameTooltip:AddLine("|cff00ff66At max rested XP cap (ready to level)|r")
                else
                    local timeLeftStr = (rested and rested.timeLeftStr) or "---"
                    GameTooltip:AddDoubleLine("Time to Cap:", timeLeftStr, 0.8, 0.8, 0.8, 0.2, 0.8, 1)
                end

                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Click to select this character", 1, 0.82, 0)
                GameTooltip:Show()
            end
        end)
        card:SetScript("OnLeave", function(cSelf)
            if cSelf.SetBackdropBorderColor then
                cSelf:SetBackdropBorderColor(0.18, 0.24, 0.32, 0.65)
            end
            if cSelf.SetBackdropColor then
                cSelf:SetBackdropColor(0.08, 0.11, 0.17, 0.85)
            end
            GameTooltip:Hide()
        end)

        nextBanner.cards[i] = card
    end

    -- Keep planLine definition hidden for backward compatibility
    local bannerPlanLine = nextBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(bannerPlanLine, 11, "")
    bannerPlanLine:SetPoint("BOTTOMLEFT", nextBanner, "BOTTOMLEFT", 14, 8)
    bannerPlanLine:SetText("")
    bannerPlanLine:Hide()
    nextBanner.planLine = bannerPlanLine

    nextBanner:SetScript("OnSizeChanged", function(bSelf)
        local bw = bSelf:GetWidth() or 700
        local cw = math.floor((bw - 28 - 20) / 3)
        if cw < 120 then cw = 120 end
        if bSelf.cards then
            for i = 1, 3 do
                bSelf.cards[i]:SetWidth(cw)
            end
        end
    end)

    -- Tab 7 Active Mail Routing Summary Banner
    local mailRoutingBanner = CreateFrame("Frame", "ForeverAltsMailRoutingBanner", mainCol, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mailRoutingBanner:SetPoint("TOPLEFT", mainCol, "TOPLEFT", 0, 0)
    mailRoutingBanner:SetPoint("TOPRIGHT", mainCol, "TOPRIGHT", 0, 0)
    mailRoutingBanner:SetHeight(68)
    mailRoutingBanner:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if mailRoutingBanner.SetBackdropColor then mailRoutingBanner:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if mailRoutingBanner.SetBackdropBorderColor then mailRoutingBanner:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    mailRoutingBanner:Hide()
    frame.mailRoutingBanner = mailRoutingBanner

    local mrTitle = mailRoutingBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mrTitle, 11, "OUTLINE")
    mrTitle:SetPoint("TOPLEFT", mailRoutingBanner, "TOPLEFT", 12, -8)
    mrTitle:SetText("ACTIVE MAIL ROUTING SUMMARY")
    mailRoutingBanner.title = mrTitle

    local btnOverflowMaxed = CreateRetroButton(mailRoutingBanner, "Overflow Maxed (300): ON", 210, 20, function()
        ForeverAlts:ToggleSkipMaxedCrafters()
        ForeverAlts:Render()
    end, 10)
    btnOverflowMaxed:SetPoint("TOPRIGHT", mailRoutingBanner, "TOPRIGHT", -12, -6)
    mailRoutingBanner.btnOverflowMaxed = btnOverflowMaxed

    local btnFullStacksOnly = CreateRetroButton(mailRoutingBanner, "Full Stacks (Mats): ON", 210, 20, function()
        ForeverAlts:ToggleMailFullStacksOnly()
        ForeverAlts:Render()
    end, 10)
    btnFullStacksOnly:SetPoint("RIGHT", btnOverflowMaxed, "LEFT", -8, 0)
    mailRoutingBanner.btnFullStacksOnly = btnFullStacksOnly

    local mrLine1 = mailRoutingBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mrLine1, 11, "")
    mrLine1:SetPoint("TOPLEFT", mailRoutingBanner, "TOPLEFT", 12, -29)
    mrLine1:SetPoint("RIGHT", mailRoutingBanner, "RIGHT", -12, 0)
    mrLine1:SetJustifyH("LEFT")
    mrLine1:SetWordWrap(false)
    mailRoutingBanner.line1 = mrLine1

    local mrLine2 = mailRoutingBanner:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mrLine2, 11, "")
    mrLine2:SetPoint("TOPLEFT", mailRoutingBanner, "TOPLEFT", 12, -47)
    mrLine2:SetPoint("RIGHT", mailRoutingBanner, "RIGHT", -12, 0)
    mrLine2:SetJustifyH("LEFT")
    mrLine2:SetWordWrap(false)
    mailRoutingBanner.line2 = mrLine2

    -- Filter Bar (Phase 5)
    local filterBar = CreateFrame("Frame", "ForeverAltsFilterBar", mainCol)
    filterBar:SetPoint("TOPLEFT", nextBanner, "BOTTOMLEFT", 0, -8)
    filterBar:SetPoint("TOPRIGHT", nextBanner, "BOTTOMRIGHT", 0, -8)
    filterBar:SetHeight(28)
    frame.filterBar = filterBar

    local filterChipsBar = CreateFrame("Frame", "ForeverAltsFilterChipsBar", filterBar)
    filterChipsBar:SetAllPoints(filterBar)
    frame.filterChipsBar = filterChipsBar

    local chipDefs = {
        { key = nil,        label = "All" },
        { key = "horde",    label = "Horde" },
        { key = "alliance", label = "Alliance" },
        { key = "capped",   label = "Capped" },
        { key = "under 60", label = "Under 60" },
        { key = "has note", label = "Has note" },
    }

    local filterChips = {}
    local prevChip = nil
    for i, def in ipairs(chipDefs) do
        local chip = CreateFrame("Button", "CLIAltsFilterChip" .. i, filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
        chip:SetHeight(22)
        chip:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if chip.SetBackdropColor then chip:SetBackdropColor(panelR, panelG, panelB, 0.8) end
        if chip.SetBackdropBorderColor then chip:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end

        local chipText = chip:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(chipText, 11, "")
        chipText:SetPoint("CENTER", chip, "CENTER", 0, 0)
        chipText:SetText(def.label)
        chipText:SetTextColor(mutedR, mutedG, mutedB)
        chip.label = chipText
        chip.filterKey = def.key
        chip.baseLabel = def.label

        if not prevChip then
            chip:SetPoint("LEFT", filterChipsBar, "LEFT", 0, 0)
        else
            chip:SetPoint("LEFT", prevChip, "RIGHT", 6, 0)
        end

        chip:SetScript("OnClick", function(cSelf)
            PlayRetroSound()
            ForeverAlts:SetFilter(cSelf.filterKey)
        end)
        chip:SetScript("OnEnter", function(cSelf)
            if not cSelf.isActive then
                if cSelf.SetBackdropColor then cSelf:SetBackdropColor(raisedR, raisedG, raisedB, 0.9) end
                cSelf.label:SetTextColor(textR, textG, textB)
            end
        end)
        chip:SetScript("OnLeave", function(cSelf)
            if not cSelf.isActive then
                if cSelf.SetBackdropColor then cSelf:SetBackdropColor(panelR, panelG, panelB, 0.8) end
                if cSelf.SetBackdropBorderColor then cSelf:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end
                cSelf.label:SetTextColor(mutedR, mutedG, mutedB)
            else
                if cSelf.SetBackdropColor then cSelf:SetBackdropColor(raisedR, raisedG, raisedB, 1.0) end
                if cSelf.SetBackdropBorderColor then cSelf:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
                cSelf.label:SetTextColor(brandR, brandG, brandB)
            end
        end)

        filterChips[i] = chip
        prevChip = chip
    end
    frame.filterChips = filterChips

    -- Right-aligned Sort Dropdown Button (Phase 5 / Artboard B)
    local btnSort = CreateFrame("Button", "ForeverAltsSortButton", filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btnSort:SetHeight(22)
    btnSort:SetWidth(120)
    btnSort:SetPoint("RIGHT", filterChipsBar, "RIGHT", 0, 0)
    btnSort:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if btnSort.SetBackdropColor then btnSort:SetBackdropColor(panelR, panelG, panelB, 0.8) end
    if btnSort.SetBackdropBorderColor then btnSort:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end

    local btnSortText = btnSort:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(btnSortText, 11, "")
    btnSortText:SetPoint("CENTER", btnSort, "CENTER", 0, 0)
    btnSortText:SetText("Sort: Rested ▾")
    btnSortText:SetTextColor(mutedR, mutedG, mutedB)
    btnSort.label = btnSortText
    btnSort:SetScript("OnClick", function()
        PlayRetroSound()
        ForeverAlts:CycleSort()
    end)
    btnSort:SetScript("OnEnter", function(bSelf)
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(raisedR, raisedG, raisedB, 0.9) end
        bSelf.label:SetTextColor(textR, textG, textB)
    end)
    btnSort:SetScript("OnLeave", function(bSelf)
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(panelR, panelG, panelB, 0.8) end
        bSelf.label:SetTextColor(mutedR, mutedG, mutedB)
    end)
    frame.btnSort = btnSort

    -- Overview View Toggle: [ Gauges | Table ] (Option C / Option B)
    local btnViewMode = CreateFrame("Button", "ForeverAltsViewModeButton", filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btnViewMode:SetHeight(22)
    btnViewMode:SetWidth(100)
    btnViewMode:SetPoint("RIGHT", btnSort, "LEFT", -8, 0)
    btnViewMode:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if btnViewMode.SetBackdropColor then btnViewMode:SetBackdropColor(panelR, panelG, panelB, 0.8) end
    if btnViewMode.SetBackdropBorderColor then btnViewMode:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end

    local btnViewModeText = btnViewMode:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(btnViewModeText, 11, "")
    btnViewModeText:SetPoint("CENTER", btnViewMode, "CENTER", 0, 0)
    btnViewModeText:SetText("View: Gauges")
    btnViewModeText:SetTextColor(mutedR, mutedG, mutedB)
    btnViewMode.label = btnViewModeText
    btnViewMode:SetScript("OnClick", function()
        ForeverAlts:ToggleOverviewMode()
    end)
    btnViewMode:SetScript("OnEnter", function(bSelf)
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(raisedR, raisedG, raisedB, 0.9) end
        bSelf.label:SetTextColor(textR, textG, textB)
        if GameTooltip then
            GameTooltip:SetOwner(bSelf, "ANCHOR_TOP")
            GameTooltip:AddLine("Overview Display Mode", 1, 0.82, 0)
            GameTooltip:AddLine("Click to toggle between visual circular gauges and numeric analysis table.", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end
    end)
    btnViewMode:SetScript("OnLeave", function(bSelf)
        if GameTooltip then GameTooltip:Hide() end
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(panelR, panelG, panelB, 0.8) end
        bSelf.label:SetTextColor(mutedR, mutedG, mutedB)
    end)
    frame.btnViewMode = btnViewMode

    -- Show / Hide Hidden Alts Toggle Button (Overview Tab 1)
    local btnShowHidden = CreateFrame("Button", "ForeverAltsShowHiddenButton", filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btnShowHidden:SetHeight(22)
    btnShowHidden:SetWidth(108)
    btnShowHidden:SetPoint("RIGHT", btnViewMode, "LEFT", -6, 0)
    btnShowHidden:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if btnShowHidden.SetBackdropColor then btnShowHidden:SetBackdropColor(panelR, panelG, panelB, 0.8) end
    if btnShowHidden.SetBackdropBorderColor then btnShowHidden:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end

    local btnShowHiddenText = btnShowHidden:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(btnShowHiddenText, 11, "")
    btnShowHiddenText:SetPoint("CENTER", btnShowHidden, "CENTER", 0, 0)
    btnShowHiddenText:SetText("Show Hidden (0)")
    btnShowHiddenText:SetTextColor(mutedR, mutedG, mutedB)
    btnShowHidden.label = btnShowHiddenText
    btnShowHidden:SetScript("OnClick", function()
        ForeverAlts:ToggleShowHiddenAlts()
        PlayRetroSound()
        ForeverAlts:Render()
    end)
    btnShowHidden:SetScript("OnEnter", function(bSelf)
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(raisedR, raisedG, raisedB, 0.9) end
        bSelf.label:SetTextColor(textR, textG, textB)
        if GameTooltip then
            GameTooltip:SetOwner(bSelf, "ANCHOR_TOP")
            GameTooltip:AddLine("Show / Hide Hidden Alts", 1, 0.82, 0)
            GameTooltip:AddLine("Toggle displaying hidden alts (right-click a row or click Hide in the Detail Panel to hide/unhide).", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end
    end)
    btnShowHidden:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
        ForeverAlts:UpdateFilterChips()
    end)
    frame.btnShowHidden = btnShowHidden

    -- Ruleset Filter Cycle Button (shown when multiple rulesets exist)
    local btnRulesetFilter = CreateFrame("Button", "ForeverAltsRulesetFilterButton", filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btnRulesetFilter:SetHeight(22)
    btnRulesetFilter:SetWidth(84)
    btnRulesetFilter:SetPoint("RIGHT", btnShowHidden, "LEFT", -6, 0)
    btnRulesetFilter:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if btnRulesetFilter.SetBackdropColor then btnRulesetFilter:SetBackdropColor(panelR, panelG, panelB, 0.8) end
    if btnRulesetFilter.SetBackdropBorderColor then btnRulesetFilter:SetBackdropBorderColor(lineR, lineG, lineB, 0.8) end

    local btnRulesetText = btnRulesetFilter:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(btnRulesetText, 11, "")
    btnRulesetText:SetPoint("CENTER", btnRulesetFilter, "CENTER", 0, 0)
    btnRulesetText:SetText("Rules: ALL")
    btnRulesetText:SetTextColor(mutedR, mutedG, mutedB)
    btnRulesetFilter.label = btnRulesetText
    btnRulesetFilter:SetScript("OnClick", function()
        ForeverAlts:CycleOverviewRulesetFilter()
        PlayRetroSound()
        ForeverAlts:Render()
    end)
    btnRulesetFilter:SetScript("OnEnter", function(bSelf)
        if bSelf.SetBackdropColor then bSelf:SetBackdropColor(raisedR, raisedG, raisedB, 0.9) end
        bSelf.label:SetTextColor(textR, textG, textB)
        if GameTooltip then
            GameTooltip:SetOwner(bSelf, "ANCHOR_TOP")
            GameTooltip:AddLine("Ruleset Filter", 1, 0.82, 0)
            GameTooltip:AddLine("Filter Overview by Ruleset (Normal, PvP, RP, Hardcore). Mail Routing and Legacy Points stay separated per Ruleset.", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end
    end)
    btnRulesetFilter:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
        ForeverAlts:UpdateFilterChips()
    end)
    btnRulesetFilter:Hide()
    frame.btnRulesetFilter = btnRulesetFilter

    -- Prominent Well Rested & LP Badge for Rested XP view
    local wellRestedBadge = CreateFrame("Button", "ForeverAltsWellRestedBadge", filterChipsBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    wellRestedBadge:SetHeight(22)
    wellRestedBadge:SetWidth(220)
    wellRestedBadge:SetPoint("RIGHT", btnViewMode, "LEFT", -8, 0)
    wellRestedBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    if wellRestedBadge.SetBackdropColor then wellRestedBadge:SetBackdropColor(panelR, panelG, panelB, 0.85) end
    if wellRestedBadge.SetBackdropBorderColor then wellRestedBadge:SetBackdropBorderColor(brandR, brandG, brandB, 0.85) end

    local wellRestedBadgeText = wellRestedBadge:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(wellRestedBadgeText, 11, "OUTLINE")
    wellRestedBadgeText:SetPoint("CENTER", wellRestedBadge, "CENTER", 0, 0)
    wellRestedBadgeText:SetTextColor(brandR, brandG, brandB)
    wellRestedBadge.text = wellRestedBadgeText
    wellRestedBadge:Hide()
    frame.wellRestedBadge = wellRestedBadge

    wellRestedBadge:SetScript("OnClick", function(self)
        local selChar = ForeverAlts:GetSelectedOrCurChar()
        ForeverAlts:CycleWellRestedPerk(selChar)
        if MouseIsOver and MouseIsOver(self) and self:GetScript("OnEnter") then
            self:GetScript("OnEnter")(self)
        end
        ForeverAlts:Render()
    end)
    wellRestedBadge:SetScript("OnEnter", function(self)
        local curT = ForeverAlts:GetTheme()
        if self.SetBackdropColor then self:SetBackdropColor(curT.rowHover[1], curT.rowHover[2], curT.rowHover[3], 0.45) end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local selChar = ForeverAlts:GetSelectedOrCurChar()
        local cName = (selChar and (selChar.fullName or selChar.name)) or "Character"
        GameTooltip:AddLine(string.format("%s: Well Rested & Legacy Points", cName), 1, 0.82, 0)
        local r = ForeverAlts:GetWellRestedRank(selChar)
        local charLP, lpReasons = ForeverAlts:CalculateCharacterLP(selChar)
        local lpData = ForeverAlts:CalculateAccountLP()
        GameTooltip:AddLine(string.format("Well Rested Perk: |cffffffffRank %d / 5|r", r), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rest Speed Bonus: |cff00ff66+%d%%|r (accumulates %d%% faster)", r * 4, r * 4), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(string.format("Rested XP Cap: |cff00ff66%d%%|r (standard 150%% + %d%%)", 150 + (r * 6), r * 6), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format("Character Legacy Points: |cffe8b64a%s LP|r", ForeverAlts:FormatLP(charLP)), 1, 1, 1)
        if #lpReasons > 0 then
            GameTooltip:AddLine(string.format("  Milestones: |cffffffff%s|r", table.concat(lpReasons, ", ")), 0.7, 0.7, 0.7)
        end
        GameTooltip:AddLine(string.format("Account Total LP: |cffffffff%s LP|r (Target: %s)", ForeverAlts:FormatLP(lpData.effectiveLP), lpData.tierName), 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click to cycle this alt's perk rank (0-5).", 1, 0.82, 0)
        GameTooltip:AddLine("Commands: |cff00ff66/fa perk [alt] <0-5>|r  |cff00ff66/fa lp|r", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    wellRestedBadge:SetScript("OnLeave", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(panelR, panelG, panelB, 0.85) end
        GameTooltip:Hide()
    end)

    local mailActionBar = CreateFrame("Frame", "ForeverAltsMailActionBar", filterBar)
    mailActionBar:SetAllPoints(filterBar)
    mailActionBar:Hide()
    frame.mailActionBar = mailActionBar

    local btnConsumables = CreateRetroButton(mailActionBar, "Auto-Mail Consumables: ON", 185, 22, function()
        ForeverAlts:ToggleAutoMailConsumables()
        ForeverAlts:Render()
    end)
    btnConsumables:SetPoint("LEFT", mailActionBar, "LEFT", 0, 3)
    mailActionBar.btnConsumables = btnConsumables

    local btnIgnored = CreateRetroButton(mailActionBar, "Ignored Items", 105, 22, function()
        ForeverAlts:ListIgnoredMailItems()
    end)
    btnIgnored:SetPoint("LEFT", btnConsumables, "RIGHT", 6, 0)
    mailActionBar.btnIgnored = btnIgnored

    local btnPrintRoute = CreateRetroButton(mailActionBar, "Print in Chat", 95, 22, function()
        ForeverAlts:PrintMailRouting()
    end)
    btnPrintRoute:SetPoint("LEFT", btnIgnored, "RIGHT", 6, 0)
    mailActionBar.btnPrintRoute = btnPrintRoute

    local mailHintText = mailActionBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mailHintText, 11, "")
    mailHintText:SetPoint("RIGHT", mailActionBar, "RIGHT", -6, 3)
    mailHintText:SetText("Click an alt to configure · Shift-click to cycle")
    mailHintText:SetTextColor(mutedR, mutedG, mutedB)
    mailActionBar.hint = mailHintText

    -- Modern Table Column Headers (Tabs 2-7)
    local headerFrame = CreateFrame("Frame", "ForeverAltsModernHeaderFrame", mainCol)
    headerFrame:SetPoint("TOPLEFT", filterBar, "BOTTOMLEFT", 0, -4)
    headerFrame:SetPoint("RIGHT", mainCol, "RIGHT", 0, 0)
    headerFrame:SetHeight(20)
    headerFrame:Hide()
    frame.headerFrame = headerFrame

    frame.headerCells = {}
    for i = 1, 12 do
        local hCell = headerFrame:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(hCell, 12, "OUTLINE")
        hCell:SetWordWrap(false)
        hCell:SetHeight(18)
        frame.headerCells[i] = hCell

        local btn = CreateFrame("Button", nil, headerFrame)
        btn:SetHeight(18)
        btn:EnableMouse(true)
        btn:SetScript("OnClick", function(self)
            if self.sortKey then
                ForeverAlts:ToggleSortKey(self.sortKey)
            end
        end)
        btn:SetScript("OnEnter", function(self)
            if self.colTitle then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(string.format("Sort by %s", self.colTitle), 1, 1, 1)
                GameTooltip:AddLine("Click to toggle ascending / descending.", 0.8, 0.8, 0.8)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        btn:Hide()
        headerButtons[i] = btn
    end

    -- Rows List Container
    local rowsContainer = CreateFrame("Frame", "ForeverAltsRowsContainer", mainCol)
    rowsContainer:SetPoint("TOPLEFT", headerFrame, "BOTTOMLEFT", 0, -4)
    rowsContainer:SetPoint("BOTTOMRIGHT", mainCol, "BOTTOMRIGHT", 0, 0)
    rowsContainer:EnableMouseWheel(true)
    rowsContainer:SetScript("OnMouseWheel", function(self, delta)
        if delta > 0 then
            if currentPage > 1 then
                currentPage = currentPage - 1
                PlayRetroSound()
                ForeverAlts:Render()
            end
        else
            if currentPage < totalPages then
                currentPage = currentPage + 1
                PlayRetroSound()
                ForeverAlts:Render()
            end
        end
    end)
    frame.rowsContainer = rowsContainer

    -- Hidden Button for Enter keyboard override (details on Enter)
    local btnFocusEnter = _G["ForeverAltsFocusEnterBtn"] or CreateFrame("Button", "ForeverAltsFocusEnterBtn", frame)
    btnFocusEnter:SetScript("OnClick", function()
        if MouseIsOver and MouseIsOver(frame) then
            if not (frame.searchBox and frame.searchBox:HasFocus()) and not (frame.promptBox and frame.promptBox:HasFocus()) then
                local selChar = ForeverAlts:GetSelectedOrCurChar()
                if selChar then
                    ForeverAlts:ShowDossierPopup(selChar)
                end
            end
        end
    end)

    -- Hidden Button for Escape keyboard override (closes active dialog / panel on ESC)
    local btnFocusEscape = _G["ForeverAltsCloseEscapeBtn"] or CreateFrame("Button", "ForeverAltsCloseEscapeBtn", frame)
    btnFocusEscape:SetScript("OnClick", function()
        local popups = {
            "ForeverAltsConfirmPopup",
            "ForeverAltsMailRouteDialog",
            "ForeverAltsCustomRolePopup",
            "ForeverAltsDossierPopup",
            "ForeverAltsHelpPopup",
            "ForeverAltsWhatsNewPopup",
            "ForeverAltsExportPopup",
            "ForeverAltsContextMenu",
            "ForeverAltsChatDropdown",
        }
        for _, pName in ipairs(popups) do
            local popup = _G[pName]
            if popup and popup:IsShown() then
                popup:Hide()
                return
            end
        end
        if frame.searchBox and frame.searchBox:HasFocus() then
            local text = frame.searchBox:GetText()
            if text and text ~= "" then
                frame.searchBox:SetText("")
                frame.searchBox:ClearFocus()
                if ForeverAlts.SetFilter then ForeverAlts:SetFilter("") end
                return
            end
            frame.searchBox:ClearFocus()
        end
        if frame.promptBox and frame.promptBox:HasFocus() then
            local text = frame.promptBox:GetText()
            if text and text ~= "" then
                frame.promptBox:SetText("")
                frame.promptBox:ClearFocus()
                return
            end
            frame.promptBox:ClearFocus()
        end
        ForeverAlts:Toggle(false)
    end)

    -- Initialize 12 pooled row frames for Modern UI (Phase 2: Row List)
    local MODERN_ROWS_COUNT = 12
    for i = 1, MODERN_ROWS_COUNT do
        local row = CreateFrame("Button", "CLIAltsModernRow" .. i, rowsContainer, BackdropTemplateMixin and "BackdropTemplate" or nil)
        row:SetHeight(54)
        row:SetPoint("TOPLEFT", rowsContainer, "TOPLEFT", 0, -((i - 1) * 62))
        row:SetPoint("RIGHT", rowsContainer, "RIGHT", 0, 0)
        row.rowIndex = i
        if row.SetClipsChildren then row:SetClipsChildren(true) end
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if row.SetBackdropColor then row:SetBackdropColor(panelR, panelG, panelB, 0.65) end
        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(lineR, lineG, lineB, 0.35) end

        -- 34px Class-Coloured Ring with Alt Initial
        local classRing = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        classRing:SetSize(34, 34)
        classRing:SetPoint("LEFT", row, "LEFT", 14, 0)
        classRing:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        row.classRing = classRing

        local classRingInitial = classRing:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(classRingInitial, 15, "OUTLINE", "mono")
        classRingInitial:SetPoint("CENTER", classRing, "CENTER", 0, 0)
        row.classRingInitial = classRingInitial

        -- Name & Subline (level race class · faction)
        -- Separated cleanly with vertical clearance and generous horizontal width (up to x=385)
        local nameLine = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(nameLine, 16, "OUTLINE", "normal")
        nameLine:SetPoint("TOPLEFT", classRing, "TOPRIGHT", 12, 2)
        nameLine:SetPoint("RIGHT", row, "LEFT", 385, 0)
        nameLine:SetJustifyH("LEFT")
        nameLine:SetWordWrap(false)
        nameLine:SetText("")
        row.nameLine = nameLine

        local subLine = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(subLine, 13, "", "normal")
        subLine:SetPoint("BOTTOMLEFT", classRing, "BOTTOMRIGHT", 12, -2)
        subLine:SetPoint("RIGHT", row, "LEFT", 385, 0)
        subLine:SetJustifyH("LEFT")
        subLine:SetWordWrap(false)
        subLine:SetText("")
        row.subLine = subLine

        -- Level XP Progress Bar & Label (anchored cleanly to row and barBg)
        local restBarBg = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        restBarBg:SetSize(180, 7)
        restBarBg:SetPoint("LEFT", row, "LEFT", 405, -6)
        restBarBg:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 0, right = 0, top = 0, bottom = 0 }
        })
        if restBarBg.SetBackdropColor then restBarBg:SetBackdropColor(lineR, lineG, lineB, 1.0) end
        if restBarBg.SetBackdropBorderColor then restBarBg:SetBackdropBorderColor(0, 0, 0, 0) end
        row.restBarBg = restBarBg
        row.barBg = restBarBg

        local restLabel = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(restLabel, 13, "OUTLINE")
        restLabel:SetPoint("BOTTOMLEFT", restBarBg, "TOPLEFT", 0, 4)
        restLabel:SetWidth(180)
        restLabel:SetJustifyH("LEFT")
        restLabel:SetWordWrap(false)
        restLabel:SetText("")
        row.restLabel = restLabel
        row.restPercentText = restLabel

        local restBarFill = restBarBg:CreateTexture(nil, "ARTWORK")
        restBarFill:SetTexture("Interface\\Buttons\\WHITE8X8")
        restBarFill:SetPoint("TOPLEFT", restBarBg, "TOPLEFT", 0, 0)
        restBarFill:SetPoint("BOTTOMLEFT", restBarBg, "BOTTOMLEFT", 0, 0)
        restBarFill:SetWidth(0)
        row.restBarFill = restBarFill
        row.barFill = restBarFill

        restBarBg:EnableMouse(true)
        restBarBg:SetScript("OnEnter", function(self)
            if row.charData then
                local xpData = ForeverAlts:GetLevelProgressData(row.charData)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(string.format("Level %d Progress: %s", row.charData.level or 1, row.charData.name or ""), 1, 1, 1)
                if xpData and not xpData.isMaxLevel then
                    GameTooltip:AddLine(string.format("XP Gained: |cffffffff%s / %s|r (|cff00ff66%d%%|r)", ForeverAlts:FormatNumber(xpData.curXP), ForeverAlts:FormatNumber(xpData.maxXP), xpData.percent), 0.8, 0.8, 0.8)
                    GameTooltip:AddLine(string.format("Remaining to Level %d: |cffffd700%s XP|r", (row.charData.level or 1) + 1, ForeverAlts:FormatNumber(xpData.remainingXP)), 0.8, 0.8, 0.8)
                    local rested = ForeverAlts:GetRestedData(row.charData)
                    if rested and not rested.isMaxLevel then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine(string.format("Rested XP Pool: |cffffffff%s XP|r (%d%%)", ForeverAlts:FormatNumber(rested.currentRested or 0), rested.percent or 0), 0.7, 0.7, 0.7)
                    end
                else
                    GameTooltip:AddLine("Level cap reached.", 0.8, 0.8, 0.8)
                end
                GameTooltip:Show()
            end
        end)
        restBarBg:SetScript("OnLeave", function() GameTooltip:Hide() end)

        -- Status Pill
        local statusPill = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        statusPill:SetSize(120, 24)
        statusPill:SetPoint("LEFT", restBarBg, "RIGHT", 20, 6)
        statusPill:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        row.statusPill = statusPill

        local statusPillText = statusPill:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(statusPillText, 12, "OUTLINE", "mono")
        statusPillText:SetPoint("CENTER", statusPill, "CENTER", 0, 0)
        statusPillText:SetText("")
        row.statusPillText = statusPillText
        row.etaText = statusPillText

        -- Right-Aligned Gold Value
        local goldText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(goldText, 16, "OUTLINE", "mono")
        goldText:SetPoint("RIGHT", row, "RIGHT", -16, 0)
        goldText:SetJustifyH("RIGHT")
        goldText:SetText("")
        row.goldText = goldText

        -- Overview Tab: Consolidated Dual Speedometer Gauges
        local gaugeXP = self:CreateCircleMeter(row, 44, nil)
        gaugeXP:SetPoint("CENTER", row, "LEFT", 335, 0)
        gaugeXP:Hide()
        row.gaugeXP = gaugeXP

        local gaugeRest = self:CreateCircleMeter(row, 44, nil)
        gaugeRest:SetPoint("CENTER", row, "LEFT", 412, 0)
        gaugeRest:Hide()
        row.gaugeRest = gaugeRest

        -- Rested Details text (Pool & Rate / Time to Cap)
        local betaPoolText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(betaPoolText, 13, "OUTLINE", "mono")
        betaPoolText:SetPoint("TOPLEFT", row, "LEFT", 450, -6)
        betaPoolText:SetPoint("RIGHT", row, "LEFT", 680, 0)
        betaPoolText:SetJustifyH("LEFT")
        betaPoolText:SetWordWrap(false)
        betaPoolText:SetText("")
        betaPoolText:Hide()
        row.betaPoolText = betaPoolText

        local betaRateText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(betaRateText, 15, "", "mono")
        betaRateText:SetPoint("LEFT", row, "LEFT", 450, 0)
        betaRateText:SetPoint("RIGHT", row, "LEFT", 680, 0)
        betaRateText:SetJustifyH("LEFT")
        betaRateText:SetWordWrap(false)
        betaRateText:SetText("")
        betaRateText:Hide()
        row.betaRateText = betaRateText

        local nudgeLine = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(nudgeLine, 11, "")
        nudgeLine:SetPoint("TOPLEFT", betaRateText, "BOTTOMLEFT", 0, -2)
        nudgeLine:SetPoint("RIGHT", row, "LEFT", 680, 0)
        nudgeLine:SetJustifyH("LEFT")
        nudgeLine:SetWordWrap(false)
        nudgeLine:SetText("")
        nudgeLine:Hide()
        row.nudgeLine = nudgeLine

        -- Tooltip handling and click forwarding for Beta Gauges
        gaugeXP:EnableMouse(true)
        gaugeXP:SetScript("OnEnter", function(s)
            if row.charData then
                local xpData = ForeverAlts:GetLevelProgressData(row.charData)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:AddLine(string.format("Level %d XP Progress: %s", row.charData.level or 1, ForeverAlts:ColorizePlayerName(row.charData.name or "", row.charData.classFile)), 1, 1, 1)
                if xpData and not xpData.isMaxLevel then
                    GameTooltip:AddLine(string.format("XP Gained: |cffffffff%s / %s|r (|cff00ff66%d%%|r)", ForeverAlts:FormatNumber(xpData.curXP), ForeverAlts:FormatNumber(xpData.maxXP), xpData.percent), 0.8, 0.8, 0.8)
                    GameTooltip:AddLine(string.format("Remaining to Next Level: |cffffd700%s XP|r", ForeverAlts:FormatNumber(xpData.remainingXP)), 0.8, 0.8, 0.8)
                else
                    GameTooltip:AddLine("Level cap reached.", 0.8, 0.8, 0.8)
                end
                GameTooltip:Show()
            end
        end)
        gaugeXP:SetScript("OnLeave", function() GameTooltip:Hide() end)
        gaugeXP:SetScript("OnMouseDown", function(_, button)
            if row.GetScript and row:GetScript("OnClick") then
                row:GetScript("OnClick")(row, button)
            end
        end)

        gaugeRest:EnableMouse(true)
        gaugeRest:SetScript("OnEnter", function(s)
            if row.charData then
                local rested = ForeverAlts:GetRestedData(row.charData)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:AddLine(string.format("Rested XP: %s", ForeverAlts:ColorizePlayerName(row.charData.name or "", row.charData.classFile)), 1, 1, 1)
                if rested and not rested.isMaxLevel then
                    local curR = rested.currentRested or 0
                    local charMaxXP = (row.charData and row.charData.maxXP and row.charData.maxXP > 0) and row.charData.maxXP or 1
                    local lvlPct = (curR / charMaxXP) * 100
                    local capRatioPct = (rested.maxRested and rested.maxRested > 0) and ((curR / rested.maxRested) * 100) or 0
                    GameTooltip:AddLine(string.format("Current Rested: |cffffffff%s XP|r (|cff00ff66%.1f%% of level|r · %d%% of cap)", ForeverAlts:FormatNumber(curR), lvlPct, math.floor(capRatioPct + 0.5)), 0.8, 0.8, 0.8)
                    GameTooltip:AddLine(string.format("Rested Cap: |cffffffff%s XP|r (%d%%)", ForeverAlts:FormatNumber(rested.maxRested or 0), rested.maxPercent or 150), 0.8, 0.8, 0.8)
                    if rested.isFull then
                        local wastedSec, wastedXP, _, timeStr = ForeverAlts:GetRestedWaste(row.charData)
                        if wastedSec and wastedSec > 0 then
                            GameTooltip:AddLine(string.format("|cffff4444Capped %s (~%s XP wasted)|r", timeStr or "", ForeverAlts:FormatNumber(wastedXP or 0)), 1, 0.3, 0.3)
                        else
                            GameTooltip:AddLine("|cff55e39aAt Rested Cap (Ready now)|r", 0.3, 1, 0.3)
                        end
                    else
                        GameTooltip:AddLine(string.format("Time to Cap: |cffffd700%s|r (%s)", rested.timeLeftStr or "---", rested.fullDate or ""), 0.8, 0.8, 0.8)
                        local ratePerHr = math.floor((rested.ratePerSec or 0) * 3600 + 0.5)
                        local isInn = row.charData.loggedOutInRestZone
                        local locDesc = isInn and "Inn/City: 5% per 8h" or "Wild: 1.25% per 8h"
                        GameTooltip:AddLine(string.format("Resting Rate: |cffffffff+%s XP/h|r (%s)", ForeverAlts:FormatNumber(ratePerHr), locDesc), 0.7, 0.8, 0.9)
                    end
                else
                    GameTooltip:AddLine("Level cap reached - Rested XP no longer accumulates.", 0.7, 0.7, 0.7)
                end
                GameTooltip:Show()
            end
        end)
        gaugeRest:SetScript("OnLeave", function() GameTooltip:Hide() end)
        gaugeRest:SetScript("OnMouseDown", function(_, button)
            if row.GetScript and row:GetScript("OnClick") then
                row:GetScript("OnClick")(row, button)
            end
        end)

        -- Multi-column cells for Tabs 2 to 7
        row.cells = {}
        for j = 1, 12 do
            local cell = row:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(cell, 13, "", "normal")
            cell:SetWordWrap(false)
            cell:SetHeight(24)
            cell:SetText("")
            row.cells[j] = cell
        end

        -- Column Progress Bar for Multi-Column Tabs (e.g. Tab 3: Rested XP Monitor)
        local colRestBarBg = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        colRestBarBg:SetHeight(7)
        colRestBarBg:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 0, right = 0, top = 0, bottom = 0 }
        })
        if colRestBarBg.SetBackdropColor then colRestBarBg:SetBackdropColor(lineR, lineG, lineB, 1.0) end
        if colRestBarBg.SetBackdropBorderColor then colRestBarBg:SetBackdropBorderColor(0, 0, 0, 0) end
        row.colRestBarBg = colRestBarBg

        local colRestBarFill = colRestBarBg:CreateTexture(nil, "ARTWORK")
        colRestBarFill:SetTexture("Interface\\Buttons\\WHITE8X8")
        colRestBarFill:SetPoint("TOPLEFT", colRestBarBg, "TOPLEFT", 0, 0)
        colRestBarFill:SetPoint("BOTTOMLEFT", colRestBarBg, "BOTTOMLEFT", 0, 0)
        colRestBarFill:SetWidth(0)
        row.colRestBarFill = colRestBarFill

        local colRestLabel = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(colRestLabel, 12, "OUTLINE", "mono")
        colRestLabel:SetJustifyH("LEFT")
        colRestLabel:SetWordWrap(false)
        colRestLabel:SetText("")
        row.colRestLabel = colRestLabel

        colRestBarBg:EnableMouse(true)
        colRestBarBg:SetScript("OnEnter", function(self)
            if row.charData then
                ForeverAlts:ShowRestedTooltip(self, row.charData)
            end
        end)
        colRestBarBg:SetScript("OnLeave", function() GameTooltip:Hide() end)
        colRestBarBg:SetScript("OnMouseDown", function(_, button)
            if row.GetScript and row:GetScript("OnClick") then
                row:GetScript("OnClick")(row, button)
            end
        end)

        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(self, button)
            if self.charData then
                ForeverAlts.selectedCharKey = self.charData.fullName or self.charData.name
                if mainFrame and mainFrame.detailPanel then
                    mainFrame.detailPanel.currentChar = self.charData
                end
                local curTab = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab
                if button == "RightButton" then
                    ForeverAlts:ShowRowContextMenu(self, self.charData)
                elseif curTab == 7 then
                    if IsShiftKeyDown and IsShiftKeyDown() then
                        ForeverAlts:CycleCharacterSupplyRole(self.charData)
                        ForeverAlts:RequestRender()
                    else
                        ForeverAlts:ShowMailRouteDialog(self.charData)
                    end
                elseif IsShiftKeyDown and IsShiftKeyDown() and ForeverAlts:IsForeverMode() then
                    ForeverAlts:CycleCharacterTier(self.charData)
                    ForeverAlts:RequestRender()
                else
                    local now = (GetTime and GetTime()) or time()
                    if self.lastClickTime and (now - self.lastClickTime) < 0.35 then
                        ForeverAlts:ShowDossierPopup(self.charData)
                    end
                    self.lastClickTime = now
                    ForeverAlts:Render()
                end
            end
        end)

        row:SetScript("OnEnter", function(self)
            local isSelected = (ForeverAlts.selectedCharKey and self.charData and (self.charData.fullName == ForeverAlts.selectedCharKey or self.charData.name == ForeverAlts.selectedCharKey))
            if not isSelected then
                if self.SetBackdropColor then self:SetBackdropColor(raisedR, raisedG, raisedB, 0.95) end
                if self.SetBackdropBorderColor then self:SetBackdropBorderColor(lineR, lineG, lineB, 0.65) end
            end
            local curTab = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab
            if curTab == 3 and self.charData then
                ForeverAlts:ShowRestedTooltip(self, self.charData)
            end
        end)

        row:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            local isSelected = (ForeverAlts.selectedCharKey and self.charData and (self.charData.fullName == ForeverAlts.selectedCharKey or self.charData.name == ForeverAlts.selectedCharKey))
            if isSelected then
                if self.SetBackdropColor then self:SetBackdropColor(raisedR, raisedG, raisedB, 0.95) end
                if self.SetBackdropBorderColor then self:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
            else
                if self.SetBackdropColor then self:SetBackdropColor(panelR, panelG, panelB, 0.65) end
                if self.SetBackdropBorderColor then self:SetBackdropBorderColor(lineR, lineG, lineB, 0.35) end
            end
        end)

        rowFrames[i] = row
    end
    frame.rowFrames = rowFrames

    frame:SetScript("OnShow", function(self)
        SetFramePropagateKeyboard(self, true)
        ForeverAlts:ApplyLayoutSize()
        ForeverAlts:Render()
    end)
    frame:SetScript("OnHide", function(self)
        SetFramePropagateKeyboard(self, true)
        if frame.searchBox then
            frame.searchBox:ClearFocus()
        end
        if frame.promptBox then
            frame.promptBox:ClearFocus()
        end
        if ForeverAlts.EndTour then
            ForeverAlts:EndTour()
        end
    end)

    return frame
end

function ForeverAlts:CreateMainFrame()
    if mainFrame and mainFrame.rowFrames and #mainFrame.rowFrames > 0 then
        rowFrames = mainFrame.rowFrames
        return mainFrame
    end
    if _G["ForeverAltsMainFrame"] and _G["ForeverAltsMainFrame"].rowFrames and #_G["ForeverAltsMainFrame"].rowFrames > 0 then
        mainFrame = _G["ForeverAltsMainFrame"]
        self.mainFrame = mainFrame
        rowFrames = mainFrame.rowFrames
        return mainFrame
    end

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.legacyUI = nil
    end

    return self:CreateModernMainFrame()
end

function ForeverAlts:RecreateMainFrame()
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.legacyUI = nil
    end

    local frame = self:CreateModernMainFrame()
    if frame and frame.rowFrames and #frame.rowFrames > 0 then
        rowFrames = frame.rowFrames
    end
    if self.ApplyTheme then self:ApplyTheme() end
    if self.ApplyFontSizes then self:ApplyFontSizes() end
    if self.ApplyLayoutSize then self:ApplyLayoutSize() end
    if self.Render then self:Render() end
    return frame
end

function ForeverAlts:GetVisibleCharactersList()
    local activeSortBy = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy) or "rested"
    local activeSortAsc = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortAsc ~= nil) and ForeverAltsDB.settings.sortAsc or false
    return self:GetCharactersList(activeSortBy, activeSortAsc, self.activeFilter)
end

function ForeverAlts:GetSelectedOrCurChar()
    local selectedKey = self.selectedCharKey
    local charList = self:GetVisibleCharactersList()
    if not charList or #charList == 0 then
        charList = self:GetCharactersList()
    end
    if not charList or #charList == 0 then
        self:CollectCurrentCharacter(false, true)
        charList = self:GetCharactersList()
    end
    if not charList or #charList == 0 then
        return nil
    end

    if selectedKey then
        for _, c in ipairs(charList) do
            if (c.fullName and c.fullName == selectedKey) or (c.name and c.name == selectedKey) or (c.key and c.key == selectedKey) then
                return c
            end
        end
    end
    local curPrim = self.curPlayerPrimary or self.curPlayerName
    for _, c in ipairs(charList) do
        if (c.fullName and self.curPlayerFullName and c.fullName == self.curPlayerFullName) or
           (c.name and self.curPlayerFullName and c.name == self.curPlayerFullName) or
           (c.name and curPrim and c.name == curPrim) or
           (c.primaryName and curPrim and c.primaryName == curPrim) then
            return c
        end
    end
    return charList[1]
end

function ForeverAlts:UpdateDetailPanel(charArg)
    if not mainFrame or not mainFrame.detailPanel then return end
    local dp = mainFrame.detailPanel
    local char = charArg or self:GetSelectedOrCurChar()
    if not char then
        dp.currentChar = nil
        dp:Hide()
        return
    end
    dp.currentChar = char
    if char.fullName or char.name then
        self.selectedCharKey = char.fullName or char.name
    end
    dp:Show()

    local brandR, brandG, brandB = self:Hex("brand")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local warnR, warnG, warnB = self:Hex("warn")
    local fillR, fillG, fillB = self:Hex("fill")

    -- 1. Avatar & Identity
    local rawName = char.name or char.fullName or "Unknown"
    local classFile = char.classFile or "WARRIOR"
    local cr, cg, cb = self:GetClassColor(classFile)

    if dp.avatar then
        if dp.avatar.SetBackdropBorderColor then
            dp.avatar:SetBackdropBorderColor(cr, cg, cb, 0.9)
        end
        if dp.avatar.text then
            self:SetWidgetFont(dp.avatar.text, 18, "OUTLINE", "mono")
            dp.avatar.text:SetText(tostring(char.level or 1))
            dp.avatar.text:SetTextColor(cr, cg, cb)
        end
    end

    if dp.name then
        local coloredName = self:ColorizePlayerName(rawName, char.classFile)
        dp.name:SetText(coloredName)
    end

    if dp.sub then
        local raceStr = (char.race and char.race ~= "" and char.race ~= "Unknown") and char.race or (char.raceFile == "Scourge" and "Undead") or char.raceFile or ""
        local classStr = char.class or char.className or classFile or ""
        local raceClassStr
        if raceStr ~= "" and classStr ~= "" then
            raceClassStr = string.format("%s %s", raceStr, classStr)
        else
            raceClassStr = (raceStr ~= "") and raceStr or classStr
        end
        local rs, isSF = self:GetCharacterRuleset(char)
        if rs ~= "NORMAL" or isSF then
            local rsTag = isSF and (rs == "HARDCORE" and "HC·SF" or (rs .. "·SF")) or rs
            raceClassStr = raceClassStr .. " · " .. rsTag
        end
        dp.sub:SetText(raceClassStr)
        dp.sub:SetTextColor(mutedR, mutedG, mutedB)
    end
    if dp.btnHide and dp.btnHide.label then
        dp.btnHide.label:SetText(char.hidden and "Unhide" or "Hide")
    end

    -- 2. Rested XP Card
    if dp.restedCard then
        local rested = self:GetRestedData(char)
        local r = self:GetWellRestedRank(char)
        local estRate = char.xpHour or 38000
        local charLP = self:CalculateCharacterLP(char)
        local lpData = self:CalculateAccountLP()

        if dp.restedCard.header then
            if not self:IsRetail() and r > 0 then
                dp.restedCard.header:SetText(string.format("RESTED XP · WELL RESTED R%d (+%d%%)", r, r * 4))
            else
                dp.restedCard.header:SetText("RESTED XP")
            end
        end
        if dp.restedCard.lpText then
            if not self:IsRetail() and charLP then
                dp.restedCard.lpText:SetText(string.format("|cffe8b64a%s LP|r", self:FormatLP(charLP)))
                dp.restedCard.lpText:Show()
            else
                dp.restedCard.lpText:Hide()
            end
        end
        if dp.restedCard.perkLine then
            if not self:IsRetail() then
                dp.restedCard.perkLine:SetText(string.format("Perk: |cffffffffR%d/5 (+%d%%)|r · Cap: |cffffffff%d%%|r · LP: |cffe8b64a%s|r (Acc: %s)", r, r * 4, 150 + (r * 6), self:FormatLP(charLP), self:FormatLP(lpData.effectiveLP)))
                dp.restedCard.perkLine:Show()
            else
                dp.restedCard.perkLine:Hide()
            end
        end

        if rested and not rested.isMaxLevel then
            local pct = rested.percent or 0
            local maxPct = rested.maxPercent or 150
            local poolXP = rested.currentRested or rested.usableXP or 0
            local est = rested.isEstimate and "~" or ""
            local wastedSec, wastedXP, _, timeStr = self:GetRestedWaste(char)

            if dp.restedCard.barBg and dp.restedCard.barFill then
                local ratio = math.min(1.0, math.max(0, pct / maxPct))
                local maxBarW = dp.restedCard.barBg:GetWidth()
                if not maxBarW or maxBarW <= 0 then maxBarW = 312 end
                local barW = math.floor(maxBarW * ratio)
                dp.restedCard.barFill:SetWidth(math.max(1, barW))
                dp.restedCard.barBg:Show()
            end

            if pct >= maxPct then
                if wastedSec and wastedSec > 0 then
                    local dur = timeStr or "0m"
                    dur = dur:gsub(" 0h$", ""):gsub(" 0m$", "")
                    if dur == "Just capped" then dur = "0m" end
                    dp.restedCard.status:SetText(string.format("Capped %s, ~%s XP wasted", dur, self:FormatNumber(wastedXP)))
                    dp.restedCard.status:SetTextColor(warnR, warnG, warnB)
                else
                    dp.restedCard.status:SetText(string.format("At Rested Cap (%d%%)", maxPct))
                    dp.restedCard.status:SetTextColor(fillR, fillG, fillB)
                end
                if dp.restedCard.barFill then
                    dp.restedCard.barFill:SetVertexColor(warnR, warnG, warnB, 1.0)
                end
                if dp.restedCard.rate then
                    dp.restedCard.rate:SetText(string.format("Logging in now banks about %s XP per hour.", self:FormatNumber(estRate)))
                    dp.restedCard.rate:SetTextColor(mutedR, mutedG, mutedB)
                end
            else
                dp.restedCard.status:SetText(string.format("%s%d%% Rested (%s XP pool)", est, pct, self:FormatNumber(poolXP)))
                dp.restedCard.status:SetTextColor(brandR, brandG, brandB)
                if dp.restedCard.barFill then
                    dp.restedCard.barFill:SetVertexColor(fillR, fillG, fillB, 1.0)
                end
                if dp.restedCard.rate then
                    local restRatePerHr = math.floor((rested.ratePerSec or 0) * 3600 + 0.5)
                    if restRatePerHr > 0 then
                        dp.restedCard.rate:SetText(string.format("Caps in %s · +%s XP/hr", rested.timeLeftStr or "---", self:FormatNumber(restRatePerHr)))
                    else
                        dp.restedCard.rate:SetText(string.format("Caps in %s", rested.timeLeftStr or "---"))
                    end
                    dp.restedCard.rate:SetTextColor(mutedR, mutedG, mutedB)
                end
            end
        else
            if dp.restedCard.status then
                dp.restedCard.status:SetText("Target Level Reached")
                dp.restedCard.status:SetTextColor(fillR, fillG, fillB)
            end
            if dp.restedCard.barBg then
                dp.restedCard.barBg:Hide()
            end
            if dp.restedCard.rate then
                dp.restedCard.rate:SetText("Level cap reached · XP accumulation stopped.")
                dp.restedCard.rate:SetTextColor(mutedR, mutedG, mutedB)
            end
        end
    end

    -- 2b. Location & Status Card (Phase 6)
    if dp.infoCard then
        local parkTag = self.GetRestParkStatus and self:GetRestParkStatus(char) or (char.loggedOutInRestZone and "INN" or "WILD!")
        local restTag
        if parkTag == "CITY" then
            restTag = "|cff5aaeff[CITY]|r"
        elseif parkTag == "INN" then
            restTag = "|cff55e39a[INN]|r"
        else
            restTag = "|cffff4d4d[WILD!]|r"
        end
        if dp.infoCard.loc then
            dp.infoCard.loc:SetText(string.format("Location: |cffffffff%s|r %s", tostring(char.location or "Unknown"), restTag))
        end
        if dp.infoCard.hearth then
            dp.infoCard.hearth:SetText(string.format("Hearth: |cffffffff%s|r", tostring(char.bindLocation or "Unknown")))
        end
        if dp.infoCard.seen then
            local isStale, daysInactive = self:IsCharStale(char)
            local staleTag = (isStale and daysInactive) and string.format(" |cffF2B84B[STALE: %dd]|r", tonumber(daysInactive) or 0) or ""
            local seenDate = self:FormatDateSafe(char.lastUpdate)
            dp.infoCard.seen:SetText(string.format("Last seen: |cffffffff%s|r (%s)%s", self:GetTimeAgo(char.lastUpdate), seenDate, staleTag))
        end
        if dp.infoCard.note then
            local noteStr = (char.note and char.note ~= "") and string.format("|cffffd700%s|r", tostring(char.note)) or "|cff9AA6B8None|r"
            dp.infoCard.note:SetText(string.format("Note: %s", noteStr))
        end
    end

    -- 2c. Professions & Cooldowns Card (Phase 6)
    if dp.profCard then
        if dp.profCard.primary then
            local primList = {}
            if char.professions and char.professions.primary and #char.professions.primary > 0 then
                for _, p in ipairs(char.professions.primary) do
                    table.insert(primList, string.format("%s (%d/%d)", p.name or "Unknown", p.rank or 0, p.maxRank or 0))
                end
            end
            local primStr = (#primList > 0) and table.concat(primList, ", ") or "None learned"
            dp.profCard.primary:SetText(string.format("Primary: |cffffffff%s|r", primStr))
        end
        if dp.profCard.secondary then
            local secList = {}
            if char.professions and char.professions.secondary and #char.professions.secondary > 0 then
                for _, s in ipairs(char.professions.secondary) do
                    table.insert(secList, string.format("%s (%d/%d)", s.name or "Unknown", s.rank or 0, s.maxRank or 0))
                end
            end
            local secStr = (#secList > 0) and table.concat(secList, ", ") or "None learned"
            dp.profCard.secondary:SetText(string.format("Secondary: |cffffffff%s|r", secStr))
        end
        if dp.profCard.cooldowns then
            local cdText = FmtTradeCooldowns(char)
            if not char.tradeCooldowns or not next(char.tradeCooldowns) then
                dp.profCard.cooldowns:SetText("Cooldowns: |cff9AA6B8None ready|r")
            else
                dp.profCard.cooldowns:SetText(string.format("Cooldowns: %s", cdText))
            end
        end
    end

    -- 2d. Saved Instances & Lockouts Card (Phase 6)
    if dp.lockCard then
        if dp.lockCard.locks then
            local lockText = FmtRaidLocks(char)
            if not char.lockouts or not next(char.lockouts) then
                dp.lockCard.locks:SetText("Lockouts: |cff9AA6B8No active locks|r")
            else
                dp.lockCard.locks:SetText(string.format("Lockouts: %s", lockText))
            end
        end
    end

    -- 3. Mail & Supply Stream Card
    if dp.mailCard then
        local curRole, isOverride, autoRole = self:GetCharacterEffectiveSupplyRole(char)
        if isOverride then
            dp.mailCard.modeBadge:SetText("[OVERRIDE]")
            dp.mailCard.modeBadge:SetTextColor(warnR, warnG, warnB)
            dp.mailCard.stream:SetText(curRole)
            dp.mailCard.stream:SetTextColor(brandR, brandG, brandB)
        else
            dp.mailCard.modeBadge:SetText("[AUTO]")
            dp.mailCard.modeBadge:SetTextColor(fillR, fillG, fillB)
            dp.mailCard.stream:SetText(autoRole or curRole or "General Mule")
            dp.mailCard.stream:SetTextColor(textR, textG, textB)
        end

        local pCount = self:GetCharacterPendingMail(char)
        if pCount > 0 then
            local pStr = (pCount == 1) and "1 item pending" or string.format("%d items pending", pCount)
            dp.mailCard.pending:SetText(pStr)
            dp.mailCard.pending:SetTextColor(fillR, fillG, fillB)
        else
            dp.mailCard.pending:SetText("No pending materials in bags")
            dp.mailCard.pending:SetTextColor(mutedR, mutedG, mutedB)
        end

        if dp.mailCard.btnCook and dp.mailCard.btnCook.label then
            local cookOn = (char.routeCooking == true)
            dp.mailCard.btnCook.label:SetText(cookOn and "|cff55e39aCook: ON|r" or "|cffa9a08cCook: OFF|r")
        end
        if dp.mailCard.btnFA and dp.mailCard.btnFA.label then
            local faOn = (char.routeFirstAid == true)
            dp.mailCard.btnFA.label:SetText(faOn and "|cff55e39aFA: ON|r" or "|cffa9a08cFA: OFF|r")
        end
    end
end

function ForeverAlts:NavigateSelection(delta)
    local chars = self:GetVisibleCharactersList()
    if not chars or #chars == 0 then return end
    local curChar = self:GetSelectedOrCurChar()
    local curIndex = 1
    if curChar then
        for i, c in ipairs(chars) do
            if (c.fullName and curChar.fullName and c.fullName == curChar.fullName)
                or (c.name and curChar.name and c.name == curChar.name) then
                curIndex = i
                break
            end
        end
    end
    local newIndex = math.max(1, math.min(#chars, curIndex + delta))
    local sel = chars[newIndex]
    if sel then
        self.selectedCharKey = sel.fullName or sel.name
        local rpp = (self.GetRowsPerPage and self:GetRowsPerPage()) or 12
        local page = math.floor((newIndex - 1) / rpp) + 1
        if page ~= currentPage then
            currentPage = page
        end
        PlayRetroSound()
        self:Render()
    end
end

-- ----------------------------------------------------------------------------
-- Terminal Render Engine (Coalesced with Dirty Flag)
-- ----------------------------------------------------------------------------
local renderTimerPending = false

function ForeverAlts:RequestRender()
    self._cachedSidebarBadges = nil
    renderDirty = true
    if self.UpdateLDB then
        self:UpdateLDB()
    end
    if not mainFrame or not mainFrame:IsShown() then
        return
    end
    if not renderTimerPending then
        renderTimerPending = true
        local safeAfter = self.SafeAfter or (C_Timer and C_Timer.After)
        if safeAfter then
            safeAfter(0.1, function()
                renderTimerPending = false
                if renderDirty and mainFrame and mainFrame:IsShown() then
                    renderDirty = false
                    ForeverAlts:Render()
                end
            end)
        else
            renderTimerPending = false
            renderDirty = false
            ForeverAlts:Render()
        end
    end
end

-- ----------------------------------------------------------------------------
-- Shared Character Row Component (Dual circular gauges, details, g/s/c coins)
-- ----------------------------------------------------------------------------
local rowDerivedScratch = {}

function ForeverAlts:RenderCharRow(row, char, derived)
    if not row or not char then return end

    derived = derived or {}
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB = self:Hex("line")
    local panelR, panelG, panelB = self:Hex("panel")
    local brandR, brandG, brandB = self:Hex("brand")
    local warnR, warnG, warnB = self:Hex("warn")
    local fillR, fillG, fillB = self:Hex("fill")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local dangerR, dangerG, dangerB = self:Hex("danger")
    if derived.raisedR then raisedR, raisedG, raisedB = derived.raisedR, derived.raisedG, derived.raisedB end
    if derived.lineR then lineR, lineG, lineB = derived.lineR, derived.lineG, derived.lineB end
    if derived.panelR then panelR, panelG, panelB = derived.panelR, derived.panelG, derived.panelB end
    if derived.brandR then brandR, brandG, brandB = derived.brandR, derived.brandG, derived.brandB end
    if derived.warnR then warnR, warnG, warnB = derived.warnR, derived.warnG, derived.warnB end
    if derived.dangerR then dangerR, dangerG, dangerB = derived.dangerR, derived.dangerG, derived.dangerB end
    if derived.fillR then fillR, fillG, fillB = derived.fillR, derived.fillG, derived.fillB end
    if derived.textR then textR, textG, textB = derived.textR, derived.textG, derived.textB end
    if derived.mutedR then mutedR, mutedG, mutedB = derived.mutedR, derived.mutedG, derived.mutedB end

    local classFile = derived.classFile or char.classFile or "WARRIOR"
    local cr, cg, cb = derived.cr, derived.cg, derived.cb
    if not cr then
        cr, cg, cb = self:GetClassColor(classFile)
    end

    local isSelected = derived.isSelected
    if isSelected == nil then
        isSelected = (self.selectedCharKey and (char.fullName == self.selectedCharKey or char.name == self.selectedCharKey))
    end

    local xpData = derived.xpData or self:GetLevelProgressData(char)
    local rested = derived.rested or self:GetRestedData(char)
    local wastedSec = derived.wastedSec
    local wastedXP = derived.wastedXP
    local timeStr = derived.timeStr
    if wastedSec == nil and wastedXP == nil then
        local w1, w2, w3, w4 = self:GetRestedWaste(char)
        wastedSec, wastedXP, timeStr = w1, w2, (w3 and w4) or w4
    end

    local restedIgnored = (self.IsRestedIgnored and self:IsRestedIgnored(char)) or false
    local isFull = (not restedIgnored) and rested and rested.isFull
    local isWasting = (not restedIgnored) and (wastedSec and wastedSec > 0)
    local isCappedOrWasting = isFull or isWasting

    -- 1. Urgency & Row Highlighting
    -- Capped or wasting alts get a warning border and subtle alert background
    local rowIndex = row.rowIndex or 1
    if isSelected then
        if row.SetBackdropColor then row:SetBackdropColor(raisedR, raisedG, raisedB, 0.95) end
        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
    elseif isCappedOrWasting then
        local bgR = (rowIndex % 2 == 0) and (raisedR * 0.82 + warnR * 0.18) or (panelR * 0.82 + warnR * 0.18)
        local bgG = (rowIndex % 2 == 0) and (raisedG * 0.82 + warnG * 0.18) or (panelG * 0.82 + warnG * 0.18)
        local bgB = (rowIndex % 2 == 0) and (raisedB * 0.82 + warnB * 0.18) or (panelB * 0.82 + warnB * 0.18)
        if row.SetBackdropColor then row:SetBackdropColor(bgR, bgG, bgB, 0.75) end
        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(warnR, warnG, warnB, 0.90) end
    else
        local rowBgR = (rowIndex % 2 == 0) and raisedR or panelR
        local rowBgG = (rowIndex % 2 == 0) and raisedG or panelG
        local rowBgB = (rowIndex % 2 == 0) and raisedB or panelB
        if row.SetBackdropColor then row:SetBackdropColor(rowBgR, rowBgG, rowBgB, 0.65) end
        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(lineR, lineG, lineB, 0.35) end
    end

    -- Dim Level 1 alts with 0% XP and 0% Rested, or explicitly hidden alts
    local isDimmed = (char.hidden == true) or ((char.level == 1) and ((xpData and xpData.curXP or 0) == 0) and ((rested and rested.currentRested or 0) == 0))
    row:SetAlpha(isDimmed and 0.55 or 1.0)

    -- 2. 34px Class-Coloured Square with Character Level
    if row.classRing then
        if row.classRing.SetBackdropBorderColor then
            row.classRing:SetBackdropBorderColor(cr, cg, cb, 0.95)
        end
        if row.classRing.SetBackdropColor then
            row.classRing:SetBackdropColor(cr * 0.15, cg * 0.15, cb * 0.15, 0.70)
        end
        if row.classRingInitial then
            self:SetWidgetFont(row.classRingInitial, 15, "OUTLINE", "mono")
            row.classRingInitial:SetText(tostring(char.level or 1))
            row.classRingInitial:SetTextColor(cr, cg, cb)
        end
        row.classRing:Show()
    end

    -- 3. Name Line (with Ruleset, Park Sanity Flag & Hidden tags) & Subline
    if row.nameLine then
        self:SetWidgetFont(row.nameLine, 16, "OUTLINE", "normal")
        row.nameLine:ClearAllPoints()
        row.nameLine:SetPoint("TOPLEFT", row.classRing, "TOPRIGHT", 12, 2)
        row.nameLine:SetPoint("RIGHT", row, "LEFT", 295, 0)
        local displayName = char.name or "Unknown"
        local tags = {}
        local rs, isSF = self:GetCharacterRuleset(char)
        if rs ~= "NORMAL" or isSF then
            local rsLbl = isSF and (rs == "HARDCORE" and "HC·SF" or (rs .. "·SF")) or rs
            table.insert(tags, "|cffffb547[" .. rsLbl .. "]|r")
        end
        local parkTag = self.GetRestParkStatus and self:GetRestParkStatus(char)
        if parkTag == "CITY" then
            table.insert(tags, "|cff5aaeff[CITY]|r")
        elseif parkTag == "INN" then
            table.insert(tags, "|cff55e39a[INN]|r")
        elseif parkTag == "WILD!" and not restedIgnored then
            table.insert(tags, "|cffff4d4d[WILD!]|r")
        end
        if char.hidden then
            table.insert(tags, "|cff888888[HIDDEN]|r")
        end
        if #tags > 0 then
            row.nameLine:SetText(displayName .. " " .. table.concat(tags, " "))
        else
            row.nameLine:SetText(displayName)
        end
        row.nameLine:SetTextColor(cr, cg, cb)
        row.nameLine:Show()
    end

    if row.subLine then
        self:SetWidgetFont(row.subLine, 13, "", "normal")
        row.subLine:ClearAllPoints()
        row.subLine:SetPoint("BOTTOMLEFT", row.classRing, "BOTTOMRIGHT", 12, -2)
        row.subLine:SetPoint("RIGHT", row, "LEFT", 295, 0)
        local race = (char.race and char.race ~= "" and char.race ~= "Unknown") and char.race or (char.raceFile == "Scourge" and "Undead") or char.raceFile or "Unknown"
        local faction = char.faction or (self.InferFaction and self:InferFaction(char)) or "Neutral"
        local class = char.class or char.className or classFile
        if char.location and char.location ~= "" then
            row.subLine:SetText(string.format("%s · %s %s · %s", char.location, race, class, faction))
        else
            row.subLine:SetText(string.format("%s %s · %s", race, class, faction))
        end
        row.subLine:SetTextColor(mutedR, mutedG, mutedB)
        row.subLine:Show()
    end

    -- 4. Gauge 1: Level XP Circular Progress (Size 44, centered at x=335, y=0)
    -- Explicit Ring Meaning: % of current level
    if row.gaugeXP then
        row.gaugeXP:ClearAllPoints()
        row.gaugeXP:SetSize(44, 44)
        row.gaugeXP:SetPoint("CENTER", row, "LEFT", 335, 0)
        if xpData and not xpData.isMaxLevel then
            local xpRatio = xpData.ratio or 0
            if (xpData.curXP or 0) <= 0 then
                row.gaugeXP:SetProgress(0, mutedR, mutedG, mutedB, "0%")
            else
                row.gaugeXP:SetProgress(xpRatio, fillR, fillG, fillB, string.format("%d%%", xpData.percent))
            end
        else
            row.gaugeXP:SetProgress(1.0, mutedR, mutedG, mutedB, "MAX")
        end
        row.gaugeXP:Show()
    end

    -- 5. Gauge 2: Rested XP Circular Progress (Size 44, centered at x=412, y=0)
    -- Explicit Ring Meaning: % of rested cap (150%+)
    if row.gaugeRest then
        row.gaugeRest:ClearAllPoints()
        row.gaugeRest:SetSize(44, 44)
        row.gaugeRest:SetPoint("CENTER", row, "LEFT", 412, 0)
        if restedIgnored then
            row.gaugeRest:SetProgress(0, mutedR, mutedG, mutedB, "---")
        elseif rested and not rested.isMaxLevel then
            local restRatio = rested.ratio or 0
            if isCappedOrWasting then
                if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
                    row.gaugeRest:SetProgress(1.0, dangerR, dangerG, dangerB, "CAP")
                else
                    row.gaugeRest:SetProgress(1.0, warnR, warnG, warnB, "CAP")
                end
            else
                local est = rested.isEstimate and "~" or ""
                local curR = rested.currentRested or 0
                local charMaxXP = (char and char.maxXP and char.maxXP > 0 and char.maxXP) or (row.charData and row.charData.maxXP and row.charData.maxXP > 0 and row.charData.maxXP) or 1
                local rawLvlPct = (curR / charMaxXP) * 100
                if curR <= 0 then
                    row.gaugeRest:SetProgress(0, mutedR, mutedG, mutedB, "0%")
                else
                    local pctStr
                    if rawLvlPct >= 100 then
                        pctStr = string.format("%s%d%%", est, math.floor(rawLvlPct + 0.5))
                    else
                        local floored = math.floor(rawLvlPct)
                        local frac = math.floor((rawLvlPct - floored) * 10 + 0.5)
                        if frac > 0 and frac < 10 then
                            pctStr = string.format("%s%d.%d%%", est, floored, frac)
                        elseif frac >= 10 then
                            pctStr = string.format("%s%d%%", est, floored + 1)
                        else
                            pctStr = string.format("%s%d%%", est, floored)
                        end
                    end
                    row.gaugeRest:SetProgress(restRatio, brandR, brandG, brandB, pctStr)
                end
            end
        else
            row.gaugeRest:SetProgress(0, mutedR, mutedG, mutedB, "---")
        end
        row.gaugeRest:Show()
    end

    -- 6. Rested Details Text (Time to Cap, vertically centered at x=450)
    if row.betaPoolText then
        row.betaPoolText:Hide()
    end

    if row.betaRateText then
        self:SetWidgetFont(row.betaRateText, 15, "", "mono")
        if restedIgnored then
            row.betaRateText:SetText("Bank Alt")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        elseif rested and not rested.isMaxLevel then
            if isCappedOrWasting then
                if wastedSec and wastedSec > 0 then
                    row.betaRateText:SetText(string.format("Capped %s ago (≈%s wasted)", timeStr or "", self:FormatNumber(wastedXP or 0)))
                    row.betaRateText:SetTextColor(warnR, warnG, warnB)
                else
                    row.betaRateText:SetText("At Cap (Ready to play)")
                    row.betaRateText:SetTextColor(fillR, fillG, fillB)
                end
            else
                local timeCap = rested.timeLeftStr or "---"
                if timeCap == "---" or timeCap == "" then
                    row.betaRateText:SetText("---")
                    row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
                elseif timeCap:find("FULL") or timeCap:find("CAP") then
                    row.betaRateText:SetText("At Cap (Ready to play)")
                    row.betaRateText:SetTextColor(fillR, fillG, fillB)
                elseif timeCap:sub(1, 1) == "~" then
                    row.betaRateText:SetText(string.format("~Caps in %s", timeCap:sub(2)))
                    row.betaRateText:SetTextColor(textR, textG, textB)
                else
                    row.betaRateText:SetText(string.format("Caps in %s", timeCap))
                    row.betaRateText:SetTextColor(textR, textG, textB)
                end
            end
        elseif rested and rested.isMaxLevel then
            row.betaRateText:SetText("Level Cap Reached")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        else
            row.betaRateText:SetText("---")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        end

        -- Compact Action Nudge Strip (Cooldowns, Mail Expiry, Prof Cap / LP Proximity)
        local nudgeParts = {}
        if self.GetCharacterCooldownSummary then
            local cdSum = self:GetCharacterCooldownSummary(char)
            for _, rCd in ipairs(cdSum.ready or {}) do
                table.insert(nudgeParts, "|cff55e39a[" .. rCd.label .. "]|r")
            end
            local showTicking = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showTickingCooldownsOnOverview == false)
            if showTicking and cdSum.ticking and cdSum.ticking[1] then
                table.insert(nudgeParts, "|cffa9a08c[" .. cdSum.ticking[1].label .. "]|r")
            end
        end
        if self.GetCharacterMailNudge then
            local mNudge = self:GetCharacterMailNudge(char)
            if mNudge then
                local dStr = (mNudge.daysLeft < 1.0) and string.format("%.0fh", math.max(1, mNudge.daysLeft * 24)) or string.format("%dd", math.floor(mNudge.daysLeft + 0.5))
                local mColor = mNudge.urgent and "ff4d4d" or (mNudge.warning and "ffb547" or "a9a08c")
                local mLbl = mNudge.urgent and "MAIL!" or "MAIL"
                table.insert(nudgeParts, string.format("|cff%s[%s %d · %s]|r", mColor, mLbl, mNudge.count, dStr))
            end
        end
        if self.GetCharacterProfessionWarnings then
            local pWarns = self:GetCharacterProfessionWarnings(char)
            if pWarns and pWarns[1] then
                local pw = pWarns[1]
                local pwColor = (pw.kind == "capped" and "ff4d4d") or (pw.kind == "lp" and "57d6e8") or "ffb547"
                table.insert(nudgeParts, string.format("|cff%s[%s]|r", pwColor, pw.tag))
            end
        end

        row.betaRateText:ClearAllPoints()
        if #nudgeParts > 0 and row.nudgeLine then
            row.betaRateText:SetPoint("LEFT", row, "LEFT", 450, 7)
            row.betaRateText:SetPoint("RIGHT", row, "LEFT", 680, 0)
            row.nudgeLine:ClearAllPoints()
            row.nudgeLine:SetPoint("TOPLEFT", row.betaRateText, "BOTTOMLEFT", 0, -2)
            row.nudgeLine:SetPoint("RIGHT", row, "LEFT", 680, 0)
            row.nudgeLine:SetText(table.concat(nudgeParts, " "))
            row.nudgeLine:Show()
        else
            row.betaRateText:SetPoint("LEFT", row, "LEFT", 450, 0)
            row.betaRateText:SetPoint("RIGHT", row, "LEFT", 680, 0)
            if row.nudgeLine then
                row.nudgeLine:SetText("")
                row.nudgeLine:Hide()
            end
        end
        row.betaRateText:Show()
    end

    -- 7. Wealth (Gold, Silver & Copper with colored g/s/c coins)
    if row.goldText then
        self:SetWidgetFont(row.goldText, 16, "OUTLINE", "mono")
        local copper = char.money or 0
        row.goldText:SetText(self:FormatCoins(copper))
        row.goldText:SetTextColor(textR, textG, textB)
        row.goldText:Show()
    end

    -- 8. Hide linear bars, status chip, and multi-column cells
    if row.statusPill then row.statusPill:Hide() end
    if row.restBarBg then row.restBarBg:Hide() end
    if row.restLabel then row.restLabel:Hide() end
    if row.colRestBarBg then row.colRestBarBg:Hide() end
    if row.colRestLabel then row.colRestLabel:Hide() end
    if row.cells then
        for idx = 1, #row.cells do
            local cell = row.cells[idx]
            if cell then
                cell:SetText("")
                cell:Hide()
            end
        end
    end
end

function ForeverAlts:Render(force)
    renderDirty = false
    if self.UpdateLDB then
        self:UpdateLDB()
    end
    if not mainFrame or (not force and not mainFrame:IsShown()) then return end

    local ok, err = pcall(function()
        if (not rowFrames or #rowFrames == 0) and mainFrame and mainFrame.rowFrames and #mainFrame.rowFrames > 0 then
            rowFrames = mainFrame.rowFrames
        end
        local activeTab = ForeverAltsDB.settings.activeTab or 1
        if activeTab == 7 then
            self._cachedMailReadySummary = self:GetMailReadySummary()
        else
            self._cachedMailReadySummary = nil
        end
        local t = self:GetTheme()

    -- Highlight active tab button
    local isComp = self:IsCompact()
    local tabTitles = {
        [1] = "OVERVIEW",
        [2] = "FOREVER ROUTE",
        [3] = "RESTED XP MONITOR",
        [4] = "PROFESSIONS & MILESTONES",
        [5] = "ECONOMY & WEALTH",
        [6] = "WORLD & INSTANCE LOCKS",
        [7] = "MAIL LOGISTICS & SUPPLY CHAIN",
        [8] = "SETTINGS & PREFERENCES",
        [9] = "SETTINGS & PREFERENCES",
        [10] = "BAGS & BANK",
    }
    local curTabTitle = tabTitles[activeTab] or "OVERVIEW"
    if mainFrame.titleText then
        mainFrame.titleText:SetText("ForeverAlts")
    end
    if mainFrame.subTitleText then
        mainFrame.subTitleText:SetText(isComp and "/ ALT MONITOR" or "/ ALT MONITOR")
    end
    if mainFrame.subViewTitle then
        mainFrame.subViewTitle:SetText(curTabTitle)
        mainFrame.subViewTitle:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
    end
    if mainFrame.subViewFilters then
        if activeTab == 7 then
            mainFrame.subViewFilters:SetText("CLICK ALT TO CONFIGURE ROUTING · SHIFT-CLICK TO CYCLE")
        elseif activeTab == 8 then
            mainFrame.subViewFilters:SetText("CONFIGURATION · CRT THEMES · SCALE · CHAT CLONER")
        elseif activeTab == 10 then
            mainFrame.subViewFilters:SetText("EQUIPPED BAG SLOTS · BANK STORAGE · SLOT SIZES & UPGRADE CANDIDATES")
        elseif activeTab == 6 then
            mainFrame.subViewFilters:SetText("COOLDOWNS · RAID LOCKOUTS · LAST ACTIVE ZONES · HEARTHSTONE BINDS")
        elseif activeTab == 4 then
            mainFrame.subViewFilters:SetText("PRIMARY & SECONDARY PROFESSIONS · RECIPE MILESTONES · SKILL CAPS")
        elseif activeTab == 3 then
            local selChar = self:GetSelectedOrCurChar()
            local r = self:GetWellRestedRank(selChar)
            local charLP = self:CalculateCharacterLP(selChar)
            local lpData = self:CalculateAccountLP()
            local lpVal = (lpData and lpData.effectiveLP) or 0
            local cName = (selChar and (selChar.fullName or selChar.name)) or "Character"
            mainFrame.subViewFilters:SetText(string.format("%s: WELL RESTED R%d (+%d%%) · ALT: %s LP · ACCOUNT: %s LP", string.upper(cName), r, r * 4, self:FormatLP(charLP), self:FormatLP(lpVal)))
        elseif activeTab == 1 then
            if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode == "table" then
                mainFrame.subViewFilters:SetText("NUMERIC RESTED & PROGRESSION ANALYSIS TABLE")
            else
                mainFrame.subViewFilters:SetText("CONSOLIDATED DASHBOARD · DUAL CIRCULAR GAUGES (XP & RESTED)")
            end
        else
            mainFrame.subViewFilters:SetText("FOREVERALTS · CHARACTER MANAGEMENT")
        end
    end

    -- Highlight active tab button with clear amber pill outline
    for _, tabBtn in ipairs(mainFrame.tabButtons or {}) do
        local base = isComp and tabBtn.compactText or tabBtn.baseText
        local isActive = (tabBtn.tabId == activeTab)
        tabBtn.label:SetText(base)
        local raisedR, raisedG, raisedB = self:Hex("raised")
        local lineR, lineG, lineB, lineA = self:Hex("line")
        local mutedR, mutedG, mutedB = self:Hex("muted")
        local brandR, brandG, brandB = self:Hex("brand")
        if tabBtn.SetBackdropColor then
            tabBtn:SetBackdropColor(isActive and raisedR or 0, isActive and raisedG or 0, isActive and raisedB or 0, isActive and 0.85 or 0)
        end
        if tabBtn.SetBackdropBorderColor then
            tabBtn:SetBackdropBorderColor(isActive and lineR or 0, isActive and lineG or 0, isActive and lineB or 0, isActive and lineA or 0)
        end
        tabBtn.label:SetTextColor(isActive and brandR or mutedR, isActive and brandG or mutedG, isActive and brandB or mutedB)
    end

    if mainFrame.mailActionBar then
        if activeTab == 7 then
            mainFrame.mailActionBar:Show()
            local isCons = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoMailConsumables
            if mainFrame.mailActionBar.btnConsumables and mainFrame.mailActionBar.btnConsumables.label then
                mainFrame.mailActionBar.btnConsumables.label:SetText(isCons and "Auto-Mail Consumables: ON" or "Auto-Mail Consumables: OFF")
            end
        else
            mainFrame.mailActionBar:Hide()
        end
    end

    if mainFrame.wellRestedBadge then
        if activeTab == 3 and not self:IsRetail() then
            local selChar = self:GetSelectedOrCurChar()
            local r = self:GetWellRestedRank(selChar)
            local charLP = self:CalculateCharacterLP(selChar)
            local lpData = self:CalculateAccountLP()
            local lpVal = (lpData and lpData.effectiveLP) or 0
            local cName = (selChar and (selChar.fullName or selChar.name)) or "Char"
            local badgeStr = string.format("%s: R%d (+%d%%) · %s LP (Acc: %s)", cName, r, r * 4, self:FormatLP(charLP), self:FormatLP(lpVal))
            mainFrame.wellRestedBadge.text:SetText(badgeStr)
            mainFrame.wellRestedBadge:SetWidth(math.max(160, #badgeStr * 7 + 20))
            mainFrame.wellRestedBadge:Show()
        else
            mainFrame.wellRestedBadge:Hide()
        end
    end

    if mainFrame.btnViewMode then
        if activeTab == 1 then
            mainFrame.btnViewMode:Show()
            local curMode = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode) or "gauges"
            if curMode == "table" then
                mainFrame.btnViewMode.label:SetText("View: Table")
            else
                mainFrame.btnViewMode.label:SetText("View: Gauges")
            end
        else
            mainFrame.btnViewMode:Hide()
        end
    end

    if mainFrame.headerFrame and mainFrame.rowsContainer and mainFrame.filterBar and mainFrame.mainCol then
        if activeTab == 8 or activeTab == 10 then
            mainFrame.headerFrame:Hide()
            mainFrame.rowsContainer:Hide()
        else
            mainFrame.headerFrame:ClearAllPoints()
            mainFrame.headerFrame:SetPoint("TOPLEFT", mainFrame.filterBar, "BOTTOMLEFT", 0, -4)
            mainFrame.headerFrame:SetPoint("RIGHT", mainFrame.mainCol, "RIGHT", 0, 0)
            mainFrame.headerFrame:Show()
            mainFrame.rowsContainer:ClearAllPoints()
            mainFrame.rowsContainer:SetPoint("TOPLEFT", mainFrame.headerFrame, "BOTTOMLEFT", 0, -4)
            mainFrame.rowsContainer:SetPoint("BOTTOMRIGHT", mainFrame.mainCol, "BOTTOMRIGHT", 0, 0)
            mainFrame.rowsContainer:Show()
        end
    elseif mainFrame.headerFrame then
        if activeTab == 8 or activeTab == 10 then
            mainFrame.headerFrame:Hide()
        else
            mainFrame.headerFrame:Show()
        end
        if mainFrame.rowsContainer then
            if activeTab == 8 or activeTab == 10 then
                mainFrame.rowsContainer:Hide()
            else
                mainFrame.rowsContainer:Show()
            end
        end
    end

    -- Update dynamic ASCII border lines based on active frame width
    self:UpdateBorders()
    if mainFrame.btnCompact then
        mainFrame.btnCompact.label:SetText(isComp and "[ COMPACT* ]" or "[ COMPACT ]")
    end
    if mainFrame.btnPerk then
        if self:IsRetail() then
            mainFrame.btnPerk:Hide()
        else
            mainFrame.btnPerk:Show()
            if mainFrame.btnPerk.label then
                local selChar = self:GetSelectedOrCurChar()
                local r = self:GetWellRestedRank(selChar)
                local charLP = self:CalculateCharacterLP(selChar)
                mainFrame.btnPerk.label:SetText(string.format("[ WELL RESTED: R%d · %s LP ]", r, self:FormatLP(charLP)))
                mainFrame.btnPerk:SetWidth(170)
            end
        end
    end

    -- ------------------------------------------------------------------------
    -- Level 1: Recommended Next Action Hero Card / Mail Dispatch Hero Card
    -- ------------------------------------------------------------------------
    local nextList = self:GetNextAltsPriority()
    self._cachedPriorityList = nextList

    if activeTab == 1 then
            if mainFrame.nextBanner then
                mainFrame.nextBanner:Show()
                self:UpdatePlayNextBanner()
            end
            if mainFrame.mailRoutingBanner then
                mainFrame.mailRoutingBanner:Hide()
            end
            if mainFrame.filterBar then
                mainFrame.filterBar:ClearAllPoints()
                mainFrame.filterBar:SetPoint("TOPLEFT", mainFrame.nextBanner, "BOTTOMLEFT", 0, -8)
                mainFrame.filterBar:SetPoint("TOPRIGHT", mainFrame.nextBanner, "BOTTOMRIGHT", 0, -8)
                mainFrame.filterBar:Show()
            end
        elseif activeTab == 7 then
            if mainFrame.nextBanner then
                mainFrame.nextBanner:Hide()
            end
            if mainFrame.mailRoutingBanner then
                local mrb = mainFrame.mailRoutingBanner
                mrb:Show()
                local pR, pG, pB, pA = self:Hex("panel")
                local lR, lG, lB, lA = self:Hex("line")
                local hiR, hiG, hiB = self:Hex("accent")
                if mrb.SetBackdropColor then mrb:SetBackdropColor(pR, pG, pB, pA) end
                if mrb.SetBackdropBorderColor then mrb:SetBackdropBorderColor(lR, lG, lB, lA) end
                if mrb.title then mrb.title:SetTextColor(hiR, hiG, hiB) end
                if mrb.btnOverflowMaxed and mrb.btnOverflowMaxed.label then
                    local skipMax = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)
                    mrb.btnOverflowMaxed.label:SetText(skipMax and "|cff55e39aOverflow Maxed (300): ON|r" or "|cffffb033Overflow Maxed (300): OFF|r")
                end
                if mrb.btnFullStacksOnly and mrb.btnFullStacksOnly.label then
                    local fsOnly = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.mailFullStacksOnly == true)
                    mrb.btnFullStacksOnly.label:SetText(fsOnly and "|cff55e39aFull Stacks (Mats): ON|r" or "|cffffb033Full Stacks (Mats): OFF|r")
                end
                local overview = (self.GetMailRoutingOverview and self:GetMailRoutingOverview()) or {}
                local row1, row2 = {}, {}
                for idx, item in ipairs(overview) do
                    local destTxt = "|cffa9a08c--|r"
                    if item.destName then
                        local _, _, _, colorHex = self:GetClassColor(item.classFile)
                        colorHex = colorHex or "f4ead2"
                        local suffix = (item.reason == "Overflow") and "*" or ""
                        destTxt = string.format("|cff%s%s%s|r", colorHex, item.destName, suffix)
                    end
                    local chip = string.format("|cffa9a08c%s:|r %s", item.label, destTxt)
                    if idx <= 5 then
                        table.insert(row1, chip)
                    else
                        table.insert(row2, chip)
                    end
                end
                if mrb.line1 then mrb.line1:SetText(table.concat(row1, "  |cff555555·|r  ")) end
                if mrb.line2 then mrb.line2:SetText(table.concat(row2, "  |cff555555·|r  ")) end
            end
            if mainFrame.filterBar then
                mainFrame.filterBar:ClearAllPoints()
                if mainFrame.mailRoutingBanner then
                    mainFrame.filterBar:SetPoint("TOPLEFT", mainFrame.mailRoutingBanner, "BOTTOMLEFT", 0, -8)
                    mainFrame.filterBar:SetPoint("TOPRIGHT", mainFrame.mailRoutingBanner, "BOTTOMRIGHT", 0, -8)
                else
                    mainFrame.filterBar:SetPoint("TOPLEFT", mainFrame.mainCol, "TOPLEFT", 0, 0)
                    mainFrame.filterBar:SetPoint("TOPRIGHT", mainFrame.mainCol, "TOPRIGHT", 0, 0)
                end
                mainFrame.filterBar:Show()
            end
        elseif activeTab == 8 or activeTab == 10 then
            if mainFrame.nextBanner then
                mainFrame.nextBanner:Hide()
            end
            if mainFrame.mailRoutingBanner then
                mainFrame.mailRoutingBanner:Hide()
            end
            if mainFrame.filterBar then
                mainFrame.filterBar:Hide()
            end
        else
            if mainFrame.nextBanner then
                mainFrame.nextBanner:Hide()
            end
            if mainFrame.mailRoutingBanner then
                mainFrame.mailRoutingBanner:Hide()
            end
            if mainFrame.filterBar then
                mainFrame.filterBar:ClearAllPoints()
                mainFrame.filterBar:SetPoint("TOPLEFT", mainFrame.mainCol, "TOPLEFT", 0, 0)
                mainFrame.filterBar:SetPoint("TOPRIGHT", mainFrame.mainCol, "TOPRIGHT", 0, 0)
                mainFrame.filterBar:Show()
            end
        end

    -- ------------------------------------------------------------------------
    -- Level 2: 3 Modern KPI Metric Cards (RESTED | PROFESSIONS | GOLD)
    -- ------------------------------------------------------------------------
    local metrics = self:GetRosterSummaryMetrics()
    local charList = self:GetCharactersList()

    if mainFrame.metaText then
        local realmName = (GetRealmName and GetRealmName()) or "Forever"
        mainFrame.metaText:SetText(string.format("%d CHARACTERS · RESTED RECOVERY ACTIVE · REALM: %s", metrics.totalAlts or #charList, realmName:upper()))
        mainFrame.metaText:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
    end

    if mainFrame.kpiCards then
        if activeTab == 7 then
            local mailSummary = self._cachedMailReadySummary or self:GetMailReadySummary()
            local autoCount = 0
            local overrideCount = 0
            for _, c in ipairs(charList) do
                local _, isOv = self:GetCharacterEffectiveSupplyRole(c)
                if isOv then
                    overrideCount = overrideCount + 1
                else
                    autoCount = autoCount + 1
                end
            end
            if mainFrame.kpiCards.rested then
                if mainFrame.kpiCards.rested.title then mainFrame.kpiCards.rested.title:SetText("ROUTED ALTS") end
                if mainFrame.kpiCards.rested.val then
                    mainFrame.kpiCards.rested.val:SetText(tostring(#charList))
                    mainFrame.kpiCards.rested.val:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
                end
                if mainFrame.kpiCards.rested.sub then mainFrame.kpiCards.rested.sub:SetText("Supply network alts") end
            end
            if mainFrame.kpiCards.profs then
                if mainFrame.kpiCards.profs.title then mainFrame.kpiCards.profs.title:SetText("ROUTING MODES") end
                if mainFrame.kpiCards.profs.val then
                    mainFrame.kpiCards.profs.val:SetText(string.format("%d OVR · %d AUTO", overrideCount, autoCount))
                    mainFrame.kpiCards.profs.val:SetTextColor(t.accent[1], t.accent[2], t.accent[3])
                end
                if mainFrame.kpiCards.profs.sub then mainFrame.kpiCards.profs.sub:SetText("Custom overrides vs auto") end
            end
            if mainFrame.kpiCards.gold then
                if mainFrame.kpiCards.gold.title then mainFrame.kpiCards.gold.title:SetText("BAG PACKAGES") end
                if mainFrame.kpiCards.gold.val then
                    mainFrame.kpiCards.gold.val:SetText(tostring(mailSummary.totalPackages or 0))
                    mainFrame.kpiCards.gold.val:SetTextColor(t.ready[1], t.ready[2], t.ready[3])
                end
                if mainFrame.kpiCards.gold.sub then mainFrame.kpiCards.gold.sub:SetText(string.format("%d items ready", mailSummary.totalItems or 0)) end
            end
        else
            if mainFrame.kpiCards.rested and mainFrame.kpiCards.rested.title then
                mainFrame.kpiCards.rested.title:SetText("RESTED")
                mainFrame.kpiCards.rested.sub:SetText("Characters")
            end
            if mainFrame.kpiCards.profs and mainFrame.kpiCards.profs.title then
                mainFrame.kpiCards.profs.title:SetText("PROFESSIONS")
                mainFrame.kpiCards.profs.sub:SetText("Tracked roles")
            end
            if mainFrame.kpiCards.gold and mainFrame.kpiCards.gold.title then
                mainFrame.kpiCards.gold.title:SetText("GOLD")
                mainFrame.kpiCards.gold.sub:SetText("Combined wealth")
            end

            -- 1. RESTED characters count
            local restedCount = 0
            for _, c in ipairs(charList) do
                local r = self:GetRestedData(c)
                if r and not r.isMaxLevel and (r.currentRested or 0) > 0 then
                    restedCount = restedCount + 1
                end
            end
            if mainFrame.kpiCards.rested and mainFrame.kpiCards.rested.val then
                mainFrame.kpiCards.rested.val:SetText(tostring(restedCount))
                mainFrame.kpiCards.rested.val:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            end

            -- 2. PROFESSIONS / Tracked roles
            local profCount = 0
            for _, c in ipairs(charList) do
                if (c.professions and c.professions.primary and #c.professions.primary > 0) or (c.supply_role and c.supply_role ~= "") then
                    profCount = profCount + 1
                end
            end
            if mainFrame.kpiCards.profs and mainFrame.kpiCards.profs.val then
                mainFrame.kpiCards.profs.val:SetText(tostring(profCount))
                mainFrame.kpiCards.profs.val:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            end

            -- 3. GOLD / Combined wealth
            if mainFrame.kpiCards.gold and mainFrame.kpiCards.gold.val then
                local g = math.floor((metrics.totalGold or 0) / 10000)
                local s = math.floor(((metrics.totalGold or 0) % 10000) / 100)
                local goldStr = (g > 0) and string.format("%sg", self:FormatNumber(g)) or string.format("%ds", s)
                mainFrame.kpiCards.gold.val:SetText(goldStr)
                mainFrame.kpiCards.gold.val:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            end
        end
    end

    -- Pinned Sidebar Account Wealth Dynamic Update
    if mainFrame.wealthWidget then
        local copper = metrics.totalGold or 0
        local g = math.floor(copper / 10000)
        local s = math.floor((copper % 10000) / 100)
        local c = math.floor(copper % 100)

        local formattedWealth
        if g > 0 then
            if g >= 10000 then
                formattedWealth = string.format("|cffffd700%sg|r |cffc7c7cf%ds|r", self:FormatNumber(g), s)
            else
                formattedWealth = string.format("|cffffd700%sg|r |cffc7c7cf%ds|r |cffeda55f%dc|r", self:FormatNumber(g), s, c)
            end
        elseif s > 0 then
            formattedWealth = string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, c)
        else
            formattedWealth = string.format("|cffeda55f%dc|r", c)
        end
        if mainFrame.wealthWidget.total then
            mainFrame.wealthWidget.total:SetText(formattedWealth)
        end

        local d1, d7, _, hasHistory, baselineDays = self:GetGoldHistoryDeltas()
        local deltaText
        local readyC = t.ready or { 0.33, 0.89, 0.60 }
        local blockedC = t.blocked or { 1.0, 0.27, 0.27 }
        local dimC = t.dim or t.muted or { 0.663, 0.627, 0.549 }
        local deltaR, deltaG, deltaB = dimC[1], dimC[2], dimC[3]

        if hasHistory then
            local dVal = (baselineDays and baselineDays >= 7) and d7 or ((baselineDays and baselineDays >= 1) and d1 or d7)
            local periodStr = (baselineDays and baselineDays >= 7) and "this week" or "recently"
            if dVal > 0 then
                deltaText = string.format("+%sg %s", self:FormatNumber(dVal), periodStr)
                deltaR, deltaG, deltaB = readyC[1], readyC[2], readyC[3]
            elseif dVal < 0 then
                deltaText = string.format("-%sg %s", self:FormatNumber(math.abs(dVal)), periodStr)
                deltaR, deltaG, deltaB = blockedC[1], blockedC[2], blockedC[3]
            else
                if d1 > 0 then
                    deltaText = string.format("+%sg today", self:FormatNumber(d1))
                    deltaR, deltaG, deltaB = readyC[1], readyC[2], readyC[3]
                elseif d1 < 0 then
                    deltaText = string.format("-%sg today", self:FormatNumber(math.abs(d1)))
                    deltaR, deltaG, deltaB = blockedC[1], blockedC[2], blockedC[3]
                else
                    deltaText = string.format("±0g %s", periodStr)
                end
            end
        else
            local sessInit = self.sessionInitialCopper or copper
            local sessDiff = copper - sessInit
            local sessG = math.floor(math.abs(sessDiff) / 10000)
            local sessS = math.floor((math.abs(sessDiff) % 10000) / 100)
            if sessDiff > 0 then
                deltaR, deltaG, deltaB = readyC[1], readyC[2], readyC[3]
                if sessG > 0 then
                    deltaText = string.format("+%sg today", self:FormatNumber(sessG))
                else
                    deltaText = string.format("+%ds today", sessS > 0 and sessS or 1)
                end
            elseif sessDiff < 0 then
                deltaR, deltaG, deltaB = blockedC[1], blockedC[2], blockedC[3]
                if sessG > 0 then
                    deltaText = string.format("-%sg today", self:FormatNumber(sessG))
                else
                    deltaText = string.format("-%ds today", sessS > 0 and sessS or 1)
                end
            else
                deltaText = "No change today"
            end
        end

        if mainFrame.wealthWidget.delta then
            mainFrame.wealthWidget.delta:SetText(deltaText)
            mainFrame.wealthWidget.delta:SetTextColor(deltaR, deltaG, deltaB)
        end
    end

    -- Render Table Header Cells & Clickable Header Buttons
    local cols = self:GetColumns(activeTab)
    local xOffset = 16
    local sortBy = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy
    local sortAsc = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortAsc
    local curFontSz = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or 18
    local overviewModeKey = (activeTab == 1 and (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode == "table" and ":tbl" or ":gauge")) or ""
    local headerLayoutKey = (activeTab or 1) .. ":" .. (isComp and "1" or "0") .. ":mod:" .. curFontSz .. ":v8" .. overviewModeKey
    local relayoutHeaders = not (mainFrame.headerFrame and mainFrame.headerFrame.lastLayoutKey) or (mainFrame.headerFrame.lastLayoutKey ~= headerLayoutKey)
    if relayoutHeaders and mainFrame.headerFrame then
        mainFrame.headerFrame.lastLayoutKey = headerLayoutKey
    end

    for idx = 1, 12 do
        local hCell = mainFrame.headerCells and mainFrame.headerCells[idx]
        local btn = headerButtons[idx]
        local col = cols[idx]

        if col then
            local colW = col.mpw or (isComp and (col.cpw or col.pw)) or col.pw
            local padR = col.mpadRight or (isComp and (col.cpadRight or col.padRight or 0)) or (col.padRight or 0)
            local cellW = math.max(1, colW - padR)
            if hCell then
                if relayoutHeaders then
                    hCell:ClearAllPoints()
                    hCell:SetPoint("LEFT", mainFrame.headerFrame, "LEFT", xOffset, 0)
                    hCell:SetWidth(cellW)
                    hCell:SetJustifyH(col.align or "LEFT")
                end

                local title = col.title
                local isCurrentSort = col.sort and (col.sort == sortBy
                    or (col.sort == "timetocap" and (sortBy == "waste" or sortBy == "time" or sortBy == "ttc"))
                    or (col.sort == "waste" and (sortBy == "timetocap" or sortBy == "time" or sortBy == "ttc")))
                if isCurrentSort then
                    local arrow = sortAsc and " ^" or " v"
                    if col.align == "RIGHT" then
                        title = (sortAsc and "^ " or "v ") .. title
                    else
                        title = title .. arrow
                    end
                    hCell:SetText(string.format("|cff%s%s|r", t.highlightHex, title))
                else
                    hCell:SetText(string.format("|cff%s%s|r", t.primaryHex, title))
                end
                hCell:Show()
            end

            if btn and col.sort then
                if relayoutHeaders then
                    btn:ClearAllPoints()
                    btn:SetPoint("LEFT", mainFrame.headerFrame, "LEFT", xOffset, 0)
                    btn:SetSize(colW, 18)
                end
                btn.sortKey = col.sort
                btn.colTitle = col.title
                btn:Show()
            elseif btn then
                btn:Hide()
            end

            xOffset = xOffset + colW
        else
            if hCell then
                hCell:SetText("")
                hCell:Hide()
            end
            if btn then
                btn:Hide()
            end
        end
    end

    -- Retrieve Sorted Characters (with view-based defaults)
    local activeSortBy = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy
    local activeSortAsc = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortAsc
    if not activeSortBy then
        if activeTab == 2 then
            activeSortBy = "rotation"
            activeSortAsc = false
        elseif activeTab == 5 then
            activeSortBy = "gold"
            activeSortAsc = false
        elseif activeTab == 6 then
            activeSortBy = "cooldown"
            activeSortAsc = true
        elseif activeTab == 7 then
            activeSortBy = "name"
            activeSortAsc = true
        end
    end
    local chars = self:GetCharactersList(activeSortBy, activeSortAsc, self.activeFilter)
    if (not chars or #chars == 0) and (not self.activeFilter or self.activeFilter == "") then
        self:CollectCurrentCharacter(false, true)
        chars = self:GetCharactersList(activeSortBy, activeSortAsc, self.activeFilter)
    end
    if activeTab == 1 then
        local showHidden = self.GetShowHiddenAlts and self:GetShowHiddenAlts()
        local rsFilter = self.GetOverviewRulesetFilter and self:GetOverviewRulesetFilter() or "ALL"
        if not showHidden or rsFilter ~= "ALL" then
            local filtered = {}
            for _, c in ipairs(chars) do
                local keepHidden = showHidden or not c.hidden
                local keepRS = (rsFilter == "ALL") or (self:GetCharacterRuleset(c) == rsFilter)
                if keepHidden and keepRS then
                    table.insert(filtered, c)
                end
            end
            chars = filtered
        end
    end
    local numRows = (self.GetRowsPerPage and self:GetRowsPerPage()) or ROWS_COUNT
    totalPages = math.max(1, math.ceil(#chars / numRows))
    if currentPage > totalPages then currentPage = totalPages end
    if currentPage < 1 then currentPage = 1 end

    local filterSuffix = self.activeFilter and " FILTERED" or ""
    if mainFrame.btnPrev and mainFrame.btnNext and mainFrame.pageText then
        if totalPages > 1 then
            mainFrame.btnPrev:Show()
            mainFrame.btnNext:Show()
            mainFrame.btnPrev:SetEnabled(currentPage > 1)
            mainFrame.btnNext:SetEnabled(currentPage < totalPages)
            if mainFrame.btnPrev.label then
                if currentPage > 1 then
                    mainFrame.btnPrev.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
                else
                    mainFrame.btnPrev.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3], 0.5)
                end
            end
            if mainFrame.btnNext.label then
                if currentPage < totalPages then
                    mainFrame.btnNext.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
                else
                    mainFrame.btnNext.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3], 0.5)
                end
            end
            mainFrame.pageText:ClearAllPoints()
            mainFrame.pageText:SetPoint("LEFT", mainFrame.btnNext, "RIGHT", 10, 0)
            mainFrame.pageText:SetText(string.format("PAGE %d OF %d (%d ALTS%s)", currentPage, totalPages, #chars, filterSuffix))
        else
            mainFrame.btnPrev:Hide()
            mainFrame.btnNext:Hide()
            mainFrame.pageText:ClearAllPoints()
            mainFrame.pageText:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 18, 12)
            mainFrame.pageText:SetText(string.format("TRACKED: %d ALTS%s", #chars, filterSuffix))
        end
    end

    if mainFrame.statusTip then
        mainFrame.statusTip:SetText("|cff888888Select a character for details · Right-click for management|r")
    end

    if mainFrame.sidebarNavButtons then
        local badgeCounts = self:GetSidebarBadgeCounts()
        local function SetBadgeCount(badgeFrame, val)
            local txt = tostring(val)
            badgeFrame.text:SetText(txt)
            local textW = (badgeFrame.text.GetStringWidth and badgeFrame.text:GetStringWidth()) or 0
            badgeFrame:SetWidth(math.max(24, (#txt * 8) + 10, math.ceil(textW) + 12))
        end
        for _, navBtn in ipairs(mainFrame.sidebarNavButtons) do
            if navBtn.badge then
                if navBtn.tabId == 1 then
                    SetBadgeCount(navBtn.badge, badgeCounts.overview or #chars)
                    navBtn.badge:Show()
                elseif navBtn.tabId == 3 then
                    local count = badgeCounts.rested or 0
                    if count > 0 then
                        SetBadgeCount(navBtn.badge, count)
                        navBtn.badge:Show()
                    else
                        navBtn.badge:Hide()
                    end
                elseif navBtn.tabId == 6 then
                    local count = badgeCounts.cooldowns or 0
                    if count > 0 then
                        SetBadgeCount(navBtn.badge, count)
                        navBtn.badge:Show()
                    else
                        navBtn.badge:Hide()
                    end
                elseif navBtn.tabId == 7 then
                    local count = badgeCounts.mail or 0
                    if count > 0 then
                        SetBadgeCount(navBtn.badge, count)
                        navBtn.badge:Show()
                    else
                        navBtn.badge:Hide()
                    end
                elseif navBtn.tabId == 10 then
                    local count = badgeCounts.bags or 0
                    if count > 0 then
                        SetBadgeCount(navBtn.badge, count)
                        navBtn.badge:Show()
                    else
                        navBtn.badge:Hide()
                    end
                end
            end
        end
    end

    if self.UpdateFilterChips then
        self:UpdateFilterChips()
    end

    -- Tab 10: Bags & Bank (Embedded Panel View)
    if activeTab == 10 then
        local sd = self:GetSettingsDialog()
        if sd and sd:IsShown() then
            sd:Hide()
        end
        if mainFrame.detailPanel then
            mainFrame.detailPanel:Hide()
        end
        for _, r in ipairs(rowFrames) do
            r.charData = nil
            r:Hide()
        end
        local bp = mainFrame.bagsPanel or self:CreateBagsPanel()
        if bp then
            bp:Show()
            self:RenderBagsPanel()
        end
        self._cachedPriorityList = nil
        self._cachedMailReadySummary = nil
        return
    elseif mainFrame.bagsPanel and mainFrame.bagsPanel:IsShown() then
        mainFrame.bagsPanel:Hide()
    end

    -- Tab 8: Settings & Preferences (Embedded Tab View)
    if activeTab == 8 then
        if settingsDialog == nil then
            self:CreateSettingsPanel()
        end
        local sd = self:GetSettingsDialog()
        if sd then
            sd:SetParent(mainFrame)
            sd:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPRIGHT", 24, -8)
            sd:SetSize(720, 680)
            sd:Show()
            self:UpdateSettingsDialog()
        end
        if mainFrame.detailPanel then
            mainFrame.detailPanel:Hide()
        end
        for _, r in ipairs(rowFrames) do
            r.charData = nil
            r:Hide()
        end
        self._cachedPriorityList = nil
        self._cachedMailReadySummary = nil
        return
    else
        local sd = self:GetSettingsDialog()
        if sd and sd:IsShown() then
            sd:Hide()
        end
        if mainFrame.detailPanel then
            mainFrame.detailPanel:Show()
        end
    end

    -- Render Rows (Overview Phase 2 Component or Multi-Column Rows across Tabs)
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB = self:Hex("line")
    local panelR, panelG, panelB = self:Hex("panel")
    local brandR, brandG, brandB = self:Hex("brand")
    local warnR, warnG, warnB = self:Hex("warn")
    local fillR, fillG, fillB = self:Hex("fill")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    for rowIndex = 1, #rowFrames do
        local row = rowFrames[rowIndex]
        if rowIndex <= numRows then
            local charIndex = (currentPage - 1) * numRows + rowIndex
            local char = chars[charIndex]

            if char then
                row.charData = char
                local isSelected = (ForeverAlts.selectedCharKey and (char.fullName == ForeverAlts.selectedCharKey or char.name == ForeverAlts.selectedCharKey))

                    -- Modern UI row styling
                    if isSelected then
                        if row.SetBackdropColor then row:SetBackdropColor(raisedR, raisedG, raisedB, 0.95) end
                        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
                    else
                        local rowBgR = (rowIndex % 2 == 0) and raisedR or panelR
                        local rowBgG = (rowIndex % 2 == 0) and raisedG or panelG
                        local rowBgB = (rowIndex % 2 == 0) and raisedB or panelB
                        if row.SetBackdropColor then row:SetBackdropColor(rowBgR, rowBgG, rowBgB, 0.65) end
                        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(lineR, lineG, lineB, 0.35) end
                    end

                    local isTableOverview = (activeTab == 1 and ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.overviewMode == "table")
                    if activeTab == 1 and not isTableOverview then
                        -- --------------------------------------------------------
                        -- Tab 1 (Overview - Gauges): Consolidated Dashboard with Dual Circular Gauges
                        -- --------------------------------------------------------
                        wipe(rowDerivedScratch)
                        rowDerivedScratch.t = t
                        rowDerivedScratch.raisedR = raisedR
                        rowDerivedScratch.raisedG = raisedG
                        rowDerivedScratch.raisedB = raisedB
                        rowDerivedScratch.lineR = lineR
                        rowDerivedScratch.lineG = lineG
                        rowDerivedScratch.lineB = lineB
                        rowDerivedScratch.panelR = panelR
                        rowDerivedScratch.panelG = panelG
                        rowDerivedScratch.panelB = panelB
                        rowDerivedScratch.brandR = brandR
                        rowDerivedScratch.brandG = brandG
                        rowDerivedScratch.brandB = brandB
                        rowDerivedScratch.warnR = warnR
                        rowDerivedScratch.warnG = warnG
                        rowDerivedScratch.warnB = warnB
                        rowDerivedScratch.fillR = fillR
                        rowDerivedScratch.fillG = fillG
                        rowDerivedScratch.fillB = fillB
                        rowDerivedScratch.textR = textR
                        rowDerivedScratch.textG = textG
                        rowDerivedScratch.textB = textB
                        rowDerivedScratch.mutedR = mutedR
                        rowDerivedScratch.mutedG = mutedG
                        rowDerivedScratch.mutedB = mutedB
                        rowDerivedScratch.isSelected = isSelected
                        self:RenderCharRow(row, char, rowDerivedScratch)
                    else
                        -- --------------------------------------------------------
                        -- Tabs 2 to 7 (or Tab 1 Table mode): Multi-Column Cells
                        -- --------------------------------------------------------
                        row:SetAlpha(1.0)
                        if row.classRing then row.classRing:Hide() end
                        if row.nameLine then row.nameLine:Hide() end
                        if row.subLine then row.subLine:Hide() end
                        if row.gaugeXP then row.gaugeXP:Hide() end
                        if row.gaugeRest then row.gaugeRest:Hide() end
                        if row.betaPoolText then row.betaPoolText:Hide() end
                        if row.betaRateText then row.betaRateText:Hide() end
                        if row.nudgeLine then row.nudgeLine:Hide() end
                        if row.restLabel then row.restLabel:Hide() end
                        if row.restBarBg then row.restBarBg:Hide() end
                        if row.statusPill then row.statusPill:Hide() end
                        if row.goldText then row.goldText:Hide() end
                        local showRestBar = (activeTab == 3 or isTableOverview)
                        if row.colRestBarBg and not showRestBar then row.colRestBarBg:Hide() end
                        if row.colRestLabel and not showRestBar then row.colRestLabel:Hide() end

                        local curFontSz = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or 18
                        local rowLayoutKey = (activeTab or 1) .. ":" .. (isComp and "1" or "0") .. ":mod:" .. curFontSz .. ":v9" .. overviewModeKey
                        local relayoutRow = not row.lastLayoutKey or (row.lastLayoutKey ~= rowLayoutKey)
                        if relayoutRow then
                            row.lastLayoutKey = rowLayoutKey
                        end

                        local rowXOffset = 16
                        for idx = 1, 12 do
                            local cell = row.cells and row.cells[idx]
                            local col = cols[idx]
                            if cell then
                                if col then
                                    local colW = col.mpw or (isComp and (col.cpw or col.pw)) or col.pw
                                    local padR = col.mpadRight or (isComp and (col.cpadRight or col.padRight or 0)) or (col.padRight or 0)
                                    if padR == 0 and col.align ~= "RIGHT" and col.align ~= "CENTER" then
                                        padR = 8
                                    end
                                    local cellW = math.max(1, colW - padR)
                                    if relayoutRow then
                                        cell:ClearAllPoints()
                                        cell:SetPoint("LEFT", row, "LEFT", rowXOffset, 0)
                                        cell:SetWidth(cellW)
                                        cell:SetJustifyH(col.align or "LEFT")
                                        self:SetWidgetFont(cell, 13, "", col.mono and "mono" or "normal")
                                    end

                                    if col.key == "restBar" and row.colRestBarBg then
                                        cell:SetText("")
                                        cell:Hide()

                                        row.colRestBarBg:ClearAllPoints()
                                        row.colRestBarBg:SetPoint("LEFT", row, "LEFT", rowXOffset, -6)
                                        row.colRestBarBg:SetWidth(cellW)

                                        row.colRestLabel:ClearAllPoints()
                                        row.colRestLabel:SetPoint("BOTTOMLEFT", row.colRestBarBg, "TOPLEFT", 0, 4)
                                        row.colRestLabel:SetWidth(cellW)
                                        self:SetWidgetFont(row.colRestLabel, 12, "OUTLINE", "mono")

                                        local rested = self:GetRestedData(char)
                                        if rested and not rested.isMaxLevel then
                                            local ratio = math.min(1.0, math.max(0, rested.ratio or 0))
                                            local barW = math.floor(cellW * ratio)
                                            if row.colRestBarFill then
                                                row.colRestBarFill:SetWidth(math.max(1, barW))
                                                if rested.isFull then
                                                    local wastedSec, wastedXP = self:GetRestedWaste(char)
                                                    if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
                                                        row.colRestBarFill:SetVertexColor(dangerR, dangerG, dangerB, 1.0)
                                                    else
                                                        row.colRestBarFill:SetVertexColor(warnR, warnG, warnB, 1.0)
                                                    end
                                                else
                                                    row.colRestBarFill:SetVertexColor(fillR, fillG, fillB, 1.0)
                                                end
                                            end
                                            row.colRestBarBg:Show()

                                            if row.colRestLabel then
                                                local est = rested.isEstimate and "~" or ""
                                                local capPct = math.floor(ratio * 100)
                                                if rested.isFull then
                                                    local wastedSec, wastedXP = self:GetRestedWaste(char)
                                                    if wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0 then
                                                        row.colRestLabel:SetText(string.format("100%% [CAPPED] (+%s Wasted)", self:FormatWasteShort(wastedXP)))
                                                        row.colRestLabel:SetTextColor(dangerR, dangerG, dangerB)
                                                    else
                                                        row.colRestLabel:SetText("100% [CAPPED]")
                                                        row.colRestLabel:SetTextColor(warnR, warnG, warnB)
                                                    end
                                                else
                                                    row.colRestLabel:SetText(string.format("%s%d%% of Cap", est, capPct))
                                                    row.colRestLabel:SetTextColor(textR, textG, textB)
                                                end
                                                row.colRestLabel:Show()
                                            end
                                        else
                                            if row.colRestLabel then
                                                row.colRestLabel:SetText("Max Level")
                                                row.colRestLabel:SetTextColor(mutedR, mutedG, mutedB)
                                                row.colRestLabel:Show()
                                            end
                                            if row.colRestBarBg then
                                                row.colRestBarBg:Hide()
                                            end
                                        end
                                    else
                                        cell:SetText(col.fmt(char, t) or "")
                                        cell:Show()
                                    end
                                    rowXOffset = rowXOffset + colW
                                else
                                    cell:SetText("")
                                    cell:Hide()
                                end
                            end
                        end
                    end

                row:Show()
            else
                row.charData = nil
                if row.borderL then row.borderL:SetText("") end
                if row.classRing then row.classRing:Hide() end
                if row.nameLine then row.nameLine:Hide() end
                if row.subLine then row.subLine:Hide() end
                if row.gaugeXP then row.gaugeXP:Hide() end
                if row.gaugeRest then row.gaugeRest:Hide() end
                if row.betaPoolText then row.betaPoolText:Hide() end
                if row.betaRateText then row.betaRateText:Hide() end
                if row.restLabel then row.restLabel:Hide() end
                if row.restBarBg then row.restBarBg:Hide() end
                if row.colRestBarBg then row.colRestBarBg:Hide() end
                if row.colRestLabel then row.colRestLabel:Hide() end
                if row.statusPill then row.statusPill:Hide() end
                if row.goldText then row.goldText:Hide() end
                if row.levelText then row.levelText:Hide() end
                if row.restPercentText then row.restPercentText:Hide() end
                if row.barBg then row.barBg:Hide() end
                if row.etaText then row.etaText:Hide() end
                for idx = 1, 12 do
                    local cell = row.cells and row.cells[idx]
                    if cell then
                        cell:SetText("")
                        cell:Hide()
                    end
                end
                row:Hide()
            end
        else
            row.charData = nil
            row:Hide()
        end
    end
        self:UpdateDetailPanel()
        self._cachedPriorityList = nil
        self._cachedMailReadySummary = nil
    end)
    self._cachedPriorityList = nil
    self._cachedMailReadySummary = nil
    if not ok then
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r UI Render error: %s", tostring(err)))
        end
    end
end

-- ----------------------------------------------------------------------------
-- Theme Application
-- ----------------------------------------------------------------------------
function ForeverAlts:ApplyTheme()
    if not mainFrame then return end
    local t = self:GetTheme()

    local bgR, bgG, bgB, bgA = self:Hex("bg")
        local lineR, lineG, lineB, lineA = self:Hex("line")
        local panelR, panelG, panelB, panelA = self:Hex("panel")
        local raisedR, raisedG, raisedB, raisedA = self:Hex("raised")
        local brandR, brandG, brandB = self:Hex("brand")
        local textR, textG, textB = self:Hex("text")
        local mutedR, mutedG, mutedB = self:Hex("muted")
        local fillR, fillG, fillB = self:Hex("fill")

        if mainFrame.SetBackdropColor then mainFrame:SetBackdropColor(bgR, bgG, bgB, bgA) end
        if mainFrame.SetBackdropBorderColor then mainFrame:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

        if mainFrame.topBar then
            if mainFrame.topBar.SetBackdropColor then mainFrame.topBar:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if mainFrame.topBar.SetBackdropBorderColor then mainFrame.topBar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
        end
        if mainFrame.logoText then mainFrame.logoText:SetTextColor(brandR, brandG, brandB) end
        if mainFrame.searchBox then
            if mainFrame.searchBox.SetBackdropColor then mainFrame.searchBox:SetBackdropColor(raisedR, raisedG, raisedB, raisedA) end
            if mainFrame.searchBox.SetBackdropBorderColor then mainFrame.searchBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            if mainFrame.searchBox.placeholder then mainFrame.searchBox.placeholder:SetTextColor(mutedR, mutedG, mutedB) end
            if mainFrame.searchBox.SetTextColor then mainFrame.searchBox:SetTextColor(textR, textG, textB) end
        end
        if mainFrame.sidebar then
            if mainFrame.sidebar.SetBackdropColor then mainFrame.sidebar:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if mainFrame.sidebar.SetBackdropBorderColor then mainFrame.sidebar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
        end
        if mainFrame.wealthWidget then
            if mainFrame.wealthWidget.title then mainFrame.wealthWidget.title:SetTextColor(mutedR, mutedG, mutedB) end
            if mainFrame.wealthWidget.total then mainFrame.wealthWidget.total:SetTextColor(textR, textG, textB) end
            if mainFrame.wealthWidget.delta then mainFrame.wealthWidget.delta:SetTextColor(fillR, fillG, fillB) end
        end
        if mainFrame.detailPanel then
            local dp = mainFrame.detailPanel
            if dp.SetBackdropColor then dp:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if dp.SetBackdropBorderColor then dp:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            local cards = { dp.restedCard, dp.infoCard, dp.profCard, dp.lockCard, dp.mailCard }
            for _, card in ipairs(cards) do
                if card then
                    if card.SetBackdropColor then card:SetBackdropColor(raisedR, raisedG, raisedB, 0.8) end
                    if card.SetBackdropBorderColor then card:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
                end
            end
            if dp.restedCard and dp.restedCard.barBg and dp.restedCard.barBg.SetBackdropColor then
                dp.restedCard.barBg:SetBackdropColor(lineR, lineG, lineB, 1.0)
            end
            for _, r in ipairs(rowFrames) do
                if r.restBarBg and r.restBarBg.SetBackdropColor then
                    r.restBarBg:SetBackdropColor(lineR, lineG, lineB, 1.0)
                end
                if r.colRestBarBg and r.colRestBarBg.SetBackdropColor then
                    r.colRestBarBg:SetBackdropColor(lineR, lineG, lineB, 1.0)
                end
            end
        end
        if mainFrame.cmdBar then
            if mainFrame.cmdBar.SetBackdropColor then mainFrame.cmdBar:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if mainFrame.cmdBar.SetBackdropBorderColor then mainFrame.cmdBar:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
        end
        if mainFrame.promptBox then
            if mainFrame.promptBox.SetBackdropColor then mainFrame.promptBox:SetBackdropColor(raisedR, raisedG, raisedB, 0.75) end
            if mainFrame.promptBox.SetBackdropBorderColor then mainFrame.promptBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            if mainFrame.promptBox.SetTextColor then mainFrame.promptBox:SetTextColor(textR, textG, textB) end
        end
        if mainFrame.cmdPromptIndicator then mainFrame.cmdPromptIndicator:SetTextColor(mutedR, mutedG, mutedB) end
        if mainFrame.legendText then mainFrame.legendText:SetTextColor(mutedR, mutedG, mutedB) end

    -- Modern UI: Restyle recPanel, kpiCards, and subview texts using modern design tokens
    local panelR, panelG, panelB, panelA = self:Hex("panel")
    local lineR, lineG, lineB, lineA = self:Hex("line")
    local brandR, brandG, brandB = self:Hex("brand")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local warnR, warnG, warnB = self:Hex("warn")
    local readyR, readyG, readyB = self:Hex("ready")

    if mainFrame.recPanel then
        if mainFrame.recPanel.SetBackdropColor then mainFrame.recPanel:SetBackdropColor(panelR, panelG, panelB, panelA) end
        if mainFrame.recPanel.SetBackdropBorderColor then mainFrame.recPanel:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    end
    if mainFrame.nextBanner then
        if mainFrame.nextBanner.title then mainFrame.nextBanner.title:SetTextColor(brandR, brandG, brandB) end
        if mainFrame.nextBanner.subtitle then mainFrame.nextBanner.subtitle:SetTextColor(mutedR, mutedG, mutedB) end
    end
    if mainFrame.recBadge then mainFrame.recBadge:SetTextColor(brandR, brandG, brandB) end
    if mainFrame.recHeroTitle then mainFrame.recHeroTitle:SetTextColor(textR, textG, textB) end
    if mainFrame.recProfLine then mainFrame.recProfLine:SetTextColor(mutedR, mutedG, mutedB) end
    if mainFrame.recRestLine then mainFrame.recRestLine:SetTextColor(readyR, readyG, readyB) end
    if mainFrame.recReasonLine then mainFrame.recReasonLine:SetTextColor(warnR, warnG, warnB) end

    if mainFrame.subViewTitle then mainFrame.subViewTitle:SetTextColor(brandR, brandG, brandB) end
    if mainFrame.subViewFilters then mainFrame.subViewFilters:SetTextColor(mutedR, mutedG, mutedB) end

    if mainFrame.kpiCards then
        for _, card in pairs(mainFrame.kpiCards) do
            if card.SetBackdropColor then card:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if card.SetBackdropBorderColor then card:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            if card.title then card.title:SetTextColor(brandR, brandG, brandB) end
            if card.val then card.val:SetTextColor(textR, textG, textB) end
            if card.sub then card.sub:SetTextColor(mutedR, mutedG, mutedB) end
        end
    end
    if mainFrame.tableSepAscii then mainFrame.tableSepAscii:SetTextColor(t.border[1], t.border[2], t.border[3], 0.8) end
    if mainFrame.tableBotAscii then mainFrame.tableBotAscii:SetTextColor(t.border[1], t.border[2], t.border[3], 0.8) end
    if mainFrame.botAscii then mainFrame.botAscii:SetTextColor(t.border[1], t.border[2], t.border[3], 0.8) end
    if mainFrame.headerBorderL then mainFrame.headerBorderL:SetText("") end
    if mainFrame.headerBorderR then mainFrame.headerBorderR:SetText("") end
    for _, row in ipairs(rowFrames) do
        if row.borderL then row.borderL:SetText("") end
        if row.borderR then row.borderR:SetText("") end
    end
    if mainFrame.pageText then mainFrame.pageText:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end

    if mainFrame.btnTheme then
        mainFrame.btnTheme.label:SetText(string.format("[ THEME: %s ]", t.tag))
        mainFrame.btnTheme.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end

    if mainFrame.btnPerk then
        if self:IsRetail() then
            mainFrame.btnPerk:Hide()
        else
            mainFrame.btnPerk:Show()
            local selChar = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (mainFrame.detailPanel and mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
            local r = self:GetWellRestedRank(selChar)
            mainFrame.btnPerk.label:SetText(string.format("[ PERK: R%d (+%d%%) ]", r, r * 4))
            mainFrame.btnPerk.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        end
    end

    if mainFrame.btnScale then
        local s = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
        mainFrame.btnScale.label:SetText(string.format("[ SCALE: %d%% ]", math.floor(s * 100 + 0.5)))
        mainFrame.btnScale.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end

    if mainFrame.btnCompact then
        local isComp = self:IsCompact()
        mainFrame.btnCompact.label:SetText(isComp and "[ COMPACT* ]" or "[ COMPACT ]")
        mainFrame.btnCompact.label:SetTextColor(isComp and t.highlight[1] or t.primary[1], isComp and t.highlight[2] or t.primary[2], isComp and t.highlight[3] or t.primary[3])
    end

    if mainFrame.promptLabel and mainFrame.promptLabel.SetTextColor then
        mainFrame.promptLabel:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    if mainFrame.promptBox and mainFrame.promptBox.SetTextColor then
        mainFrame.promptBox:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
    end
    if mainFrame.promptSepAscii and mainFrame.promptSepAscii.SetTextColor then
        mainFrame.promptSepAscii:SetTextColor(t.border[1], t.border[2], t.border[3], 0.8)
    end
    if mainFrame.promptStatusTip and mainFrame.promptStatusTip.SetTextColor then
        mainFrame.promptStatusTip:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
    end

    if self.UpdateMinimapTheme then
        self:UpdateMinimapTheme()
    end
    if self.ApplyThemeToBagButton then
        self:ApplyThemeToBagButton()
    end
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    if settingsDialog and settingsDialog:IsShown() and self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if mainFrame and mainFrame.bagsPanel and mainFrame.bagsPanel:IsShown() and self.RenderBagsPanel then
        self:RenderBagsPanel()
    end
end

-- ----------------------------------------------------------------------------
-- Tab Switching, Sorting & Filtering Controls
-- ----------------------------------------------------------------------------
function ForeverAlts:ToggleSortKey(key)
    if not key then return end
    if ForeverAltsDB and ForeverAltsDB.settings then
        local cur = ForeverAltsDB.settings.sortBy
        local isSame = (cur == key)
            or (key == "timetocap" and (cur == "waste" or cur == "time" or cur == "ttc"))
            or (key == "waste" and (cur == "timetocap" or cur == "time" or cur == "ttc"))
        if isSame then
            ForeverAltsDB.settings.sortAsc = not ForeverAltsDB.settings.sortAsc
        else
            ForeverAltsDB.settings.sortBy = key
            ForeverAltsDB.settings.sortAsc = (key == "name" or key == "prof" or key == "role" or key == "timetocap" or key == "waste" or key == "time" or key == "ttc" or key == "cd" or key == "cooldown")
        end
    end
    PlayRetroSound()
    currentPage = 1
    self:Render()
end

function ForeverAlts:SwitchTab(tabId)
    tabId = tonumber(tabId)
    if not tabId then return end
    if tabId == 2 or tabId == 3 then tabId = 1 end
    if tabId == 5 then tabId = 6 end
    if tabId == 9 then tabId = 8 end
    if tabId ~= 10 and (tabId < 1 or tabId > 8) then return end
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.activeTab = tabId
    end
    currentPage = 1
    PlayRetroSound()
    self:Render()
end

function ForeverAlts:SetFilter(filterStr)
    if not filterStr or filterStr == "" then
        self.activeFilter = nil
    else
        self.activeFilter = filterStr:match("^%s*(.-)%s*$")
        if self.activeFilter == "" then
            self.activeFilter = nil
        end
    end

    -- Bidirectional sync with search edit box
    if mainFrame and mainFrame.searchBox and not mainFrame.searchBox:HasFocus() then
        local targetText = self.activeFilter or ""
        if mainFrame.searchBox:GetText() ~= targetText then
            mainFrame.searchBox:SetText(targetText)
        end
        if mainFrame.searchBox.placeholder then
            if #targetText > 0 then
                mainFrame.searchBox.placeholder:Hide()
            else
                mainFrame.searchBox.placeholder:Show()
            end
        end
    end

    currentPage = 1
    self:Render()
end

function ForeverAlts:SetPage(page)
    local p = tonumber(page)
    if p and p >= 1 and p <= (totalPages or 1) then
        currentPage = p
        self:Render()
    end
end

-- ----------------------------------------------------------------------------
-- Interactive Terminal Command Prompt Methods
-- ----------------------------------------------------------------------------
function ForeverAlts:SetPromptFeedback(msg, isError)
    self.lastFeedbackText = msg
    local target = (mainFrame and mainFrame.promptStatusTip) or (mainFrame and mainFrame.legendText)
    if not target then return end
    local t = self:GetTheme()
    local color = isError and "|cffff4444" or ((t and t.highlightHex) or "|cffffd100")
    target:SetText(string.format("%s>> %s|r", color, msg or ""))

    local safeAfter = self.SafeAfter or (C_Timer and C_Timer.After)
    if safeAfter then
        safeAfter(4.0, function()
            if mainFrame then
                if mainFrame.legendText then
                    mainFrame.legendText:SetText("Capped means at the XP cap. Losing means XP is being wasted.")
                    local mutedR, mutedG, mutedB = ForeverAlts:Hex("muted")
                    mainFrame.legendText:SetTextColor(mutedR, mutedG, mutedB)
                elseif mainFrame.promptStatusTip then
                    mainFrame.promptStatusTip:SetText("|cff888888[Commands: 1-6, sort <col>, filter <query>, find <text>, watch <item>, next, export, help]|r")
                end
            end
        end)
    end
end

function ForeverAlts:ExecutePromptCommand(input)
    if not input then return end
    local clean = input:match("^%s*(.-)%s*$") or ""
    if clean == "" then return end

    if not ForeverAltsDB.commandHistory then
        ForeverAltsDB.commandHistory = {}
    end
    local hist = ForeverAltsDB.commandHistory
    if hist[#hist] ~= clean then
        table.insert(hist, clean)
        if #hist > 50 then
            table.remove(hist, 1)
        end
    end

    local cmd, args = clean:match("^(%S+)%s*(.*)$")
    if not cmd then return end
    cmd = cmd:lower()
    args = args and args:match("^%s*(.-)%s*$") or ""

    if cmd == "1" or cmd == "2" or cmd == "3" or cmd == "4" or cmd == "5" or cmd == "6" or cmd == "7" or cmd == "8" or cmd == "9" or cmd == "10" then
        local tNum = tonumber(cmd)
        self:SwitchTab(tNum)
        self:SetPromptFeedback(string.format("Switched to Tab %d", tNum))

    elseif cmd == "tab" then
        local tNum = tonumber(args)
        if tNum and ((tNum >= 1 and tNum <= 9) or tNum == 10) then
            self:SwitchTab(tNum)
            self:SetPromptFeedback(string.format("Switched to Tab %d", tNum))
        else
            self:SetPromptFeedback("Usage: tab <1-10>", true)
        end

    elseif cmd == "sort" then
        if args and args ~= "" then
            local map = {
                name = "name",
                char = "name",
                lvl = "level",
                level = "level",
                gold = "gold",
                money = "gold",
                rest = "rested",
                rested = "rested",
                pct = "rested",
                pool = "pool",
                timetocap = "timetocap",
                time = "timetocap",
                ttc = "timetocap",
                waste = "timetocap",
                wst = "timetocap",
                cohort = "cohort",
                tier = "cohort",
                role = "cohort",
                xp = "xp",
                exp = "xp",
                progress = "xp",
                fac = "name",
                cd = "cooldown",
                cooldown = "cooldown",
                lock = "cooldown",
                locks = "cooldown",
                loc = "location",
                location = "location",
                zone = "location",
                hearth = "hearth",
                inn = "hearth",
                bind = "hearth",
                seen = "seen",
                last = "seen",
                stale = "seen",
                rotation = "rotation",
                rot = "rotation",
                next = "rotation",
                status = "rotation",
            }
            local key = map[args:lower()] or args:lower()
            self:ToggleSortKey(key)
            local dir = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortAsc) and "ASC" or "DESC"
            self:SetPromptFeedback(string.format("Sorted by %s (%s)", key:upper(), dir))
        else
            self:SetPromptFeedback("Usage: sort <name|level|gold|rested|timetocap|xp|location|hearth|seen>", true)
        end

    elseif cmd == "filter" or cmd == "find" then
        if args and args ~= "" and args:lower() ~= "clear" then
            self:SetFilter(args)
            self:SetPromptFeedback(string.format("Filter applied: '%s'", args))
        else
            self:SetFilter(nil)
            self:SetPromptFeedback("Filter cleared.")
        end

    elseif cmd == "clear" then
        self:SetFilter(nil)
        self:SetPromptFeedback("Filter cleared.")

    elseif cmd == "goto" or cmd == "page" then
        local num = tonumber(args)
        if num and num >= 1 and num <= totalPages then
            currentPage = num
            self:Render()
            self:SetPromptFeedback(string.format("Jumped to Page %d", num))
        elseif num and num >= 1 and num <= ROWS_COUNT and rowFrames[num] and rowFrames[num].charData then
            self:ShowDossierPopup(rowFrames[num].charData)
            self:SetPromptFeedback(string.format("Opened Dossier: %s", rowFrames[num].charData.name or ""))
        else
            self:SetPromptFeedback(string.format("Usage: goto <page 1-%d or row 1-%d>", totalPages or 1, ROWS_COUNT), true)
        end

    elseif cmd == "next" then
        self:PrintNextAlts()
        self:SetPromptFeedback("Next recommended alts printed to chat.")

    elseif cmd == "watch" then
        if args and args ~= "" then
            local ok, item = self:AddWatchItem(args)
            if ok then
                local name = self:GetWatchItemPlainName(item)
                self:SetPromptFeedback(string.format("Added '%s' to watchlist", name))
            else
                local name = self:GetWatchItemPlainName(item or args)
                self:SetPromptFeedback(string.format("Already watched: '%s'", name), true)
            end
            self:Render()
        else
            self:SetPromptFeedback("Usage: watch <Item Link, ID, or Name>", true)
        end

    elseif cmd == "unwatch" then
        if args and args ~= "" then
            local ok, item = self:RemoveWatchItem(args)
            if ok then
                local name = self:GetWatchItemPlainName(item)
                self:SetPromptFeedback(string.format("Removed '%s' from watchlist", name))
            else
                self:SetPromptFeedback(string.format("Item '%s' not in watchlist", args), true)
            end
            self:Render()
        else
            self:SetPromptFeedback("Usage: unwatch <Item Link, ID, or Name>", true)
        end

    elseif cmd == "watchlist" then
        self:PrintWatchlist()
        self:SetPromptFeedback("Watchlist printed to chat.")

    elseif cmd == "export" or cmd == "csv" then
        self:ShowExportPopup()
        self:SetPromptFeedback("CSV Export window opened.")

    elseif cmd == "settings" or cmd == "config" or cmd == "options" or cmd == "pref" then
        self:ShowSettingsDialog()
        self:SetPromptFeedback("Settings dialog opened.")

    elseif cmd == "bags" or cmd == "bag" then
        self:SwitchTab(10)
        self:SetPromptFeedback("Switched to Bags & Bank.")

    elseif cmd == "hide" or cmd == "unhide" then
        if args and args ~= "" then
            local ok, isNowHidden, char = self:SetCharacterHidden(args, cmd == "hide")
            if ok and char then
                self:Render()
                self:SetPromptFeedback(string.format("%s %s Overview.", char.name or args, isNowHidden and "hidden from" or "shown in"))
            else
                self:SetPromptFeedback("Character not found: " .. args, true)
            end
        else
            self:SetPromptFeedback(string.format("Usage: %s <alt>", cmd), true)
        end

    elseif cmd == "hidden" then
        local newVal = self:ToggleShowHiddenAlts()
        self:Render()
        self:SetPromptFeedback(newVal and "Showing hidden alts." or "Hiding hidden alts.")

    elseif cmd == "ruleset" then
        local r1, r2 = args:match("^(%S+)%s*(.*)$")
        if r1 and r1:lower() == "filter" then
            local fVal = (r2 and r2 ~= "") and self:SetOverviewRulesetFilter(r2) or self:CycleOverviewRulesetFilter()
            self:Render()
            self:SetPromptFeedback("Ruleset filter: " .. tostring(fVal))
        elseif r1 and r2 and r2 ~= "" then
            local ok, res = self:SetCharacterRuleset(r1, r2)
            if ok then
                self:Render()
                self:SetPromptFeedback(string.format("%s ruleset -> %s", r1, tostring(res)))
            else
                self:SetPromptFeedback("Usage: ruleset <alt> <normal|pvp|rp|hc|sf|auto>", true)
            end
        else
            self:SetPromptFeedback("Usage: ruleset filter <all|normal|pvp|hc> OR ruleset <alt> <mode>", true)
        end

    elseif cmd == "compact" or cmd == "c" then
        self:ToggleCompact()
        local isComp = self:IsCompact()
        self:SetPromptFeedback(string.format("Compact mode: %s (XP bars %s)", isComp and "ENABLED" or "DISABLED", isComp and "hidden" or "shown"))

    elseif cmd == "legacy" or cmd == "legacyui" then
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.legacyUI = nil
        end
        self:SetPromptFeedback("Modern v2 is the standard UI layout. Legacy ASCII UI has been deprecated.")
        if self.RecreateMainFrame then
            local wasShown = mainFrame and mainFrame:IsShown()
            self:RecreateMainFrame()
            if wasShown and mainFrame then
                mainFrame:Show()
                self:Render()
            end
        end

    elseif cmd == "tooltips" or cmd == "tooltip" or cmd == "inv" then
        if arg and (arg:lower() == "reset" or arg:lower() == "auto") then
            if ForeverAltsDB and ForeverAltsDB.settings then
                ForeverAltsDB.settings.tooltipCountManualOverride = nil
                ForeverAltsDB.settings.tooltipAddonNotified = nil
            end
            local detected = self:CheckBagAddonConflict(false)
            if not detected then
                if self.ToggleAltCountTooltips then self:ToggleAltCountTooltips(true, false) end
                self:SetPromptFeedback("Alt count tooltips reset to auto (ENABLED)")
            else
                self:SetPromptFeedback(string.format("Alt count tooltips reset to auto (DISABLED - %s)", detected))
            end
        elseif arg and (arg:lower() == "mail" or arg:lower() == "route") then
            local isEnabled = self.ToggleMailRouteTooltips and self:ToggleMailRouteTooltips()
            self:SetPromptFeedback(string.format("Mail router tooltips: %s", isEnabled and "ENABLED" or "DISABLED"))
        else
            local isEnabled = self.ToggleAltCountTooltips and self:ToggleAltCountTooltips(nil, true)
            if isEnabled == nil then
                ForeverAltsDB.settings.showAltCountTooltips = (ForeverAltsDB.settings.showAltCountTooltips == false)
                isEnabled = ForeverAltsDB.settings.showAltCountTooltips
            end
            local detected = self.detectedAltCountAddon or (self.DetectAltCountTooltipAddon and self:DetectAltCountTooltipAddon())
            if detected and isEnabled then
                self:SetPromptFeedback(string.format("Alt count tooltips: ENABLED (override with %s)", detected))
            else
                self:SetPromptFeedback(string.format("Alt count tooltips: %s (Mail tags active)", isEnabled and "ENABLED" or "DISABLED"))
            end
        end

    elseif cmd == "theme" then
        if args and args ~= "" then
            local map = self.THEME_MAP or ForeverAlts.THEME_MAP
            local choice = map and map[args:lower()]
            if choice and self.THEMES and self.THEMES[choice] then
                ForeverAltsDB.settings.theme = choice
                ForeverAltsDB.settings.themeExplicit = true
                self:ApplyTheme()
                self:Render()
                self:SetPromptFeedback(string.format("Theme set to %s (%s)", choice, self.THEMES[choice] and self.THEMES[choice].tag or choice))
            else
                self:SetPromptFeedback("Themes: default, blizzard, amber, green, cyan, mono, safe, synthwave, dracula", true)
            end
        else
            self:CycleTheme()
            self:SetPromptFeedback(string.format("Theme cycled: %s", ForeverAltsDB.settings.theme))
        end

    elseif cmd == "scale" then
        if args and args ~= "" then
            local cleanVal = args:gsub("%%", "")
            local val = tonumber(cleanVal)
            if val then
                if val > 5 then val = val / 100 end
                self:SetScale(val)
                self:SetPromptFeedback(string.format("Scale set to %d%%", math.floor(val * 100 + 0.5)))
            else
                self:SetPromptFeedback("Usage: scale <0.7 - 1.8>", true)
            end
        else
            self:CycleScale()
            local curScale = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
            self:SetPromptFeedback(string.format("Scale: %d%%", math.floor(curScale * 100 + 0.5)))
        end

    elseif cmd == "perk" then
        if self:IsRetail() then
            self:SetPromptFeedback("Perks are not applicable on Retail WoW", true)
            return
        end
        local selChar = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (self.mainFrame and self.mainFrame.detailPanel and self.mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
        if args and args ~= "" then
            local r = tonumber(args)
            if r and r >= 0 and r <= 5 then
                self:SetWellRestedRank(r, selChar)
                local cName = (selChar and (selChar.fullName or selChar.name)) or "Character"
                self:SetPromptFeedback(string.format("%s: Well Rested perk set to Rank %d", cName, r))
            else
                local a1, a2 = args:match("^(%S+)%s+(%S+)$")
                if a1 and a2 then
                    local r1, r2 = tonumber(a1), tonumber(a2)
                    if r1 and r1 >= 0 and r1 <= 5 then
                        self:SetWellRestedRank(r1, a2)
                        self:SetPromptFeedback(string.format("%s: Well Rested perk set to Rank %d", a2, r1))
                    elseif r2 and r2 >= 0 and r2 <= 5 then
                        self:SetWellRestedRank(r2, a1)
                        self:SetPromptFeedback(string.format("%s: Well Rested perk set to Rank %d", a1, r2))
                    else
                        self:SetPromptFeedback("Usage: perk [alt] <0-5>", true)
                    end
                else
                    local foundChar = self:FindCharacter(args)
                    if foundChar then
                        local curRank = self:GetWellRestedRank(foundChar)
                        self:SetPromptFeedback(string.format("%s: Well Rested Rank %d/5 (+%d%%, %d%% cap)", foundChar.fullName or foundChar.name, curRank, curRank * 4, 150 + (curRank * 6)))
                    else
                        self:SetPromptFeedback("Usage: perk [alt] <0-5>", true)
                    end
                end
            end
        else
            self:CycleWellRestedPerk(selChar)
            local curR = self:GetWellRestedRank(selChar)
            local cName = (selChar and (selChar.fullName or selChar.name)) or "Character"
            self:SetPromptFeedback(string.format("%s: Well Rested perk rank: %d", cName, curR))
        end

    elseif cmd == "refresh" then
        self:Refresh()
        self:SetPromptFeedback("Database refreshed.")

    elseif cmd == "perf" then
        self:PrintPerf()
        self:SetPromptFeedback("Performance metrics printed to chat.")

    elseif cmd == "selftest" or cmd == "test" then
        local ok, passed, failed = self:RunSelfTest()
        self:SetPromptFeedback(string.format("Self-test: %d passed, %d failed", passed or 0, failed or 0), not ok)

    elseif cmd == "alerts" or cmd == "alert" then
        local fb = self:HandleAlertsCommand(args)
        self:SetPromptFeedback(fb or "Alert settings updated.")

    elseif cmd == "digest" then
        self:PrintLoginDigest(true)
        self:SetPromptFeedback("Login digest printed to chat.")

    elseif cmd == "plan" then
        local planText = self:PrintPlan(args)
        self:SetPromptFeedback(planText or "Session plan generated.")

    elseif cmd == "note" then
        local targetName, noteText = (args or ""):match("^(%S+)%s*(.*)$")
        local msg, ok = self:SetCharacterNote(targetName, noteText, false)
        self:SetPromptFeedback(msg or "Note updated.", not ok)

    elseif cmd == "unlocked" or cmd == "lockout" or cmd == "lockouts" then
        local fb, ok = self:PrintUnlockedAlts(args)
        self:SetPromptFeedback(fb or "Lockout check complete.", not ok)

    elseif cmd == "prune" then
        local daysStr, optConfirm = args:match("^(%d+)%s*(.*)$")
        local days = tonumber(daysStr)
        if not days or days < 1 then
            self:SetPromptFeedback("Usage: prune <days> [confirm] (e.g. prune 30)", true)
        else
            local count, names = self:GetPrunableCharacters(days)
            if count == 0 then
                self:SetPromptFeedback(string.format("No alts found inactive for %d+ days.", days))
            elseif optConfirm and (optConfirm:lower() == "confirm" or optConfirm:lower() == "now" or optConfirm:lower() == "yes") then
                local prunedCount, prunedNames = self:PruneCharacters(days)
                local sample = table.concat(prunedNames, ", ", 1, math.min(3, #prunedNames))
                if #prunedNames > 3 then sample = sample .. "..." end
                self:SetPromptFeedback(string.format("Pruned %d alts (%s)", prunedCount, sample))
                self:Render()
            else
                self:ShowConfirmPrunePopup(days, count, names)
                self:SetPromptFeedback(string.format("Found %d alts inactive for %d+ days. Confirm in popup.", count, days))
            end
        end

    elseif cmd == "backup" then
        local ok, msg = self:BackupDB("manual")
        self:SetPromptFeedback(ok and "Backup saved to ForeverAltsDB.backup." or msg, not ok)

    elseif cmd == "restore" then
        local ok, msg = self:RestoreDB()
        self:SetPromptFeedback(msg, not ok)

    elseif cmd == "forever" or cmd == "wf" then
        self:ToggleForeverMode()
        local isForever = self:IsForeverMode()
        if isForever then
            ForeverAltsDB.settings.activeTab = 1
            self:SetPromptFeedback("WoW Forever Mode: ENABLED (Tab 1 Cohorts active)")
        else
            self:SetPromptFeedback("WoW Forever Mode: DISABLED (Standard view restored)")
        end
        self:Render()

    elseif cmd == "role" or cmd == "tier" or cmd == "cohort" then
        if not args or args == "" then
            self:PrintRosterRoles()
            self:SetPromptFeedback("Printed roster cohorts to chat. Usage: role <name> <core|reserve|bank|none> [role] [tgt]")
        else
            local targetName, tier, remaining = args:match("^(%S+)%s+(%S+)%s*(.*)$")
            if not targetName or not tier then
                local singleName = args:match("^(%S+)$")
                local foundChar = nil
                if singleName and ForeverAltsDB and ForeverAltsDB.characters then
                    for _, c in pairs(ForeverAltsDB.characters) do
                        local n = (c.name or ""):lower()
                        if n == singleName:lower() or n:find(singleName:lower(), 1, true) then
                            foundChar = c
                            break
                        end
                    end
                end
                if foundChar then
                    local newT = self:CycleCharacterTier(foundChar)
                    self:Render()
                    self:SetPromptFeedback(string.format("Cycled %s -> %s (Target Level %d)", foundChar.name, newT, foundChar.target_level))
                else
                    self:SetPromptFeedback("Usage: role <name> <core|reserve|bank|none> [supply_role] [target_level]", true)
                end
            else
                local supplyRole, targetLvl = remaining:match("^(.-)%s+(%d+)$")
                if not supplyRole then
                    if tonumber(remaining) then
                        targetLvl = tonumber(remaining)
                        supplyRole = nil
                    else
                        supplyRole = (remaining ~= "") and remaining or nil
                        targetLvl = nil
                    end
                end
                local ok, msg = self:SetCharacterRole(targetName, tier, supplyRole, targetLvl)
                self:Render()
                self:SetPromptFeedback(msg, not ok)
            end
        end

    elseif cmd == "core" then
        if not args or args == "" then
            self:SetPromptFeedback("Usage: core <character>", true)
        else
            local ok, msg = self:SetCharacterRole(args, "CORE")
            self:Render()
            self:SetPromptFeedback(msg, not ok)
        end

    elseif cmd == "alt" or cmd == "reserve" then
        if not args or args == "" then
            self:SetPromptFeedback("Usage: alt <character>", true)
        else
            local ok, msg = self:SetCharacterRole(args, "RESERVE")
            self:Render()
            self:SetPromptFeedback(msg, not ok)
        end

    elseif cmd == "bank" then
        if not args or args == "" then
            self:SetPromptFeedback("Usage: bank <character>", true)
        else
            local ok, msg = self:SetCharacterRole(args, "BANK")
            self:Render()
            self:SetPromptFeedback(msg, not ok)
        end

    elseif cmd == "unassign" or cmd == "unset" then
        if not args or args == "" then
            self:SetPromptFeedback("Usage: unassign <character>", true)
        else
            local ok, msg = self:SetCharacterRole(args, "UNASSIGNED")
            self:Render()
            self:SetPromptFeedback(msg, not ok)
        end

    elseif cmd == "prof" or cmd == "milestones" or cmd == "professions" then
        self:PrintProfessionMilestones()
        self:SetPromptFeedback("Profession milestones printed to chat.")

    elseif cmd == "dungeon" or cmd == "dungeons" or cmd == "dng" then
        local fb, ok = self:PrintDungeonReadiness(args)
        self:SetPromptFeedback(fb or "Dungeon readiness check printed to chat.", not ok)

    elseif cmd == "mail" or cmd == "router" or cmd == "supplychain" then
        local fb, ok = self:PrintMailRouting()
        self:SetPromptFeedback(fb or "Mail packages printed to chat.", not ok)

    elseif cmd == "lp" or cmd == "legacypoints" or cmd == "legacypoint" then
        local fb, ok = self:PrintLegacyPointStatus(args)
        self:SetPromptFeedback(fb or "Legacy Point status printed to chat.", not ok)

    elseif cmd == "sortbags" or cmd == "cleanup" then
        self:SortBags()
        self:SetPromptFeedback("Bag sort started.")

    elseif cmd == "sortbtn" or cmd == "sortbutton" then
        if arg and (arg:lower() == "reset" or arg:lower() == "auto") then
            if ForeverAltsDB and ForeverAltsDB.settings then
                ForeverAltsDB.settings.bagSortManualOverride = nil
                ForeverAltsDB.settings.bagAddonNotified = nil
            end
            local detected = self:CheckBagAddonConflict(false)
            if not detected then
                self:ToggleBagSortButton(true, false)
                self:SetPromptFeedback("Bag sort button reset to auto (ENABLED)")
            else
                self:SetPromptFeedback(string.format("Bag sort button reset to auto (DISABLED - %s)", detected))
            end
        else
            local newState = self:ToggleBagSortButton(nil, true)
            local detected = self.detectedBagAddon or (self.DetectThirdPartyBagAddon and self:DetectThirdPartyBagAddon())
            if detected and newState then
                self:SetPromptFeedback(string.format("Bag sort button: ENABLED (override with %s)", detected))
            else
                self:SetPromptFeedback(string.format("Bag auto-sort button: %s", newState and "ENABLED" or "DISABLED"))
            end
        end

    elseif cmd == "fillmail" or cmd == "mailfill" or cmd == "autofillmail" then
        local ok, who, cnt = self:FillSendMailNextBatch()
        if ok then
            self:SetPromptFeedback(string.format("Loaded mail for %s (%d items)", who, cnt))
        else
            self:SetPromptFeedback(who or "Could not fill mail.", true)
        end

    elseif cmd == "mailbtn" or cmd == "mailbutton" then
        local newState = self:ToggleMailAutoFillButton()
        self:SetPromptFeedback(string.format("Mail auto-fill button: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "mailignore" or cmd == "ignoremail" then
        local ok, itm = self:IgnoreMailItem(arg)
        if ok then
            self:SetPromptFeedback(string.format("Ignored for mail: %s", itm))
        else
            self:SetPromptFeedback("Usage: mailignore <[Item Link] or Name or ID>", true)
        end

    elseif cmd == "mailunignore" or cmd == "unignoremail" then
        local ok, itm = self:UnignoreMailItem(arg)
        if ok then
            self:SetPromptFeedback(string.format("Removed from mail ignore: %s", itm))
        else
            self:SetPromptFeedback(string.format("Item not found in ignore list: %s", arg or ""), true)
        end

    elseif cmd == "mailignores" or cmd == "ignoredmail" then
        local count = self:ListIgnoredMailItems()
        self:SetPromptFeedback(string.format("%d items in mail ignore list.", count))

    elseif cmd == "mailconsumables" then
        local newState = self:ToggleAutoMailConsumables()
        self:SetPromptFeedback(string.format("Auto-mail consumables: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "overflowbank" or cmd == "skipmaxed" then
        local argLower = (args or ""):lower()
        local enable = nil
        if argLower == "on" or argLower == "true" or argLower == "1" then
            enable = true
        elseif argLower == "off" or argLower == "false" or argLower == "0" then
            enable = false
        end
        local newState = self:ToggleSkipMaxedCrafters(enable)
        self:SetPromptFeedback(string.format("Overflow maxed (300) crafters to Bank: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "cook" or cmd == "cooking" then
        local targetChar = (args ~= "") and args or self:GetSelectedOrCurChar()
        local newState = self:ToggleCharacterCooking(targetChar)
        self:SetPromptFeedback(string.format("Cooking routing: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "firstaid" or cmd == "fa" then
        local targetChar = (args ~= "") and args or self:GetSelectedOrCurChar()
        local newState = self:ToggleCharacterFirstAid(targetChar)
        self:SetPromptFeedback(string.format("First Aid routing: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "scrolls" or cmd == "magescrolls" or cmd == "scroll" then
        local targetChar = (args ~= "") and args or self:GetSelectedOrCurChar()
        local newState = self:ToggleCharacterMageScrolls(targetChar)
        self:SetPromptFeedback(string.format("Mage Scroll routing: %s", newState and "ENABLED" or "DISABLED"))

    elseif cmd == "tour" or cmd == "onboarding" then
        self:StartTour()
        self:SetPromptFeedback("Onboarding tour started.")

    elseif cmd == "help" then
        self:ShowHelpPopup()
        self:SetPromptFeedback("Help manual opened.")

    elseif cmd == "whatsnew" or cmd == "changelog" then
        local argLower = (args or ""):lower()
        if argLower == "on" or argLower == "true" or argLower == "1" then
            self:ToggleWhatsNewPopup(true)
            self:SetPromptFeedback("What's New update popup: ENABLED")
        elseif argLower == "off" or argLower == "false" or argLower == "0" then
            self:ToggleWhatsNewPopup(false)
            self:SetPromptFeedback("What's New update popup: DISABLED")
        else
            self:ShowWhatsNewPopup(true)
            self:SetPromptFeedback("What's New popup opened.")
        end

    elseif cmd == "version" or cmd == "ver" then
        local ver = tostring(self.VERSION or "1.4.6")
        self:SetPromptFeedback(string.format("ForeverAlts Version: v%s", ver))
        self:PrintVersion()

    elseif cmd == "exit" or cmd == "quit" or cmd == "close" then
        if mainFrame then mainFrame:Hide() end

    else
        self:SetPromptFeedback(string.format("Unknown command: '%s'. Type 'help' for manual.", cmd), true)
    end
end

function ForeverAlts:AutoCompletePrompt(editBox)
    if not editBox then return end
    local text = editBox:GetText() or ""
    local trimmed = text:match("^%s*(.-)%s*$") or ""

    local commands = {
        "1", "2", "3", "4", "5", "6", "7",
        "tab", "mail", "fillmail", "mailbtn", "mailignore", "mailunignore", "mailignores", "mailconsumables", "overflowbank", "scrolls", "whatsnew", "changelog",
        "sort", "sortbags", "sortbtn", "filter", "find", "clear",
        "goto", "page", "next", "export", "compact",
        "watch", "unwatch", "watchlist",
        "theme", "scale", "perk", "perf", "selftest",
        "alerts", "digest", "plan", "note", "unlocked", "prune",
        "backup", "restore", "tour", "onboarding", "tooltips", "inv",
        "core", "alt", "bank", "unassign", "prof", "milestones",
        "forever", "role",
        "refresh", "version", "help", "exit", "close"
    }

    local cmd, arg = trimmed:match("^(%S+)%s+(.*)$")
    if cmd then
        cmd = cmd:lower()
        if cmd == "sort" then
            local sortKeys = { "name", "level", "cohort", "role", "gold", "rested", "pool", "timetocap", "waste", "xp", "rotation", "next", "location", "hearth", "seen", "note", "prof", "cd", "cooldown" }
            for _, k in ipairs(sortKeys) do
                if k:sub(1, #arg) == arg:lower() and k ~= arg:lower() then
                    editBox:SetText("sort " .. k)
                    editBox:SetCursorPosition(#editBox:GetText())
                    return
                end
            end
        elseif cmd == "note" then
            if ForeverAltsDB and ForeverAltsDB.characters and not arg:find("%s") then
                for _, c in pairs(ForeverAltsDB.characters) do
                    local name = c.name or ""
                    if name:lower():sub(1, #arg) == arg:lower() and name:lower() ~= arg:lower() then
                        editBox:SetText("note " .. name .. " ")
                        editBox:SetCursorPosition(#editBox:GetText())
                        return
                    end
                end
            end
        elseif cmd == "unlocked" then
            local raidNames = {
                '"Molten Core"', '"Onyxia\'s Lair"', '"Blackwing Lair"',
                '"Zul\'Gurub"', '"Ruins of Ahn\'Qiraj"', '"Temple of Ahn\'Qiraj"',
                '"Naxxramas"', '"Upper Blackrock Spire"', '"Stratholme"', '"Scholomance"', '"Dire Maul"'
            }
            local cleanArg = arg:gsub('^["\']', ''):lower()
            for _, r in ipairs(raidNames) do
                local rClean = r:gsub('^["\']', ''):gsub('["\']$', ''):lower()
                if rClean:sub(1, #cleanArg) == cleanArg and rClean ~= cleanArg then
                    editBox:SetText("unlocked " .. r)
                    editBox:SetCursorPosition(#editBox:GetText())
                    return
                end
            end
        elseif cmd == "unwatch" then
            if ForeverAltsDB and ForeverAltsDB.watchlist and #ForeverAltsDB.watchlist > 0 then
                for _, item in ipairs(ForeverAltsDB.watchlist) do
                    local name = ForeverAlts.GetWatchItemPlainName and ForeverAlts:GetWatchItemPlainName(item) or tostring(item)
                    if name:lower():sub(1, #arg) == arg:lower() and name:lower() ~= arg:lower() then
                        editBox:SetText("unwatch " .. name)
                        editBox:SetCursorPosition(#editBox:GetText())
                        return
                    end
                end
            end
        elseif cmd == "theme" then
            local themes = { "default", "blizzard", "wow", "amber", "green", "cyan", "mono", "safe", "colorblind", "synthwave", "dracula" }
            for _, th in ipairs(themes) do
                if th:sub(1, #arg) == arg:lower() and th ~= arg:lower() then
                    editBox:SetText("theme " .. th)
                    editBox:SetCursorPosition(#editBox:GetText())
                    return
                end
            end
        end
        return
    end

    for _, c in ipairs(commands) do
        if c:sub(1, #trimmed) == trimmed:lower() and c ~= trimmed:lower() then
            editBox:SetText(c .. " ")
            editBox:SetCursorPosition(#editBox:GetText())
            return
        end
    end
end

-- ----------------------------------------------------------------------------
-- Alt Dossier Modal (Detailed Character Inspection)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetDossierPopup()
    return dossierPopup
end

function ForeverAlts:GetCustomRolePopup()
    return customRolePopup
end

function ForeverAlts:ShowDossierPopup(char, forcePopup)
    if not char then return end

    if type(char) == "string" then
        local found = nil
        for _, c in ipairs(self:GetCharactersList() or {}) do
            if (c.fullName and c.fullName == char) or (c.name and c.name == char) then
                found = c
                break
            end
        end
        char = found or { name = char }
    end

    self.selectedCharKey = char.fullName or char.name

    if not forcePopup and not self:IsCompact() and not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.legacyUI) then
        if dossierPopup and dossierPopup.Hide then dossierPopup:Hide() end
        if not mainFrame or not mainFrame:IsShown() then
            self:Toggle(true)
        end
        self:UpdateDetailPanel(char)
        self:Render()
        return
    end

    if not dossierPopup then
        local t = self:GetTheme()
        local dp = CreateFrame("Frame", "ForeverAltsDossierPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        dp:Hide()
        dp:SetSize(680, 660)
        dp:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        dp:SetFrameStrata("FULLSCREEN_DIALOG")
        dp:EnableMouse(true)
        dp:SetMovable(true)
        dp:RegisterForDrag("LeftButton")
        dp:SetScript("OnDragStart", function(self) self:StartMoving() end)
        dp:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        tinsert(UISpecialFrames, "ForeverAltsDossierPopup")

        dp:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        dp:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        dp:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

        local body = dp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(body, 12)
        body:SetPoint("TOPLEFT", dp, "TOPLEFT", 16, -16)
        body:SetPoint("BOTTOMRIGHT", dp, "BOTTOMRIGHT", -16, 72)
        body:SetJustifyH("LEFT")
        body:SetJustifyV("TOP")
        body:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        dp.body = body

        -- Row 1 (Bottom, y=14): Cohort Assignment & Management Controls
        local btnDel = CreateRetroButton(dp, "[ PURGE ]", 72, 20, function()
            dp:Hide()
            if dp.charData then
                ForeverAlts:ShowConfirmDelete(dp.charData)
            end
        end, 11)
        btnDel:SetPoint("BOTTOMLEFT", dp, "BOTTOMLEFT", 16, 14)
        dp.btnDel = btnDel

        local btnSetCore = CreateRetroButton(dp, "[ SET CORE (35) ]", 116, 20, function()
            if dp.charData then
                local charName = dp.charData.fullName or dp.charData.name or (dp.charData.fullName and dp.charData.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterCohort(charName, "CORE")
                    ForeverAlts:ShowDossierPopup(dp.charData)
                    ForeverAlts:RequestRender()
                end
            end
        end, 11)
        btnSetCore:SetPoint("LEFT", btnDel, "RIGHT", 6, 0)
        dp.btnSetCore = btnSetCore

        local btnSetAlt = CreateRetroButton(dp, "[ SET ALT (25) ]", 110, 20, function()
            if dp.charData then
                local charName = dp.charData.fullName or dp.charData.name or (dp.charData.fullName and dp.charData.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterCohort(charName, "RESERVE")
                    ForeverAlts:ShowDossierPopup(dp.charData)
                    ForeverAlts:RequestRender()
                end
            end
        end, 11)
        btnSetAlt:SetPoint("LEFT", btnSetCore, "RIGHT", 6, 0)
        dp.btnSetAlt = btnSetAlt

        local btnSetBank = CreateRetroButton(dp, "[ SET BANK (1) ]", 108, 20, function()
            if dp.charData then
                local charName = dp.charData.fullName or dp.charData.name or (dp.charData.fullName and dp.charData.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterCohort(charName, "BANK")
                    ForeverAlts:ShowDossierPopup(dp.charData)
                    ForeverAlts:RequestRender()
                end
            end
        end, 11)
        btnSetBank:SetPoint("LEFT", btnSetAlt, "RIGHT", 6, 0)
        dp.btnSetBank = btnSetBank

        local btnUnset = CreateRetroButton(dp, "[ UNSET ]", 72, 20, function()
            if dp.charData then
                local charName = dp.charData.fullName or dp.charData.name or (dp.charData.fullName and dp.charData.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterCohort(charName, "UNASSIGNED")
                    ForeverAlts:ShowDossierPopup(dp.charData)
                    ForeverAlts:RequestRender()
                end
            end
        end, 11)
        btnUnset:SetPoint("LEFT", btnSetBank, "RIGHT", 6, 0)
        dp.btnUnset = btnUnset

        local btnClose = CreateRetroButton(dp, "[ CLOSE ]", 75, 20, function()
            dp:Hide()
        end, 11)
        btnClose:SetPoint("BOTTOMRIGHT", dp, "BOTTOMRIGHT", -16, 14)
        dp.btnClose = btnClose

        local btnPerk = CreateRetroButton(dp, "[ PERK: R0 ]", 115, 20, function(self)
            if dp.charData then
                ForeverAlts:CycleWellRestedPerk(dp.charData)
                ForeverAlts:ShowDossierPopup(dp.charData)
                ForeverAlts:RequestRender()
                if MouseIsOver and MouseIsOver(self) and self:GetScript("OnEnter") then
                    self:GetScript("OnEnter")(self)
                end
            end
        end, 11)
        btnPerk:SetPoint("RIGHT", btnClose, "LEFT", -6, 0)
        btnPerk:SetScript("OnEnter", function(self)
            local curT = ForeverAlts:GetTheme()
            if self.SetBackdropColor then self:SetBackdropColor(curT.rowHover[1], curT.rowHover[2], curT.rowHover[3], 0.8) end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            local c = dp.charData
            local cName = (c and (c.fullName or c.name)) or "Character"
            GameTooltip:AddLine(string.format("%s: Well Rested Perk", cName), 1, 0.82, 0)
            local r = ForeverAlts:GetWellRestedRank(c)
            local charLP = ForeverAlts:CalculateCharacterLP(c)
            GameTooltip:AddLine(string.format("Well Rested Perk: |cffffffffRank %d / 5|r", r), 0.8, 0.8, 0.8)
            GameTooltip:AddLine(string.format("Rest Speed Bonus: |cff00ff66+%d%%|r (accumulates %d%% faster)", r * 4, r * 4), 0.8, 0.8, 0.8)
            GameTooltip:AddLine(string.format("Rested XP Cap: |cff00ff66%d%%|r (standard 150%% + %d%%)", 150 + (r * 6), r * 6), 0.8, 0.8, 0.8)
            GameTooltip:AddLine(string.format("Alt Legacy Points: |cffe8b64a%s LP|r", ForeverAlts:FormatLP(charLP)), 1, 1, 1)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Click to cycle this alt's perk rank (0-5).", 1, 0.82, 0)
            GameTooltip:Show()
        end)
        btnPerk:SetScript("OnLeave", function(self)
            local curT = ForeverAlts:GetTheme()
            local curBg = curT.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if self.SetBackdropColor then self:SetBackdropColor(curBg[1], curBg[2], curBg[3], curBg[4] or 0.85) end
            GameTooltip:Hide()
        end)
        dp.btnPerk = btnPerk

        -- Row 2 (Middle, y=42): 1-Click Supply Role Configuration Bar
        local roleLabel = dp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(roleLabel, 11, "")
        roleLabel:SetPoint("BOTTOMLEFT", dp, "BOTTOMLEFT", 16, 42)
        roleLabel:SetText("ROLE:")
        dp.roleLabel = roleLabel

        local function OnRoleClick(roleName)
            if dp.charData then
                local charName = dp.charData.fullName or dp.charData.name or (dp.charData.fullName and dp.charData.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterSupplyRole(charName, roleName)
                    ForeverAlts:ShowDossierPopup(dp.charData)
                    ForeverAlts:RequestRender()
                end
            end
        end

        local btnRoleTailor = CreateRetroButton(dp, "[ Tailor/Bags ]", 92, 19, function() OnRoleClick("Tailor/Bags") end, 11)
        btnRoleTailor:SetPoint("LEFT", roleLabel, "RIGHT", 6, 0)
        dp.btnRoleTailor = btnRoleTailor

        local btnRoleAlch = CreateRetroButton(dp, "[ Alch/DE ]", 76, 19, function() OnRoleClick("Alch/DE") end, 11)
        btnRoleAlch:SetPoint("LEFT", btnRoleTailor, "RIGHT", 4, 0)
        dp.btnRoleAlch = btnRoleAlch

        local btnRoleMiner = CreateRetroButton(dp, "[ Miner/BS ]", 80, 19, function() OnRoleClick("Miner/BS") end, 11)
        btnRoleMiner:SetPoint("LEFT", btnRoleAlch, "RIGHT", 4, 0)
        dp.btnRoleMiner = btnRoleMiner

        local btnRoleLW = CreateRetroButton(dp, "[ Skinner/LW ]", 88, 19, function() OnRoleClick("Skinner/LW") end, 11)
        btnRoleLW:SetPoint("LEFT", btnRoleMiner, "RIGHT", 4, 0)
        dp.btnRoleLW = btnRoleLW

        local btnRolePassive = CreateRetroButton(dp, "[ Passive LP ]", 84, 19, function() OnRoleClick("Passive LP") end, 11)
        btnRolePassive:SetPoint("LEFT", btnRoleLW, "RIGHT", 4, 0)
        dp.btnRolePassive = btnRolePassive

        local btnRoleAuto = CreateRetroButton(dp, "[ Auto ]", 62, 19, function() OnRoleClick("clear") end, 11)
        btnRoleAuto:SetPoint("LEFT", btnRolePassive, "RIGHT", 4, 0)
        dp.btnRoleAuto = btnRoleAuto

        local btnRoleCustom = CreateRetroButton(dp, "[ Custom... ]", 78, 19, function()
            if dp.charData then
                ForeverAlts:ShowCustomRolePrompt(dp.charData)
            end
        end, 11)
        btnRoleCustom:SetPoint("LEFT", btnRoleAuto, "RIGHT", 4, 0)
        dp.btnRoleCustom = btnRoleCustom

        dossierPopup = dp
        self.dossierPopup = dp
    end

    dossierPopup.charData = char
    local t = self:GetTheme()
    dossierPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    dossierPopup:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

    if dossierPopup.body then
        dossierPopup.body:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    if dossierPopup.roleLabel then
        dossierPopup.roleLabel:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
    end

    -- Highlight active Cohort
    local activeTier = char.tier or "UNASSIGNED"
    local activeHex = t.readyHex or "55e39a"
    if dossierPopup.btnSetCore then
        dossierPopup.btnSetCore.label:SetText(activeTier == "CORE" and string.format("|cff%s*CORE (35)*|r", activeHex) or "[ SET CORE (35) ]")
        dossierPopup.btnSetAlt.label:SetText(activeTier == "RESERVE" and string.format("|cff%s*ALT (25)*|r", activeHex) or "[ SET ALT (25) ]")
        dossierPopup.btnSetBank.label:SetText(activeTier == "BANK" and string.format("|cff%s*BANK (1)*|r", activeHex) or "[ SET BANK (1) ]")
        dossierPopup.btnUnset.label:SetText(activeTier == "UNASSIGNED" and string.format("|cff%s*UNASSIGNED*|r", activeHex) or "[ UNSET ]")
    end

    -- Highlight active Supply Role
    local activeRole = char.supply_role or ""
    if dossierPopup.btnRoleTailor then
        dossierPopup.btnRoleTailor.label:SetText(activeRole == "Tailor/Bags" and string.format("|cff%s*Tailor/Bags*|r", activeHex) or "[ Tailor/Bags ]")
        dossierPopup.btnRoleAlch.label:SetText(activeRole == "Alch/DE" and string.format("|cff%s*Alch/DE*|r", activeHex) or "[ Alch/DE ]")
        dossierPopup.btnRoleMiner.label:SetText(activeRole == "Miner/BS" and string.format("|cff%s*Miner/BS*|r", activeHex) or "[ Miner/BS ]")
        dossierPopup.btnRoleLW.label:SetText(activeRole == "Skinner/LW" and string.format("|cff%s*Skinner/LW*|r", activeHex) or "[ Skinner/LW ]")
        dossierPopup.btnRolePassive.label:SetText(activeRole == "Passive LP" and string.format("|cff%s*Passive LP*|r", activeHex) or "[ Passive LP ]")
        dossierPopup.btnRoleAuto.label:SetText(activeRole == "" and string.format("|cff%s*Auto*|r", activeHex) or "[ Auto ]")
        if activeRole ~= "" and activeRole ~= "Tailor/Bags" and activeRole ~= "Alch/DE" and activeRole ~= "Miner/BS" and activeRole ~= "Skinner/LW" and activeRole ~= "Passive LP" then
            local trunc = (#activeRole > 9) and (activeRole:sub(1, 8) .. "..") or activeRole
            dossierPopup.btnRoleCustom.label:SetText(string.format("|cff%s*%s*|r", activeHex, trunc))
        else
            dossierPopup.btnRoleCustom.label:SetText("[ Custom... ]")
        end
    end

    if dossierPopup.btnPerk then
        if self:IsRetail() then
            dossierPopup.btnPerk:Hide()
        else
            local r = self:GetWellRestedRank(char)
            dossierPopup.btnPerk.label:SetText(string.format("[ PERK: R%d (+%d%%) ]", r, r * 4))
            dossierPopup.btnPerk:Show()
        end
    end

    local ok, renderErr = pcall(function()
        local lines = {}
        table.insert(lines, string.format("|cff%sFOREVERALTS :: ALT DOSSIER & RECORD|r", t.highlightHex or "ffd34e"))
        table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("=", 68)))

        if char.secondaryName and char.secondaryName ~= "" then
            table.insert(lines, string.format("Full Name:      %s", self:ColorizePlayerName(char.fullName or char.name or "Unknown", char.classFile)))
            table.insert(lines, string.format("  * First Name: |cffffffff%s|r", char.primaryName or char.name or "Unknown"))
            table.insert(lines, string.format("  * Surname:    |cffffffff%s|r", tostring(char.secondaryName)))
        else
            table.insert(lines, string.format("Character Name: %s", self:ColorizePlayerName(char.name or "Unknown", char.classFile)))
        end
        table.insert(lines, string.format("System:         |cffffffff%s|r", tostring(self:GetClientFlavor() or "Classic")))
        if char.realm and char.realm ~= "" and char.realm ~= "Forever" then
            table.insert(lines, string.format("Realm:          |cffffffff%s|r", tostring(char.realm)))
        end
        table.insert(lines, string.format("Faction / Race: %s |cffffffff%s (%s)|r", self:GetFactionTag(char.faction), tostring(self:FormatRace(char)), tostring(self:GetRaceCode(char))))
        table.insert(lines, string.format("Class / Level:  %s (Level |cffffffff%d|r)", self:ColorizePlayerName(char.class or "Unknown", char.classFile), tonumber(char.level) or 1))
        table.insert(lines, string.format("Current Gold:   %s", self:FormatMoney(char.money, true)))

        local logoutZoneTag = char.loggedOutInRestZone and string.format("|cff%s[REST AREA AT LOGOUT]|r", t.readyHex or "55e39a") or string.format("|cff%s[WILD AT LOGOUT]|r", t.pendingHex or "ffb547")
        table.insert(lines, string.format("Location:       |cffffffff%s|r %s", tostring(char.location or "Unknown"), logoutZoneTag))
        table.insert(lines, string.format("Hearthstone:    |cffffffff%s|r", tostring(char.bindLocation or "Unknown")))
        local isStale, daysInactive = self:IsCharStale(char)
        local staleTag = (isStale and daysInactive) and string.format(" |cff%s[STALE: %dd inactive]|r", t.blockedHex or "ff6b6b", tonumber(daysInactive) or 0) or ""
        local lastActiveDate = self:FormatDateSafe(char.lastUpdate)
        table.insert(lines, string.format("Last Active:    |cffffffff%s|r (%s)%s", self:GetTimeAgo(char.lastUpdate), lastActiveDate, staleTag))
        local noteStr = (char.note and char.note ~= "") and string.format("|cffffd700%s|r", tostring(char.note)) or string.format("|cff%sNone (set with > note <name> <text>)|r", t.mutedHex or "a9a08c")
        table.insert(lines, string.format("Player Note:    %s", noteStr))
        table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 68)))
        table.insert(lines, string.format("|cff%sLEVEL EXPERIENCE PROGRESS|r", t.primaryHex or "f2c94c"))

        local xpData = self:GetLevelProgressData(char)
        if xpData and not xpData.isMaxLevel then
            local curXP = tonumber(xpData.curXP) or 0
            local maxXP = tonumber(xpData.maxXP) or 0
            local pctEx = tonumber(xpData.percentExact) or 0
            local remXP = tonumber(xpData.remainingXP) or 0
            local cLvl = tonumber(char.level) or 1
            table.insert(lines, string.format("Current XP:     |cffffffff%s / %s XP|r (%5.1f%% of Level %d)", self:FormatNumber(curXP), self:FormatNumber(maxXP), pctEx, cLvl))
            table.insert(lines, string.format("Next Level:     |cffffffff%s XP needed|r to reach Level %d", self:FormatNumber(remXP), cLvl + 1))
            table.insert(lines, string.format("Progress Bar:   %s%s|r %d%%", t.barFill, tostring(xpData.barStr or "[............]"), tonumber(xpData.percent) or 0))
        else
            table.insert(lines, string.format("Status:         |cff%sMAX LEVEL (Level %d reached)|r", t.mutedHex or "a9a08c", tonumber(char.level) or self:GetMaxLevel()))
        end

        table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 68)))
        table.insert(lines, string.format("|cff%sRESTED EXPERIENCE (%s)|r", t.primaryHex or "f2c94c", tostring(self:GetClientFlavor() or "Classic")))

        local rested = self:GetRestedData(char)
        if rested and not rested.isMaxLevel then
            local est = rested.isEstimate and "~" or ""
            local restModeStr = rested.isResting and "+5.0% every 8h (Resting)" or "+1.25% every 8h (Wilderness)"
            local curRest = tonumber(rested.currentRested) or 0
            local maxRest = tonumber(rested.maxRested) or 0
            local rPct = tonumber(rested.percent) or 0
            table.insert(lines, string.format("Rested Points:  |cffffffff%s%s / %s XP|r (%s%d%% of Level)", est, self:FormatNumber(curRest), self:FormatNumber(maxRest), est, rPct))
            if not self:IsRetail() and rested.perkRank and rested.perkRank > 0 then
                local pRank = tonumber(rested.perkRank) or 0
                table.insert(lines, string.format("Rest Status:    %s (%s | Perk: R%d/5)", tostring(rested.statusStr or "[ REST ]"), restModeStr, pRank))
                table.insert(lines, string.format("Accumulation:   |cffffffff%s%s XP/hr|r (+%d%% speed bonus)", est, self:FormatNumber(math.floor((tonumber(rested.ratePerSec) or 0) * 3600)), pRank * 4))
            else
                table.insert(lines, string.format("Rest Status:    %s (%s)", tostring(rested.statusStr or "[ REST ]"), restModeStr))
                table.insert(lines, string.format("Accumulation:   |cffffffff%s%s XP/hr|r", est, self:FormatNumber(math.floor((tonumber(rested.ratePerSec) or 0) * 3600))))
            end
            table.insert(lines, string.format("Progress Bar:   %s%s|r %s%d%%", t.barFill, tostring(rested.barStr or "[............]"), est, rPct))
            table.insert(lines, string.format("Time to %d%%:   |cffffffff%s|r", tonumber(rested.maxPercent) or 150, tostring(rested.timeLeftStr or "---")))
            table.insert(lines, string.format("Projected Date: |cffffffff%s|r", tostring(rested.fullDate or "---")))
            if rested.isEstimate then
                table.insert(lines, string.format("Note:           |cff%sEstimated projection (~disconnect / crash)|r", t.pendingHex or "ffb547"))
            end
        else
            table.insert(lines, string.format("Rest Status:    |cff%sN/A (Max Level characters do not accumulate Rested XP)|r", t.mutedHex or "a9a08c"))
        end

        if self:IsForeverMode() or (char.tier and char.tier ~= "UNASSIGNED") then
            table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 68)))
            local tierStr = tostring(char.tier or "UNASSIGNED")
            local tgtLvl = tonumber(char.target_level) or ((tierStr == "CORE" and 35) or (tierStr == "RESERVE" and 25) or (tierStr == "BANK" and 1) or 60)
            local curLvl = tonumber(char.level) or 1
            local statusTag = (curLvl >= tgtLvl) and string.format(" |cff%s[Target Level Reached]|r", t.readyHex or "55e39a") or ""
            table.insert(lines, string.format("ROSTER COHORT:  |cffffd700[%s]|r (Target Level: |cffffffff%d|r)%s", tierStr, tgtLvl, statusTag))
            local roleStr = (char.supply_role and char.supply_role ~= "") and string.format("|cffffffff%s|r", tostring(char.supply_role)) or string.format("|cff%sAuto (detecting learned professions)|r", t.mutedHex or "a9a08c")
            table.insert(lines, string.format("Supply Role:    %s", roleStr))
            if self.CalculateCharacterLP then
                local altLP, lpReasons = self:CalculateCharacterLP(char)
                local lpDetail = (#lpReasons > 0) and (" (" .. table.concat(lpReasons, ", ") .. ")") or ""
                table.insert(lines, string.format("Legacy Points:  |cffffffff%s LP contributed|r%s", self:FormatLP(altLP), lpDetail))
            end
        end

        table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 68)))
        table.insert(lines, string.format("|cff%sPROFESSIONS & CRAFTING (WOW FOREVER MILESTONES)|r", t.primaryHex or "f2c94c"))
        if char.professions and char.professions.primary and #char.professions.primary > 0 then
            for _, p in ipairs(char.professions.primary) do
                local pName = tostring(p.name or "Unknown")
                local pRank = tonumber(p.rank) or 0
                local pMax = tonumber(p.maxRank) or 0
                local m = self:GetProfessionMilestoneInfo(char, p)
                if m then
                    local statusText
                    if m.isDone then
                        statusText = string.format("|cff%s[P4 DONE - MAX]|r", t.accentHex or "57d6e8")
                    elseif m.canTrainNext and m.isCappedAtCurrentRank then
                        statusText = string.format("|cff%s[TRAIN %s AVAILABLE]|r (Req Lvl %d met)", t.readyHex or "55e39a", m.nextRankTitle:upper(), m.nextReqLevel)
                    elseif m.levelBottleneck and m.isCappedAtCurrentRank then
                        statusText = string.format("|cff%s[LEVEL BOTTLENECK: Req Lvl %d to train %s]|r", t.pendingHex or "ffb547", m.nextReqLevel, m.nextRankTitle)
                    elseif m.isMilestoneHit then
                        statusText = string.format("|cff%s[%s DONE]|r", t.accentHex or "57d6e8", m.targetPhase)
                    else
                        statusText = string.format("[%s Target: %d/%d] (%d skillups needed)", m.targetPhase, m.rank, m.targetMilestone, m.needed)
                    end
                    table.insert(lines, string.format(" * Primary:     |cffffffff%-15s|r %3d / %-3d  %s", pName, pRank, pMax, statusText))
                else
                    table.insert(lines, string.format(" * Primary:     |cffffffff%-15s|r %3d / %-3d", pName, pRank, pMax))
                end
            end
        else
            table.insert(lines, string.format(" * Primary:     |cff%sNone learned|r", t.mutedHex or "a9a08c"))
        end
        if char.professions and char.professions.secondary and #char.professions.secondary > 0 then
            for _, s in ipairs(char.professions.secondary) do
                local sName = tostring(s.name or "Unknown")
                local sRank = tonumber(s.rank) or 0
                local sMax = tonumber(s.maxRank) or 0
                table.insert(lines, string.format(" * Secondary:   |cffffffff%-15s|r %3d / %-3d", sName, sRank, sMax))
            end
        end

        -- Dungeon Quest Readiness (WoW Forever Component 4)
        local dngKeys = self.DUNGEON_KEYS or { "RFC", "WC", "DM", "SFK", "BFD" }
        local dngLines = {}
        for _, dKey in ipairs(dngKeys) do
            local r = self:GetDungeonReadiness(char, dKey)
            if r and r.factionMatch and (char.level or 1) >= (r.minLevel - 3) then
                local st = self:FormatDungeonStatusShort(char, dKey)
                table.insert(dngLines, string.format(" * %-4s (L%d-%d): %-18s %s", r.tag, r.minLevel, r.maxLevel, r.name, st))
                if r.preChains then
                    for _, pc in ipairs(r.preChains) do
                        if not pc.completed then
                            table.insert(dngLines, string.format("    |cff%s-> Missing Pre-chain: %s (%s)|r", t.pendingHex or "ffb547", pc.name, pc.nextStepName))
                        end
                    end
                end
            end
        end
        if #dngLines > 0 then
            table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 68)))
            table.insert(lines, string.format("|cff%sDUNGEON QUEST READINESS & CHAINS (WOW FOREVER)|r", t.primaryHex or "f2c94c"))
            for _, dl in ipairs(dngLines) do
                table.insert(lines, dl)
            end
        end

        table.insert(lines, string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("=", 68)))

        dossierPopup.body:SetText(table.concat(lines, "\n"))
    end)

    if not ok then
        dossierPopup.body:SetText(string.format("|cffff4444Error rendering Alt Dossier:|r\n%s", tostring(renderErr)))
    end

    dossierPopup:Show()
end

function ForeverAlts:ShowCustomRolePrompt(char)
    if not char then return end
    local cleanName = char.fullName or char.name

    if not customRolePopup then
        local cp = CreateFrame("Frame", "ForeverAltsCustomRolePopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        cp:Hide()
        cp:SetSize(380, 140)
        cp:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        cp:SetFrameStrata("FULLSCREEN_DIALOG")
        cp:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsCustomRolePopup")

        cp:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        local t = self:GetTheme()
        cp:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        cp:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

        local title = cp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(title, 13, "")
        title:SetPoint("TOPLEFT", cp, "TOPLEFT", 16, -14)
        title:SetPoint("TOPRIGHT", cp, "TOPRIGHT", -16, -14)
        title:SetJustifyH("LEFT")
        cp.title = title

        local subtitle = cp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(subtitle, 11)
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        subtitle:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", 0, -4)
        subtitle:SetJustifyH("LEFT")
        subtitle:SetText("Enter role (or leave empty to auto-detect professions):")
        cp.subtitle = subtitle

        local eb = CreateFrame("EditBox", "ForeverAltsCustomRoleEditBox", cp)
        self:SetWidgetFont(eb, 13)
        eb:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -8)
        eb:SetPoint("RIGHT", cp, "RIGHT", -16, 0)
        eb:SetHeight(22)
        eb:SetAutoFocus(true)
        eb:EnableMouse(true)
        eb:SetTextInsets(6, 6, 2, 2)
        cp.editBox = eb

        local function SaveRole()
            local text = (eb:GetText() or ""):match("^%s*(.-)%s*$")
            if cp.targetChar then
                local charName = cp.targetChar.fullName or cp.targetChar.name or (cp.targetChar.fullName and cp.targetChar.fullName:match("^(%S+)"))
                if charName then
                    ForeverAlts:SetCharacterSupplyRole(charName, text)
                    ForeverAlts:ShowDossierPopup(cp.targetChar)
                    ForeverAlts:RequestRender()
                end
            end
            cp:Hide()
        end

        eb:SetScript("OnEnterPressed", SaveRole)
        eb:SetScript("OnEscapePressed", function() cp:Hide() end)

        local btnSave = CreateRetroButton(cp, "[ SAVE ]", 80, 20, SaveRole)
        btnSave:SetPoint("BOTTOMRIGHT", cp, "BOTTOMRIGHT", -90, 14)

        local btnCancel = CreateRetroButton(cp, "[ CANCEL ]", 70, 20, function() cp:Hide() end)
        btnCancel:SetPoint("BOTTOMRIGHT", cp, "BOTTOMRIGHT", -16, 14)

        customRolePopup = cp
        self.customRolePopup = cp
    end

    customRolePopup.targetChar = char
    local t = self:GetTheme()
    customRolePopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    customRolePopup:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    customRolePopup.title:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
    customRolePopup.subtitle:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
    customRolePopup.title:SetText(string.format("SET SUPPLY ROLE: %s", cleanName))
    customRolePopup.editBox:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    customRolePopup.editBox:SetText(char.supply_role or "")
    customRolePopup:Show()
    customRolePopup.editBox:SetFocus()
    customRolePopup.editBox:HighlightText()
end

-- ----------------------------------------------------------------------------
-- Row Context Menu (Transient Modal for Alt Interactions)
-- ----------------------------------------------------------------------------
local contextMenu = nil

function ForeverAlts:GetContextMenu()
    return contextMenu
end

function ForeverAlts:ShowRowContextMenu(anchorFrame, charData)
    if not charData then return end

    if not contextMenu then
        local cm = CreateFrame("Frame", "ForeverAltsContextMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        cm:Hide()
        cm:SetSize(216, 278)
        cm:SetFrameStrata("FULLSCREEN_DIALOG")
        cm:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsContextMenu")

        cm:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })

        local title = cm:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(title, 11)
        title:SetPoint("TOPLEFT", cm, "TOPLEFT", 10, -8)
        title:SetPoint("TOPRIGHT", cm, "TOPRIGHT", -10, -8)
        title:SetJustifyH("LEFT")
        cm.title = title

        local sep = cm:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(sep, 10)
        sep:SetPoint("TOPLEFT", cm, "TOPLEFT", 6, -22)
        sep:SetPoint("TOPRIGHT", cm, "TOPRIGHT", -6, -22)
        sep:SetText("----------------------------------------")
        cm.sep = sep

        cm.buttons = {}
        local actions = {
            { key = "dossier", label = "1. Open Dossier", fn = function(c)
                cm:Hide()
                ForeverAlts:ShowDossierPopup(c)
            end },
            { key = "core", label = "2. Set Role: Core (L35)", fn = function(c)
                cm:Hide()
                local name = c.fullName or c.name
                ForeverAlts:SetCharacterCohort(name, "CORE")
                ForeverAlts:Render()
            end },
            { key = "alt", label = "3. Set Role: Alt (L25)", fn = function(c)
                cm:Hide()
                local name = c.fullName or c.name
                ForeverAlts:SetCharacterCohort(name, "RESERVE")
                ForeverAlts:Render()
            end },
            { key = "bank", label = "4. Set Role: Bank Mule", fn = function(c)
                cm:Hide()
                local name = c.fullName or c.name
                ForeverAlts:SetCharacterCohort(name, "BANK")
                ForeverAlts:Render()
            end },
            { key = "perk", label = "5. Well Rested: Rank 0 (+0%)", fn = function(c)
                cm:Hide()
                ForeverAlts:CycleWellRestedPerk(c)
                ForeverAlts:Render()
            end },
            { key = "route", label = "6. Configure Mail Route...", fn = function(c)
                cm:Hide()
                ForeverAlts:ShowMailRouteDialog(c)
            end },
            { key = "watch", label = "7. Toggle Watchlist", fn = function(c)
                cm:Hide()
                local name = c.fullName or c.name
                if ForeverAlts.ToggleWatchlist then
                    ForeverAlts:ToggleWatchlist(name)
                end
                ForeverAlts:Render()
            end },
            { key = "hide", label = "8. Hide from Overview", fn = function(c)
                cm:Hide()
                ForeverAlts:ToggleCharacterHidden(c)
                ForeverAlts:Render()
            end },
            { key = "delete", label = "9. Remove Alt...", fn = function(c)
                cm:Hide()
                ForeverAlts:ShowConfirmDelete(c)
            end },
            { key = "cancel", label = "10. Cancel", fn = function()
                cm:Hide()
            end },
        }

        local y = -34
        for _, act in ipairs(actions) do
            local btn = CreateFrame("Button", nil, cm, BackdropTemplateMixin and "BackdropTemplate" or nil)
            btn:SetSize(200, 20)
            btn:SetPoint("TOPLEFT", cm, "TOPLEFT", 8, y)
            btn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 }
            })
            btn:SetBackdropColor(0, 0, 0, 0)
            btn:SetBackdropBorderColor(0, 0, 0, 0)

            local lbl = btn:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(lbl, 11)
            lbl:SetPoint("LEFT", btn, "LEFT", 6, 0)
            lbl:SetText(act.label)
            btn.label = lbl
            btn.actFn = act.fn
            btn.actKey = act.key

            btn:SetScript("OnEnter", function(self)
                local t = ForeverAlts:GetTheme()
                self:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35)
                self:SetBackdropBorderColor(t.highlight[1], t.highlight[2], t.highlight[3], 0.8)
                if self.actKey == "delete" then
                    self.label:SetTextColor(1, 0.4, 0.4)
                else
                    self.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
                end
            end)
            btn:SetScript("OnLeave", function(self)
                self:SetBackdropColor(0, 0, 0, 0)
                self:SetBackdropBorderColor(0, 0, 0, 0)
                local t = ForeverAlts:GetTheme()
                if self.actKey == "delete" then
                    self.label:SetTextColor(0.9, 0.5, 0.5)
                else
                    local txt = t.text or { 0.957, 0.918, 0.824 }
                    self.label:SetTextColor(txt[1], txt[2], txt[3])
                end
            end)
            btn:SetScript("OnClick", function(self)
                if self.actFn and cm.targetChar then
                    self.actFn(cm.targetChar)
                end
            end)

            table.insert(cm.buttons, btn)
            y = y - 23
        end

        contextMenu = cm
    end

    local t = self:GetTheme()
    contextMenu:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    contextMenu:SetBackdropBorderColor(t.highlight[1], t.highlight[2], t.highlight[3], 1)
    contextMenu.targetChar = charData

    local charName = charData.fullName or charData.name or "Character"
    contextMenu.title:SetText(string.format("|cff%s[#] %s|r", t.highlightHex or "ffd34e", charName:upper()))
    contextMenu.sep:SetTextColor(t.dim[1], t.dim[2], t.dim[3])

    local r = self:GetWellRestedRank(charData)
    for _, btn in ipairs(contextMenu.buttons) do
        btn:SetBackdropColor(0, 0, 0, 0)
        btn:SetBackdropBorderColor(0, 0, 0, 0)
        if btn.actKey == "perk" then
            if self:IsRetail() then
                btn.label:SetText("5. Well Rested: N/A (Retail)")
            else
                btn.label:SetText(string.format("5. Well Rested: Rank %d (+%d%%)", r, r * 4))
            end
        elseif btn.actKey == "hide" then
            btn.label:SetText(charData.hidden and "8. Unhide in Overview" or "8. Hide from Overview")
        end
        if btn.actKey == "delete" then
            btn.label:SetTextColor(0.9, 0.5, 0.5)
        else
            local txt = t.text or { 0.957, 0.918, 0.824 }
            btn.label:SetTextColor(txt[1], txt[2], txt[3])
        end
    end

    contextMenu:ClearAllPoints()
    local uiScale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local x, y = 0, 0
    if GetCursorPosition then
        x, y = GetCursorPosition()
        x = x / uiScale
        y = y / uiScale
    end
    if anchorFrame and (x == 0 and y == 0) then
        contextMenu:SetPoint("TOPLEFT", anchorFrame, "BOTTOMLEFT", 20, 0)
    else
        contextMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x + 8, y + 8)
    end
    contextMenu:Show()
end

-- ----------------------------------------------------------------------------
-- Mail Routing & Material Stream Configuration Dialog
-- ----------------------------------------------------------------------------
local mailRouteDialog = nil

function ForeverAlts:GetMailRouteDialog()
    return mailRouteDialog
end

function ForeverAlts:ShowMailRouteDialog(charData)
    if not charData then return end

    if not mailRouteDialog then
        local dlg = CreateFrame("Frame", "ForeverAltsMailRouteDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        dlg:Hide()
        dlg:SetSize(496, 486)
        dlg:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        dlg:SetFrameStrata("FULLSCREEN_DIALOG")
        dlg:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsMailRouteDialog")

        dlg:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })

        -- Title
        local title = dlg:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(title, 13, "OUTLINE")
        title:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -14)
        dlg.title = title

        -- Subtitle (Char info)
        local subtitle = dlg:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(subtitle, 11)
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        dlg.subtitle = subtitle

        -- Status panel container for Current Routing & Auto Suggestion
        local statusBox = CreateFrame("Frame", nil, dlg, BackdropTemplateMixin and "BackdropTemplate" or nil)
        statusBox:SetSize(464, 70)
        statusBox:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -56)
        statusBox:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        dlg.statusBox = statusBox

        local autoLabel = statusBox:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(autoLabel, 10, "")
        autoLabel:SetPoint("TOPLEFT", statusBox, "TOPLEFT", 10, -8)
        dlg.autoLabel = autoLabel

        local currentLabel = statusBox:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(currentLabel, 11, "OUTLINE")
        currentLabel:SetPoint("TOPLEFT", autoLabel, "BOTTOMLEFT", 0, -4)
        dlg.currentLabel = currentLabel

        local modeBadge = statusBox:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(modeBadge, 10, "OUTLINE")
        modeBadge:SetPoint("TOPRIGHT", statusBox, "TOPRIGHT", -10, -8)
        dlg.modeBadge = modeBadge

        -- Revert to Auto button
        local btnRevert = CreateRetroButton(statusBox, "[ REVERT TO AUTO SUGGESTION ]", 230, 20, function()
            if dlg.targetChar then
                local cName = dlg.targetChar.fullName or dlg.targetChar.name
                ForeverAlts:SetCharacterSupplyRole(cName, "auto")
                ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                ForeverAlts:RequestRender()
            end
        end)
        btnRevert:SetPoint("BOTTOMLEFT", statusBox, "BOTTOMLEFT", 10, 8)
        dlg.btnRevert = btnRevert

        local secHeader = dlg:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secHeader, 10, "OUTLINE")
        secHeader:SetPoint("TOPLEFT", statusBox, "BOTTOMLEFT", 0, -10)
        secHeader:SetText("SELECT MAIL STREAMS FOR THIS CHARACTER (MULTI-SELECT):")
        dlg.secHeader = secHeader

        -- Multi-select stream checkboxes (2 columns x 5 rows)
        local streamDefs = ForeverAlts.MAIL_STREAM_DEFS or {
            { key = "cloth",         label = "Cloth" },
            { key = "herbs",         label = "Herbs" },
            { key = "ore",           label = "Ore & Stone" },
            { key = "leather",       label = "Leather & Hides" },
            { key = "ench",          label = "Enchanting Mats" },
            { key = "trade_misc",    label = "Gems / Elemental / Misc" },
            { key = "boe",           label = "BoE Gear (Green+)" },
            { key = "lockbox",       label = "Lockboxes" },
            { key = "bank_overflow", label = "Bank Overflow (Catch-All)" },
            { key = "exclude",       label = "Exclude (Do Not Mail)" },
        }

        dlg.presetButtons = {}
        for pIdx, pDef in ipairs(streamDefs) do
            local col = ((pIdx - 1) % 2)
            local row = math.floor((pIdx - 1) / 2)
            local btnX = 16 + (col * 236)
            local btnY = -152 - (row * 24)

            local pBtn = CreateRetroButton(dlg, "[ ] " .. pDef.label, 228, 20, function()
                if dlg.targetChar then
                    ForeverAlts:ToggleCharacterMailStream(dlg.targetChar, pDef.key)
                    ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                    ForeverAlts:RequestRender()
                end
            end, 10)
            pBtn:SetPoint("TOPLEFT", dlg, "TOPLEFT", btnX, btnY)
            pBtn.streamKey = pDef.key
            pBtn.streamLabel = pDef.label
            dlg.presetButtons[pIdx] = pBtn
        end

        -- Custom EditBox Stream Input
        local customLabel = dlg:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(customLabel, 10, "")
        customLabel:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -292)
        customLabel:SetText("Custom stream keyword (clears checkboxes):")
        dlg.customLabel = customLabel

        local editBox = CreateFrame("EditBox", "ForeverAltsMailCustomEdit", dlg, BackdropTemplateMixin and "BackdropTemplate" or nil)
        editBox:SetSize(276, 20)
        editBox:SetPoint("TOPLEFT", customLabel, "BOTTOMLEFT", 0, -4)
        editBox:SetAutoFocus(false)
        editBox:SetFontObject("GameFontHighlightSmall")
        self:SetWidgetFont(editBox, 11)
        editBox:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 4, right = 4, top = 2, bottom = 2 }
        })
        editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        dlg.editBox = editBox

        local btnSetCustom = CreateRetroButton(dlg, "[ SET CUSTOM ]", 110, 20, function()
            if dlg.targetChar and dlg.editBox then
                local txt = dlg.editBox:GetText()
                if txt and txt:gsub("%s+", "") ~= "" then
                    local cName = dlg.targetChar.fullName or dlg.targetChar.name
                    ForeverAlts:SetCharacterSupplyRole(cName, txt)
                    dlg.editBox:ClearFocus()
                    ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                    ForeverAlts:RequestRender()
                end
            end
        end)
        btnSetCustom:SetPoint("LEFT", editBox, "RIGHT", 8, 0)
        dlg.btnSetCustom = btnSetCustom

        -- Secondary Professions & Special Streams (Cooking, First Aid, Mage Scrolls)
        local secProfHeader = dlg:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secProfHeader, 10, "OUTLINE")
        secProfHeader:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -348)
        secProfHeader:SetText("SPECIAL OPT-IN ROUTING:")
        dlg.secProfHeader = secProfHeader

        local btnCooking = CreateRetroButton(dlg, "[ COOKING: DISABLED ]", 228, 20, function()
            if dlg.targetChar then
                ForeverAlts:ToggleCharacterCooking(dlg.targetChar)
                ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                ForeverAlts:RequestRender()
            end
        end, 10)
        btnCooking:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -366)
        dlg.btnCooking = btnCooking

        local btnFirstAid = CreateRetroButton(dlg, "[ FIRST AID: DISABLED ]", 228, 20, function()
            if dlg.targetChar then
                ForeverAlts:ToggleCharacterFirstAid(dlg.targetChar)
                ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                ForeverAlts:RequestRender()
            end
        end, 10)
        btnFirstAid:SetPoint("TOPLEFT", dlg, "TOPLEFT", 252, -366)
        dlg.btnFirstAid = btnFirstAid

        local btnMageScrolls = CreateRetroButton(dlg, "[ MAGE SCROLLS: DISABLED ]", 464, 20, function()
            if dlg.targetChar then
                ForeverAlts:ToggleCharacterMageScrolls(dlg.targetChar)
                ForeverAlts:ShowMailRouteDialog(dlg.targetChar)
                ForeverAlts:RequestRender()
            end
        end, 10)
        btnMageScrolls:SetPoint("TOPLEFT", dlg, "TOPLEFT", 16, -394)
        dlg.btnMageScrolls = btnMageScrolls

        -- Ignored Items button
        local btnIgnored = CreateRetroButton(dlg, "[ IGNORED ITEMS ]", 140, 20, function()
            ForeverAlts:ListIgnoredMailItems()
        end)
        btnIgnored:SetPoint("BOTTOMLEFT", dlg, "BOTTOMLEFT", 16, 12)
        dlg.btnIgnored = btnIgnored

        -- Bottom Close button
        local btnClose = CreateRetroButton(dlg, "[ CLOSE ]", 80, 20, function()
            dlg:Hide()
        end)
        btnClose:SetPoint("BOTTOMRIGHT", dlg, "BOTTOMRIGHT", -16, 12)
        dlg.btnClose = btnClose

        mailRouteDialog = dlg
    end

    local dlg = mailRouteDialog
    dlg.targetChar = charData
    local t = self:GetTheme()
    local isLegacy = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.legacyUI

    if not isLegacy then
        local bgR, bgG, bgB, bgA = self:Hex("bg")
        local lineR, lineG, lineB, lineA = self:Hex("line")
        local panelR, panelG, panelB, panelA = self:Hex("panel")
        local raisedR, raisedG, raisedB, raisedA = self:Hex("raised")
        local textR, textG, textB = self:Hex("text")

        if dlg.SetBackdropColor then dlg:SetBackdropColor(bgR, bgG, bgB, bgA) end
        if dlg.SetBackdropBorderColor then dlg:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

        if dlg.statusBox then
            if dlg.statusBox.SetBackdropColor then dlg.statusBox:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if dlg.statusBox.SetBackdropBorderColor then dlg.statusBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
        end

        if dlg.editBox then
            if dlg.editBox.SetBackdropColor then dlg.editBox:SetBackdropColor(raisedR, raisedG, raisedB, raisedA) end
            if dlg.editBox.SetBackdropBorderColor then dlg.editBox:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            dlg.editBox:SetTextColor(textR, textG, textB)
        end
    else
        if dlg.SetBackdropColor then
            dlg:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        end
        if dlg.SetBackdropBorderColor then
            dlg:SetBackdropBorderColor(t.highlight[1], t.highlight[2], t.highlight[3], 0.9)
        end

        if dlg.statusBox then
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if dlg.statusBox.SetBackdropColor then
                dlg.statusBox:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.85)
            end
            if dlg.statusBox.SetBackdropBorderColor then
                dlg.statusBox:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.4)
            end
        end

        if dlg.editBox then
            if dlg.editBox.SetBackdropColor then
                dlg.editBox:SetBackdropColor(0.04, 0.03, 0.02, 0.9)
            end
            if dlg.editBox.SetBackdropBorderColor then
                dlg.editBox:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.6)
            end
            dlg.editBox:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
    end

    local cName = charData.fullName or charData.name or "Character"
    local coloredName = self:ColorizePlayerName(cName, charData.classFile)
    local tierStr = (charData.tier == "CORE" and "CORE") or (charData.tier == "RESERVE" and "ALT") or (charData.tier == "BANK" and "BANK") or "ALT"
    local lvlStr = string.format("Level %d %s [%s]", charData.level or 1, charData.class or "", tierStr)

    local profParts = {}
    if charData.professions and charData.professions.primary then
        for _, p in ipairs(charData.professions.primary) do
            table.insert(profParts, string.format("%s (%d)", p.name, p.rank or 0))
        end
    end
    local profText = (#profParts > 0) and table.concat(profParts, " · ") or "No primary professions"

    dlg.title:SetText(string.format("|cff%sForeverAlts :: MAIL ROUTING & SUPPLY CHAIN|r", t.highlightHex or "ffd34e"))
    dlg.subtitle:SetText(string.format("%s · %s · %s", coloredName, lvlStr, profText))

    local curRole, isOverride, autoRole = self:GetCharacterEffectiveSupplyRole(charData)

    dlg.autoLabel:SetText(string.format("|cff%sAuto Suggestion: %s|r", t.dimHex or "a9a08c", autoRole))
    if isOverride then
        dlg.currentLabel:SetText(string.format("Active Stream: |cff%s%s|r", t.highlightHex or "ffd34e", curRole))
        dlg.modeBadge:SetText(string.format("|cff%s[MANUAL OVERRIDE]|r", t.pendingHex or "ffb547"))
        if dlg.btnRevert then
            dlg.btnRevert:Show()
            if dlg.btnRevert.label then
                dlg.btnRevert.label:SetTextColor(t.accent[1], t.accent[2], t.accent[3])
            end
        end
    else
        dlg.currentLabel:SetText(string.format("Active Stream: |cff%s%s|r", t.textHex or "f4ead2", autoRole))
        dlg.modeBadge:SetText(string.format("|cff%s[AUTO ROUTED]|r", t.accentHex or "57d6e8"))
        if dlg.btnRevert then
            dlg.btnRevert:Hide()
        end
    end

    if dlg.editBox then
        dlg.editBox:SetText(charData.supply_role or "")
    end

    if dlg.presetButtons then
        for _, pBtn in ipairs(dlg.presetButtons) do
            if pBtn.streamKey and pBtn.label then
                local isOn = self.HasExplicitMailStream and self:HasExplicitMailStream(charData, pBtn.streamKey)
                if pBtn.streamKey == "exclude" then
                    pBtn.label:SetText(isOn and ("|cffff6b6b[x] " .. pBtn.streamLabel .. "|r") or ("|cffa9a08c[ ] " .. pBtn.streamLabel .. "|r"))
                else
                    pBtn.label:SetText(isOn and ("|cff55e39a[x] " .. pBtn.streamLabel .. "|r") or ("|cffa9a08c[ ] " .. pBtn.streamLabel .. "|r"))
                end
            end
        end
    end

    if dlg.btnCooking and dlg.btnCooking.label then
        local cookOn = (charData.routeCooking == true)
        dlg.btnCooking.label:SetText(cookOn and "|cff55e39a[ COOKING: ACTIVE (Meat/Fish) ]|r" or "|cffa9a08c[ COOKING: DISABLED ]|r")
    end
    if dlg.btnFirstAid and dlg.btnFirstAid.label then
        local faOn = (charData.routeFirstAid == true)
        dlg.btnFirstAid.label:SetText(faOn and "|cff55e39a[ FIRST AID: ACTIVE (Cloth) ]|r" or "|cffa9a08c[ FIRST AID: DISABLED ]|r")
    end
    if dlg.btnMageScrolls and dlg.btnMageScrolls.label then
        local msOn = (charData.routeMageScrolls == true)
        dlg.btnMageScrolls.label:SetText(msOn and "|cff3fc7eb[ MAGE SCROLLS: DESIGNATED RECEIVER ]|r" or "|cffa9a08c[ MAGE SCROLLS: DISABLED (Click to Designate) ]|r")
    end

    dlg:Show()
end

-- ----------------------------------------------------------------------------
-- Confirmation Modal (Delete Character)
-- ----------------------------------------------------------------------------
function ForeverAlts:ShowConfirmDelete(char)
    if not char then return end

    if not confirmPopup then
        local cp = CreateFrame("Frame", "ForeverAltsConfirmPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        cp:Hide()
        cp:SetSize(360, 160)
        cp:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        cp:SetFrameStrata("FULLSCREEN_DIALOG")
        cp:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsConfirmPopup")

        cp:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        local t = self:GetTheme()
        cp:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        cp:SetBackdropBorderColor(1, 0.2, 0.2, 1)

        local body = cp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(body, 14)
        body:SetPoint("TOPLEFT", cp, "TOPLEFT", 16, -16)
        body:SetPoint("BOTTOMRIGHT", cp, "BOTTOMRIGHT", -16, 45)
        body:SetJustifyH("CENTER")
        body:SetJustifyV("TOP")
        cp.body = body

        local btnConfirm = CreateRetroButton(cp, "[ YES, PURGE ]", 110, 20, function()
            if cp.onConfirm then
                cp.onConfirm()
            elseif cp.charKey then
                ForeverAlts:DeleteCharacter(cp.charKey)
                ForeverAlts:Render()
            end
            cp:Hide()
        end)
        btnConfirm:SetPoint("BOTTOMLEFT", cp, "BOTTOMLEFT", 40, 16)

        local btnCancel = CreateRetroButton(cp, "[ CANCEL ]", 90, 20, function()
            cp:Hide()
        end)
        btnCancel:SetPoint("BOTTOMRIGHT", cp, "BOTTOMRIGHT", -40, 16)

        confirmPopup = cp
    end

    local cleanKey = char.fullName or char.name or char.key
    confirmPopup.charKey = cleanKey
    confirmPopup.onConfirm = nil
    local t = self:GetTheme()
    confirmPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    confirmPopup:SetBackdropBorderColor(1, 0.2, 0.2, 1)

    local msg = {
        string.format("|cff%sPURGE CHARACTER RECORD|r", t.blockedHex or "ff6b6b"),
        string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 34)),
        "",
        "Are you sure you want to delete",
        string.format("|cff%s%s|r", t.blockedHex or "ff6b6b", cleanKey),
        "from the local ForeverAlts database?",
        "",
    }
    confirmPopup.body:SetText(table.concat(msg, "\n"))
    confirmPopup:Show()
end

function ForeverAlts:ShowConfirmPrunePopup(days, count, names)
    if not confirmPopup then
        self:ShowConfirmDelete({ name = "dummy" })
        confirmPopup:Hide()
    end

    local sampleStr = table.concat(names, ", ", 1, math.min(4, #names))
    if #names > 4 then
        sampleStr = sampleStr .. string.format(" (+%d more)", #names - 4)
    end

    local t = self:GetTheme()
    confirmPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    confirmPopup:SetBackdropBorderColor(1, 0.2, 0.2, 1)

    confirmPopup.charKey = nil
    confirmPopup.onConfirm = function()
        local prunedCount = ForeverAlts:PruneCharacters(days)
        ForeverAlts:SetPromptFeedback(string.format("Pruned %d alts inactive for %d+ days", prunedCount, days))
        ForeverAlts:Render()
    end

    local msg = {
        string.format("|cff%sBULK PRUNE STALE ALTS|r", t.blockedHex or "ff6b6b"),
        string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 34)),
        "",
        string.format("Delete |cff%s%d characters|r inactive for %d+ days?", t.blockedHex or "ff6b6b", count, days),
        string.format("|cff%s%s|r", t.pendingHex or "ffb547", sampleStr),
        "from the local ForeverAlts database?",
    }
    confirmPopup.body:SetText(table.concat(msg, "\n"))
    confirmPopup:Show()
end

-- ----------------------------------------------------------------------------
-- Help / Info Modal
-- ----------------------------------------------------------------------------
function ForeverAlts:ShowHelpPopup()
    if not helpPopup then
        local hp = CreateFrame("Frame", "ForeverAltsHelpPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        hp:Hide()
        hp:SetSize(620, 660)
        hp:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        hp:SetFrameStrata("FULLSCREEN_DIALOG")
        hp:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsHelpPopup")

        hp:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        local t = self:GetTheme()
        hp:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        hp:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

        local body = hp:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(body, 11)
        body:SetPoint("TOPLEFT", hp, "TOPLEFT", 16, -16)
        body:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", -16, 45)
        body:SetJustifyH("LEFT")
        body:SetJustifyV("TOP")
        hp.body = body

        local btnClose = CreateRetroButton(hp, "[ CLOSE ]", 80, 20, function()
            hp:Hide()
        end)
        btnClose:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", -16, 16)

        helpPopup = hp
    end

    local t = self:GetTheme()
    helpPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    helpPopup:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

    local sep = string.rep("-", 68)
    local helpText = {
        string.format("|cff%s%s|r", t.highlightHex or "ffd34e", "FOREVERALTS :: QUICK GUIDE & COMMANDS"),
        string.format("|cff%s%s|r", t.borderHex or "f2c94c", sep),
        string.format("|cff%sSlash Commands:|r", t.primaryHex or "f2c94c"),
        "  /fa                 - Toggle the main TUI monitor",
        "  /fa version         - Print installed addon version and build info",
        "  /fa [1-8]           - Open directly to specific tab (1-8)",
        "  /fa compact         - Toggle compact view (hide XP bar, slim)",
        "  /fa next            - Recommend top 3 alts with rested XP waste",
        "  /fa watch <it>      - Track item count in bags & bank (e.g. ore)",
        "  /fa watchlist       - Print tracked items summary",
        "  /fa export          - Open CSV export dialog for spreadsheets",
        "  /fa scale <val>     - Set UI scale (0.7 to 1.8, e.g. 1.2 / 120%)",
        "  /fa font <sz>       - Set terminal font size (12 to 24)",
        "  /fa track           - Force save current character to tracker",
        "  /fa rested          - Print quick rested XP report to chat",
        "  /fa perk <0-5>      - Set Well Rested legacy perk rank (0-5)",
        "  /fa gold            - Print total account gold summary",
        "  /fa perf            - Print smoothed Collect/Render ms & memory",
        "  /fa selftest        - Run unit assertions with fake timestamps",
        "  /fa alerts          - Toggle login alert categories (cd/rest/mail)",
        "  /fa digest          - Display boxed login summary digest now",
        "  /fa plan [hrs]      - Print leveling plan schedule (default: 2h)",
        "  /fa note <who> <txt>- Set/view alt note (clear to remove)",
        "  /fa unlocked <inst> - List alts with no active lock (gap finder)",
        "  /fa prune <days> [confirm] - Bulk purge alts inactive for N days",
        "  /fa tooltips        - Toggle item hover tooltips (bags/bank alts)",
        "  /fa sortbags        - Auto-sort inventory & stack items (/sortbags)",
        "  /fa sortbtn         - Toggle [S] bag sort button on backpack",
        "  /fa fillmail        - Auto-fill next alt mail & attach items (/fillmail)",
        "  /fa mailbtn         - Toggle auto-fill button on Send Mail frame",
        "  /fa mailignore <item>   - Exclude item from auto-mail (or hold on cursor)",
        "  /fa mailunignore <item> - Remove item from mail ignore list",
        "  /fa mailignores     - List all currently ignored items for mail",
        "  /fa forever         - Toggle WoW Forever Cohort mode (auto-active)",
        "  /fa core <who>      - Set Core cohort (Target Level 35)",
        "  /fa alt <who>       - Set Alt/Reserve cohort (Target Level 25)",
        "  /fa bank <who>      - Set Bank mule (Target Level 1)",
        "  /fa prof            - Print profession milestones & train alerts",
        "  /fa backup          - Save one-slot snapshot to ForeverAltsDB.backup",
        "  /fa restore         - Restore database from ForeverAltsDB.backup",
        "  /fa reset           - Reset window position to center",
        string.format("|cff%s%s|r", t.mutedHex or "a9a08c", sep),
        string.format("|cff%sInteractive Terminal Command Prompt (>):|r", t.primaryHex or "f2c94c"),
        "  > 1 .. 5            - Switch tab (Overview, Rest, Prof, Econ, Cd)",
        "  > compact           - Toggle compact view (hide XP bar, slim)",
        "  > sort <column>     - Sort table (name, lvl, cohort, gold, rest)",
        "  > filter <query>    - Filter alts (alliance, horde, stale, <60)",
        "  > find <text>       - Search character names, classes, or zones",
        "  > clear             - Clear active filter query",
        "  > next              - Print alts with highest rested waste",
        "  > watch <item>      - Add item to bag/bank inventory tracker",
        "  > tooltips / inv    - Toggle item hover tooltips (bags/bank alts)",
        "  > sortbags          - Auto-sort inventory & consolidate stacks",
        "  > sortbtn           - Toggle [S] button on backpack window",
        "  > fillmail          - Auto-fill next alt mail package & attach items",
        "  > mailbtn           - Toggle mail auto-fill button on mailbox",
        "  > core <who> [tgt]  - Set Core cohort (Target 35)",
        "  > alt <who> [tgt]   - Set Alt/Reserve cohort (Target 25)",
        "  > bank <who>        - Set Bank mule (Target 1)",
        "  > unassign <who>    - Unassign cohort / restore Target 60",
        "  > export            - Open CSV export modal dialog",
        "  > theme [name]      - Cycle or set color theme (incl. safe/cb)",
        "  > perf              - Output profiling exponential moving average",
        "  > selftest          - Execute automated test suite in chat",
        "  > alerts [cat]      - Configure login alert category toggles",
        "  > digest            - Render boxed login alert digest in chat",
        "  > plan [hours]      - Compute ordered leveling session schedule",
        "  > note <who> <text> - Set/view alt note (e.g. farm mooncloth)",
        "  > unlocked <inst>   - List alts with no active lock (gap finder)",
        "  > prune <days>      - Bulk purge alts inactive for N days",
        "  > backup / restore  - Create database snapshot or roll back",
        "  > Up / Down arrows  - Browse terminal command history",
        "  > Tab key           - Auto-complete commands and column names",
        string.format("|cff%s%s|r", t.mutedHex or "a9a08c", sep),
        string.format("|cff%sInteractions:|r", t.primaryHex or "f2c94c"),
        "  - Click [COMPACT] on title bar or type > compact in prompt",
        "  - Click [SCALE] on title bar to cycle 100%, 115%, 130%, 145%, 90%",
        "  - Click [THEME] on title bar to cycle CRT retro color palettes",
        "  - Click column title in header line to sort ascending/descending",
        "  - Left-Click any character row to inspect full Dossier",
        "  - Shift-Click any character row to cycle Cohort (Core/Alt/Bank)",
        "  - Right-Click any character row to delete character record",
        "  - Mouse wheel over table to scroll pages",
        "  - Drag Minimap icon to move outside of minimap",
        string.format("|cff%s%s|r", t.mutedHex or "a9a08c", sep),
    }
    if self:IsRetail() then
        table.insert(helpText, string.format("|cff%sRested XP Mechanics (Retail):|r", t.primaryHex or "f2c94c"))
        table.insert(helpText, "  - Resting in Inn/City/Camp: +5% of level every 8h (10 days base)")
        table.insert(helpText, "  - Logged in Wilderness:     +1.25% every 8h (40 days base)")
        table.insert(helpText, "  - Maximum Rested Cap:       150% of level (1.5 bars)")
    else
        table.insert(helpText, string.format("|cff%sRested XP Mechanics (WoW Forever):|r", t.primaryHex or "f2c94c"))
        table.insert(helpText, "  - Resting in Inn/City/Camp: +5% of level every 8h (10 days base)")
        table.insert(helpText, "  - Logged in Wilderness:     +1.25% every 8h (40 days base)")
        table.insert(helpText, "  - Well Rested Legacy Perk:  +4% speed & +4% cap per rank (max 5)")
    end
    table.insert(helpText, string.format("|cff%s%s|r", t.borderHex or "f2c94c", sep))

    helpPopup.body:SetText(table.concat(helpText, "\n"))
    helpPopup:Show()
end

-- ----------------------------------------------------------------------------
-- Once-Per-Account What's New Modal
-- ----------------------------------------------------------------------------
function ForeverAlts:GetWhatsNewPopup()
    return whatsNewPopup
end

function ForeverAlts:ShowWhatsNewPopup(forceShow)
    if InCombatLockdown and InCombatLockdown() then
        self.pendingWhatsNewPopup = true
        if forceShow then
            self:Print("Cannot open What's New during combat; it will appear once combat ends.")
        end
        return false
    end

    local ok, err = pcall(function()
        if self.MarkWhatsNewSeen then
            self:MarkWhatsNewSeen()
        end

        if not whatsNewPopup then
            local wn = CreateFrame("Frame", "ForeverAltsWhatsNewPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
            wn:Hide()
            wn:SetSize(600, 440)
            wn:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            wn:SetFrameStrata("FULLSCREEN_DIALOG")
            wn:EnableMouse(true)
            tinsert(UISpecialFrames, "ForeverAltsWhatsNewPopup")

            wn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 2,
                insets = { left = 2, right = 2, top = 2, bottom = 2 }
            })

            local title = wn:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(title, 14, "OUTLINE")
            title:SetPoint("TOPLEFT", wn, "TOPLEFT", 18, -16)
            title:SetPoint("RIGHT", wn, "RIGHT", -18, 0)
            title:SetJustifyH("LEFT")
            wn.title = title

            local sub = wn:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(sub, 10, "")
            sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
            sub:SetPoint("RIGHT", wn, "RIGHT", -18, 0)
            sub:SetJustifyH("LEFT")
            wn.sub = sub

            local scrollFrame = CreateFrame("ScrollFrame", "ForeverAltsWhatsNewScrollFrame", wn, "UIPanelScrollFrameTemplate")
            scrollFrame:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -10)
            scrollFrame:SetPoint("BOTTOMRIGHT", wn, "BOTTOMRIGHT", -36, 48)
            wn.scrollFrame = scrollFrame

            local content = CreateFrame("Frame", "ForeverAltsWhatsNewScrollContent", scrollFrame)
            content:SetSize(536, 320)
            scrollFrame:SetScrollChild(content)
            wn.scrollContent = content

            local body = content:CreateFontString(nil, "OVERLAY")
            self:SetWidgetFont(body, 11, "")
            body:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
            body:SetWidth(536)
            body:SetJustifyH("LEFT")
            body:SetJustifyV("TOP")
            body:SetWordWrap(true)
            wn.body = body

            local function UpdateAutoShowLabel(btn)
                if not btn or not btn.label then return end
                local isOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showWhatsNewPopup == false)
                btn.label:SetText(isOn and "|cff55e39a[x] Show What's New on updates|r" or "|cffa9a08c[ ] Show What's New on updates|r")
            end

            local btnAutoShow = CreateRetroButton(wn, "[x] Show What's New on updates", 280, 22, function()
                ForeverAlts:ToggleWhatsNewPopup()
                UpdateAutoShowLabel(wn.btnAutoShow)
            end, 10)
            btnAutoShow:SetPoint("BOTTOMLEFT", wn, "BOTTOMLEFT", 18, 16)
            wn.btnAutoShow = btnAutoShow
            wn.UpdateAutoShowLabel = UpdateAutoShowLabel

            local btnClose = CreateRetroButton(wn, "[ GOT IT ]", 96, 22, function()
                wn:Hide()
            end, 11)
            btnClose:SetPoint("BOTTOMRIGHT", wn, "BOTTOMRIGHT", -18, 16)
            wn.btnClose = btnClose

            whatsNewPopup = wn
        end

        local t = self:GetTheme()
        if whatsNewPopup.SetBackdropColor then
            whatsNewPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        end
        if whatsNewPopup.SetBackdropBorderColor then
            whatsNewPopup:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
        end

        local info = self.WHATS_NEW or {}
        local verStr = tostring(info.version or self.VERSION or "1.4.6")
        local titleStr = info.title or string.format("What's New in ForeverAlts v%s", verStr)
        local versionList = (self.GetWhatsNewVersions and self:GetWhatsNewVersions()) or {
            { version = verStr, highlights = info.highlights or {} },
        }
        whatsNewPopup.title:SetText(string.format("|cff%s%s|r", t.highlightHex or "ffd34e", titleStr))
        whatsNewPopup.sub:SetText(string.format("|cff%sShowing latest %d versions · Shown once per account per update · /falts whatsnew|r", t.dimHex or "a9a08c", #versionList))

        local sections = {}
        local hlHex = t.highlightHex or "ffd34e"
        local priHex = t.primaryHex or "f2c94c"
        local txtHex = t.textHex or "f4ead2"
        local dimHex = t.dimHex or "a9a08c"
        for idx, vEntry in ipairs(versionList) do
            local isLatest = (idx == 1)
            local hdrColor = isLatest and hlHex or priHex
            local bodyColor = isLatest and txtHex or dimHex
            local datePart = (vEntry.date and vEntry.date ~= "") and (" (" .. vEntry.date .. ")") or ""
            local tagPart = isLatest and " [LATEST]" or ""
            local vLines = {
                string.format("|cff%s=== v%s%s%s ===|r", hdrColor, tostring(vEntry.version or verStr), datePart, tagPart),
            }
            for _, entry in ipairs(vEntry.highlights or {}) do
                table.insert(vLines, string.format("|cff%s*|r |cff%s%s|r", priHex, bodyColor, entry))
            end
            table.insert(sections, table.concat(vLines, "\n"))
        end
        whatsNewPopup.body:SetText(table.concat(sections, "\n\n"))

        if whatsNewPopup.scrollContent and whatsNewPopup.body then
            local strH = (whatsNewPopup.body.GetStringHeight and whatsNewPopup.body:GetStringHeight()) or 300
            whatsNewPopup.scrollContent:SetHeight(math.max((tonumber(strH) or 300) + 24, 300))
        end
        if whatsNewPopup.scrollFrame and whatsNewPopup.scrollFrame.SetVerticalScroll then
            whatsNewPopup.scrollFrame:SetVerticalScroll(0)
        end

        if whatsNewPopup.UpdateAutoShowLabel then
            whatsNewPopup.UpdateAutoShowLabel(whatsNewPopup.btnAutoShow)
        end
        whatsNewPopup:Show()
    end)

    if not ok then
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r What's New error: %s", tostring(err)))
        end
        return false
    end
    return true
end

-- ----------------------------------------------------------------------------
-- CSV Export Modal (Copyable Multi-Line Dialog)
-- ----------------------------------------------------------------------------
function ForeverAlts:ShowExportPopup()
    if not exportPopup then
        local ep = CreateFrame("Frame", "ForeverAltsExportPopup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        ep:Hide()
        ep:SetSize(640, 440)
        ep:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        ep:SetFrameStrata("FULLSCREEN_DIALOG")
        ep:EnableMouse(true)
        tinsert(UISpecialFrames, "ForeverAltsExportPopup")

        ep:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        local t = self:GetTheme()
        ep:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
        ep:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

        local title = ep:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(title, 14, "OUTLINE")
        title:SetPoint("TOPLEFT", ep, "TOPLEFT", 16, -14)
        title:SetText("FOREVERALTS :: CSV EXPORT (PRESS CTRL+C TO COPY)")
        ep.title = title

        local scrollFrame = CreateFrame("ScrollFrame", "ForeverAltsExportScrollFrame", ep, "UIPanelScrollFrameTemplate")
        scrollFrame:SetPoint("TOPLEFT", ep, "TOPLEFT", 16, -42)
        scrollFrame:SetPoint("BOTTOMRIGHT", ep, "BOTTOMRIGHT", -36, 45)

        local editBox = CreateFrame("EditBox", "ForeverAltsExportEditBox", scrollFrame)
        self:SetWidgetFont(editBox, 12)
        editBox:SetWidth(580)
        editBox:SetMultiLine(true)
        editBox:SetAutoFocus(false)
        editBox:EnableMouse(true)
        editBox:SetScript("OnEscapePressed", function() ep:Hide() end)
        scrollFrame:SetScrollChild(editBox)
        ep.editBox = editBox

        local btnSelectAll = CreateRetroButton(ep, "[ SELECT ALL ]", 110, 20, function()
            if ep.editBox then
                ep.editBox:SetFocus()
                ep.editBox:HighlightText()
            end
        end)
        btnSelectAll:SetPoint("BOTTOMLEFT", ep, "BOTTOMLEFT", 16, 14)

        local btnClose = CreateRetroButton(ep, "[ CLOSE ]", 80, 20, function()
            ep:Hide()
        end)
        btnClose:SetPoint("BOTTOMRIGHT", ep, "BOTTOMRIGHT", -16, 14)

        exportPopup = ep
    end

    local t = self:GetTheme()
    exportPopup:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    exportPopup:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    if exportPopup.title then
        exportPopup.title:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
    end
    if exportPopup.editBox then
        exportPopup.editBox:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        local csv = self:GenerateExportCSV()
        exportPopup.editBox:SetText(csv or "")
    end

    exportPopup:Show()
    if exportPopup.editBox then
        exportPopup.editBox:SetFocus()
        exportPopup.editBox:HighlightText()
    end
end

-- ----------------------------------------------------------------------------
-- Interactive Settings & Preferences Modal Dialog
-- ----------------------------------------------------------------------------

local function CreateChatDropdown(sd)
    local dd = CreateFrame("Frame", "ForeverAltsChatDropdown", sd, BackdropTemplateMixin and "BackdropTemplate" or nil)
    dd:Hide()
    dd:SetFrameStrata("TOOLTIP")
    dd:EnableMouse(true)
    tinsert(UISpecialFrames, "ForeverAltsChatDropdown")
    dd:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    dd.buttons = {}
    sd.chatDropdown = dd
    return dd
end

function ForeverAlts:ToggleChatSourceDropdown()
    local sd = settingsDialog
    if not sd then return end
    local dd = sd.chatDropdown or CreateChatDropdown(sd)
    if dd:IsShown() then
        dd:Hide()
        return
    end

    local t = self:GetTheme()
    if dd.SetBackdropColor then
        dd:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    end
    if dd.SetBackdropBorderColor then
        dd:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    end

    local profiles = self:GetChatProfilesList()
    dd:ClearAllPoints()
    dd:SetPoint("TOPLEFT", sd.btnChatSource, "BOTTOMLEFT", 0, -2)
    dd:SetWidth(260)

    for _, b in ipairs(dd.buttons) do b:Hide() end

    if #profiles == 0 then
        local btn = dd.buttons[1]
        if not btn then
            btn = CreateRetroButton(dd, "No saved chat snapshots", 252, 22, nil, 10)
            table.insert(dd.buttons, btn)
        end
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -4)
        btn.label:SetText("(No chat snapshots saved yet)")
        btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
        btn:SetScript("OnClick", function() dd:Hide() end)
        btn:Show()
        dd:SetHeight(30)
    else
        local itemH = 22
        local spacing = 2
        local totalH = 8 + (#profiles * (itemH + spacing))
        dd:SetHeight(totalH)

        for i, p in ipairs(profiles) do
            local btn = dd.buttons[i]
            if not btn then
                btn = CreateRetroButton(dd, "", 252, itemH, nil, 10)
                table.insert(dd.buttons, btn)
            end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -4 - ((i - 1) * (itemH + spacing)))

            local isSelected = (sd.selectedChatSource == p.key)
            local tag = p.isCurrent and " (Current)" or ""
            local labelTxt = string.format("%s%s (%d tabs)%s", isSelected and "● " or "  ", p.name, p.numWindows, tag)
            btn.label:SetText(labelTxt)
            btn.label:SetJustifyH("LEFT")
            btn.label:ClearAllPoints()
            btn.label:SetPoint("LEFT", btn, "LEFT", 8, 0)

            local classColor = (ForeverAlts.FALLBACK_CLASS_COLORS and ForeverAlts.FALLBACK_CLASS_COLORS[p.class]) or t.primary
            if isSelected then
                btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
                if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            else
                btn.label:SetTextColor(classColor.r or t.primary[1], classColor.g or t.primary[2], classColor.b or t.primary[3])
                if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.3) end
            end

            btn:SetScript("OnClick", function()
                sd.selectedChatSource = p.key
                sd.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) ▼", p.name, p.numWindows))
                if sd.chatStatus then
                    sd.chatStatus:SetText(string.format("Selected source: |cffffd700%s|r (%d windows). Click [ Copy Chat Layout ] to apply.", p.name, p.numWindows))
                end
                dd:Hide()
                if ForeverAlts.UpdateSettingsDialog then ForeverAlts:UpdateSettingsDialog() end
                if PlayRetroSound then PlayRetroSound() end
            end)
            btn:Show()
        end
    end

    dd:Show()
end

function ForeverAlts:GetSettingsDialog()
    return settingsDialog
end

function ForeverAlts:CreateSettingsPanel()
    if settingsDialog then return settingsDialog end

    local parent = mainFrame or UIParent
    local sd = CreateFrame("Frame", "ForeverAltsSettingsDialog", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sd:Hide()
    sd:SetSize(680, 620)
    sd:EnableMouse(true)
    sd:SetScript("OnHide", function(self)
        if self.chatDropdown then
            self.chatDropdown:Hide()
        end
    end)

    sd:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })

    -- Title & Subtitle
    local title = sd:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(title, 15, "OUTLINE")
    title:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -16)
    title:SetText("FOREVERALTS :: SETTINGS & PREFERENCES")
    sd.title = title

    local sub = sd:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(sub, 12, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Configure visual themes, typography size, UI scale, and addon automations.")
    sd.sub = sub

    local topClose = CreateRetroButton(sd, "[X]", 32, 20, function()
        ForeverAlts:SwitchTab(1)
    end)
    topClose:SetPoint("TOPRIGHT", sd, "TOPRIGHT", -16, -16)
    topClose:Hide()
    sd.topClose = topClose

        -- Section 1: Themes
        local secTheme = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secTheme, 13, "OUTLINE")
        secTheme:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -68)
        secTheme:SetText("[ COLOR THEMES ]")
        sd.secTheme = secTheme

        local themes = {
            { key = "DEFAULT", name = "Default" },
            { key = "BLIZZARD", name = "Blizzard Gold" },
            { key = "AMBER", name = "VT220 Amber" },
            { key = "GREEN", name = "Phosphor CRT" },
            { key = "CYAN", name = "Cyberdeck Cyan" },
            { key = "MONO", name = "Monochrome" },
            { key = "COLORBLIND", name = "Phosphor Safe" },
            { key = "SYNTHWAVE", name = "Synthwave CRT" },
            { key = "DRACULA", name = "Dracula Terminal" },
        }
        sd.themeButtons = {}
        for i, info in ipairs(themes) do
            local col = (i - 1) % 3
            local row = math.floor((i - 1) / 3)
            local btn = CreateRetroButton(sd, info.name, 206, 22, function()
                ForeverAltsDB.settings = ForeverAltsDB.settings or {}
                ForeverAltsDB.settings.theme = info.key
                ForeverAltsDB.settings.themeExplicit = true
                ForeverAlts:ApplyTheme()
                ForeverAlts:Render()
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + (col * 217), -90 - (row * 26))
            btn.themeKey = info.key
            btn.themeName = info.name
            table.insert(sd.themeButtons, btn)
        end

        -- Section 2: Interface Font Size
        local secFont = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secFont, 13, "OUTLINE")
        secFont:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -174)
        secFont:SetText("[ INTERFACE FONT SIZE ]")
        sd.secFont = secFont

        local fontSizes = { 12, 14, 16, 18, 20, 22, 24 }
        sd.fontButtons = {}
        for i, sz in ipairs(fontSizes) do
            local label = (sz == 18) and string.format("%dpx*", sz) or string.format("%dpx", sz)
            local btn = CreateRetroButton(sd, label, 85, 22, function()
                ForeverAlts:SetFontSize(sz)
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + ((i - 1) * 92), -196)
            btn.fontSize = sz
            table.insert(sd.fontButtons, btn)
        end

        -- Section 3: Display Scale
        local secScale = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secScale, 13, "OUTLINE")
        secScale:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -228)
        secScale:SetText("[ DISPLAY & PANEL SCALE ]")
        sd.secScale = secScale

        local scaleList = { 0.8, 0.9, 1.0, 1.15, 1.3, 1.45 }
        sd.scaleButtons = {}
        for i, sc in ipairs(scaleList) do
            local pct = math.floor(sc * 100 + 0.5)
            local label = (math.abs(sc - 1.0) < 0.05) and string.format("%d%%*", pct) or string.format("%d%%", pct)
            local btn = CreateRetroButton(sd, label, 100, 22, function()
                ForeverAlts:SetScale(sc)
                ForeverAlts:Render()
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + ((i - 1) * 108), -250)
            btn.scaleVal = sc
            table.insert(sd.scaleButtons, btn)
        end

        -- Section 4: Interface & Automation Toggles
        local secToggles = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secToggles, 13, "OUTLINE")
        secToggles:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -282)
        secToggles:SetText("[ INTERFACE & AUTOMATION ]")
        sd.secToggles = secToggles

        -- Col 1 toggles (x = 20, width = 310)
        local btnAudio = CreateRetroButton(sd, "Audio SFX: ENABLED", 310, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.soundDisabled = not ForeverAltsDB.settings.soundDisabled
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnAudio:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -306)
        sd.btnAudio = btnAudio

        local btnSort = CreateRetroButton(sd, "Bag Sort Button: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false)
            ForeverAlts:ToggleBagSortButton(not cur, true)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnSort:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -336)
        sd.btnSort = btnSort

        local btnTip = CreateRetroButton(sd, "Alt Count Tooltips: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showAltCountTooltips == false)
            ForeverAlts:ToggleAltCountTooltips(not cur, true)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnTip:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -366)
        sd.btnTip = btnTip

        -- Col 2 toggles (x = 345, width = 310)
        local btnMail = CreateRetroButton(sd, "Mail Auto-Fill: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
            ForeverAlts:ToggleMailAutoFillButton(not cur)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnMail:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -306)
        sd.btnMail = btnMail

        local btnCons = CreateRetroButton(sd, "Route Consumables: DISABLED", 310, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.autoMailConsumables = not ForeverAltsDB.settings.autoMailConsumables
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnCons:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -336)
        sd.btnCons = btnCons

        local btnAutoSend = CreateRetroButton(sd, "Auto-Fill On Mail Open: ENABLED", 310, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.autoFillMailOnSend = (ForeverAltsDB.settings.autoFillMailOnSend == false)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnAutoSend:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -366)
        sd.btnAutoSend = btnAutoSend

        local btnGroupFaction = CreateRetroButton(sd, "Group By Faction: DISABLED", 310, 26, function()
            ForeverAlts:ToggleGroupByFaction()
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnGroupFaction:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -396)
        sd.btnGroupFaction = btnGroupFaction

        local btnSkipMaxed = CreateRetroButton(sd, "Overflow Maxed (300) to Bank: ENABLED", 310, 26, function()
            ForeverAlts:ToggleSkipMaxedCrafters()
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnSkipMaxed:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -396)
        sd.btnSkipMaxed = btnSkipMaxed

        -- Section 5: Chat Layout Cloner
        local secChat = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secChat, 13, "OUTLINE")
        secChat:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -436)
        secChat:SetText("[ CHAT LAYOUT CLONER ]")
        sd.secChat = secChat

        local chatDesc = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(chatDesc, 11, "")
        chatDesc:SetPoint("TOPLEFT", secChat, "BOTTOMLEFT", 0, -4)
        chatDesc:SetText("Clone chat windows, tabs, font sizes, message groups, channels, and positions from an alt to this character.")
        sd.chatDesc = chatDesc

        local btnChatSource = CreateRetroButton(sd, "Source: [Select Alt] ▼", 260, 26, function()
            ForeverAlts:ToggleChatSourceDropdown()
        end, 11)
        btnChatSource:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -476)
        sd.btnChatSource = btnChatSource

        local btnChatCopy = CreateRetroButton(sd, "[ Copy Chat Layout ]", 160, 26, function()
            if not sd.selectedChatSource then
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cffff4444Please select a source alt from the dropdown first.|r")
                end
                return
            end
            local ok, msg = ForeverAlts:CopyChatSettings(sd.selectedChatSource)
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
        end, 11)
        btnChatCopy:SetPoint("LEFT", btnChatSource, "RIGHT", 10, 0)
        sd.btnChatCopy = btnChatCopy

        local btnChatSave = CreateRetroButton(sd, "[ Save Current ]", 140, 26, function()
            local ok, count = ForeverAlts:CaptureChatSettings()
            if ok then
                local msg = string.format("Snapshot saved (%d chat windows captured).", count)
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cff00ff66" .. msg .. "|r")
                end
                ForeverAlts:Print("|cff00ff66" .. msg .. "|r")
                ForeverAlts:UpdateSettingsDialog()
            else
                local msg = tostring(count or "Failed to capture chat.")
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cffff4444" .. msg .. "|r")
                end
                ForeverAlts:Print("|cffff4444" .. msg .. "|r")
            end
        end, 11)
        btnChatSave:SetPoint("LEFT", btnChatCopy, "RIGHT", 10, 0)
        sd.btnChatSave = btnChatSave

        local btnChatAutoSync = CreateRetroButton(sd, "Auto-Sync All Alts on Login: OFF", 370, 26, function()
            local enabled, masterKey = ForeverAlts:GetChatAutoSyncConfig()
            local selected = sd.selectedChatSource
            local ok, msg
            if enabled and (not selected or masterKey == selected) then
                ok, msg = ForeverAlts:SetChatAutoSync(false)
            else
                if not selected or selected == "" then
                    if sd.chatStatus then
                        sd.chatStatus:SetText("|cffff4444Please select a source alt from the dropdown first.|r")
                    end
                    return
                end
                ok, msg = ForeverAlts:SetChatAutoSync(true, selected)
            end
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnChatAutoSync:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -508)
        sd.btnChatAutoSync = btnChatAutoSync

        local btnChatSyncReset = CreateRetroButton(sd, "[ Re-Sync All Alts ]", 200, 26, function()
            local ok, msg = ForeverAlts:ForceResyncAllAltsChat(sd.selectedChatSource)
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnChatSyncReset:SetPoint("LEFT", btnChatAutoSync, "RIGHT", 10, 0)
        sd.btnChatSyncReset = btnChatSyncReset

        local chatStatus = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(chatStatus, 11, "")
        chatStatus:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -540)
        chatStatus:SetText("Select a source alt above and click [ Copy Chat Layout ] or enable Auto-Sync.")
        sd.chatStatus = chatStatus

        -- Tip Note
        local tip = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(tip, 11, "")
        tip:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -558)
        tip:SetText("Tip: Commands /falts copychat <alt>, /falts syncchat <alt|now|off>, /falts theme <name> also work.")
        sd.tip = tip

        -- Bottom utility buttons
        local btnCenter = CreateRetroButton(sd, "[ Center Window ]", 150, 26, function()
            if mainFrame then
                mainFrame:ClearAllPoints()
                mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
                if ForeverAltsDB and ForeverAltsDB.settings then
                    ForeverAltsDB.settings.windowPos = nil
                end
                ForeverAlts:Print("Main window centered on screen.")
            end
        end, 11)
        btnCenter:SetPoint("BOTTOMLEFT", sd, "BOTTOMLEFT", 20, 14)
        sd.btnCenter = btnCenter

        local btnReset = CreateRetroButton(sd, "[ Reset Defaults ]", 140, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.theme = "DEFAULT"
            ForeverAltsDB.settings.themeExplicit = true
            ForeverAlts:SetScale(1.0)
            ForeverAlts:SetFontSize(18)
            ForeverAlts:ApplyTheme()
            ForeverAlts:Render()
            ForeverAlts:UpdateSettingsDialog()
            ForeverAlts:Print("Visual settings reset to defaults.")
        end, 11)
        btnReset:SetPoint("LEFT", btnCenter, "RIGHT", 12, 0)
        sd.btnReset = btnReset

        local btnClose = CreateRetroButton(sd, "[ Close ]", 90, 26, function()
            ForeverAlts:SwitchTab(1)
        end, 11)
        btnClose:SetPoint("LEFT", btnReset, "RIGHT", 12, 0)
        sd.btnClose = btnClose

        settingsDialog = sd
        return settingsDialog
end

function ForeverAlts:ShowSettingsDialog()
    if not mainFrame then
        self:Toggle(true)
    elseif not mainFrame:IsShown() then
        mainFrame:Show()
    end
    self:SwitchTab(8)
    local sd = self:GetSettingsDialog() or self:CreateSettingsPanel()
    if sd and sd.Show then
        sd:Show()
    end
end

function ForeverAlts:UpdateSettingsDialog()
    if not settingsDialog then return end
    local t = self:GetTheme()

    if settingsDialog.SetBackdropColor then
        settingsDialog:SetBackdropColor(0, 0, 0, 0)
        settingsDialog:SetBackdropBorderColor(0, 0, 0, 0)
    end
    if settingsDialog.topClose then
        settingsDialog.topClose:Hide()
    end

    if settingsDialog.title then settingsDialog.title:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3]) end
    if settingsDialog.sub then settingsDialog.sub:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end
    if settingsDialog.secTheme then settingsDialog.secTheme:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.secFont then settingsDialog.secFont:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.secScale then settingsDialog.secScale:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.secToggles then settingsDialog.secToggles:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.tip then settingsDialog.tip:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end

    -- Theme buttons
    local curTheme = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "DEFAULT"
    for _, btn in ipairs(settingsDialog.themeButtons or {}) do
        local isSel = (btn.themeKey == curTheme)
        btn.isSelected = isSel
        btn.label:SetText(string.format("%s %s", isSel and "[●]" or "[ ]", btn.themeName or ""))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    -- Font size buttons
    local curFont = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or 18
    for _, btn in ipairs(settingsDialog.fontButtons or {}) do
        local isSel = (btn.fontSize == curFont)
        btn.isSelected = isSel
        local base = (btn.fontSize == 18) and string.format("%dpx*", btn.fontSize) or string.format("%dpx", btn.fontSize)
        btn.label:SetText(string.format("%s %s", isSel and "[●]" or "[ ]", base))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    -- Scale buttons
    local curScale = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
    for _, btn in ipairs(settingsDialog.scaleButtons or {}) do
        local isSel = (math.abs(btn.scaleVal - curScale) < 0.05)
        btn.isSelected = isSel
        local pct = math.floor(btn.scaleVal * 100 + 0.5)
        local base = (math.abs(btn.scaleVal - 1.0) < 0.05) and string.format("%d%%*", pct) or string.format("%d%%", pct)
        btn.label:SetText(string.format("%s %s", isSel and "[●]" or "[ ]", base))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    -- Toggles
    local sfxOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.soundDisabled)
    if settingsDialog.btnAudio then
        settingsDialog.btnAudio.label:SetText(string.format("Audio SFX: %s", sfxOn and "|cff00ff66ENABLED|r" or "|cffff4444MUTED|r"))
    end

    local sortOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false)
    if settingsDialog.btnSort then
        local labelText
        if sortOn then
            labelText = "Bag Sort Button: |cff00ff66ENABLED|r"
        else
            local detected = ForeverAlts.detectedBagAddon or (ForeverAlts.DetectThirdPartyBagAddon and ForeverAlts:DetectThirdPartyBagAddon())
            if detected then
                labelText = string.format("Bag Sort Button: |cffff4444DISABLED|r |cff888888(%s)|r", detected)
            else
                labelText = "Bag Sort Button: |cffff4444DISABLED|r"
            end
        end
        settingsDialog.btnSort.label:SetText(labelText)
    end

    local tipOn = not (ForeverAltsDB and ForeverAltsDB.settings and (ForeverAltsDB.settings.showAltCountTooltips == false or ForeverAltsDB.settings.showInventoryTooltips == false))
    if settingsDialog.btnTip then
        local labelText
        if tipOn then
            labelText = "Alt Count Tooltips: |cff00ff66ENABLED|r"
        else
            local detected = ForeverAlts.detectedAltCountAddon or (ForeverAlts.DetectAltCountTooltipAddon and ForeverAlts:DetectAltCountTooltipAddon())
            if detected then
                labelText = string.format("Alt Count Tooltips: |cffff4444DISABLED|r |cff888888(%s)|r", detected)
            else
                labelText = "Alt Count Tooltips: |cffff4444DISABLED|r"
            end
        end
        settingsDialog.btnTip.label:SetText(labelText)
    end

    local mailOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
    if settingsDialog.btnMail then
        settingsDialog.btnMail.label:SetText(string.format("Mail Auto-Fill: %s", mailOn and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"))
    end

    local consOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoMailConsumables == true)
    if settingsDialog.btnCons then
        settingsDialog.btnCons.label:SetText(string.format("Route Consumables: %s", consOn and "|cff00ff66ON (Active)|r" or "|cffffb033OFF (Protected)|r"))
    end

    local autoSendOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoFillMailOnSend == false)
    if settingsDialog.btnAutoSend and settingsDialog.btnAutoSend.label then
        settingsDialog.btnAutoSend.label:SetText(string.format("Auto-Fill On Mail Open: %s", autoSendOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    local groupFactionOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.groupByFaction == true)
    if settingsDialog.btnGroupFaction and settingsDialog.btnGroupFaction.label then
        settingsDialog.btnGroupFaction.label:SetText(string.format("Group By Faction: %s", groupFactionOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    local skipMaxedOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)
    if settingsDialog.btnSkipMaxed and settingsDialog.btnSkipMaxed.label then
        settingsDialog.btnSkipMaxed.label:SetText(string.format("Overflow Maxed (300) to Bank: %s", skipMaxedOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    -- Section 5: Chat Layout Cloner Controls
    if settingsDialog.secChat then settingsDialog.secChat:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.chatDesc then settingsDialog.chatDesc:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end
    if settingsDialog.chatStatus then
        local curStatus = settingsDialog.chatStatus:GetText() or ""
        if not curStatus:find("|c") then
            settingsDialog.chatStatus:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
        end
    end

    local profiles = self:GetChatProfilesList()
    local autoSyncOn, masterKey = self:GetChatAutoSyncConfig()
    if not settingsDialog.selectedChatSource and #profiles > 0 then
        local preferred = nil
        if autoSyncOn and masterKey then
            for _, p in ipairs(profiles) do
                if p.key == masterKey then
                    preferred = p.key
                    break
                end
            end
        end
        settingsDialog.selectedChatSource = preferred or profiles[1].key
    end

    local selProfile = nil
    local masterDisplay = masterKey
    for _, p in ipairs(profiles) do
        if p.key == settingsDialog.selectedChatSource then
            selProfile = p
        end
        if masterKey and p.key == masterKey then
            masterDisplay = p.name
        end
    end

    if settingsDialog.btnChatSource then
        if selProfile then
            settingsDialog.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) ▼", selProfile.name, selProfile.numWindows))
        elseif #profiles > 0 then
            settingsDialog.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) ▼", profiles[1].name, profiles[1].numWindows))
            settingsDialog.selectedChatSource = profiles[1].key
            selProfile = profiles[1]
        else
            settingsDialog.btnChatSource.label:SetText("Source: [No Alts Saved] ▼")
        end

        settingsDialog.btnChatSource.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
        if settingsDialog.btnChatSource.SetBackdropBorderColor then
            settingsDialog.btnChatSource:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.8)
        end
    end

    if settingsDialog.btnChatCopy then
        settingsDialog.btnChatCopy.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
        if settingsDialog.btnChatCopy.SetBackdropBorderColor then
            settingsDialog.btnChatCopy:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.8)
        end
    end

    if settingsDialog.btnChatSave then
        settingsDialog.btnChatSave.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        if settingsDialog.btnChatSave.SetBackdropBorderColor then
            settingsDialog.btnChatSave:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
        end
    end

    if settingsDialog.btnChatAutoSync then
        if autoSyncOn and masterKey then
            if settingsDialog.selectedChatSource and settingsDialog.selectedChatSource ~= masterKey then
                local selName = (selProfile and selProfile.name) or settingsDialog.selectedChatSource
                settingsDialog.btnChatAutoSync.label:SetText("Switch Auto-Sync to: " .. selName)
            else
                settingsDialog.btnChatAutoSync.label:SetText("Auto-Sync All Alts: ON (" .. tostring(masterDisplay) .. ")")
            end
            settingsDialog.btnChatAutoSync.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if settingsDialog.btnChatAutoSync.SetBackdropBorderColor then
                settingsDialog.btnChatAutoSync:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.9)
            end
        else
            settingsDialog.btnChatAutoSync.label:SetText("Auto-Sync All Alts on Login: OFF")
            settingsDialog.btnChatAutoSync.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if settingsDialog.btnChatAutoSync.SetBackdropBorderColor then
                settingsDialog.btnChatAutoSync:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
            end
        end
    end

    if settingsDialog.btnChatSyncReset then
        settingsDialog.btnChatSyncReset.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        if settingsDialog.btnChatSyncReset.SetBackdropBorderColor then
            settingsDialog.btnChatSyncReset:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
        end
    end
end

-- ----------------------------------------------------------------------------
-- Window Toggle & Refresh
-- ----------------------------------------------------------------------------
function ForeverAlts:Toggle(show)
    local ok, err = pcall(function()
        if not mainFrame then
            mainFrame = self:CreateMainFrame()
        end
        if not mainFrame then return end
        if (not rowFrames or #rowFrames == 0) and mainFrame.rowFrames and #mainFrame.rowFrames > 0 then
            rowFrames = mainFrame.rowFrames
        end

        if show == nil then
            if mainFrame:IsShown() then
                mainFrame:Hide()
            else
                self:CollectCurrentCharacter(false, true)
                self:ApplyTheme()
                mainFrame:Show()
                self:Render()
                PlayRetroSound()
            end
        elseif show then
            self:CollectCurrentCharacter(false, true)
            self:ApplyTheme()
            mainFrame:Show()
            self:Render()
            PlayRetroSound()
        else
            mainFrame:Hide()
            PlayRetroSound()
        end
    end)
    if not ok then
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r UI Toggle error: %s", tostring(err)))
        end
    end
end

function ForeverAlts:Refresh()
    local ok, err = pcall(function()
        self:CollectCurrentCharacter(false, true)
        self:ApplyTheme()
        self:Render()
        self:Print("Database refreshed.")
    end)
    if not ok then
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r Refresh error: %s", tostring(err)))
        end
    end
end

-- ----------------------------------------------------------------------------
-- Cross-Character Inventory Tooltip Hooks & Formatter (Feature 6)
-- ----------------------------------------------------------------------------
function ForeverAlts:AddInventoryInfoToTooltip(tooltip, itemID)
    if not tooltip or not itemID then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if not ForeverAltsDB or not ForeverAltsDB.settings or ForeverAltsDB.settings.showInventoryTooltips == false then
        return
    end

    local showCounts = (ForeverAltsDB.settings.showAltCountTooltips ~= false)
    local showMailRoute = (ForeverAltsDB.settings.showMailRouteTooltips ~= false)
    if not showCounts and not showMailRoute then
        return
    end

    -- 1. Anti-recursion / scanner tooltip guards:
    if self._isAddingTooltipInfo then return end
    if tooltip._isScanTip then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local tipName = tooltip.GetName and tooltip:GetName()
    if tipName and (tipName:find("ScanTip") or tipName:find("CLIAlts") or tipName:find("ForeverAlts")) then
        return
    end
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and (tooltip.IsShown and not tooltip:IsShown()) then
        return
    end

    self._isAddingTooltipInfo = true
    pcall(function()
        -- Guard against duplicate additions within the same tooltip rendering pass
        self.processedTooltips = self.processedTooltips or setmetatable({}, { __mode = "k" })
        if self.processedTooltips[tooltip] == itemID or tooltip._clialtsProcessed == itemID then
            return
        end

        -- Check if the tooltip already has CLIAlts lines to prevent stacking
        local numLines = (tooltip.NumLines and tooltip:NumLines()) or 0
        if numLines > 0 and tooltip.GetName then
            if tipName then
                for i = 1, numLines do
                    local line = _G[tipName .. "TextLeft" .. i]
                    local text = line and line:GetText()
                    if text and (text:find("%[CLIAlts%]") or text:find("%[ForeverAlts%]")) then
                        self.processedTooltips[tooltip] = itemID
                        return
                    end
                end
            end
        end

        local didAdd = false

        if showCounts then
            local totalCount, breakdown, _, uncertain = self:GetItemInventorySummary(itemID)
            if totalCount > 0 and breakdown and #breakdown > 0 then
                tooltip:AddDoubleLine("|cff00ff66[ForeverAlts] Alts with Item:|r", string.format("|cffffffffTotal: %d%s|r", totalCount, uncertain and "*" or ""))
                for _, entry in ipairs(breakdown) do
                    local _, _, _, colorHex = self:GetClassColor(entry.classFile)
                    colorHex = colorHex or "ffffff"
                    local nameStr = string.format("|cff%s%s|r", colorHex, entry.name)
                    if entry.isCurrent then
                        nameStr = nameStr .. " |cff888888(you)|r"
                    elseif entry.realm and self.curPlayerRealm and entry.realm ~= self.curPlayerRealm then
                        nameStr = nameStr .. string.format(" |cff888888(%s)|r", entry.realm)
                    end

                    local countDetail
                    if entry.bag > 0 and entry.bank > 0 then
                        countDetail = string.format("%d (Bags: %d, Bank: %d)", entry.total, entry.bag, entry.bank)
                    elseif entry.bag > 0 then
                        countDetail = string.format("%d (Bags)", entry.bag)
                    else
                        countDetail = string.format("%d (Bank)", entry.bank)
                    end

                    if entry.bagUncertain and entry.bankUncertain then
                        countDetail = countDetail .. " [Bags/Bank ?]"
                    elseif entry.bagUncertain then
                        countDetail = countDetail .. " [Bags ?]"
                    elseif entry.bankUncertain then
                        countDetail = countDetail .. " [Bank ?]"
                    end

                    tooltip:AddDoubleLine("  " .. nameStr, string.format("|cffffd700%s|r", countDetail))
                end
                didAdd = true
            end
            if uncertain and totalCount > 0 then
                tooltip:AddDoubleLine("|cffffcc00[ForeverAlts] Counts may be outdated.|r", "|cffffcc00Log in / visit bank to refresh.|r")
                didAdd = true
            end
        end

        if showMailRoute and self.GetMaterialDestination then
            local isIgnored = self.IsItemMailIgnored and self:IsItemMailIgnored(itemID)
            if isIgnored then
                tooltip:AddDoubleLine("|cff57d6e8[Mail Router]|r Status:", "|cffff4444IGNORED (Not Mailed)|r")
                didAdd = true
            else
                local dest = self:GetMaterialDestination(itemID)
                if dest and not dest.isCurrentPlayer and not self:IsCurrentPlayer(dest.destName) and not self:IsCurrentPlayer(dest.destChar) then
                    local _, _, _, cHex = self:GetClassColor(dest.classFile)
                    cHex = cHex or "55e39a"
                    tooltip:AddDoubleLine("|cff57d6e8[Mail Router]|r Send to:", string.format("|cff%s%s|r (|cffffd700%s|r)", cHex, dest.destName, dest.reason))
                    didAdd = true
                end
            end
        end

        if didAdd then
            self.processedTooltips[tooltip] = itemID
            if type(tooltip) == "table" and not tooltip.GetName then
                tooltip._clialtsProcessed = itemID
            end
        end
    end)
    self._isAddingTooltipInfo = false
end

function ForeverAlts:InitTooltipHooks()
    if self.tooltipHooksInitialized then return end
    self.tooltipHooksInitialized = true

    local function ResetTooltipFlag(tooltip)
        if tooltip then
            if self.processedTooltips then
                self.processedTooltips[tooltip] = nil
            end
            if type(tooltip) == "table" and not tooltip.GetName then
                tooltip._clialtsProcessed = nil
            end
        end
    end

    if GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", ResetTooltipFlag)
    end
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipCleared", ResetTooltipFlag)
    end

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if InCombatLockdown and InCombatLockdown() then return end
            if not tooltip or not data then return end
            if tooltip._isScanTip then return end
            if tooltip.IsForbidden and tooltip:IsForbidden() then return end
            local tipName = tooltip.GetName and tooltip:GetName()
            if tipName and (tipName:find("ScanTip") or tipName:find("CLIAlts") or tipName:find("ForeverAlts")) then
                return
            end
            if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and (tooltip.IsShown and not tooltip:IsShown()) then
                return
            end
            local itemID = data.id
            if not itemID and tooltip.GetItem then
                local _, link = tooltip:GetItem()
                if link then itemID = tonumber(link:match("item:(%d+)")) end
            end
            if itemID then
                pcall(function() ForeverAlts:AddInventoryInfoToTooltip(tooltip, itemID) end)
            end
        end)
    else
        local function OnTooltipSetItem(tooltip)
            if InCombatLockdown and InCombatLockdown() then return end
            if not tooltip or not tooltip.GetItem then return end
            if tooltip._isScanTip then return end
            if tooltip.IsForbidden and tooltip:IsForbidden() then return end
            local tipName = tooltip.GetName and tooltip:GetName()
            if tipName and (tipName:find("ScanTip") or tipName:find("CLIAlts") or tipName:find("ForeverAlts")) then
                return
            end
            if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and (tooltip.IsShown and not tooltip:IsShown()) then
                return
            end
            local _, link = tooltip:GetItem()
            if link then
                local itemID = tonumber(link:match("item:(%d+)"))
                if itemID then
                    pcall(function() ForeverAlts:AddInventoryInfoToTooltip(tooltip, itemID) end)
                end
            end
        end

        if GameTooltip and GameTooltip.HookScript then
            pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", OnTooltipSetItem)
        end
        if ItemRefTooltip and ItemRefTooltip.HookScript then
            pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipSetItem", OnTooltipSetItem)
        end
    end
end

-- ----------------------------------------------------------------------------
-- Bag Auto-Sort Button Integration (ContainerFrame1 / Combined Bags)
-- ----------------------------------------------------------------------------
function ForeverAlts:ApplyThemeToBagButton()
    local btn = self.bagSortButton
    if not btn then return end
    local t = self:GetTheme()
    if btn.SetBackdropBorderColor then
        btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.9)
    end
    if btn.label then
        btn.label:SetText(string.format("|cff%s[S]|r", t.highlightHex or "f2c94c"))
    end
end

function ForeverAlts:UpdateBagSortButtonAnchor(testCombinedFrame, testSingleFrame)
    if InCombatLockdown and InCombatLockdown() then return end
    local btn = self.bagSortButton
    if not btn then return end
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false then
        btn:Hide()
        return
    end

    local combinedFrame = testCombinedFrame or rawget(_G, "ContainerFrameCombinedBags") or ContainerFrameCombinedBags
    local singleFrame = testSingleFrame or rawget(_G, "ContainerFrame1") or ContainerFrame1

    local combinedShown = (combinedFrame and ((combinedFrame.IsVisible and combinedFrame:IsVisible()) or (combinedFrame.IsShown and combinedFrame:IsShown())) and true) or false
    local singleShown = (singleFrame and ((singleFrame.IsVisible and singleFrame:IsVisible()) or (singleFrame.IsShown and singleFrame:IsShown())) and true) or false

    local targetParent
    local isCombined

    if combinedShown then
        targetParent = combinedFrame
        isCombined = true
    elseif singleShown then
        targetParent = singleFrame
        isCombined = false
    else
        -- Check CVar setting to pre-anchor to expected frame
        local cvar = (GetCVar and GetCVar("combinedBags")) or (GetCVarBool and GetCVarBool("combinedBags") and "1" or "0")
        if cvar == "1" and combinedFrame then
            targetParent = combinedFrame
            isCombined = true
        else
            targetParent = singleFrame or combinedFrame
            isCombined = (targetParent == combinedFrame)
        end
    end

    if not targetParent then return end

    local closeBtn
    if isCombined and combinedFrame then
        closeBtn = combinedFrame.CloseButton
            or (combinedFrame.TitleContainer and combinedFrame.TitleContainer.CloseButton)
            or rawget(_G, "ContainerFrameCombinedBagsCloseButton")
            or ContainerFrameCombinedBagsCloseButton
    elseif singleFrame then
        closeBtn = singleFrame.CloseButton
            or (singleFrame.TitleContainer and singleFrame.TitleContainer.CloseButton)
            or rawget(_G, "ContainerFrame1CloseButton")
            or ContainerFrame1CloseButton
    end

    btn.anchorTarget = targetParent
    btn:SetParent(targetParent)

    btn:ClearAllPoints()
    if closeBtn then
        btn:SetPoint("RIGHT", closeBtn, "LEFT", -3, 0)
    else
        btn:SetPoint("TOPRIGHT", targetParent, "TOPRIGHT", -28, -6)
    end

    local strata = (targetParent.GetFrameStrata and targetParent:GetFrameStrata()) or "HIGH"
    if btn.SetFrameStrata then btn:SetFrameStrata(strata) end
    local fl = (targetParent.GetFrameLevel and targetParent:GetFrameLevel()) or 10
    if closeBtn and closeBtn.GetFrameLevel then
        fl = math.max(fl, closeBtn:GetFrameLevel() or 10)
    end
    if btn.SetFrameLevel then btn:SetFrameLevel(fl + 10) end

    if combinedShown or singleShown then
        btn:Show()
    else
        btn:Hide()
    end
end

function ForeverAlts:InitBagSortButton()
    if InCombatLockdown and InCombatLockdown() then return nil end
    if self.CheckBagAddonConflict then
        self:CheckBagAddonConflict(true)
    end
    if self.bagSortButton then
        self:UpdateBagSortButtonAnchor()
        return self.bagSortButton
    end
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false then
        return nil
    end

    local combinedFrame = rawget(_G, "ContainerFrameCombinedBags") or ContainerFrameCombinedBags
    local singleFrame = rawget(_G, "ContainerFrame1") or ContainerFrame1
    local defaultParent = combinedFrame or singleFrame or UIParent

    local btn = CreateFrame("Button", "ForeverAltsBagSortBtn", defaultParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(18, 18)
    if btn.SetFrameStrata then btn:SetFrameStrata("HIGH") end

    if btn.SetBackdrop then
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false, tileSize = 0, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if btn.SetBackdropColor then
            btn:SetBackdropColor(0.08, 0.08, 0.08, 0.85)
        end
        if btn.SetBackdropBorderColor then
            btn:SetBackdropBorderColor(0.95, 0.79, 0.30, 0.9)
        end
    end

    local label = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(label, 13, "OUTLINE")
    label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    label:SetText("|cfff2c94c[S]|r")
    btn.label = label

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    btn:SetScript("OnEnter", function(s)
        if GameTooltip then
            GameTooltip:SetOwner(s, "ANCHOR_TOPRIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("|cfff2c94cForeverAlts: Bag Auto-Sort|r")
            GameTooltip:AddLine("|cff55e39aLeft-Click|r: Auto-sort and consolidate bags", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("|cff57d6e8Right-Click|r: Open ForeverAlts Dashboard", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("|cffa9a08cSupports both Combined Bags & Separate Bags|r", 0.7, 0.7, 0.7)
            GameTooltip:AddLine("|cffa9a08c/sortbags or /fa sortbtn to toggle|r", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.2, 0.2, 0.1, 0.95)
        end
    end)

    btn:SetScript("OnLeave", function(s)
        if GameTooltip then GameTooltip:Hide() end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.08, 0.08, 0.08, 0.85)
        end
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            ForeverAlts:Toggle()
        else
            ForeverAlts:SortBags()
        end
    end)

    self.bagSortButton = btn
    self:ApplyThemeToBagButton()

    -- Completely unhooked event watcher: monitors bag visibility without touching Blizzard secure bag functions or container scripts
    if not self.bagSortWatcher then
        local watcher = CreateFrame("Frame", "ForeverAltsBagSortWatcher", UIParent)
        self.bagSortWatcher = watcher
        if watcher.RegisterEvent then
            pcall(watcher.RegisterEvent, watcher, "BAG_UPDATE_DELAYED")
            pcall(watcher.RegisterEvent, watcher, "BAG_CONTAINER_UPDATE")
            pcall(watcher.RegisterEvent, watcher, "PLAYER_REGEN_ENABLED")
            pcall(watcher.RegisterEvent, watcher, "PLAYER_REGEN_DISABLED")
        end
        watcher:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_REGEN_DISABLED" then
                if ForeverAlts.bagSortButton and InCombatLockdown and InCombatLockdown() then
                    ForeverAlts.bagSortButton:Hide()
                end
                return
            end
            if InCombatLockdown and InCombatLockdown() then return end
            ForeverAlts:UpdateBagSortButtonAnchor()
        end)

        local lastShown = false
        local lastTarget = nil
        local elapsedAcc = 0
        watcher:SetScript("OnUpdate", function(_, dt)
            elapsedAcc = elapsedAcc + (dt or 0)
            if elapsedAcc < 0.15 then return end
            elapsedAcc = 0
            if InCombatLockdown and InCombatLockdown() then return end
            local cf = rawget(_G, "ContainerFrameCombinedBags") or ContainerFrameCombinedBags
            local sf = rawget(_G, "ContainerFrame1") or ContainerFrame1
            local cfShown = (cf and ((cf.IsVisible and cf:IsVisible()) or (cf.IsShown and cf:IsShown())) and true) or false
            local sfShown = (sf and ((sf.IsVisible and sf:IsVisible()) or (sf.IsShown and sf:IsShown())) and true) or false
            local isShown = cfShown or sfShown
            local curTarget = cfShown and cf or (sfShown and sf or nil)

            local btnRef = ForeverAlts.bagSortButton
            local needsReanchor = (isShown ~= lastShown)
                               or (curTarget ~= lastTarget)
                               or (isShown and btnRef and (not btnRef:IsShown() or (btnRef.GetParent and btnRef:GetParent() ~= curTarget)))

            if needsReanchor then
                lastShown = isShown
                lastTarget = curTarget
                ForeverAlts:UpdateBagSortButtonAnchor()
            end
        end)
    end

    self:UpdateBagSortButtonAnchor()
    return btn
end

function ForeverAlts:ToggleBagSortButton(enable, isManual)
    if enable == nil then
        if ForeverAltsDB and ForeverAltsDB.settings then
            enable = not ForeverAltsDB.settings.showBagSortButton
        else
            enable = true
        end
    end

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.showBagSortButton = enable
        if isManual ~= false then
            ForeverAltsDB.settings.bagSortManualOverride = true
        end
    end

    if enable then
        if not self.bagSortButton then
            self:InitBagSortButton()
        else
            self:UpdateBagSortButtonAnchor()
        end
    else
        if self.bagSortButton then
            self.bagSortButton:Hide()
        end
    end
    return enable
end

function ForeverAlts:ToggleAltCountTooltips(enable, isManual)
    if enable == nil then
        if ForeverAltsDB and ForeverAltsDB.settings then
            enable = (ForeverAltsDB.settings.showAltCountTooltips == false)
        else
            enable = true
        end
    end

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.showAltCountTooltips = enable
        ForeverAltsDB.settings.showInventoryTooltips = enable
        if isManual ~= false then
            ForeverAltsDB.settings.tooltipCountManualOverride = true
        end
    end
    return enable
end

function ForeverAlts:ToggleMailRouteTooltips(enable)
    if enable == nil then
        if ForeverAltsDB and ForeverAltsDB.settings then
            enable = (ForeverAltsDB.settings.showMailRouteTooltips == false)
        else
            enable = true
        end
    end

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.showMailRouteTooltips = enable
    end
    return enable
end

-- ----------------------------------------------------------------------------
-- Send Mail Auto-Fill Button Integration (SendMailFrame)
-- ----------------------------------------------------------------------------
function ForeverAlts:UpdateMailAutoFillButton()
    local btn = self.mailAutoFillButton
    local t = self:GetTheme()

    local summary = self:GetMailReadySummary()
    local count = summary and summary.totalPackages or 0
    local held = summary and summary.heldPartialStacks or 0

    if btn then
        if count > 0 then
            if btn.label then
                btn.label:SetText(string.format("|cff%s[ AUTO-FILL (%d) ]|r", t.highlightHex or "ffd34e", count))
            end
            if btn.SetBackdropBorderColor then
                btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.9)
            end
        elseif held > 0 then
            if btn.label then
                btn.label:SetText(string.format("|cff%s[ HELD (%d) ]|r", t.mutedHex or "a9a08c", held))
            end
            if btn.SetBackdropBorderColor then
                btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.5)
            end
        else
            if btn.label then
                btn.label:SetText(string.format("|cff%s[ NO ROUTED MAIL ]|r", t.mutedHex or "a9a08c"))
            end
            if btn.SetBackdropBorderColor then
                btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.4)
            end
        end
    end

    local topBtn = self.mailTopUpButton
    if topBtn then
        local enabled = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
        local lowAlts = (enabled and self.GetLowAltTopUpList) and self:GetLowAltTopUpList() or {}
        if enabled and #lowAlts > 0 then
            if topBtn.label then
                topBtn.label:SetText(string.format("|cff55e39a[ TOP UP (%d) ]|r", #lowAlts))
            end
            if topBtn.SetBackdropBorderColor then
                topBtn:SetBackdropBorderColor(0.33, 0.89, 0.60, 0.9)
            end
            topBtn:Show()
        else
            topBtn:Hide()
        end
    end
end

function ForeverAlts:InitMailAutoFillButton()
    if self.mailAutoFillButton then return self.mailAutoFillButton end
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false then
        return nil
    end

    local parent = SendMailFrame
    if not parent then return nil end

    local btn = CreateFrame("Button", "ForeverAltsMailAutoFillBtn", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(115, 20)

    if SendMailNameEditBox then
        btn:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 6, 0)
    else
        btn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -40, -34)
    end
    btn:SetFrameStrata("HIGH")

    if btn.SetBackdrop then
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false, tileSize = 0, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if btn.SetBackdropColor then
            btn:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
        end
        if btn.SetBackdropBorderColor then
            btn:SetBackdropBorderColor(0.95, 0.79, 0.30, 0.9)
        end
    end

    local label = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(label, 12, "OUTLINE")
    label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    label:SetText("|cfff2c94c[ AUTO-FILL ]|r")
    btn.label = label

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    btn:SetScript("OnEnter", function(s)
        if GameTooltip then
            GameTooltip:SetOwner(s, "ANCHOR_TOPRIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("|cfff2c94cForeverAlts: Mail Auto-Fill|r")
            GameTooltip:AddLine("|cff55e39aLeft-Click|r: Fill & attach items (click again to cycle alts)", 0.9, 0.9, 0.9)
            GameTooltip:AddLine("|cff55e39aShift+Left-Click|r: Flush profitable partial stacks now", 0.9, 0.9, 0.9)
            local autoSend = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoFillMailOnSend
            GameTooltip:AddLine(string.format("|cff57d6e8Right-Click|r: Auto-load next on Send (|cffffd700%s|r)", autoSend and "ENABLED" or "DISABLED"), 0.9, 0.9, 0.9)

            local sum = ForeverAlts:GetMailReadySummary()
            if sum and (sum.totalPostageCopper or 0) > 0 then
                GameTooltip:AddLine(string.format("Ready Postage (%d slots): %s",
                    sum.totalAttachments or 0, ForeverAlts:FormatMoney(sum.totalPostageCopper, true)), 0.9, 0.9, 0.9)
            end
            if sum and (sum.heldPartialStacks or 0) > 0 then
                GameTooltip:AddLine(string.format("|cffffb033Held Partial Gathering Stacks:|r %d (wait for full stack)", sum.heldPartialStacks), 0.9, 0.9, 0.9)
            end
            if sum and (sum.skippedUnprofitable or 0) > 0 then
                GameTooltip:AddLine(string.format("|cff55e39aProfit Guard Skipped (<=30c):|r %d (saved %s)",
                    sum.skippedUnprofitable, ForeverAlts:FormatMoney(sum.savedPostageCopper or 0, true)), 0.9, 0.9, 0.9)
            end
            local fsOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.mailFullStacksOnly == true)
            local pgOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.mailProfitGuard == false)
            GameTooltip:AddLine(string.format("|cffa9a08cFull Stacks: %s · Profit Guard: %s|r",
                fsOn and "ON" or "OFF", pgOn and "ON" or "OFF"), 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.2, 0.2, 0.1, 0.95)
        end
    end)

    btn:SetScript("OnLeave", function(s)
        if GameTooltip then GameTooltip:Hide() end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
        end
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if ForeverAltsDB and ForeverAltsDB.settings then
                ForeverAltsDB.settings.autoFillMailOnSend = not ForeverAltsDB.settings.autoFillMailOnSend
                local state = ForeverAltsDB.settings.autoFillMailOnSend and "|cff00ff66ENABLED|r" or "|cffff8800DISABLED|r"
                ForeverAlts:Print(string.format("Auto-load next package on Send: %s.", state))
                ForeverAlts:UpdateMailAutoFillButton()
            end
        else
            local flushPartials = (IsShiftKeyDown and IsShiftKeyDown()) and true or false
            ForeverAlts:FillSendMailNextBatch(nil, false, flushPartials, true)
        end
    end)

    local topBtn = _G["ForeverAltsMailTopUpBtn"] or CreateFrame("Button", "ForeverAltsMailTopUpBtn", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    topBtn:SetSize(115, 20)
    topBtn:ClearAllPoints()
    if SendMailSubjectEditBox then
        topBtn:SetPoint("LEFT", SendMailSubjectEditBox, "RIGHT", 6, 0)
    else
        topBtn:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -4)
    end
    topBtn:SetFrameStrata("HIGH")
    if topBtn.SetBackdrop then
        topBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false, tileSize = 0, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 }
        })
        if topBtn.SetBackdropColor then
            topBtn:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
        end
        if topBtn.SetBackdropBorderColor then
            topBtn:SetBackdropBorderColor(0.33, 0.89, 0.60, 0.9)
        end
    end
    local topLabel = topBtn.label or topBtn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(topLabel, 12, "OUTLINE")
    topLabel:SetPoint("CENTER", topBtn, "CENTER", 0, 0)
    topLabel:SetText("|cff55e39a[ TOP UP ]|r")
    topBtn.label = topLabel
    topBtn:RegisterForClicks("LeftButtonUp")
    topBtn:SetScript("OnEnter", function(s)
        if GameTooltip then
            GameTooltip:SetOwner(s, "ANCHOR_TOPRIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("|cff55e39aForeverAlts: Low-Alt Petty Cash Top-Up|r")
            local floorCopper = tonumber(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.altGoldFloorCopper) or 0
            local triggerPct = ForeverAlts.GetAltGoldTriggerPct and ForeverAlts:GetAltGoldTriggerPct() or 10
            local triggerCopper = ForeverAlts.GetAltGoldTriggerCopper and ForeverAlts:GetAltGoldTriggerCopper(floorCopper) or math.floor(floorCopper * (triggerPct / 100))
            GameTooltip:AddLine(string.format("Left-Click: Top up alts at/below %s (%d%%) back to %s",
                ForeverAlts:FormatMoney(triggerCopper, true), triggerPct, ForeverAlts:FormatMoney(floorCopper, true)), 0.9, 0.9, 0.9)
            local lowAlts = ForeverAlts:GetLowAltTopUpList()
            local shownMax = math.min(#lowAlts, 8)
            for idx = 1, shownMax do
                local a = lowAlts[idx]
                GameTooltip:AddLine(string.format("  * %s (Lvl %d): %s -> +%s",
                    a.name, a.level, ForeverAlts:FormatMoney(a.currentMoney, true), ForeverAlts:FormatMoney(a.deficit, true)), 0.9, 0.9, 0.9)
            end
            GameTooltip:AddLine("|cffa9a08cConfigure via /falts topup <Xg|Xs|pct N|off>|r", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.1, 0.22, 0.14, 0.95)
        end
    end)
    topBtn:SetScript("OnLeave", function(s)
        if GameTooltip then GameTooltip:Hide() end
        if s.SetBackdropColor then
            s:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
        end
    end)
    topBtn:SetScript("OnClick", function()
        ForeverAlts:FillSendMailGoldTopUp()
    end)
    topBtn:Hide()
    self.mailTopUpButton = topBtn

    if parent and parent.HookScript then
        pcall(parent.HookScript, parent, "OnShow", function()
            if ForeverAlts.UpdateMailAutoFillButton then
                ForeverAlts:UpdateMailAutoFillButton()
            end
        end)
    end

    self.mailAutoFillButton = btn
    self:UpdateMailAutoFillButton()
    return btn
end

function ForeverAlts:ToggleMailAutoFillButton(enable)
    if enable == nil then
        if ForeverAltsDB and ForeverAltsDB.settings then
            enable = not ForeverAltsDB.settings.showMailAutoFillButton
        else
            enable = true
        end
    end

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.showMailAutoFillButton = enable
    end

    if enable then
        if not self.mailAutoFillButton then
            self:InitMailAutoFillButton()
        end
        if self.mailAutoFillButton then
            self.mailAutoFillButton:Show()
            self:UpdateMailAutoFillButton()
        end
    else
        if self.mailAutoFillButton then
            self.mailAutoFillButton:Hide()
        end
        if self.mailTopUpButton then
            self.mailTopUpButton:Hide()
        end
    end
    return enable
end

-- ----------------------------------------------------------------------------
-- Tab 10: Bags & Bank Overview Panel
-- ----------------------------------------------------------------------------
local function GetBagSlotTierStyle(self, slot)
    local panelR, panelG, panelB = self:Hex("panel")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local warnR, warnG, warnB = self:Hex("warn")
    local readyR, readyG, readyB = self:Hex("ready")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    if not slot or slot.locked then
        return mutedR, mutedG, mutedB, 0.45, panelR, panelG, panelB, 0.45, mutedR, mutedG, mutedB
    end
    if slot.isBase then
        return lineR, lineG, lineB, 0.90, raisedR, raisedG, raisedB, 0.85, textR, textG, textB
    end
    local sz = slot.size or 0
    if sz <= 0 then
        return dangerR, dangerG, dangerB, 0.90, dangerR * 0.18, dangerG * 0.10, dangerB * 0.10, 0.60, dangerR, dangerG, dangerB
    elseif sz <= 8 then
        return warnR, warnG, warnB, 0.95, warnR * 0.20, warnG * 0.16, warnB * 0.08, 0.60, warnR, warnG, warnB
    elseif sz <= 12 then
        return 0.35, 0.68, 1.00, 0.95, 0.10, 0.20, 0.34, 0.60, 0.48, 0.78, 1.00
    else
        return readyR, readyG, readyB, 0.95, readyR * 0.12, readyG * 0.22, readyB * 0.16, 0.60, readyR, readyG, readyB
    end
end

local function GetBagSlotUpgradeHint(slot, scope)
    if not slot then
        return "Select or hover a slot"
    end
    if slot.locked then
        return "Purchase slot or tab at a Bank NPC"
    end
    if slot.isBase then
        return "Base bank vault (fixed slots)"
    end
    local sz = slot.size or 0
    if sz <= 0 then
        return (scope == "carried") and "Equip a spare bag (10-14 slots)" or "Place a spare bag in this bank slot"
    elseif sz <= 8 then
        return "Upgrade candidate - replace with 10+ slot bag"
    elseif sz <= 12 then
        return "Solid mid-tier capacity"
    end
    return "Well-equipped"
end

function ForeverAlts:UpdateBagsInspector(char, slot, scope)
    if not mainFrame or not mainFrame.bagsPanel or not mainFrame.bagsPanel.inspector then
        return
    end
    local insp = mainFrame.bagsPanel.inspector
    if not char or not slot then
        local panelR, panelG, panelB = self:Hex("panel")
        local lineR, lineG, lineB = self:Hex("line")
        local textR, textG, textB = self:Hex("text")
        local mutedR, mutedG, mutedB = self:Hex("muted")
        if insp.badge then
            if insp.badge.SetBackdropColor then insp.badge:SetBackdropColor(panelR, panelG, panelB, 0.85) end
            if insp.badge.SetBackdropBorderColor then insp.badge:SetBackdropBorderColor(lineR, lineG, lineB, 0.85) end
            if insp.badge.text then
                insp.badge.text:SetText("--")
                insp.badge.text:SetTextColor(mutedR, mutedG, mutedB)
            end
        end
        if insp.title then
            insp.title:SetText("Select or hover any bag or bank slot above to inspect")
            insp.title:SetTextColor(textR, textG, textB)
        end
        if insp.detail then
            insp.detail:SetText("Displays bag name, slot capacity, used/free counts, and upgrade recommendations.")
            insp.detail:SetTextColor(mutedR, mutedG, mutedB)
        end
        if insp.hintText then
            insp.hintText:SetText("Ready")
            insp.hintText:SetTextColor(mutedR, mutedG, mutedB)
        end
        return
    end

    local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slot)
    if insp.badge then
        if insp.badge.SetBackdropColor then insp.badge:SetBackdropColor(fr, fg, fb, fa) end
        if insp.badge.SetBackdropBorderColor then insp.badge:SetBackdropBorderColor(br, bg, bb, ba) end
        if insp.badge.text then
            local badgeStr = slot.locked and "LK" or ((slot.size or 0) <= 0 and "--" or tostring(slot.size))
            insp.badge.text:SetText(badgeStr)
            insp.badge.text:SetTextColor(tr, tg, tb)
        end
    end

    local tag = slot.tag or "?"
    local scopeLabel
    if scope == "carried" then
        if tag == "BP" then
            scopeLabel = "Backpack"
        elseif tag == "R" then
            scopeLabel = "Reagent Bag Slot"
        else
            scopeLabel = "Carried Bag Slot " .. tag
        end
    else
        scopeLabel = slot.isBase and "Base Bank" or ("Bank Slot " .. tag)
    end

    local charLabel = string.format("%s (Lv %d %s)", char.name or char.fullName or "Alt", char.level or 1, char.class or char.className or "")
    local bagName = slot.name or scopeLabel
    if insp.title then
        insp.title:SetText(string.format("%s · %s — %s", charLabel, scopeLabel, bagName))
    end

    if insp.detail then
        if slot.locked then
            insp.detail:SetText("Slot is not purchased yet on this character.")
        elseif (slot.size or 0) <= 0 then
            insp.detail:SetText("0 capacity — this slot currently has no bag equipped.")
        else
            local sz = slot.size or 0
            local used = slot.used or 0
            local free = math.max(0, sz - used)
            insp.detail:SetText(string.format("Capacity: %d slots · Used: %d · Free: %d", sz, used, free))
        end
    end

    if insp.hintText then
        insp.hintText:SetText(GetBagSlotUpgradeHint(slot, scope))
        insp.hintText:SetTextColor(tr, tg, tb)
    end
end

local function CreateSlotBoxButton(self, parent, sizePx)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(sizePx, sizePx)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })

    local numText = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(numText, 12, "OUTLINE", "mono")
    numText:SetPoint("CENTER", btn, "CENTER", 0, 5)
    numText:SetText("--")
    btn.numText = numText

    local tagText = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(tagText, 10, "")
    tagText:SetPoint("CENTER", btn, "CENTER", 0, -10)
    tagText:SetText("")
    btn.tagText = tagText

    btn:SetScript("OnEnter", function(sSelf)
        if not sSelf.charData or not sSelf.slotData then return end
        if sSelf.SetBackdropBorderColor then
            sSelf:SetBackdropBorderColor(1.0, 0.92, 0.55, 1.0)
        end
        ForeverAlts:UpdateBagsInspector(sSelf.charData, sSelf.slotData, sSelf.slotScope)
        if GameTooltip then
            GameTooltip:SetOwner(sSelf, "ANCHOR_TOP")
            local slot = sSelf.slotData
            local title = slot.link or slot.name or "Bag Slot"
            GameTooltip:AddLine(title, 1, 1, 1)
            if slot.locked then
                GameTooltip:AddLine("Locked: purchase at a Bank NPC.", 0.7, 0.7, 0.7)
            elseif (slot.size or 0) <= 0 then
                GameTooltip:AddLine("Empty slot (0 capacity)", 1, 0.35, 0.35)
            else
                local free = math.max(0, (slot.size or 0) - (slot.used or 0))
                GameTooltip:AddDoubleLine("Capacity:", string.format("%d slots", slot.size or 0), 0.8, 0.8, 0.8, 1, 1, 1)
                GameTooltip:AddDoubleLine("Usage:", string.format("%d used · %d free", slot.used or 0, free), 0.8, 0.8, 0.8, 0.33, 0.89, 0.60)
            end
            GameTooltip:AddLine(GetBagSlotUpgradeHint(slot, sSelf.slotScope), 1, 0.82, 0, true)
            GameTooltip:Show()
        end
    end)

    btn:SetScript("OnLeave", function(sSelf)
        if GameTooltip then GameTooltip:Hide() end
        if sSelf.slotData then
            local br, bg, bb, ba = GetBagSlotTierStyle(ForeverAlts, sSelf.slotData)
            if sSelf.isSelectedSlot then
                br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
            end
            if sSelf.SetBackdropBorderColor then
                sSelf:SetBackdropBorderColor(br, bg, bb, ba)
            end
        end
    end)

    btn:SetScript("OnClick", function(sSelf)
        if not sSelf.charData or not sSelf.slotData then return end
        local bp = mainFrame and mainFrame.bagsPanel
        if bp then
            bp.selectedSlotKey = sSelf.slotKey
        end
        ForeverAlts.selectedCharKey = sSelf.charData.fullName or sSelf.charData.name
        PlayRetroSound()
        ForeverAlts:UpdateBagsInspector(sSelf.charData, sSelf.slotData, sSelf.slotScope)
        ForeverAlts:RenderBagsPanel()
    end)

    return btn
end

function ForeverAlts:CreateBagsPanel()
    if not mainFrame then return nil end
    if mainFrame.bagsPanel then return mainFrame.bagsPanel end

    local panelR, panelG, panelB, panelA = self:Hex("panel")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB, lineA = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local brandR, brandG, brandB = self:Hex("brand")
    local readyR, readyG, readyB = self:Hex("ready")
    local warnR, warnG, warnB = self:Hex("warn")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    local bp = CreateFrame("Frame", "ForeverAltsBagsPanel", mainFrame)
    bp:SetSize(1206, 702)
    bp:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPRIGHT", 12, -8)
    bp:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -12, 42)
    bp:Hide()
    mainFrame.bagsPanel = bp

    -- 1. Header & Bank Mode Switcher
    local hdr = CreateFrame("Frame", nil, bp)
    hdr:SetPoint("TOPLEFT", bp, "TOPLEFT", 0, 0)
    hdr:SetPoint("TOPRIGHT", bp, "TOPRIGHT", 0, 0)
    hdr:SetHeight(38)
    bp.headerBar = hdr

    local hdrTitle = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(hdrTitle, 15, "OUTLINE")
    hdrTitle:SetPoint("TOPLEFT", hdr, "TOPLEFT", 2, -2)
    hdrTitle:SetText("BAGS & BANK")
    hdrTitle:SetTextColor(brandR, brandG, brandB)
    bp.hdrTitle = hdrTitle

    local hdrSub = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(hdrSub, 11, "")
    hdrSub:SetPoint("TOPLEFT", hdrTitle, "BOTTOMLEFT", 0, -2)
    hdrSub:SetText("Equipped bag slots and bank storage capacity across all tracked alts.")
    hdrSub:SetTextColor(mutedR, mutedG, mutedB)
    bp.hdrSub = hdrSub

    local modeWrap = CreateFrame("Frame", "ForeverAltsBankModeSwitcher", hdr, BackdropTemplateMixin and "BackdropTemplate" or nil)
    modeWrap:SetSize(296, 26)
    modeWrap:SetPoint("TOPRIGHT", hdr, "TOPRIGHT", 0, -4)
    modeWrap:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if modeWrap.SetBackdropColor then modeWrap:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if modeWrap.SetBackdropBorderColor then modeWrap:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    bp.modeWrap = modeWrap

    local btnModeBags = CreateRetroButton(modeWrap, "Bank Bag Slots", 132, 20, function()
        ForeverAlts:SetBagBankMode("bags")
        PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnModeBags:SetPoint("LEFT", modeWrap, "LEFT", 3, 0)
    bp.btnModeBags = btnModeBags

    local btnModeTabs = CreateRetroButton(modeWrap, "Bank Tabs (98-slot)", 154, 20, function()
        ForeverAlts:SetBagBankMode("tabs")
        PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnModeTabs:SetPoint("LEFT", btnModeBags, "RIGHT", 4, 0)
    bp.btnModeTabs = btnModeTabs

    local modeLabel = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(modeLabel, 11, "")
    modeLabel:SetPoint("RIGHT", modeWrap, "LEFT", -8, 0)
    modeLabel:SetText("Bank Mode:")
    modeLabel:SetTextColor(mutedR, mutedG, mutedB)
    bp.modeLabel = modeLabel

    -- 2. Four Compact KPI Cards
    local kpiWrap = CreateFrame("Frame", nil, bp)
    kpiWrap:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
    kpiWrap:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", 0, -8)
    kpiWrap:SetHeight(64)
    bp.kpiWrap = kpiWrap

    local kpiDefs = {
        { key = "carried", title = "TOTAL CARRIED SLOTS" },
        { key = "bank", title = "TOTAL BANK SLOTS" },
        { key = "empty", title = "EMPTY BAG SLOTS" },
        { key = "smallest", title = "SMALLEST EQUIPPED BAG" },
    }
    bp.kpis = {}
    local prevKpi = nil
    for _, kd in ipairs(kpiDefs) do
        local card = CreateFrame("Frame", nil, kpiWrap, BackdropTemplateMixin and "BackdropTemplate" or nil)
        card:SetSize(294, 62)
        if not prevKpi then
            card:SetPoint("TOPLEFT", kpiWrap, "TOPLEFT", 0, 0)
        else
            card:SetPoint("TOPLEFT", prevKpi, "TOPRIGHT", 10, 0)
        end
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        if card.SetBackdropColor then card:SetBackdropColor(panelR, panelG, panelB, panelA) end
        if card.SetBackdropBorderColor then card:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

        local cTitle = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cTitle, 11, "")
        cTitle:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
        cTitle:SetText(kd.title)
        cTitle:SetTextColor(mutedR, mutedG, mutedB)
        card.title = cTitle

        local cVal = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cVal, 17, "OUTLINE", "mono")
        cVal:SetPoint("TOPLEFT", cTitle, "BOTTOMLEFT", 0, -4)
        cVal:SetText("--")
        cVal:SetTextColor(textR, textG, textB)
        card.val = cVal

        local cSub = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cSub, 11, "")
        cSub:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 7)
        cSub:SetPoint("RIGHT", card, "RIGHT", -10, 0)
        cSub:SetJustifyH("LEFT")
        cSub:SetWordWrap(false)
        cSub:SetText("--")
        cSub:SetTextColor(mutedR, mutedG, mutedB)
        card.sub = cSub

        bp.kpis[kd.key] = card
        prevKpi = card
    end

    kpiWrap:SetScript("OnSizeChanged", function(kSelf)
        local kw = kSelf:GetWidth() or 1200
        local cw = math.floor((kw - 30) / 4)
        if cw < 150 then cw = 150 end
        for _, kd in ipairs(kpiDefs) do
            if bp.kpis[kd.key] then
                bp.kpis[kd.key]:SetWidth(cw)
            end
        end
    end)

    -- 3. Controls Bar: Filter Chips, Tier Legend, Sort Button
    local ctrlBar = CreateFrame("Frame", nil, bp)
    ctrlBar:SetPoint("TOPLEFT", kpiWrap, "BOTTOMLEFT", 0, -8)
    ctrlBar:SetPoint("TOPRIGHT", kpiWrap, "BOTTOMRIGHT", 0, -8)
    ctrlBar:SetHeight(28)
    bp.ctrlBar = ctrlBar

    local bagsChipDefs = {
        { key = "all", label = "All Alts", w = 90 },
        { key = "empty", label = "Empty Slots", w = 104 },
        { key = "small", label = "Small Bags (<10)", w = 132 },
        { key = "unscanned", label = "Bank Unscanned", w = 130 },
    }
    bp.filterChips = {}
    local prevFChip = nil
    for i, fdef in ipairs(bagsChipDefs) do
        local chip = CreateRetroButton(ctrlBar, fdef.label, fdef.w, 22, function()
            ForeverAlts.bagsFilter = fdef.key
            currentPage = 1
            PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end, 11)
        chip.filterKey = fdef.key
        chip.baseLabel = fdef.label
        if not prevFChip then
            chip:SetPoint("LEFT", ctrlBar, "LEFT", 0, 0)
        else
            chip:SetPoint("LEFT", prevFChip, "RIGHT", 6, 0)
        end
        bp.filterChips[i] = chip
        prevFChip = chip
    end

    local btnSort = CreateRetroButton(ctrlBar, "Sort: Smallest Bags", 184, 22, function()
        local cycle = { "smallest", "empty", "capacity", "level", "name" }
        local cur = ForeverAlts.bagsSort or "smallest"
        local nextSort = "smallest"
        for idx, k in ipairs(cycle) do
            if k == cur then
                nextSort = cycle[(idx % #cycle) + 1]
                break
            end
        end
        ForeverAlts.bagsSort = nextSort
        currentPage = 1
        PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnSort:SetPoint("RIGHT", ctrlBar, "RIGHT", 0, 0)
    bp.btnSort = btnSort

    local tierLegend = ctrlBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(tierLegend, 11, "")
    tierLegend:SetPoint("RIGHT", btnSort, "LEFT", -14, 0)
    tierLegend:SetText(string.format(
        "|cff%02x%02x%02x[Empty]|r  |cff%02x%02x%02x[6-8]|r  |cff5aaeff[10-12]|r  |cff%02x%02x%02x[14+]|r",
        math.floor(dangerR * 255), math.floor(dangerG * 255), math.floor(dangerB * 255),
        math.floor(warnR * 255), math.floor(warnG * 255), math.floor(warnB * 255),
        math.floor(readyR * 255), math.floor(readyG * 255), math.floor(readyB * 255)
    ))
    bp.tierLegend = tierLegend

    -- 4. Table Column Headers + Pagination
    local colHdr = CreateFrame("Frame", nil, bp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    colHdr:SetPoint("TOPLEFT", ctrlBar, "BOTTOMLEFT", 0, -8)
    colHdr:SetPoint("TOPRIGHT", ctrlBar, "BOTTOMRIGHT", 0, -8)
    colHdr:SetHeight(24)
    colHdr:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if colHdr.SetBackdropColor then colHdr:SetBackdropColor(raisedR, raisedG, raisedB, 0.75) end
    if colHdr.SetBackdropBorderColor then colHdr:SetBackdropBorderColor(lineR, lineG, lineB, 0.55) end
    bp.colHdr = colHdr

    local colChar = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colChar, 11, "OUTLINE")
    colChar:SetPoint("LEFT", colHdr, "LEFT", 12, 0)
    colChar:SetText("CHARACTER")
    colChar:SetTextColor(brandR, brandG, brandB)

    local colCarried = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colCarried, 11, "OUTLINE")
    colCarried:SetPoint("LEFT", colHdr, "LEFT", 270, 0)
    colCarried:SetText("EQUIPPED BAGS (BP + 4 Bags + Reagent)")
    colCarried:SetTextColor(brandR, brandG, brandB)

    local colBank = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colBank, 11, "OUTLINE")
    colBank:SetPoint("LEFT", colHdr, "LEFT", 570, 0)
    colBank:SetText("BANK STORAGE")
    colBank:SetTextColor(brandR, brandG, brandB)
    bp.colBank = colBank

    local btnPageNext = CreateRetroButton(colHdr, ">", 24, 18, function()
        if currentPage < (bp.totalPages or 1) then
            currentPage = currentPage + 1
            PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end
    end, 11)
    btnPageNext:SetPoint("RIGHT", colHdr, "RIGHT", -6, 0)
    bp.btnPageNext = btnPageNext

    local pageLabel = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pageLabel, 11, "", "mono")
    pageLabel:SetPoint("RIGHT", btnPageNext, "LEFT", -6, 0)
    pageLabel:SetText("1 / 1")
    pageLabel:SetTextColor(mutedR, mutedG, mutedB)
    bp.pageLabel = pageLabel

    local btnPagePrev = CreateRetroButton(colHdr, "<", 24, 18, function()
        if currentPage > 1 then
            currentPage = currentPage - 1
            PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end
    end, 11)
    btnPagePrev:SetPoint("RIGHT", pageLabel, "LEFT", -6, 0)
    bp.btnPagePrev = btnPagePrev

    -- 5. Bottom Slot Inspector Bar (anchored at bottom)
    local insp = CreateFrame("Frame", "ForeverAltsBagsInspector", bp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    insp:SetPoint("BOTTOMLEFT", bp, "BOTTOMLEFT", 0, 0)
    insp:SetPoint("BOTTOMRIGHT", bp, "BOTTOMRIGHT", 0, 0)
    insp:SetHeight(50)
    insp:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if insp.SetBackdropColor then insp:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if insp.SetBackdropBorderColor then insp:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    bp.inspector = insp

    local inspBadge = CreateFrame("Frame", nil, insp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    inspBadge:SetSize(36, 36)
    inspBadge:SetPoint("LEFT", insp, "LEFT", 12, 0)
    inspBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    local inspBadgeText = inspBadge:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspBadgeText, 13, "OUTLINE", "mono")
    inspBadgeText:SetPoint("CENTER", inspBadge, "CENTER", 0, 0)
    inspBadgeText:SetText("--")
    inspBadge.text = inspBadgeText
    insp.badge = inspBadge

    local inspHint = CreateFrame("Frame", nil, insp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    inspHint:SetSize(280, 24)
    inspHint:SetPoint("RIGHT", insp, "RIGHT", -12, 0)
    inspHint:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if inspHint.SetBackdropColor then inspHint:SetBackdropColor(raisedR, raisedG, raisedB, 0.85) end
    if inspHint.SetBackdropBorderColor then inspHint:SetBackdropBorderColor(lineR, lineG, lineB, 0.7) end
    local inspHintText = inspHint:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspHintText, 11, "")
    inspHintText:SetPoint("CENTER", inspHint, "CENTER", 0, 0)
    inspHintText:SetText("Ready")
    insp.hintFrame = inspHint
    insp.hintText = inspHintText

    local inspTitle = insp:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspTitle, 12, "OUTLINE")
    inspTitle:SetPoint("TOPLEFT", inspBadge, "TOPRIGHT", 10, -2)
    inspTitle:SetPoint("RIGHT", inspHint, "LEFT", -10, 0)
    inspTitle:SetJustifyH("LEFT")
    inspTitle:SetWordWrap(false)
    inspTitle:SetText("Select or hover any bag or bank slot above to inspect")
    insp.title = inspTitle

    local inspDetail = insp:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspDetail, 11, "")
    inspDetail:SetPoint("BOTTOMLEFT", inspBadge, "BOTTOMRIGHT", 10, 2)
    inspDetail:SetPoint("RIGHT", inspHint, "LEFT", -10, 0)
    inspDetail:SetJustifyH("LEFT")
    inspDetail:SetWordWrap(false)
    inspDetail:SetText("Displays bag name, slot capacity, used/free counts, and upgrade recommendations.")
    insp.detail = inspDetail

    -- 6. Character Rows Container (8 rows)
    local listContainer = CreateFrame("Frame", "ForeverAltsBagsList", bp)
    listContainer:SetPoint("TOPLEFT", colHdr, "BOTTOMLEFT", 0, -4)
    listContainer:SetPoint("BOTTOMRIGHT", insp, "TOPRIGHT", 0, 6)
    listContainer:EnableMouseWheel(true)
    listContainer:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 and currentPage > 1 then
            currentPage = currentPage - 1
            PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        elseif delta < 0 and currentPage < (bp.totalPages or 1) then
            currentPage = currentPage + 1
            PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end
    end)
    bp.listContainer = listContainer

    local emptyListMsg = listContainer:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(emptyListMsg, 13, "OUTLINE")
    emptyListMsg:SetPoint("CENTER", listContainer, "CENTER", 0, 0)
    emptyListMsg:SetText("No characters match the active filter.")
    emptyListMsg:SetTextColor(mutedR, mutedG, mutedB)
    emptyListMsg:Hide()
    bp.emptyListMsg = emptyListMsg

    local BAGS_ROWS_COUNT = 8
    bp.rows = {}
    for i = 1, BAGS_ROWS_COUNT do
        local row = CreateFrame("Button", "ForeverAltsBagsRow" .. i, listContainer, BackdropTemplateMixin and "BackdropTemplate" or nil)
        row:SetHeight(50)
        row:SetPoint("TOPLEFT", listContainer, "TOPLEFT", 0, -((i - 1) * 54))
        row:SetPoint("RIGHT", listContainer, "RIGHT", 0, 0)
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(rSelf, button)
            if not rSelf.charData then return end
            ForeverAlts.selectedCharKey = rSelf.charData.fullName or rSelf.charData.name
            if button == "RightButton" then
                ForeverAlts:ShowRowContextMenu(rSelf, rSelf.charData)
            else
                PlayRetroSound()
                ForeverAlts:RenderBagsPanel()
            end
        end)

        local classRing = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        classRing:SetSize(32, 32)
        classRing:SetPoint("LEFT", row, "LEFT", 12, 0)
        classRing:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        row.classRing = classRing

        local lvlText = classRing:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(lvlText, 13, "OUTLINE", "mono")
        lvlText:SetPoint("CENTER", classRing, "CENTER", 0, 0)
        lvlText:SetText("1")
        row.lvlText = lvlText

        local nameText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(nameText, 14, "OUTLINE")
        nameText:SetPoint("TOPLEFT", classRing, "TOPRIGHT", 10, -1)
        nameText:SetPoint("RIGHT", row, "LEFT", 262, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        nameText:SetText("")
        row.nameText = nameText

        local subText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(subText, 11, "")
        subText:SetPoint("BOTTOMLEFT", classRing, "BOTTOMRIGHT", 10, 1)
        subText:SetPoint("RIGHT", row, "LEFT", 262, 0)
        subText:SetJustifyH("LEFT")
        subText:SetWordWrap(false)
        subText:SetText("")
        row.subText = subText

        -- 6 Carried bag slot boxes (BP | 1 2 3 4 | R)
        row.carriedSlots = {}
        local xOffsets = { 270, 322, 365, 408, 451, 503 }
        for j = 1, 6 do
            local slotBtn = CreateSlotBoxButton(self, row, 38)
            slotBtn:SetPoint("LEFT", row, "LEFT", xOffsets[j], 0)
            row.carriedSlots[j] = slotBtn
        end

        local sep1 = row:CreateTexture(nil, "ARTWORK")
        sep1:SetTexture("Interface\\Buttons\\WHITE8X8")
        sep1:SetSize(1, 28)
        sep1:SetPoint("LEFT", row, "LEFT", 315, 0)
        sep1:SetVertexColor(lineR, lineG, lineB, 0.7)
        row.sep1 = sep1

        local sep2 = row:CreateTexture(nil, "ARTWORK")
        sep2:SetTexture("Interface\\Buttons\\WHITE8X8")
        sep2:SetSize(1, 28)
        sep2:SetPoint("LEFT", row, "LEFT", 496, 0)
        sep2:SetVertexColor(lineR, lineG, lineB, 0.7)
        row.sep2 = sep2

        local carriedNotice = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(carriedNotice, 11, "")
        carriedNotice:SetPoint("LEFT", row, "LEFT", 270, 0)
        carriedNotice:SetText("Log in on this alt to scan equipped bags")
        carriedNotice:SetTextColor(mutedR, mutedG, mutedB)
        carriedNotice:Hide()
        row.carriedNotice = carriedNotice

        -- 9 Bank storage slot boxes
        row.bankSlots = {}
        for j = 1, 9 do
            local slotBtn = CreateSlotBoxButton(self, row, 38)
            slotBtn:SetPoint("LEFT", row, "LEFT", 570 + ((j - 1) * 44), 0)
            row.bankSlots[j] = slotBtn
        end

        local bankSep = row:CreateTexture(nil, "ARTWORK")
        bankSep:SetTexture("Interface\\Buttons\\WHITE8X8")
        bankSep:SetSize(1, 28)
        bankSep:SetPoint("LEFT", row, "LEFT", 614, 0)
        bankSep:SetVertexColor(lineR, lineG, lineB, 0.7)
        bankSep:Hide()
        row.bankSep = bankSep

        local bankNoticeBtn = CreateFrame("Button", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        bankNoticeBtn:SetSize(310, 32)
        bankNoticeBtn:SetPoint("LEFT", row, "LEFT", 570, 0)
        bankNoticeBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        if bankNoticeBtn.SetBackdropColor then bankNoticeBtn:SetBackdropColor(panelR, panelG, panelB, 0.75) end
        if bankNoticeBtn.SetBackdropBorderColor then bankNoticeBtn:SetBackdropBorderColor(lineR, lineG, lineB, 0.65) end
        local bankNoticeText = bankNoticeBtn:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(bankNoticeText, 11, "")
        bankNoticeText:SetPoint("CENTER", bankNoticeBtn, "CENTER", 0, 0)
        bankNoticeText:SetText("Visit Bank on this alt to scan")
        bankNoticeText:SetTextColor(mutedR, mutedG, mutedB)
        bankNoticeBtn.label = bankNoticeText
        bankNoticeBtn:SetScript("OnClick", function(nSelf)
            if nSelf.targetMode then
                ForeverAlts:SetBagBankMode(nSelf.targetMode)
                PlayRetroSound()
                ForeverAlts:RenderBagsPanel()
            end
        end)
        bankNoticeBtn:Hide()
        row.bankNoticeBtn = bankNoticeBtn

        bp.rows[i] = row
    end

    self:UpdateBagsInspector(nil, nil, nil)
    return bp
end

function ForeverAlts:RenderBagsPanel()
    local bp = (mainFrame and mainFrame.bagsPanel) or self:CreateBagsPanel()
    if not bp then return end

    local bankMode = self:GetBagBankMode()
    local activeFilter = self.bagsFilter or "all"
    local activeSort = self.bagsSort or "smallest"

    local panelR, panelG, panelB, panelA = self:Hex("panel")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB, lineA = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local brandR, brandG, brandB = self:Hex("brand")
    local warnR, warnG, warnB = self:Hex("warn")
    local readyR, readyG, readyB = self:Hex("ready")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    if bp.hdrTitle then bp.hdrTitle:SetTextColor(brandR, brandG, brandB) end
    if bp.hdrSub then bp.hdrSub:SetTextColor(mutedR, mutedG, mutedB) end
    if bp.modeWrap then
        if bp.modeWrap.SetBackdropColor then bp.modeWrap:SetBackdropColor(panelR, panelG, panelB, panelA) end
        if bp.modeWrap.SetBackdropBorderColor then bp.modeWrap:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    end
    if bp.btnModeBags then
        local isBags = (bankMode == "bags")
        if bp.btnModeBags.SetBackdropColor then bp.btnModeBags:SetBackdropColor(isBags and raisedR or panelR, isBags and raisedG or panelG, isBags and raisedB or panelB, isBags and 1.0 or 0.4) end
        if bp.btnModeBags.SetBackdropBorderColor then bp.btnModeBags:SetBackdropBorderColor(isBags and brandR or lineR, isBags and brandG or lineG, isBags and brandB or lineB, isBags and 1.0 or 0.4) end
        if bp.btnModeBags.label then bp.btnModeBags.label:SetTextColor(isBags and brandR or mutedR, isBags and brandG or mutedG, isBags and brandB or mutedB) end
    end
    if bp.btnModeTabs then
        local isTabs = (bankMode == "tabs")
        if bp.btnModeTabs.SetBackdropColor then bp.btnModeTabs:SetBackdropColor(isTabs and raisedR or panelR, isTabs and raisedG or panelG, isTabs and raisedB or panelB, isTabs and 1.0 or 0.4) end
        if bp.btnModeTabs.SetBackdropBorderColor then bp.btnModeTabs:SetBackdropBorderColor(isTabs and brandR or lineR, isTabs and brandG or lineG, isTabs and brandB or lineB, isTabs and 1.0 or 0.4) end
        if bp.btnModeTabs.label then bp.btnModeTabs.label:SetTextColor(isTabs and brandR or mutedR, isTabs and brandG or mutedG, isTabs and brandB or mutedB) end
    end
    if bp.colBank then
        bp.colBank:SetText(bankMode == "bags" and "BANK STORAGE (Base Vault + 6 Bag Slots)" or "BANK STORAGE (Purchased 98-Slot Bank Tabs)")
    end

    -- Gather characters & KPI metrics
    local allChars = self:GetCharactersList("name", true)
    local metrics = self:GetRosterBagMetrics(allChars, bankMode)
    if bp.kpis then
        for _, card in pairs(bp.kpis) do
            if card.SetBackdropColor then card:SetBackdropColor(panelR, panelG, panelB, panelA) end
            if card.SetBackdropBorderColor then card:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
            if card.title then card.title:SetTextColor(mutedR, mutedG, mutedB) end
            if card.sub then card.sub:SetTextColor(mutedR, mutedG, mutedB) end
        end
        if bp.kpis.carried then
            bp.kpis.carried.val:SetText(string.format("%d slots", metrics.totalCarried))
            bp.kpis.carried.val:SetTextColor(textR, textG, textB)
            bp.kpis.carried.sub:SetText(string.format("Across %d alts (avg %d/alt)", metrics.totalAlts, metrics.avgCarried))
        end
        if bp.kpis.bank then
            bp.kpis.bank.val:SetText(string.format("%d slots", metrics.totalBank))
            bp.kpis.bank.val:SetTextColor(textR, textG, textB)
            bp.kpis.bank.sub:SetText(string.format("%d of %d banks scanned", metrics.scannedBanks, metrics.totalAlts))
        end
        if bp.kpis.empty then
            bp.kpis.empty.val:SetText(string.format("%d slots", metrics.emptyBagSlots))
            if metrics.emptyBagSlots > 0 then
                bp.kpis.empty.val:SetTextColor(dangerR, dangerG, dangerB)
            else
                bp.kpis.empty.val:SetTextColor(readyR, readyG, readyB)
            end
            bp.kpis.empty.sub:SetText(string.format("%d alts with open bag slots", metrics.altsMissingBags))
        end
        if bp.kpis.smallest then
            if metrics.smallestBagSize then
                bp.kpis.smallest.val:SetText(string.format("%d-slot", metrics.smallestBagSize))
                if metrics.smallestBagSize <= 8 then
                    bp.kpis.smallest.val:SetTextColor(warnR, warnG, warnB)
                else
                    bp.kpis.smallest.val:SetTextColor(readyR, readyG, readyB)
                end
                bp.kpis.smallest.sub:SetText("First seen on " .. (metrics.smallestBagOwner or "--"))
            else
                bp.kpis.smallest.val:SetText("--")
                bp.kpis.smallest.val:SetTextColor(mutedR, mutedG, mutedB)
                bp.kpis.smallest.sub:SetText("Scan alts to detect bags")
            end
        end
    end

    -- Filter counts & chips styling
    local counts = { all = #allChars, empty = 0, small = 0, unscanned = 0 }
    local summaries = {}
    for _, c in ipairs(allChars) do
        local s = self:GetCharacterBagSummary(c, bankMode)
        summaries[c] = s
        if s.emptyBagSlots > 0 then counts.empty = counts.empty + 1 end
        if s.hasSmallBag then counts.small = counts.small + 1 end
        if not s.bankScanned then counts.unscanned = counts.unscanned + 1 end
    end

    for _, chip in ipairs(bp.filterChips or {}) do
        local cnt = counts[chip.filterKey] or 0
        local lbl = string.format("%s (%d)", chip.baseLabel, cnt)
        chip.label:SetText(lbl)
        local isAct = (chip.filterKey == activeFilter)
        if chip.SetBackdropColor then chip:SetBackdropColor(isAct and raisedR or panelR, isAct and raisedG or panelG, isAct and raisedB or panelB, isAct and 1.0 or 0.75) end
        if chip.SetBackdropBorderColor then chip:SetBackdropBorderColor(isAct and brandR or lineR, isAct and brandG or lineG, isAct and brandB or lineB, isAct and 1.0 or 0.75) end
        chip.label:SetTextColor(isAct and brandR or mutedR, isAct and brandG or mutedG, isAct and brandB or mutedB)
    end

    local sortLabels = {
        smallest = "Sort: Smallest Bags",
        empty = "Sort: Most Empty",
        capacity = "Sort: Capacity",
        level = "Sort: Level",
        name = "Sort: Name",
    }
    if bp.btnSort and bp.btnSort.label then
        bp.btnSort.label:SetText(sortLabels[activeSort] or "Sort: Smallest Bags")
    end

    -- Filter & sort visible character list
    local filtered = {}
    for _, c in ipairs(allChars) do
        local s = summaries[c]
        local keep = true
        if activeFilter == "empty" then
            keep = (s.emptyBagSlots > 0)
        elseif activeFilter == "small" then
            keep = (s.hasSmallBag == true)
        elseif activeFilter == "unscanned" then
            keep = (not s.bankScanned)
        end
        if keep then
            table.insert(filtered, c)
        end
    end

    table.sort(filtered, function(a, b)
        local sa = summaries[a]
        local sb = summaries[b]
        if activeSort == "smallest" then
            local ma = sa.smallestBag or (sa.scanned and 99 or 999)
            local mb = sb.smallestBag or (sb.scanned and 99 or 999)
            if ma ~= mb then return ma < mb end
            if sa.emptyBagSlots ~= sb.emptyBagSlots then return sa.emptyBagSlots > sb.emptyBagSlots end
        elseif activeSort == "empty" then
            if sa.emptyBagSlots ~= sb.emptyBagSlots then return sa.emptyBagSlots > sb.emptyBagSlots end
            local ma = sa.smallestBag or 99
            local mb = sb.smallestBag or 99
            if ma ~= mb then return ma < mb end
        elseif activeSort == "capacity" then
            local ta = sa.carriedTotal + sa.bankTotal
            local tb = sb.carriedTotal + sb.bankTotal
            if ta ~= tb then return ta > tb end
        elseif activeSort == "level" then
            local la = a.level or 0
            local lb = b.level or 0
            if la ~= lb then return la > lb end
        end
        return (a.name or "") < (b.name or "")
    end)

    local rowsPerPage = #(bp.rows or {})
    if rowsPerPage < 1 then rowsPerPage = 8 end
    local tp = math.max(1, math.ceil(#filtered / rowsPerPage))
    bp.totalPages = tp
    totalPages = tp
    if currentPage > tp then currentPage = tp end
    if currentPage < 1 then currentPage = 1 end

    if bp.pageLabel then
        bp.pageLabel:SetText(string.format("%d/%d · %d Alts", currentPage, tp, #filtered))
    end
    if bp.btnPagePrev then
        if tp > 1 then bp.btnPagePrev:Show() else bp.btnPagePrev:Hide() end
        bp.btnPagePrev:SetEnabled(currentPage > 1)
    end
    if bp.btnPageNext then
        if tp > 1 then bp.btnPageNext:Show() else bp.btnPageNext:Hide() end
        bp.btnPageNext:SetEnabled(currentPage < tp)
    end

    if bp.emptyListMsg then
        if #filtered == 0 then bp.emptyListMsg:Show() else bp.emptyListMsg:Hide() end
    end

    for rowIdx, row in ipairs(bp.rows or {}) do
        local char = filtered[(currentPage - 1) * rowsPerPage + rowIdx]
        if char then
            local s = summaries[char]
            local isSelected = (ForeverAlts.selectedCharKey and (char.fullName == ForeverAlts.selectedCharKey or char.name == ForeverAlts.selectedCharKey))
            if isSelected then
                if row.SetBackdropColor then row:SetBackdropColor(raisedR, raisedG, raisedB, 0.95) end
                if row.SetBackdropBorderColor then row:SetBackdropBorderColor(brandR, brandG, brandB, 1.0) end
            else
                local bgR = (rowIdx % 2 == 0) and raisedR or panelR
                local bgG = (rowIdx % 2 == 0) and raisedG or panelG
                local bgB = (rowIdx % 2 == 0) and raisedB or panelB
                if row.SetBackdropColor then row:SetBackdropColor(bgR, bgG, bgB, 0.65) end
                if row.SetBackdropBorderColor then row:SetBackdropBorderColor(lineR, lineG, lineB, 0.40) end
            end

            row.charData = char
            local classFile = char.classFile or "WARRIOR"
            local cr, cg, cb = self:GetClassColor(classFile)
            if row.classRing then
                if row.classRing.SetBackdropBorderColor then row.classRing:SetBackdropBorderColor(cr, cg, cb, 0.95) end
                if row.classRing.SetBackdropColor then row.classRing:SetBackdropColor(cr * 0.15, cg * 0.15, cb * 0.15, 0.70) end
            end
            if row.lvlText then
                row.lvlText:SetText(tostring(char.level or 1))
                row.lvlText:SetTextColor(cr, cg, cb)
            end
            if row.nameText then
                local tierTag = (char.tier == "BANK") and " |cff33ccff[BANK]|r" or (char.tier == "CORE" and " |cffffd100[CORE]|r" or "")
                row.nameText:SetText((char.name or "Unknown") .. tierTag)
                row.nameText:SetTextColor(cr, cg, cb)
            end
            if row.subText then
                local className = char.class or char.className or classFile
                local bankStr = s.bankScanned and tostring(s.bankTotal) or "--"
                local carriedStr = s.scanned and tostring(s.carriedTotal) or "--"
                row.subText:SetText(string.format("Lv %d %s · %s / %s slots", char.level or 1, className, carriedStr, bankStr))
                row.subText:SetTextColor(mutedR, mutedG, mutedB)
            end

            -- Carried Bag Slots
            if s.scanned then
                if row.carriedNotice then row.carriedNotice:Hide() end
                if row.sep1 then row.sep1:Show() end
                if row.sep2 then row.sep2:Show() end
                for j = 1, 6 do
                    local btn = row.carriedSlots[j]
                    local slotData = s.carried[j]
                    if btn and slotData then
                        local skey = (char.fullName or char.name or "") .. ":c:" .. (slotData.tag or j)
                        btn.charData = char
                        btn.slotData = slotData
                        btn.slotScope = "carried"
                        btn.slotKey = skey
                        btn.isSelectedSlot = (bp.selectedSlotKey == skey)
                        local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slotData)
                        if btn.isSelectedSlot then
                            br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
                        end
                        if btn.SetBackdropColor then btn:SetBackdropColor(fr, fg, fb, fa) end
                        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(br, bg, bb, ba) end
                        local numStr = (slotData.size or 0) <= 0 and "--" or tostring(slotData.size)
                        btn.numText:SetText(numStr)
                        btn.numText:SetTextColor(tr, tg, tb)
                        btn.tagText:SetText(slotData.tag or tostring(j))
                        btn.tagText:SetTextColor(mutedR, mutedG, mutedB)
                        btn:Show()
                    elseif btn then
                        btn.charData = nil
                        btn.slotData = nil
                        btn:Hide()
                    end
                end
            else
                if row.sep1 then row.sep1:Hide() end
                if row.sep2 then row.sep2:Hide() end
                for j = 1, 6 do
                    if row.carriedSlots[j] then
                        row.carriedSlots[j].charData = nil
                        row.carriedSlots[j].slotData = nil
                        row.carriedSlots[j]:Hide()
                    end
                end
                if row.carriedNotice then row.carriedNotice:Show() end
            end

            -- Bank Storage Slots
            local bankSlots = s.bankSlots or {}
            if not s.bankScanned or #bankSlots == 0 then
                if row.bankSep then row.bankSep:Hide() end
                for j = 1, 9 do
                    if row.bankSlots[j] then
                        row.bankSlots[j].charData = nil
                        row.bankSlots[j].slotData = nil
                        row.bankSlots[j]:Hide()
                    end
                end
                if row.bankNoticeBtn then
                    row.bankNoticeBtn.targetMode = nil
                    if not s.bankScanned then
                        row.bankNoticeBtn.label:SetText("Visit Bank on this alt to scan")
                    elseif bankMode == "bags" and s.altBankHasTabs then
                        row.bankNoticeBtn.label:SetText("Scanned via Bank Tabs — Click to switch mode")
                        row.bankNoticeBtn.targetMode = "tabs"
                    elseif bankMode == "tabs" and s.altBankHasBags then
                        row.bankNoticeBtn.label:SetText("Scanned via Bank Bags — Click to switch mode")
                        row.bankNoticeBtn.targetMode = "bags"
                    else
                        row.bankNoticeBtn.label:SetText("Visit Bank on this alt to scan")
                    end
                    row.bankNoticeBtn:Show()
                end
            else
                if row.bankNoticeBtn then row.bankNoticeBtn:Hide() end
                local hasBase = (bankSlots[1] and bankSlots[1].isBase == true)
                if row.bankSep then
                    if hasBase then row.bankSep:Show() else row.bankSep:Hide() end
                end
                for j = 1, 9 do
                    local btn = row.bankSlots[j]
                    local slotData = bankSlots[j]
                    if btn and slotData then
                        local xPos = 570 + ((j - 1) * 44) + ((hasBase and j > 1) and 8 or 0)
                        btn:ClearAllPoints()
                        btn:SetPoint("LEFT", row, "LEFT", xPos, 0)
                        local skey = (char.fullName or char.name or "") .. ":b:" .. (slotData.tag or j)
                        btn.charData = char
                        btn.slotData = slotData
                        btn.slotScope = "bank"
                        btn.slotKey = skey
                        btn.isSelectedSlot = (bp.selectedSlotKey == skey)
                        btn:SetAlpha(slotData.locked and 0.55 or 1.0)
                        local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slotData)
                        if btn.isSelectedSlot then
                            br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
                        end
                        if btn.SetBackdropColor then btn:SetBackdropColor(fr, fg, fb, fa) end
                        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(br, bg, bb, ba) end
                        local numStr = slotData.locked and "LK" or ((slotData.size or 0) <= 0 and "--" or tostring(slotData.size))
                        btn.numText:SetText(numStr)
                        btn.numText:SetTextColor(tr, tg, tb)
                        btn.tagText:SetText(slotData.tag or tostring(j))
                        btn.tagText:SetTextColor(mutedR, mutedG, mutedB)
                        btn:Show()
                    elseif btn then
                        btn.charData = nil
                        btn.slotData = nil
                        btn:Hide()
                    end
                end
            end

            row:Show()
        else
            row.charData = nil
            row:Hide()
        end
    end

    if bp.inspector then
        if bp.inspector.SetBackdropColor then bp.inspector:SetBackdropColor(panelR, panelG, panelB, panelA) end
        if bp.inspector.SetBackdropBorderColor then bp.inspector:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
        if bp.inspector.hintFrame then
            if bp.inspector.hintFrame.SetBackdropColor then bp.inspector.hintFrame:SetBackdropColor(raisedR, raisedG, raisedB, 0.85) end
            if bp.inspector.hintFrame.SetBackdropBorderColor then bp.inspector.hintFrame:SetBackdropBorderColor(lineR, lineG, lineB, 0.7) end
        end
    end
end

-- [Modularized] Onboarding Tour Engine moved to modules/tour.lua
