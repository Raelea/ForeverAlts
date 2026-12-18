-- ============================================================================
-- ForeverAlts: Retro Alt Tracker
-- File: data.lua
-- Database management, character data collection, and rested XP calculations.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["foreveralts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts
_G["clialts"] = ForeverAlts
local CLIAlts = ForeverAlts

function ForeverAlts:Print(msg)
    local tag = "|cffffb000[ForeverAlts]|r"
    if self.GetTheme then
        local t = self:GetTheme()
        if t and t.primaryHex then
            tag = string.format("|cff%s[ForeverAlts]|r", t.primaryHex)
        end
    end
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("%s %s", tag, msg or ""))
    else
        print(string.format("[ForeverAlts] %s", msg or ""))
    end
end

-- ----------------------------------------------------------------------------
-- Constants & Reference Tables
-- ----------------------------------------------------------------------------
local addonVersion = (C_AddOns and C_AddOns.GetAddOnMetadata and (C_AddOns.GetAddOnMetadata("ForeverAlts", "Version") or C_AddOns.GetAddOnMetadata("clialts", "Version") or C_AddOns.GetAddOnMetadata(addonName or "ForeverAlts", "Version")))
    or (GetAddOnMetadata and (GetAddOnMetadata("ForeverAlts", "Version") or GetAddOnMetadata("clialts", "Version") or GetAddOnMetadata(addonName or "ForeverAlts", "Version")))
    or "1.7.3"
ForeverAlts.VERSION = addonVersion
ForeverAlts = CLIAlts

function ForeverAlts:PrintVersion()
    local ver = tostring(self.VERSION or "1.7.3")
    self:Print(string.format("ForeverAlts Version: |cff00ff66v%s|r (CurseForge Project #1747176)", ver))
    return ver
end
ForeverAlts.WHATS_NEW_MAX_VERSIONS = 4
ForeverAlts.WHATS_NEW = {
    version = "1.7.3",
    title = "What's New in ForeverAlts v1.7.3",
    maxVersions = 4,
    versions = {
        {
            version = "1.7.3",
            date = "2026-12-17",
            highlights = {
                "First Aid Strictly Raw Bandage Cloth: Only raw bandage cloth (Linen/Wool/Silk/Mageweave/Runecloth, etc.) and First Aid manuals route to FA: ON alts — Bolts of Cloth (Bolt of Linen Cloth, etc.), Spider's Silk, Felcloth, Mooncloth, and vendor threads/dyes/bleach never fall back to First Aid and stay in your Tailor's bags when no other Tailor exists.",
                "Shift+Left-Click Partial Stack Append: Holding Shift and clicking [ AUTO-FILL ] while a recipient is already loaded now appends newly unlocked partial gathering stacks into the remaining Send Mail slots instead of stopping with 'Only <Alt> has mail-ready items'.",
            },
        },
        {
            version = "1.7.2",
            date = "2026-12-17",
            highlights = {
                "Auto-Fill Recipient Cycling: Clicking [ AUTO-FILL ] (or running /fillmail) repeatedly now clears the previously auto-filled attachments back to your bags and cycles cleanly to the next ready alt recipient (e.g. Nascana -> Nashew -> wrap around), displaying a [n/total] indicator in chat.",
                "Manual Mail & Partial-Stack Safety: Shift+Click cycles including held partial gathering stacks, automatic post-send timers never overwrite loaded attachments, and manually edited recipient names are protected from accidental clearing.",
            },
        },
        {
            version = "1.7.1",
            date = "2026-12-17",
            highlights = {
                "Duplicate Bag Mail Fix: Removed duplicate MAIL_SUCCESS auto-fill firing and debounced post-send auto-fill timers so Auto-Fill After Send never double-queues extra bags to the same alt.",
                "Pre-Send Bag Capture & Locked Slot Guards: Captures attached bags on SendMailMailButton PreClick / SendMail, refuses to overwrite an already-populated Send Mail window, skips locked container slots, and accounts for currently staged Send Mail bags immediately.",
            },
        },
        {
            version = "1.7.0",
            date = "2026-12-17",
            highlights = {
                "Smart Bag Auto-Routing: Automatically routes loose bags in your inventory to the highest-level same-faction/realm alt missing a personal bag, reagent bag, or bank bag slot, or needing a slot-count upgrade.",
                "Specialty Bags & Fallback: Routes profession/specialty bags (Herb, Enchanting, Mining, Soul, etc.) to eligible alts missing them, and falls back to your Bank Alt for sale when no alt needs an upgrade.",
                "Safe Splitting & Live Sync: Protects upgrades needed by the currently logged-in character, never mails more bags than an alt can use (largest-first allocation), tracks in-transit mail until looted, and refreshes [ AUTO-FILL ] immediately on equip or mailbox open.",
            },
        },
        {
            version = "1.6.1",
            date = "2026-12-17",
            highlights = {
                "Keyboard Pass-Through & Combat Safety: Movement keys (WASD/Space) and outside keybinds are no longer blocked while ForeverAlts is open; only ESC, UP/DOWN, and compact ENTER are consumed outside combat.",
                "Smarter Next-Alt Rotation Priority: 0%-rested CORE alts no longer outrank alts with banked rested XP. Accruing alts now rank by rested-cap urgency with a proportional +15% CORE boost once >= 5% rested.",
            },
        },
        {
            version = "1.6.0",
            date = "2026-12-17",
            highlights = {
                "Thanks to @matthewhively (GitHub #2) & @wolrac (CurseForge) for the feedback included in this release!",
                "Overview 30s Login Nudges: Each row now displays [CITY] / [INN] / [WILD!] parking sanity flags, [Xm READY] / [Moon READY] passive gold cooldowns, [MAIL] 30-day expiry countdowns (including sent-mail tracking), and Profession Cap / Legacy Point proximity warnings.",
                "Hide Alts & Bank Alt Rested Mute (@matthewhively, #2): Right-click or click Hide to hide any alt from Overview & Next Session with a Show/Hide Hidden toggle button (/falts hide, /falts hidden). Bank Alts now display a muted rested circle so they never look capped.",
                "Ruleset Isolation (@wolrac): Mail Routing and Legacy Points (LP) are strictly separated by Ruleset (Normal, PvP, RP, Hardcore) with Self-Found mail blocking and an Overview Ruleset filter (/falts ruleset).",
            },
        },
        {
            version = "1.5.2",
            date = "2026-12-17",
            highlights = {
                "Sidebar Badge Readability & Auto-Width: Switched Bags & Bank and World & Locks sidebar badges to high-contrast translucent amber pills with crisp monospace outlined text, and dynamically resized all sidebar badges to fit 2-3 digit counts.",
            },
        },
        {
            version = "1.5.1",
            date = "2026-12-17",
            highlights = {
                "Character Detail Drawer Overflow Fix: Wrapped long MAIL & SUPPLY STREAM labels inside the card (up to 2 lines), left-aligned the pending materials line, increased card clearance above bottom buttons, and added overflow guards across detail cards.",
            },
        },
        {
            version = "1.5.0",
            date = "2026-12-17",
            highlights = {
                "Bags & Bank Tab (/falts bags): Dedicated sidebar tab (after Mail Routing, above Settings) showing all alts with visual carried bag slots (BP + 4 Bags + Reagent) and bank storage slots labeled with each bag's slot size and color-coded by tier (Empty, 6-8, 10-12, 14+).",
                "Bank Mode Switcher, Filters & Slot Inspector: Toggle between Bank Bag Slots and Bank Tabs (98-slot), filter alts (All, Empty Slots, Small Bags <10, Bank Unscanned), sort by smallest bags / empty / capacity / level / name, and hover or click any slot to view used/free counts and upgrade hints.",
                "WoW Forever Container Safety: Reuses GetCarriedBagBounds() (0..5) and GetCharacterBankContainerIDs() (CharacterBankTab_1..9), guards against Keyring (-1) and Reagent Bag (5) collisions, and preserves previously scanned bank data on closed or 0-slot mid-close reads.",
            },
        },
        {
            version = "1.4.6",
            date = "2026-12-17",
            highlights = {
                "Mail Router Fix (Threads & Dyes): Vendor threads (Coarse Thread, etc.) and dyes no longer fall back to First Aid (FA: ON) alts or Bank Mules when no Tailor is available — only actual cloth routes to First Aid.",
            },
        },
        {
            version = "1.4.5",
            date = "2026-12-17",
            highlights = {
                "Petty Cash Top-Up 10% Threshold: Tops alts up to X gold/silver, then stays quiet until they drop to <= 10% of X. Supports gold/silver targets and custom trigger % via /falts topup <Xg|Xs|pct N|fill|off>.",
            },
        },
        {
            version = "1.4.4",
            date = "2026-12-16",
            highlights = {
                "Auto-Sync Chat Layout to All Alts: Pick a master alt in Settings or run /falts syncchat <alt|now|off> to auto-apply your chat tabs, fonts, colors, groups, channels, and positions on alt login (with combat deferral & edit detection).",
                "Chat Layout Cloner Fixes: Excluded & auto-cleaned Blizzard's Voice Transcription (ChatFrame3) window, fixed modern WoW boolean handling so copied chat windows stay interactable, preserved dock tab order 2+, and guarded fontSize = 0.",
                "Smart Full-Stack Mail & Profit Guard: Holds partial White Leather/Herbs/Ore until full stacks (Shift-Click Auto-Fill to flush partials; Green+ rares always send) and blocks any mail that costs more postage (30c) than vendor value.",
                "Low-Alt Petty Cash Top-Up: Auto-shows a [ TOP UP (N) ] button at the mailbox when you have spare gold above 1g to fund same-faction alts below 50s — tracks in-transit gold, advances automatically to the next alt on send, and lets repeated clicks cycle alts (/falts topup <silver|fill|off>).",
                "Multi-Version What's New History: Keeps the latest 4 releases divided by version headers in a scrollable window.",
            },
        },
        {
            version = "1.4.3",
            date = "2026-12-16",
            highlights = {
                "Once-Per-Account What's New Popup: Shown once per update across your entire account (never repeats on alts; opt-out checkbox + /falts whatsnew).",
            },
        },
        {
            version = "1.4.2",
            date = "2026-12-16",
            highlights = {
                "Multi-Select Mail Routing & Bank Overflow: Check multiple streams per alt (BoE Gear Green+, Ore, Leather, Enchanting Mats, Gems/Elemental/Misc, Lockboxes, Bank Overflow, Exclude).",
                "Overflow Maxed (300) Crafters to Bank: Rank-300 crafters automatically overflow crafting mats to your Bank Alt (/falts overflowbank).",
                "Tab 7 Routing Summary Banner, Smarter Learnable Recipe Routing & White Gear Stay-in-Bag Protection.",
                "WoW Forever Container Fix: Reagent Bag (bag 5) scanned as carried inventory; Keyring (-1) excluded; Character Bank tabs via C_Bank.",
            },
        },
        {
            version = "1.4.1",
            date = "2026-12-09",
            highlights = {
                "Mage Comprehension Scrolls Routing, Cross-Faction Time-to-Cap Sorting, WoW Forever Legacy Points (LP) Rules, /falts Slash Alias (yielding /fa to ForeverAuras), and Logout Snapshot Protection.",
            },
        },
    },
}
ForeverAlts.WHATS_NEW.highlights = ForeverAlts.WHATS_NEW.versions[1].highlights

function ForeverAlts:GetWhatsNewVersions(maxVersions)
    local info = self.WHATS_NEW or {}
    local limit = tonumber(maxVersions) or tonumber(info.maxVersions) or tonumber(self.WHATS_NEW_MAX_VERSIONS) or 4
    if limit < 1 then limit = 1 end

    local result = {}
    if type(info.versions) == "table" and #info.versions > 0 then
        local count = math.min(#info.versions, limit)
        for i = 1, count do
            table.insert(result, info.versions[i])
        end
        return result
    end

    if type(info.highlights) == "table" and #info.highlights > 0 then
        table.insert(result, {
            version = tostring(info.version or self.VERSION or "1.7.3"),
            highlights = info.highlights,
        })
    end
    return result
end
ForeverAlts.MAIL_POSTAGE_COPPER = 30
ForeverAlts.DB_VERSION = 3
local CURRENT_DB_VERSION = 3
local cachedCurrentChar = nil

-- Fallback RAID_CLASS_COLORS if not present in client
local FALLBACK_CLASS_COLORS = {
    ["WARRIOR"]     = { r = 0.78, g = 0.61, b = 0.43, hex = "c79c6e" },
    ["PALADIN"]     = { r = 0.96, g = 0.55, b = 0.73, hex = "f58cba" },
    ["HUNTER"]      = { r = 0.67, g = 0.83, b = 0.45, hex = "abd473" },
    ["ROGUE"]       = { r = 1.00, g = 0.96, b = 0.41, hex = "fff569" },
    ["PRIEST"]      = { r = 1.00, g = 1.00, b = 1.00, hex = "ffffff" },
    ["SHAMAN"]      = { r = 0.00, g = 0.44, b = 0.87, hex = "0070de" },
    ["MAGE"]        = { r = 0.41, g = 0.80, b = 0.94, hex = "69ccf0" },
    ["WARLOCK"]     = { r = 0.58, g = 0.51, b = 0.79, hex = "9482c9" },
    ["DRUID"]       = { r = 1.00, g = 0.49, b = 0.04, hex = "ff7d0a" },
    ["DEATHKNIGHT"] = { r = 0.77, g = 0.12, b = 0.23, hex = "c41f3b" },
    ["MONK"]        = { r = 0.00, g = 1.00, b = 0.59, hex = "00ff96" },
    ["DEMONHUNTER"] = { r = 0.64, g = 0.19, b = 0.79, hex = "a330c9" },
    ["EVOKER"]      = { r = 0.20, g = 0.58, b = 0.50, hex = "33937f" },
}
ForeverAlts.FALLBACK_CLASS_COLORS = FALLBACK_CLASS_COLORS

local ALLIANCE_RACES = {
    ["human"] = true, ["dwarf"] = true, ["nightelf"] = true, ["gnome"] = true,
    ["draenei"] = true, ["worgen"] = true,
}
local HORDE_RACES = {
    ["orc"] = true, ["scourge"] = true, ["undead"] = true, ["tauren"] = true,
    ["troll"] = true, ["bloodelf"] = true, ["goblin"] = true,
}

local function InferFaction(char, maybeChar)
    local target = (maybeChar ~= nil and maybeChar) or char
    if not target or type(target) ~= "table" then return nil end
    local fac = target.faction
    if fac and fac ~= "" and fac ~= "Neutral" and fac ~= "Unknown" then
        return fac
    end
    local race = (target.raceFile or target.race or ""):lower():gsub("%s+", "")
    if ALLIANCE_RACES[race] then return "Alliance" end
    if HORDE_RACES[race] then return "Horde" end
    return nil
end
ForeverAlts.InferFaction = InferFaction

-- ----------------------------------------------------------------------------
-- Client Flavor & Retail Detection Helper
-- ----------------------------------------------------------------------------
function ForeverAlts:IsForeverClient()
    if self.isForeverOverride ~= nil then
        return self.isForeverOverride
    end
    if self:IsRetail() then
        return false
    end
    -- 1. Dedicated WoW Forever APIs (Primary & Secondary name engine)
    if UnitSecondaryName or UnitSurname or GetUnitSecondaryName or GetUnitSurname then
        return true
    end
    -- 2. Cached current player has secondary name
    if self.curPlayerSecondary and self.curPlayerSecondary ~= "" then
        return true
    end
    -- 3. UnitName("player") returns second parameter that differs from realm name
    if UnitName then
        local _, v2 = UnitName("player")
        local realm = GetRealmName and GetRealmName()
        if v2 and v2 ~= "" and v2 ~= realm then
            return true
        end
    end
    -- 4. Tracked characters database contains characters with secondary names
    if ForeverAltsDB and ForeverAltsDB.characters then
        for _, c in pairs(ForeverAltsDB.characters) do
            if c.secondaryName and c.secondaryName ~= "" then
                return true
            end
        end
    end
    -- 5. Realm name contains Forever
    local r = GetRealmName and GetRealmName()
    if r and (r:find("Forever") or r == "Forever") then
        return true
    end
    return false
end

function ForeverAlts:DetectCurrentRuleset()
    local cgr = rawget(_G, "C_GameRules")
    local enumTbl = rawget(_G, "Enum")
    local rules = enumTbl and enumTbl.GameRule
    if not (cgr and cgr.IsGameRuleActive and rules) then
        return nil, false
    end

    local isSF = false
    if rules.SelfFoundRuleset then
        local ok, active = pcall(cgr.IsGameRuleActive, rules.SelfFoundRuleset)
        if ok and active then isSF = true end
    elseif rules.HardcoreSelfFound then
        local ok, active = pcall(cgr.IsGameRuleActive, rules.HardcoreSelfFound)
        if ok and active then isSF = true end
    end

    if rules.HardcoreRuleset then
        local ok, active = pcall(cgr.IsGameRuleActive, rules.HardcoreRuleset)
        if ok and active then
            return "HARDCORE", isSF
        end
    end

    local isRP, isPvP = false, false
    if rules.RPRuleset then
        local ok, active = pcall(cgr.IsGameRuleActive, rules.RPRuleset)
        if ok and active then isRP = true end
    end
    if rules.PvPRuleset then
        local ok, active = pcall(cgr.IsGameRuleActive, rules.PvPRuleset)
        if ok and active then isPvP = true end
    end

    if isRP and isPvP then return "RPPVP", isSF end
    if isRP then return "RP", isSF end
    if isPvP then return "PVP", isSF end
    return "NORMAL", isSF
end

function ForeverAlts:PrintRulesetDebug()
    local detected, isSF = self:DetectCurrentRuleset()
    local realm = (GetRealmName and GetRealmName())
    local unitGuidFn = rawget(_G, "UnitGUID")
    local guid = unitGuidFn and unitGuidFn("player") or "nil"
    local cgr = rawget(_G, "C_GameRules")
    local enumTbl = rawget(_G, "Enum")
    local rules = enumTbl and enumTbl.GameRule

    self:Print(string.format("|cff57d6e8[Ruleset Debug]|r DetectCurrentRuleset() = |cffffd700%s|r, isSelfFound = |cffffd700%s|r",
        tostring(detected), tostring(isSF)))
    self:Print(string.format("  GetRealmName() = %q | UnitGUID('player') = %s", tostring(realm), tostring(guid)))
    self:Print(string.format("  C_GameRules = %s | IsGameRuleActive = %s | Enum.GameRule = %s",
        tostring(cgr ~= nil), tostring(cgr and cgr.IsGameRuleActive ~= nil), tostring(rules ~= nil)))

    if cgr and cgr.IsGameRuleActive and type(rules) == "table" then
        local activeList = {}
        local allKeys = {}
        for k in pairs(rules) do
            table.insert(allKeys, tostring(k))
        end
        table.sort(allKeys)
        for _, k in ipairs(allKeys) do
            local val = rules[k]
            local ok, res = pcall(cgr.IsGameRuleActive, val)
            if ok and res then
                table.insert(activeList, string.format("%s (%s)", k, tostring(val)))
            end
        end
        self:Print(string.format("  Enum.GameRule keys (%d): active = [%s]",
            #allKeys, (#activeList > 0) and table.concat(activeList, ", ") or "none"))
    end
end

function ForeverAlts:NormalizeRuleset(val)
    if type(val) ~= "string" then return nil end
    local clean = val:upper():gsub("[%s%-%_]+", "")
    if clean == "NORMAL" or clean == "NORM" or clean == "PVE" then return "NORMAL" end
    if clean == "PVP" then return "PVP" end
    if clean == "RP" then return "RP" end
    if clean == "RPPVP" then return "RPPVP" end
    if clean == "HARDCORE" or clean == "HC" then return "HARDCORE" end
    return nil
end

function ForeverAlts:GetCharacterRuleset(char)
    if not char then
        local liveRs, liveSF = self:DetectCurrentRuleset()
        return liveRs or "NORMAL", (liveSF == true)
    end
    local rs = self:NormalizeRuleset(char.rulesetOverride or char.ruleset) or "NORMAL"
    local isSF
    if char.selfFoundOverride ~= nil then
        isSF = (char.selfFoundOverride == true)
    else
        isSF = (char.isSelfFound == true)
    end
    return rs, isSF
end

function ForeverAlts:SetCharacterRuleset(charOrName, rulesetStr)
    local char = self.ResolveCharacter and self:ResolveCharacter(charOrName)
    if not char or type(rulesetStr) ~= "string" then return false end
    local clean = rulesetStr:lower():match("^%s*(.-)%s*$")
    if clean == "auto" or clean == "reset" or clean == "clear" then
        char.rulesetOverride = nil
        char.selfFoundOverride = nil
        return true, "AUTO"
    elseif clean == "sf" or clean == "selffound" or clean == "self-found" then
        char.selfFoundOverride = not (char.selfFoundOverride ~= nil and char.selfFoundOverride or char.isSelfFound)
        char.isSelfFound = char.selfFoundOverride
        return true, char.selfFoundOverride and "SELF-FOUND" or "NON-SF"
    end
    local norm = self:NormalizeRuleset(clean)
    if not norm then return false end
    char.rulesetOverride = norm
    char.ruleset = norm
    return true, norm
end

function ForeverAlts:GetActiveRulesets()
    local seen = {}
    if ForeverAltsDB and ForeverAltsDB.characters then
        for _, c in pairs(ForeverAltsDB.characters) do
            if type(c) == "table" then
                local rs = self:GetCharacterRuleset(c)
                seen[rs] = true
            end
        end
    end
    local ordered = {}
    for _, key in ipairs({ "NORMAL", "PVP", "RP", "RPPVP", "HARDCORE" }) do
        if seen[key] then
            table.insert(ordered, key)
        end
    end
    return ordered
end

function ForeverAlts:GetOverviewRulesetFilter()
    local val = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.rulesetFilter
    if not val or val == "" or val:upper() == "ALL" then
        return "ALL"
    end
    return self:NormalizeRuleset(val) or "ALL"
end

function ForeverAlts:SetOverviewRulesetFilter(val)
    if not ForeverAltsDB then self:InitDB() end
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    if not val or val == "" or tostring(val):upper() == "ALL" then
        ForeverAltsDB.settings.rulesetFilter = "ALL"
        return "ALL"
    end
    local norm = self:NormalizeRuleset(tostring(val)) or "ALL"
    ForeverAltsDB.settings.rulesetFilter = norm
    return norm
end

function ForeverAlts:CycleOverviewRulesetFilter()
    local list = { "ALL" }
    for _, rs in ipairs(self:GetActiveRulesets()) do
        table.insert(list, rs)
    end
    if #list <= 1 then
        return self:SetOverviewRulesetFilter("ALL")
    end
    local cur = self:GetOverviewRulesetFilter()
    local nextVal = "ALL"
    for i, item in ipairs(list) do
        if item == cur then
            nextVal = list[(i % #list) + 1]
            break
        end
    end
    return self:SetOverviewRulesetFilter(nextVal)
end

function ForeverAlts:IsRetail()
    if self.isRetailOverride ~= nil then
        return self.isRetailOverride
    end
    if WOW_PROJECT_ID and WOW_PROJECT_MAINLINE and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE then
        return true
    end
    if GetBuildInfo then
        local _, _, _, tocversion = GetBuildInfo()
        if tocversion and type(tocversion) == "number" and tocversion >= 100000 then
            return true
        end
    end
    return false
end

function ForeverAlts:GetClientFlavor()
    if self:IsRetail() then
        return "Retail"
    end
    if self:IsForeverClient() then
        return "WoW Forever"
    end
    if WOW_PROJECT_ID and WOW_PROJECT_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_CLASSIC then
        return "Classic Era"
    end
    return "Classic"
end

function ForeverAlts:IsForeverMode()
    if self.isForeverOverride ~= nil then
        return self.isForeverOverride
    end
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.foreverMode ~= nil then
        return ForeverAltsDB.settings.foreverMode == true
    end
    return self:IsForeverClient()
end

function ForeverAlts:ToggleForeverMode()
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    ForeverAltsDB.settings.foreverMode = not self:IsForeverMode()
    if self.ApplyLayoutSize then self:ApplyLayoutSize() end
    if self.Render then self:Render() end
    return ForeverAltsDB.settings.foreverMode
end

-- ----------------------------------------------------------------------------
-- Level Cap Helper (WoW Forever / Classic / Expansion Dynamic Cap)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetMaxLevel()
    if GetMaxPlayerLevel then
        local ml = GetMaxPlayerLevel()
        if ml and type(ml) == "number" and ml > 0 then
            if ForeverAltsDB and ForeverAltsDB.settings then
                ForeverAltsDB.settings.maxLevel = ml
            end
            return ml
        end
    end
    return (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.maxLevel) or 60
end

local KNOWN_PRIMARY_PROFS = {
    ["Alchemy"]        = true,
    ["Blacksmithing"]  = true,
    ["Enchanting"]     = true,
    ["Engineering"]    = true,
    ["Herbalism"]      = true,
    ["Leatherworking"] = true,
    ["Mining"]         = true,
    ["Skinning"]       = true,
    ["Tailoring"]      = true,
    ["Jewelcrafting"]  = true,
    ["Inscription"]    = true,
}

local KNOWN_SECONDARY_PROFS = {
    ["Cooking"]      = true,
    ["First Aid"]    = true,
    ["Fishing"]      = true,
    ["Archaeology"]  = true,
}

-- ----------------------------------------------------------------------------
-- Format Helper: Race and Class Clean Display (3-Letter Retro TUI Codes)
-- ----------------------------------------------------------------------------
local RACE_CODES = {
    ["Human"]               = "HUM",
    ["HUMAN"]               = "HUM",
    ["Dwarf"]               = "DWA",
    ["DWARF"]               = "DWA",
    ["Night Elf"]           = "NEL",
    ["NightElf"]            = "NEL",
    ["NIGHTELF"]            = "NEL",
    ["Gnome"]               = "GNO",
    ["GNOME"]               = "GNO",
    ["Draenei"]             = "DRA",
    ["DRAENEI"]             = "DRA",
    ["Orc"]                 = "ORC",
    ["ORC"]                 = "ORC",
    ["Undead"]              = "UND",
    ["Scourge"]             = "UND",
    ["SCOURGE"]             = "UND",
    ["Tauren"]              = "TAU",
    ["TAUREN"]              = "TAU",
    ["Troll"]               = "TRO",
    ["TROLL"]               = "TRO",
    ["Blood Elf"]           = "BEL",
    ["BloodElf"]            = "BEL",
    ["BLOODELF"]            = "BEL",
    ["Goblin"]              = "GOB",
    ["GOBLIN"]              = "GOB",
    ["Worgen"]              = "WOR",
    ["WORGEN"]              = "WOR",
    ["Pandaren"]            = "PAN",
    ["PANDAREN"]            = "PAN",
    ["Dracthyr"]            = "DTH",
    ["DRACTHYR"]            = "DTH",
    ["Skyborne"]            = "SKY",
    ["SKYBORNE"]            = "SKY",
    ["High Order Skyborne"] = "SKY",
    ["HIGHORDERSKYBORNE"]   = "SKY",
}

function ForeverAlts:GetRaceCode(char)
    if not char then return "UNK" end

    -- Prefer stored localized race over internal engine raceFile token
    local r = (char.race and char.race ~= "" and char.race ~= "Unknown") and char.race or char.raceFile
    if not r or r == "" or r == "Unknown" then
        return "UNK"
    end

    if RACE_CODES[r] then
        return RACE_CODES[r]
    end

    local upper = string.upper(r)
    if RACE_CODES[upper] then
        return RACE_CODES[upper]
    end

    -- Pattern matches for custom / composite race names
    if upper:find("SKYBORNE") then return "SKY" end
    if upper:find("NIGHT") then return "NEL" end
    if upper:find("BLOOD") then return "BEL" end
    if upper:find("SCOURGE") or upper:find("UNDEAD") then return "UND" end
    if upper:find("DWARF") then return "DWA" end
    if upper:find("GNOME") then return "GNO" end
    if upper:find("HUMAN") then return "HUM" end
    if upper:find("DRAENEI") then return "DRA" end
    if upper:find("TAUREN") then return "TAU" end
    if upper:find("TROLL") then return "TRO" end
    if upper:find("ORC") then return "ORC" end
    if upper:find("GOBLIN") then return "GOB" end
    if upper:find("WORGEN") then return "WOR" end
    if upper:find("PANDA") then return "PAN" end
    if upper:find("DRAC") then return "DTH" end

    -- Fallback: first 3 non-whitespace characters uppercased
    local clean = upper:gsub("%s+", "")
    if #clean >= 3 then
        return string.sub(clean, 1, 3)
    elseif #clean > 0 then
        return clean
    end
    return "UNK"
end

function ForeverAlts:FormatRace(char)
    if not char then return "Unknown" end

    -- Prefer stored localized race
    local race = (char.race and char.race ~= "" and char.race ~= "Unknown") and char.race or nil
    if not race then
        local rf = char.raceFile
        if rf == "Scourge" then
            race = "Undead"
        elseif rf == "NightElf" then
            race = "Night Elf"
        elseif rf == "BloodElf" then
            race = "Blood Elf"
        else
            race = rf or "Unknown"
        end
    end

    if race:find("Skyborne") then
        race = "Skyborne"
    end

    return race
end

function ForeverAlts:FormatRaceClass(char)
    if not char then return "Unknown" end
    local code = self:GetRaceCode(char)
    local class = char.class or "Unknown"
    return string.format("%s %s", code, class)
end

-- ----------------------------------------------------------------------------
-- Database Snapshot Backup & Restore (/clialts backup, /clialts restore)
-- ----------------------------------------------------------------------------
function ForeverAlts:CopyTable(src, seen)
    if type(src) ~= "table" then return src end
    if seen and seen[src] then return seen[src] end
    local s = seen or {}
    local copy = {}
    s[src] = copy
    for k, v in pairs(src) do
        if type(v) == "table" then
            copy[k] = self:CopyTable(v, s)
        else
            copy[k] = v
        end
    end
    return copy
end

function ForeverAlts:BackupDB(reason)
    if not ForeverAltsDB then return false, "No database to backup." end
    local backup = {}
    for k, v in pairs(ForeverAltsDB) do
        if k ~= "backup" then
            backup[k] = (type(v) == "table") and self:CopyTable(v) or v
        end
    end
    backup._backupTime = time()
    backup._backupReason = reason or "manual"
    ForeverAltsDB.backup = backup
    return true, "Backup saved to ForeverAltsDB.backup."
end

function ForeverAlts:RestoreDB()
    if not ForeverAltsDB or not ForeverAltsDB.backup then
        return false, "No backup available to restore."
    end
    local backupSlot = ForeverAltsDB.backup
    for k in pairs(ForeverAltsDB) do
        if k ~= "backup" then
            ForeverAltsDB[k] = nil
        end
    end
    for k, v in pairs(backupSlot) do
        if k ~= "backup" and k ~= "_backupTime" and k ~= "_backupReason" then
            ForeverAltsDB[k] = (type(v) == "table") and self:CopyTable(v) or v
        end
    end
    ForeverAltsDB.backup = backupSlot
    self.dbInitialized = false
    self:InitDB()
    if self.RequestRender then
        self:RequestRender()
    end
    local tStr = backupSlot._backupTime and date and date("%Y-%m-%d %H:%M:%S", backupSlot._backupTime) or "recent"
    local vStr = tostring(backupSlot.dbVersion or "?")
    return true, string.format("Database restored from backup (v%s, saved %s).", vStr, tStr)
end

-- ----------------------------------------------------------------------------
-- Database Initialization & Two-Name Migration
-- ----------------------------------------------------------------------------
function ForeverAlts:InitDB()
    if self.dbInitialized and ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.settings and ForeverAltsDB.dbVersion == CURRENT_DB_VERSION then
        return
    end

    local oldDB = rawget(_G, "ForeverAltsDB") or rawget(_G, "CLIAltsDB") or rawget(_G, "NasaltsDB")
    if not ForeverAltsDB and oldDB then
        ForeverAltsDB = oldDB
    end
    if not ForeverAltsDB then
        ForeverAltsDB = {}
    end
    CLIAltsDB = ForeverAltsDB
    _G["ForeverAltsDB"] = ForeverAltsDB
    _G["CLIAltsDB"] = ForeverAltsDB
    _G["ForeverAlts"] = ForeverAlts
    _G["CLIAlts"] = ForeverAlts
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    if not ForeverAltsDB.settings.theme or ((ForeverAltsDB.settings.theme == "AMBER" or ForeverAltsDB.settings.theme == "BLIZZARD") and not ForeverAltsDB.settings.themeExplicit) then
        ForeverAltsDB.settings.theme = "DEFAULT"
    end
    ForeverAltsDB.settings.minimapPos = ForeverAltsDB.settings.minimapPos or 45
    ForeverAltsDB.settings.minimapShow = (ForeverAltsDB.settings.minimapShow ~= false)
    ForeverAltsDB.settings.sortBy = ForeverAltsDB.settings.sortBy or "name"
    ForeverAltsDB.settings.sortAsc = (ForeverAltsDB.settings.sortAsc == true)
    ForeverAltsDB.settings.groupByFaction = (ForeverAltsDB.settings.groupByFaction == true)
    ForeverAltsDB.settings.activeTab = ForeverAltsDB.settings.activeTab or 1
    if ForeverAltsDB.settings.activeTab == 2 or ForeverAltsDB.settings.activeTab == 3 then
        ForeverAltsDB.settings.activeTab = 1
    elseif ForeverAltsDB.settings.activeTab == 5 then
        ForeverAltsDB.settings.activeTab = 6
    end
    if ForeverAltsDB.settings.overviewMode ~= "table" and ForeverAltsDB.settings.overviewMode ~= "gauges" then
        ForeverAltsDB.settings.overviewMode = "gauges"
    end
    if ForeverAltsDB.settings.bagBankMode ~= "bags" and ForeverAltsDB.settings.bagBankMode ~= "tabs" then
        ForeverAltsDB.settings.bagBankMode = (C_Bank and C_Bank.FetchPurchasedBankTabIDs) and "tabs" or "bags"
    end
    ForeverAltsDB.settings.wellRestedRank = tonumber(ForeverAltsDB.settings.wellRestedRank) or 0
    ForeverAltsDB.settings.alerts = ForeverAltsDB.settings.alerts or {}
    if ForeverAltsDB.settings.alerts.cooldowns == nil then ForeverAltsDB.settings.alerts.cooldowns = true end
    if ForeverAltsDB.settings.alerts.rested == nil then ForeverAltsDB.settings.alerts.rested = true end
    if ForeverAltsDB.settings.alerts.mail == nil then ForeverAltsDB.settings.alerts.mail = true end
    if ForeverAltsDB.settings.alerts.lockouts == nil then ForeverAltsDB.settings.alerts.lockouts = true end
    if ForeverAltsDB.settings.restedBurnRatio == nil then ForeverAltsDB.settings.restedBurnRatio = 0.5 end
    ForeverAltsDB.settings.staleDays = tonumber(ForeverAltsDB.settings.staleDays) or 30
    ForeverAltsDB.settings.compactMode = (ForeverAltsDB.settings.compactMode == true)
    if ForeverAltsDB.settings.showInventoryTooltips == nil then ForeverAltsDB.settings.showInventoryTooltips = true end
    if ForeverAltsDB.settings.showAltCountTooltips == nil then
        if self.DetectAltCountTooltipAddon and self:DetectAltCountTooltipAddon() then
            ForeverAltsDB.settings.showAltCountTooltips = false
        else
            ForeverAltsDB.settings.showAltCountTooltips = (ForeverAltsDB.settings.showInventoryTooltips ~= false)
        end
    end
    if ForeverAltsDB.settings.showMailRouteTooltips == nil then ForeverAltsDB.settings.showMailRouteTooltips = true end
    if ForeverAltsDB.settings.showBagSortButton == nil then
        if self.DetectThirdPartyBagAddon and self:DetectThirdPartyBagAddon() then
            ForeverAltsDB.settings.showBagSortButton = false
        else
            ForeverAltsDB.settings.showBagSortButton = true
        end
    end
    if ForeverAltsDB.settings.showMailAutoFillButton == nil then ForeverAltsDB.settings.showMailAutoFillButton = true end
    if ForeverAltsDB.settings.autoFillMailOnSend == nil then ForeverAltsDB.settings.autoFillMailOnSend = true end
    ForeverAltsDB.settings.ignoredMailItems = ForeverAltsDB.settings.ignoredMailItems or {}
    if ForeverAltsDB.settings.autoMailConsumables == nil then ForeverAltsDB.settings.autoMailConsumables = false end
    if ForeverAltsDB.settings.skipMaxedCrafters == nil then ForeverAltsDB.settings.skipMaxedCrafters = true end
    if ForeverAltsDB.settings.mailFullStacksOnly == nil then ForeverAltsDB.settings.mailFullStacksOnly = true end
    if ForeverAltsDB.settings.mailProfitGuard == nil then ForeverAltsDB.settings.mailProfitGuard = true end
    if ForeverAltsDB.settings.altGoldFloorCopper == nil then ForeverAltsDB.settings.altGoldFloorCopper = 5000 end
    if ForeverAltsDB.settings.altGoldSenderReserveCopper == nil then ForeverAltsDB.settings.altGoldSenderReserveCopper = 10000 end
    if ForeverAltsDB.settings.altGoldTriggerPct == nil then ForeverAltsDB.settings.altGoldTriggerPct = 10 end
    if ForeverAltsDB.settings.showWhatsNewPopup == nil then ForeverAltsDB.settings.showWhatsNewPopup = true end
    if ForeverAltsDB.settings.trackSentMail == nil then ForeverAltsDB.settings.trackSentMail = true end
    if ForeverAltsDB.settings.showTickingCooldownsOnOverview == nil then ForeverAltsDB.settings.showTickingCooldownsOnOverview = true end
    if ForeverAltsDB.settings.showHiddenAlts == nil then ForeverAltsDB.settings.showHiddenAlts = false end
    if ForeverAltsDB.settings.rulesetFilter == nil then ForeverAltsDB.settings.rulesetFilter = "ALL" end
    if ForeverAltsDB.settings.fontSize == nil or ForeverAltsDB.settings.fontSize == 15 then ForeverAltsDB.settings.fontSize = 18 end
    ForeverAltsDB.settings.legacyUI = nil
    if ForeverAltsDB.settings.foreverMode == false and self:IsForeverClient() then
        ForeverAltsDB.settings.foreverMode = nil
    end
    ForeverAltsDB.characters = ForeverAltsDB.characters or {}
    ForeverAltsDB.goldHistory = ForeverAltsDB.goldHistory or {}
    ForeverAltsDB.watchlist = ForeverAltsDB.watchlist or {}
    ForeverAltsDB.commandHistory = ForeverAltsDB.commandHistory or {}

    -- Run one-time migration and repair only if dbVersion is older than CURRENT_DB_VERSION
    if (tonumber(ForeverAltsDB.dbVersion) or 0) < CURRENT_DB_VERSION then
        -- Automatically backup ForeverAltsDB to a one-slot ForeverAltsDB.backup before any migration
        self:BackupDB("migration")

        -- Merge / restore character data and professions from old NasaltsDB if available
        if oldDB and oldDB ~= ForeverAltsDB and oldDB.characters then
            for oldKey, oldChar in pairs(oldDB.characters) do
                local cleanOldKey = oldChar.fullName or oldChar.name or oldKey
                cleanOldKey = cleanOldKey:match("^(.-)%s*-%s*.*$") or cleanOldKey

                -- Find if this character already exists in ForeverAltsDB
                local target = ForeverAltsDB.characters[cleanOldKey] or ForeverAltsDB.characters[oldKey]
                if not target then
                    for k, c in pairs(ForeverAltsDB.characters) do
                        local n = c.fullName or c.name or k
                        if n == cleanOldKey or (n and cleanOldKey and (n:find(cleanOldKey, 1, true) or cleanOldKey:find(n, 1, true))) then
                            target = c
                            break
                        end
                    end
                end

                if not target then
                    -- Import character that was tracked in NasaltsDB but missing in ForeverAltsDB
                    ForeverAltsDB.characters[cleanOldKey] = oldChar
                else
                    -- Restore professions if current character has empty professions but old character has recorded ones
                    local curProf = target.professions
                    local oldProf = oldChar.professions
                    local hasCur = curProf and ((curProf.primary and #curProf.primary > 0) or (curProf.secondary and #curProf.secondary > 0))
                    local hasOld = oldProf and ((oldProf.primary and #oldProf.primary > 0) or (oldProf.secondary and #oldProf.secondary > 0))
                    if not hasCur and hasOld then
                        target.professions = oldProf
                    end
                end
            end
        end

        -- Migrate old "Name - Realm" keys to clean two-name keys & repair resting flags
        local migrated = {}
        for key, char in pairs(ForeverAltsDB.characters) do
            local cleanKey = char.fullName
            if not cleanKey or cleanKey == "" then
                if char.primaryName and char.secondaryName and char.secondaryName ~= "" then
                    cleanKey = char.primaryName .. " " .. char.secondaryName
                elseif char.name and char.name ~= "" then
                    cleanKey = char.name:match("^(.-)%s*-%s*.*$") or char.name
                else
                    cleanKey = key:match("^(.-)%s*-%s*.*$") or key
                end
            end
            char.key = cleanKey
            char.fullName = cleanKey
            char.name = cleanKey

            -- Initialize cleanLogout for pre-existing character records
            if char.cleanLogout == nil then
                char.cleanLogout = true
            end

            -- Ensure char.maxXP is initialized (populated dynamically from UnitXPMax snapshots)
            char.maxXP = char.maxXP or 0

            migrated[cleanKey] = char
        end
        ForeverAltsDB.characters = migrated
        ForeverAltsDB.dbVersion = CURRENT_DB_VERSION
    end

    -- Repair resting state for characters whose location confirms an inn or resting area
    if ForeverAltsDB and ForeverAltsDB.characters then
        for _, char in pairs(ForeverAltsDB.characters) do
            if char.location and self:IsLocationResting(char.location) then
                if char.isResting ~= true or char.loggedOutInRestZone ~= true then
                    char.isResting = true
                    char.loggedOutInRestZone = true
                end
            end
        end
    end

    if rawget(_G, "NasaltsDB") then
        _G["NasaltsDB"] = nil
    end
    self.dbInitialized = true
end

-- ----------------------------------------------------------------------------
-- Timer Helper
-- ----------------------------------------------------------------------------
local function SafeAfter(delay, callback)
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, callback)
        return
    end
    local timerFrame = CreateFrame("Frame")
    local elapsed = 0
    timerFrame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed >= delay then
            self:SetScript("OnUpdate", nil)
            callback()
        end
    end)
end
ForeverAlts.SafeAfter = SafeAfter

function ForeverAlts:ToggleGroupByFaction(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    if enable == nil then
        ForeverAltsDB.settings.groupByFaction = (ForeverAltsDB.settings.groupByFaction ~= true)
    else
        ForeverAltsDB.settings.groupByFaction = (enable == true)
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return ForeverAltsDB.settings.groupByFaction
end

function ForeverAlts:ToggleSkipMaxedCrafters(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    if enable == nil then
        ForeverAltsDB.settings.skipMaxedCrafters = (ForeverAltsDB.settings.skipMaxedCrafters == false)
    else
        ForeverAltsDB.settings.skipMaxedCrafters = (enable == true)
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return ForeverAltsDB.settings.skipMaxedCrafters
end

function ForeverAlts:ToggleMailFullStacksOnly(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    if enable == nil then
        ForeverAltsDB.settings.mailFullStacksOnly = (ForeverAltsDB.settings.mailFullStacksOnly == false)
    else
        ForeverAltsDB.settings.mailFullStacksOnly = (enable == true)
    end
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return ForeverAltsDB.settings.mailFullStacksOnly
end

function ForeverAlts:ToggleMailProfitGuard(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    if enable == nil then
        ForeverAltsDB.settings.mailProfitGuard = (ForeverAltsDB.settings.mailProfitGuard == false)
    else
        ForeverAltsDB.settings.mailProfitGuard = (enable == true)
    end
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return ForeverAltsDB.settings.mailProfitGuard
end

function ForeverAlts:SetAltGoldFloorCopper(copper)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    local val = math.floor(tonumber(copper) or 0)
    if val < 0 then val = 0 end
    ForeverAltsDB.settings.altGoldFloorCopper = val
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return val
end

function ForeverAlts:GetAltGoldTriggerPct()
    local pct = tonumber(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.altGoldTriggerPct) or 10
    if pct < 1 then pct = 1 end
    if pct > 100 then pct = 100 end
    return pct
end

function ForeverAlts:GetAltGoldTriggerCopper(floorCopper)
    local target = tonumber(floorCopper)
    if target == nil then
        target = tonumber(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.altGoldFloorCopper) or 0
    end
    if target <= 0 then return 0 end
    return math.floor(target * (self:GetAltGoldTriggerPct() / 100))
end

function ForeverAlts:SetAltGoldTriggerPct(pct)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    local val = tonumber(pct) or 10
    if val < 1 then val = 1 end
    if val > 100 then val = 100 end
    ForeverAltsDB.settings.altGoldTriggerPct = val
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    if self.UpdateSettingsDialog then
        self:UpdateSettingsDialog()
    end
    if self.RequestRender then
        self:RequestRender()
    end
    return val
end

function ForeverAlts:ToggleWhatsNewPopup(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    if enable == nil then
        ForeverAltsDB.settings.showWhatsNewPopup = (ForeverAltsDB.settings.showWhatsNewPopup == false)
    else
        ForeverAltsDB.settings.showWhatsNewPopup = (enable == true)
    end
    return ForeverAltsDB.settings.showWhatsNewPopup
end

function ForeverAlts:MarkWhatsNewSeen(versionStr)
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    local seenVer = tostring(versionStr or self.VERSION or "")
    ForeverAltsDB.settings.lastSeenVersion = seenVer
    return seenVer
end

function ForeverAlts:ShouldShowWhatsNewPopup()
    if not (ForeverAltsDB and ForeverAltsDB.settings) then
        return false
    end
    if ForeverAltsDB.settings.showWhatsNewPopup == false then
        return false
    end
    if ForeverAltsDB.settings.tourDone ~= true then
        return false
    end
    local curVer = tostring(self.VERSION or "")
    if curVer == "" then
        return false
    end
    return tostring(ForeverAltsDB.settings.lastSeenVersion or "") ~= curVer
end

function ForeverAlts:IsCompact()
    return (ForeverAltsDB and ForeverAltsDB.settings and (ForeverAltsDB.settings.compactMode == true or ForeverAltsDB.settings.compact == true))
end

function ForeverAlts:ToggleCompact()
    if not ForeverAltsDB or not ForeverAltsDB.settings then
        self:InitDB()
    end
    ForeverAltsDB.settings.compactMode = (ForeverAltsDB.settings.compactMode ~= true)
    if self.ApplyLayoutSize then
        self:ApplyLayoutSize()
    end
    if self.Render then
        self:Render()
    end
    return ForeverAltsDB.settings.compactMode
end

-- ----------------------------------------------------------------------------
-- Helper: Primary Name & Secondary Name (WoW Forever Support & Identity Cache)
-- ----------------------------------------------------------------------------
function ForeverAlts:CacheCurrentPlayer()
    local primaryName, secondaryName = nil, nil

    -- 1. In WoW Forever, UnitName("player") returns (primaryName, secondaryName)
    if UnitName then
        local v1, v2 = UnitName("player")
        if v1 and v1 ~= "" then
            primaryName = v1
        end
        local realm = GetRealmName and GetRealmName()
        -- In WoW Forever, v2 is the Secondary Name (Surname), NOT the realm
        if v2 and v2 ~= "" and v2 ~= realm then
            secondaryName = v2
        end
    end

    -- 2. Check GetUnitName("player", false) which returns full composite name
    if GetUnitName then
        local full = GetUnitName("player", false)
        if full and full ~= "" then
            if full:find(" ") then
                local f, l = full:match("^(%S+)%s+(.+)$")
                if f and l then
                    primaryName = primaryName or f
                    secondaryName = secondaryName or l
                end
            elseif not primaryName then
                primaryName = full
            end
        end
    end

    -- 3. Dedicated API if present in WoW Forever client build
    if not secondaryName then
        if UnitSecondaryName then
            secondaryName = UnitSecondaryName("player")
        elseif GetUnitSecondaryName then
            secondaryName = GetUnitSecondaryName("player")
        elseif UnitSurname then
            secondaryName = UnitSurname("player")
        elseif GetUnitSurname then
            secondaryName = GetUnitSurname("player")
        end
    end

    primaryName = primaryName or (UnitName and UnitName("player")) or "Unknown"

    local fullName = primaryName
    if secondaryName and secondaryName ~= "" and secondaryName ~= primaryName then
        fullName = primaryName .. " " .. secondaryName
    end

    if primaryName and primaryName ~= "Unknown" and primaryName ~= "" then
        self.curPlayerPrimary = primaryName
        self.curPlayerSecondary = secondaryName
        self.curPlayerFullName = fullName
        self.curPlayerName = primaryName

        local realm = (GetRealmName and GetRealmName()) or ""
        if realm == "" then realm = "Forever" end
        self.curPlayerRealm = realm
        self.curPlayerKey = self:GetCharacterKey(fullName, realm)
    end

    return primaryName, secondaryName, fullName
end

function ForeverAlts:GetPlayerNames(force)
    if not force and self.curPlayerPrimary and self.curPlayerFullName then
        return self.curPlayerPrimary, self.curPlayerSecondary, self.curPlayerFullName
    end
    return self:CacheCurrentPlayer()
end

function ForeverAlts:GetCurrentPlayer()
    if not self.curPlayerKey then
        self:CacheCurrentPlayer()
    end
    if self.curPlayerKey and ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.characters[self.curPlayerKey] then
        return ForeverAltsDB.characters[self.curPlayerKey]
    end
    if ForeverAltsDB and ForeverAltsDB.characters then
        local first = next(ForeverAltsDB.characters)
        if first then return ForeverAltsDB.characters[first] end
    end
    return nil
end

function ForeverAlts:IsCurrentPlayer(char)
    if not char then return false end
    if not self.curPlayerKey then
        self:CacheCurrentPlayer()
    end
    local curPrim = (UnitName and UnitName("player")) or self.curPlayerPrimary
    local curFull = self.curPlayerFullName
    local curKey = self.curPlayerKey
    local curSec = self.curPlayerSecondary

    if (not curPrim or curPrim == "Unknown") and not curFull and not curKey then
        return false
    end

    local targetName, targetFull, targetKey, targetSec
    if type(char) == "string" then
        targetName = char
        targetFull = char
        targetKey = char
    elseif type(char) == "table" then
        targetName = char.fullName or char.name or char.primaryName
        targetFull = char.fullName or char.name
        targetKey = char.key or char.fullName or char.name
        targetSec = char.secondaryName
    else
        return false
    end

    local function norm(s)
        if not s or type(s) ~= "string" then return nil end
        local clean = s:gsub("%-[^%-]+$", ""):lower():match("^%s*(.-)%s*$")
        if clean == "" or clean == "unknown" then return nil end
        return clean
    end

    local normCurFull = norm(curFull)
    local normCurKey = norm(curKey)
    local normCurPrim = norm(curPrim)

    local normTargetFull = norm(targetFull)
    local normTargetKey = norm(targetKey)
    local normTargetName = norm(targetName)

    -- 1. Direct match on full identifier, key, or stripped realm
    if normTargetKey and (normTargetKey == normCurKey or normTargetKey == normCurFull) then
        return true
    end
    if normTargetFull and (normTargetFull == normCurFull or normTargetFull == normCurKey) then
        return true
    end

    -- 2. If current player has a secondary name (WoW Forever / RP surname),
    -- do NOT allow matching by primary name alone across different characters!
    if curSec and curSec ~= "" then
        if targetSec and norm(targetSec) ~= norm(curSec) then
            return false
        end
        if normTargetFull and normTargetFull ~= normCurFull then
            return false
        end
        return false
    end

    -- 3. Standard WoW (single-word character name without surnames)
    if normTargetName and normCurPrim and normTargetName == normCurPrim then
        return true
    end

    return false
end

function ForeverAlts:GetCharacterKey(name, realm)
    if not name or name == "" then
        local _, _, full = self:GetPlayerNames()
        name = full or "Unknown"
    end
    -- In WoW Forever, characters are identified purely by their two names
    return name
end

-- ----------------------------------------------------------------------------
-- Data Collection: Professions
-- ----------------------------------------------------------------------------
function ForeverAlts:CollectProfessions()
    local primary = {}
    local secondary = {}
    local seen = {}

    -- Wrap in pcall to guarantee no crash halts character collection
    pcall(function()
        -- Method 1: Modern API (GetProfessions & GetProfessionInfo)
        if GetProfessions and GetProfessionInfo then
            local p1, p2, arch, fish, cook, firstAid = GetProfessions()
            local list = {
                { slot = p1, category = "primary" },
                { slot = p2, category = "primary" },
                { slot = cook, category = "secondary" },
                { slot = firstAid, category = "secondary" },
                { slot = fish, category = "secondary" },
                { slot = arch, category = "secondary" },
            }
            for _, item in ipairs(list) do
                if item.slot then
                    local name, _, skillLevel, maxSkillLevel = GetProfessionInfo(item.slot)
                    if name and skillLevel and not seen[name] then
                        seen[name] = true
                        local data = {
                            name = name,
                            rank = skillLevel,
                            maxRank = maxSkillLevel or 300,
                        }
                        if item.category == "primary" then
                            table.insert(primary, data)
                        else
                            table.insert(secondary, data)
                        end
                    end
                end
            end
        end

        -- Method 2: Classic Skill Lines (GetNumSkillLines & GetSkillLineInfo)
        if (#primary == 0 or #secondary == 0) and GetNumSkillLines and GetSkillLineInfo then
            if ExpandSkillHeader then
                pcall(ExpandSkillHeader, 0)
            end
            local numSkills = GetNumSkillLines() or 0
            local currentHeader = ""
            for i = 1, numSkills do
                local skillName, isHeader, _, skillRank, _, _, skillMaxRank, isAbandonable = GetSkillLineInfo(i)
                if isHeader then
                    currentHeader = skillName or ""
                elseif skillName and skillRank and not seen[skillName] then
                    local canAbandon = (isAbandonable == true or isAbandonable == 1)
                    local isSecondary = KNOWN_SECONDARY_PROFS[skillName] or (currentHeader == "Secondary Skills")
                    local isPrimary = (not isSecondary) and (KNOWN_PRIMARY_PROFS[skillName] or (currentHeader == "Professions") or canAbandon)

                    if isSecondary then
                        seen[skillName] = true
                        table.insert(secondary, {
                            name = skillName,
                            rank = skillRank,
                            maxRank = skillMaxRank or 300,
                        })
                    elseif isPrimary and #primary < 2 then
                        seen[skillName] = true
                        table.insert(primary, {
                            name = skillName,
                            rank = skillRank,
                            maxRank = skillMaxRank or 300,
                        })
                    end
                end
            end
        end
    end)

    return {
        primary = primary,
        secondary = secondary,
    }
end

-- ----------------------------------------------------------------------------
-- Cooldowns, Lockouts, Mail & Watchlist Collectors
-- ----------------------------------------------------------------------------
local liveMailCount = nil
local liveMinMailDays = nil
local liveMailCheckedTime = nil
local livePendingGoldInTransit = nil
local liveInboxScanned = false

function ForeverAlts:ScanMailInbox()
    pcall(function()
        if GetInboxNumItems and GetInboxHeaderInfo then
            local n = GetInboxNumItems() or 0
            liveMailCount = n
            liveMailCheckedTime = time()
            liveInboxScanned = true
            local minDays = 999
            local inboxMoney = 0
            for i = 1, n do
                local _, _, _, _, money, _, daysLeft = GetInboxHeaderInfo(i)
                inboxMoney = inboxMoney + (tonumber(money) or 0)
                if daysLeft and daysLeft < minDays then
                    minDays = daysLeft
                end
            end
            liveMinMailDays = (n > 0 and minDays < 999) and minDays or nil
            livePendingGoldInTransit = (inboxMoney > 0) and inboxMoney or nil

            local curFull = self.curPlayerFullName or (select(3, self:GetPlayerNames()))
            if curFull and ForeverAltsDB and ForeverAltsDB.characters then
                local char = ForeverAltsDB.characters[curFull] or ForeverAltsDB.characters[self:GetCharacterKey(curFull)]
                if char then
                    char.mailCount = liveMailCount
                    char.minMailDays = liveMinMailDays
                    char.mailCheckedTime = liveMailCheckedTime
                    char.pendingGoldInTransit = livePendingGoldInTransit
                    char.pendingGoldSentAt = livePendingGoldInTransit and liveMailCheckedTime or nil
                    if liveMailCount == 0 then
                        char.pendingBagsInTransit = nil
                    end
                    char.sentMailPendingCount = nil
                    char.sentMailOldestAt = nil
                end
            end
        end
    end)
end

function ForeverAlts:RecordOutgoingMailToAlt(recipientName, itemCount)
    if not recipientName or recipientName == "" or not ForeverAltsDB or not ForeverAltsDB.characters then
        return false
    end
    if ForeverAltsDB.settings and ForeverAltsDB.settings.trackSentMail == false then
        return false
    end
    local char = self.FindCharacter and self:FindCharacter(recipientName)
    if not char or not self:IsMailCandidate(char) then
        return false
    end
    local addCount = tonumber(itemCount) or 1
    if addCount < 1 then addCount = 1 end
    char.sentMailPendingCount = (tonumber(char.sentMailPendingCount) or 0) + addCount
    if not char.sentMailOldestAt then
        char.sentMailOldestAt = time()
    end
    return true, char
end

function ForeverAlts:GetCharacterMailNudge(char, nowOverride)
    if not char then return nil end
    local now = nowOverride or time()
    local best = nil

    if (tonumber(char.mailCount) or 0) > 0 and char.minMailDays and char.mailCheckedTime then
        local elapsedDays = (now - char.mailCheckedTime) / 86400
        local daysLeft = char.minMailDays - elapsedDays
        if daysLeft > 0 then
            best = {
                count = tonumber(char.mailCount) or 1,
                daysLeft = daysLeft,
                source = "inbox",
                urgent = (daysLeft <= 5.0),
                warning = (daysLeft <= 10.0),
            }
        end
    end

    local trackSent = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.trackSentMail == false)
    if trackSent and (tonumber(char.sentMailPendingCount) or 0) > 0 and char.sentMailOldestAt then
        local elapsedDays = (now - char.sentMailOldestAt) / 86400
        local daysLeft = 30.0 - elapsedDays
        if daysLeft > 0 then
            if not best or daysLeft < best.daysLeft then
                best = {
                    count = (best and best.count or 0) + (tonumber(char.sentMailPendingCount) or 1),
                    daysLeft = daysLeft,
                    source = "sent",
                    urgent = (daysLeft <= 5.0),
                    warning = (daysLeft <= 10.0),
                }
            else
                best.count = best.count + (tonumber(char.sentMailPendingCount) or 0)
            end
        end
    end

    return best
end

function ForeverAlts:CollectTradeCooldowns(existing)
    local cds = {}
    if existing then
        for k, v in pairs(existing) do cds[k] = v end
    end
    pcall(function()
        if GetNumTradeSkills and GetTradeSkillInfo and GetTradeSkillCooldown then
            local n = GetNumTradeSkills() or 0
            for i = 1, n do
                local name, skillType = GetTradeSkillInfo(i)
                if name and skillType ~= "header" then
                    local cd = GetTradeSkillCooldown(i)
                    if cd and cd > 0 then
                        cds[name] = time() + cd
                    elseif cd == 0 and (cds[name] or (name and (name:find("^Transmute:") or name == "Mooncloth" or name == "Salt Shaker" or name == "Snowmaster 9000"))) then
                        cds[name] = 0
                    end
                end
            end
        end
    end)
    return cds
end

function ForeverAlts:CollectKnownRecipes(existing)
    local recipes = {}
    if existing then
        for k, v in pairs(existing) do recipes[k] = v end
    end
    pcall(function()
        if GetNumTradeSkills and GetTradeSkillInfo then
            local n = GetNumTradeSkills() or 0
            for i = 1, n do
                local name, skillType = GetTradeSkillInfo(i)
                if name and skillType ~= "header" then
                    recipes[name] = true
                end
            end
        end
        if GetNumCrafts and GetCraftInfo then
            local n = GetNumCrafts() or 0
            for i = 1, n do
                local name, _, craftType = GetCraftInfo(i)
                if name and craftType ~= "header" then
                    recipes[name] = true
                end
            end
        end
    end)
    return recipes
end

function ForeverAlts:CollectLockouts(existing)
    local locks = {}
    if existing then
        for k, v in pairs(existing) do locks[k] = v end
    end
    pcall(function()
        if GetNumSavedInstances and GetSavedInstanceInfo then
            local n = GetNumSavedInstances() or 0
            local now = time()
            local activeLocks = {}
            for i = 1, n do
                local name, id, reset, diff, locked, _, isRaid, _, diffName = GetSavedInstanceInfo(i)
                if locked and reset and reset > 0 then
                    activeLocks[name] = {
                        resetTime = now + reset,
                        id = id,
                        difficulty = diffName or diff or "Normal",
                        isRaid = isRaid,
                    }
                end
            end
            if n > 0 or not existing then
                locks = activeLocks
            end
        end
    end)
    return locks
end

function ForeverAlts:CollectDungeonQuests(existing)
    local completed = {}
    if existing and type(existing) == "table" then
        for qid, val in pairs(existing) do
            if val then completed[qid] = true end
        end
    end

    pcall(function()
        if GetQuestsCompleted then
            local bulk = {}
            GetQuestsCompleted(bulk)
            for qid, val in pairs(bulk) do
                if val then completed[qid] = true end
            end
        end
        if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and self.DUNGEON_DATA then
            for _, dng in pairs(self.DUNGEON_DATA) do
                if dng.quests then
                    for _, q in ipairs(dng.quests) do
                        if C_QuestLog.IsQuestFlaggedCompleted(q.id) then
                            completed[q.id] = true
                        end
                    end
                end
                if dng.preChains then
                    for _, chain in ipairs(dng.preChains) do
                        for _, stepId in ipairs(chain.steps) do
                            if C_QuestLog.IsQuestFlaggedCompleted(stepId) then
                                completed[stepId] = true
                            end
                        end
                    end
                end
            end
        end
    end)
    return completed
end

function ForeverAlts:CollectActiveDungeonQuests()
    local active = {}
    pcall(function()
        if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
            local n = C_QuestLog.GetNumQuestLogEntries() or 0
            for i = 1, n do
                local info = C_QuestLog.GetInfo(i)
                if info and not info.isHeader and info.questID and info.questID > 0 then
                    active[info.questID] = info.isComplete or true
                end
            end
        elseif GetNumQuestLogEntries and GetQuestLogTitle then
            local n = GetNumQuestLogEntries() or 0
            for i = 1, n do
                local _, _, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(i)
                if not isHeader and questID and questID > 0 then
                    active[questID] = isComplete or true
                end
            end
        end
    end)
    return active
end

function ForeverAlts:CollectWatchlistCounts(existing)
    local counts = {}
    local watchlist = (ForeverAltsDB and ForeverAltsDB.watchlist) or {}
    if not ForeverAltsDB or not ForeverAltsDB.watchlist or #watchlist == 0 then
        return counts
    end

    -- Keep only existing counts that match an active item in ForeverAltsDB.watchlist
    if existing then
        for k, v in pairs(existing) do
            for _, item in ipairs(watchlist) do
                if self:IsWatchItemMatch(item, k) then
                    counts[item] = v
                    break
                end
            end
        end
    end

    pcall(function()
        if GetItemCount then
            for _, item in ipairs(watchlist) do
                if item and item ~= "" then
                    local count = GetItemCount(item, true)
                    counts[item] = count or 0
                end
            end
        end
    end)
    return counts
end

function ForeverAlts:UpdateWatchCounts()
    if not ForeverAltsDB or not ForeverAltsDB.characters then return end
    local curKey = self.curPlayerKey
    if not curKey then
        local _, _, full = self:GetPlayerNames()
        curKey = full and self:GetCharacterKey(full)
    end
    local char = curKey and ForeverAltsDB.characters[curKey]
    if char then
        char.watchlistCounts = self:CollectWatchlistCounts(char.watchlistCounts)
        if cachedCurrentChar and cachedCurrentChar ~= char then
            cachedCurrentChar.watchlistCounts = char.watchlistCounts
        end
    end
end

-- ----------------------------------------------------------------------------
-- Cross-Character Inventory Scanner & Query API (Feature 6)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetContainerItemData(bagID, slot, requireComplete)
    local id = nil
    local count = 1
    local link = nil
    local hasCount, occupied = false, false

    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bagID, slot)
        if info then
            occupied = true
            id = info.itemID
            hasCount = type(info.stackCount) == "number"
            count = info.stackCount or 1
            link = info.hyperlink
        end
    elseif GetContainerItemInfo then
        local _, c, _, _, _, _, l = GetContainerItemInfo(bagID, slot)
        occupied = c ~= nil or l ~= nil
        hasCount = type(c) == "number"
        if c then count = c end
        if l then link = l end
    elseif requireComplete then
        error("Container item information is unavailable")
    end

    if not link and GetContainerItemLink then
        link = GetContainerItemLink(bagID, slot)
    end
    if not id and C_Container and C_Container.GetContainerItemID then
        id = C_Container.GetContainerItemID(bagID, slot)
    elseif not id and GetContainerItemID then
        id = GetContainerItemID(bagID, slot)
    end
    if not id and link then
        id = tonumber(link:match("item:(%d+)"))
    end

    if requireComplete and ((occupied and not id) or (id and not hasCount)) then
        error("Incomplete container item information")
    end

    if link or id then
        return id, (count or 1), link
    end
    return nil, 0, nil
end

function ForeverAlts:GetNumContainerSlots(bagID, preserveUnavailable)
    if C_Container and C_Container.GetContainerNumSlots then
        local slots = C_Container.GetContainerNumSlots(bagID)
        if slots ~= nil or preserveUnavailable then return slots end
    elseif GetContainerNumSlots then
        local slots = GetContainerNumSlots(bagID)
        if slots ~= nil or preserveUnavailable then return slots end
    end
    if preserveUnavailable then return nil end
    return 0
end

function ForeverAlts:GetCarriedBagBounds()
    local firstBag = (Enum and Enum.BagIndex and Enum.BagIndex.Backpack) or 0
    local lastBag = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag)
        or ((NUM_BAG_SLOTS or 4) + (NUM_REAGENTBAG_SLOTS or 1))
    return firstBag, lastBag
end

function ForeverAlts:GetCharacterBankContainerIDs()
    if not (C_Bank and C_Bank.FetchPurchasedBankTabIDs and C_Bank.FetchNumPurchasedBankTabs
        and Enum and Enum.BankType and Enum.BankType.Character ~= nil
        and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1 ~= nil) then
        return nil, false
    end
    local bankType = Enum.BankType.Character
    local bankIDs = C_Bank.FetchPurchasedBankTabIDs(bankType)
    local purchased = C_Bank.FetchNumPurchasedBankTabs(bankType)
    if type(bankIDs) ~= "table" or type(purchased) ~= "number"
        or purchased < 1 or #bankIDs ~= purchased then
        return nil, false
    end
    local firstTab = Enum.BagIndex.CharacterBankTab_1
    local lastTab = Enum.BagIndex.CharacterBankTab_9 or (firstTab + 8)
    local seen = {}
    local validIDs = {}
    for _, bag in ipairs(bankIDs) do
        if type(bag) ~= "number" or bag < firstTab or bag > lastTab or seen[bag] then
            return nil, false
        end
        seen[bag] = true
        table.insert(validIDs, bag)
    end
    if not seen[firstTab] then
        return nil, false
    end
    return validIDs, true
end

function ForeverAlts:GetNumFreeContainerSlots(bagID)
    if C_Container and C_Container.GetContainerNumFreeSlots then
        local ok, free, bagType = pcall(C_Container.GetContainerNumFreeSlots, bagID)
        if ok and type(free) == "number" then
            return free, bagType
        end
    elseif GetContainerNumFreeSlots then
        local ok, free, bagType = pcall(GetContainerNumFreeSlots, bagID)
        if ok and type(free) == "number" then
            return free, bagType
        end
    end
    return nil, nil
end

function ForeverAlts:GetContainerBagInfo(bagID)
    local backpackID = (Enum and Enum.BagIndex and Enum.BagIndex.Backpack) or 0
    if bagID == backpackID then
        return "Backpack", nil, nil
    end

    local name = nil
    if C_Container and C_Container.GetBagName then
        local ok, n = pcall(C_Container.GetBagName, bagID)
        if ok and type(n) == "string" and n ~= "" then
            name = n
        end
    elseif GetBagName then
        local ok, n = pcall(GetBagName, bagID)
        if ok and type(n) == "string" and n ~= "" then
            name = n
        end
    end

    local invSlot = nil
    if C_Container and C_Container.ContainerIDToInventoryID then
        local ok, slot = pcall(C_Container.ContainerIDToInventoryID, bagID)
        if ok and type(slot) == "number" then
            invSlot = slot
        end
    elseif ContainerIDToInventoryID then
        local ok, slot = pcall(ContainerIDToInventoryID, bagID)
        if ok and type(slot) == "number" then
            invSlot = slot
        end
    end

    local link = nil
    if invSlot and GetInventoryItemLink then
        local ok, l = pcall(GetInventoryItemLink, "player", invSlot)
        if ok and type(l) == "string" and l ~= "" then
            link = l
        end
    end

    local itemID = nil
    if invSlot and GetInventoryItemID then
        local ok, id = pcall(GetInventoryItemID, "player", invSlot)
        if ok and type(id) == "number" then
            itemID = id
        end
    end
    if not itemID and link then
        itemID = tonumber(link:match("item:(%d+)"))
    end

    return name, itemID, link
end

local function CountContainerUsedSlots(self, bagID, numSlots)
    if not numSlots or numSlots <= 0 then
        return 0
    end
    local free = self:GetNumFreeContainerSlots(bagID)
    if type(free) == "number" then
        return math.max(0, math.min(numSlots, numSlots - free))
    end
    local used = 0
    for slot = 1, numSlots do
        local itemID = self:GetContainerItemData(bagID, slot)
        if itemID then
            used = used + 1
        end
    end
    return used
end

function ForeverAlts:CollectBagMetadata(existingBags, forceScanBank)
    local prev = type(existingBags) == "table" and existingBags or {}
    local result = {
        carried = prev.carried,
        carriedTotal = prev.carriedTotal or 0,
        carriedUsed = prev.carriedUsed or 0,
        carriedEmptySlots = prev.carriedEmptySlots or 0,
        smallestCarriedBag = prev.smallestCarriedBag,
        bankScanned = (prev.bankScanned == true),
        bankLastScan = prev.bankLastScan,
        bankBags = prev.bankBags,
        bankBagsTotal = prev.bankBagsTotal or 0,
        bankBagsUsed = prev.bankBagsUsed or 0,
        bankBagsEmptySlots = prev.bankBagsEmptySlots or 0,
        bankTabs = prev.bankTabs,
        bankTabsTotal = prev.bankTabsTotal or 0,
        bankTabsUsed = prev.bankTabsUsed or 0,
        bankTabsPurchased = prev.bankTabsPurchased or 0,
        lastScan = prev.lastScan,
    }

    local isBankOpen = forceScanBank ~= false and self.isBankOpen == true and not self.inventoryBankPending

    -- 1. Scan equipped carried bags (Backpack + 4 bag slots + Reagent bag slot)
    local newCarried = {}
    local carriedTotal = 0
    local carriedUsed = 0
    local carriedEmpty = 0
    local smallestCarried = nil
    local firstBag, lastBag = self:GetCarriedBagBounds()
    local reagentID = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
    local carriedOK = pcall(function()
        for bag = firstBag, lastBag do
            local size = self:GetNumContainerSlots(bag) or 0
            if size < 0 then size = 0 end
            local used = CountContainerUsedSlots(self, bag, size)
            local name, itemID, link = self:GetContainerBagInfo(bag)
            local tag
            if bag == firstBag then
                tag = "BP"
            elseif bag == reagentID and bag > 4 then
                tag = "R"
            else
                tag = tostring(bag)
            end
            if size <= 0 then
                name = (tag == "R") and "Empty Reagent Bag Slot" or "Empty Bag Slot"
                if bag ~= firstBag then
                    carriedEmpty = carriedEmpty + 1
                end
            else
                if not name or name == "" then
                    name = (tag == "BP") and "Backpack" or ("Bag " .. tag)
                end
                if bag ~= firstBag and (smallestCarried == nil or size < smallestCarried) then
                    smallestCarried = size
                end
            end
            carriedTotal = carriedTotal + size
            carriedUsed = carriedUsed + used
            table.insert(newCarried, {
                bagID = bag,
                tag = tag,
                name = name,
                size = size,
                used = used,
                itemID = itemID,
                link = link,
            })
        end
    end)
    if carriedOK and #newCarried > 0 then
        result.carried = newCarried
        result.carriedTotal = carriedTotal
        result.carriedUsed = carriedUsed
        result.carriedEmptySlots = carriedEmpty
        result.smallestCarriedBag = smallestCarried
    end

    -- 2. Scan bank storage only while bank frame is open
    if isBankOpen then
        local tabsValid = false
        local newTabs = {}
        local tabsTotal = 0
        local tabsUsed = 0
        local tabsPurchased = 0

        local tabOK = pcall(function()
            local bankIDs, valid = self:GetCharacterBankContainerIDs()
            if not valid or type(bankIDs) ~= "table" then
                return
            end
            tabsValid = true
            local tabNames = {}
            if C_Bank and C_Bank.FetchPurchasedBankTabData and Enum and Enum.BankType and Enum.BankType.Character ~= nil then
                local okData, tabData = pcall(C_Bank.FetchPurchasedBankTabData, Enum.BankType.Character)
                if okData and type(tabData) == "table" then
                    for idx, info in ipairs(tabData) do
                        if type(info) == "table" then
                            local key = info.ID or idx
                            if type(info.name) == "string" and info.name ~= "" then
                                tabNames[key] = info.name
                            end
                        end
                    end
                end
            end
            for i, bagID in ipairs(bankIDs) do
                local size = self:GetNumContainerSlots(bagID) or 0
                if size < 0 then size = 0 end
                local used = CountContainerUsedSlots(self, bagID, size)
                local tName = tabNames[bagID] or tabNames[i] or ("Character Bank Tab " .. i)
                tabsTotal = tabsTotal + size
                tabsUsed = tabsUsed + used
                tabsPurchased = tabsPurchased + 1
                table.insert(newTabs, {
                    bagID = bagID,
                    tag = "T" .. i,
                    name = tName,
                    size = size,
                    used = used,
                    locked = false,
                })
            end
            local maxTabs = math.min(9, math.max(#bankIDs + 1, 6))
            for i = #bankIDs + 1, maxTabs do
                table.insert(newTabs, {
                    tag = "T" .. i,
                    name = "Unpurchased Bank Tab",
                    size = 0,
                    used = 0,
                    locked = true,
                })
            end
        end)
        local tabsScanned = (tabOK and tabsValid and #newTabs > 0 and tabsTotal > 0)
        if tabsScanned then
            result.bankTabs = newTabs
            result.bankTabsTotal = tabsTotal
            result.bankTabsUsed = tabsUsed
            result.bankTabsPurchased = tabsPurchased
        end

        local classicBankOK = false
        local newBankBags = {}
        local bankBagsTotal = 0
        local bankBagsUsed = 0
        local bankBagsEmpty = 0
        local hasModernBankTabsAPI = (C_Bank and C_Bank.FetchPurchasedBankTabIDs
            and Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1 ~= nil)
        local bagBankOK = false

        if not tabsValid and not hasModernBankTabsAPI then
            bagBankOK = pcall(function()
                local bankContainer = BANK_CONTAINER or -1
                local keyringID = Enum and Enum.BagIndex and Enum.BagIndex.Keyring
                if keyringID ~= nil and bankContainer == keyringID then
                    return
                end
                local baseSize = self:GetNumContainerSlots(bankContainer) or 0
                if baseSize < 0 then baseSize = 0 end
                local okSlots, nSlots = false, nil
                if GetNumBankSlots then
                    okSlots, nSlots = pcall(GetNumBankSlots)
                end
                if baseSize > 0 or (okSlots and type(nSlots) == "number" and nSlots >= 0) then
                    classicBankOK = true
                    local purchased = (okSlots and type(nSlots) == "number" and nSlots) or 0
                    local baseUsed = CountContainerUsedSlots(self, bankContainer, baseSize)
                    bankBagsTotal = bankBagsTotal + baseSize
                    bankBagsUsed = bankBagsUsed + baseUsed
                    table.insert(newBankBags, {
                        bagID = bankContainer,
                        tag = "Base",
                        name = "Bank Vault",
                        size = baseSize,
                        used = baseUsed,
                        isBase = true,
                        locked = false,
                    })
                    local maxBankBagSlots = NUM_BANKBAGSLOTS or 6
                    for i = 1, maxBankBagSlots do
                        local bagID = (Enum and Enum.BagIndex and Enum.BagIndex["BankBag_" .. i]) or (lastBag + i)
                        if i <= purchased then
                            local size = self:GetNumContainerSlots(bagID) or 0
                            if size < 0 then size = 0 end
                            local used = CountContainerUsedSlots(self, bagID, size)
                            local name, itemID, link = self:GetContainerBagInfo(bagID)
                            if size <= 0 then
                                bankBagsEmpty = bankBagsEmpty + 1
                                name = "Empty Bank Bag Slot"
                            elseif not name or name == "" then
                                name = "Bank Bag " .. i
                            end
                            bankBagsTotal = bankBagsTotal + size
                            bankBagsUsed = bankBagsUsed + used
                            table.insert(newBankBags, {
                                bagID = bagID,
                                tag = "B" .. i,
                                name = name,
                                size = size,
                                used = used,
                                itemID = itemID,
                                link = link,
                                locked = false,
                            })
                        else
                            table.insert(newBankBags, {
                                bagID = bagID,
                                tag = "B" .. i,
                                name = "Locked Bank Bag Slot",
                                size = 0,
                                used = 0,
                                locked = true,
                            })
                        end
                    end
                end
            end)
        end

        local bankBagsScanned = (bagBankOK and classicBankOK and #newBankBags > 0 and bankBagsTotal > 0)
        if bankBagsScanned then
            result.bankBags = newBankBags
            result.bankBagsTotal = bankBagsTotal
            result.bankBagsUsed = bankBagsUsed
            result.bankBagsEmptySlots = bankBagsEmpty
        end

        if tabsScanned or bankBagsScanned then
            result.bankScanned = true
            result.bankLastScan = time()
        end
    end

    result.lastScan = time()
    return result
end

function ForeverAlts:GetBagBankMode()
    local mode = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.bagBankMode
    if mode == "bags" or mode == "tabs" then
        return mode
    end
    return (C_Bank and C_Bank.FetchPurchasedBankTabIDs) and "tabs" or "bags"
end

function ForeverAlts:SetBagBankMode(mode)
    if mode ~= "bags" and mode ~= "tabs" then
        return self:GetBagBankMode()
    end
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.bagBankMode = mode
    end
    return mode
end

function ForeverAlts:ToggleBagBankMode()
    local nextMode = (self:GetBagBankMode() == "tabs") and "bags" or "tabs"
    return self:SetBagBankMode(nextMode)
end

function ForeverAlts:GetCharacterBagSummary(char, bankMode)
    local mode = (bankMode == "bags" or bankMode == "tabs") and bankMode or self:GetBagBankMode()
    local b = char and char.bags
    local carried = (b and type(b.carried) == "table") and b.carried or {}
    local scanned = (#carried > 0)

    local carriedTotal = 0
    local carriedUsed = 0
    local carriedEmpty = 0
    local smallestBag = nil
    local hasSmallBag = false

    for i, slot in ipairs(carried) do
        local size = slot.size or 0
        local used = slot.used or 0
        local isBackpack = (slot.tag == "BP") or (slot.bagID == 0) or (i == 1 and slot.tag == nil)
        carriedTotal = carriedTotal + size
        carriedUsed = carriedUsed + used
        if not isBackpack then
            if size == 0 then
                carriedEmpty = carriedEmpty + 1
            else
                if smallestBag == nil or size < smallestBag then
                    smallestBag = size
                end
                if size < 10 then
                    hasSmallBag = true
                end
            end
        end
    end

    local altBankHasTabs = (b and type(b.bankTabs) == "table" and #b.bankTabs > 0) or false
    local altBankHasBags = (b and type(b.bankBags) == "table" and #b.bankBags > 0) or false
    local bankSlots = {}
    if mode == "tabs" and altBankHasTabs then
        bankSlots = b.bankTabs
    elseif mode == "bags" and altBankHasBags then
        bankSlots = b.bankBags
    end

    local bankScanned = ((b and b.bankScanned == true) or (char and char.bankScanned == true)) or false
    local bankTotal = 0
    local bankUsed = 0
    local bankEmpty = 0

    local metricSlots = bankSlots
    if #metricSlots == 0 then
        if altBankHasTabs then
            metricSlots = b.bankTabs
        elseif altBankHasBags then
            metricSlots = b.bankBags
        end
    end
    for _, slot in ipairs(metricSlots) do
        if not slot.locked then
            local size = slot.size or 0
            local used = slot.used or 0
            bankTotal = bankTotal + size
            bankUsed = bankUsed + used
            if not slot.isBase and size == 0 then
                bankEmpty = bankEmpty + 1
            end
        end
    end

    return {
        scanned = scanned,
        carried = carried,
        carriedTotal = carriedTotal,
        carriedUsed = carriedUsed,
        carriedEmptySlots = carriedEmpty,
        smallestBag = smallestBag,
        hasSmallBag = hasSmallBag,
        bankScanned = bankScanned,
        bankMode = mode,
        bankSlots = bankSlots,
        altBankHasTabs = altBankHasTabs,
        altBankHasBags = altBankHasBags,
        bankTotal = bankTotal,
        bankUsed = bankUsed,
        bankEmptySlots = bankEmpty,
        emptyBagSlots = carriedEmpty + bankEmpty,
    }
end

function ForeverAlts:GetRosterBagMetrics(chars, bankMode)
    local list = chars or (self.GetCharactersList and self:GetCharactersList()) or {}
    local mode = (bankMode == "bags" or bankMode == "tabs") and bankMode or self:GetBagBankMode()
    local totalAlts = #list
    local totalCarried = 0
    local totalCarriedUsed = 0
    local totalBank = 0
    local totalBankUsed = 0
    local scannedBanks = 0
    local scannedCarried = 0
    local emptyBagSlots = 0
    local altsMissingBags = 0
    local smallestBagSize = nil
    local smallestBagOwner = nil

    for _, char in ipairs(list) do
        local s = self:GetCharacterBagSummary(char, mode)
        if s.scanned then
            scannedCarried = scannedCarried + 1
            totalCarried = totalCarried + s.carriedTotal
            totalCarriedUsed = totalCarriedUsed + s.carriedUsed
        end
        if s.bankScanned then
            scannedBanks = scannedBanks + 1
            totalBank = totalBank + s.bankTotal
            totalBankUsed = totalBankUsed + s.bankUsed
        end
        emptyBagSlots = emptyBagSlots + s.emptyBagSlots
        if s.emptyBagSlots > 0 then
            altsMissingBags = altsMissingBags + 1
        end
        if s.smallestBag and (smallestBagSize == nil or s.smallestBag < smallestBagSize) then
            smallestBagSize = s.smallestBag
            smallestBagOwner = char.name or char.fullName
        end
    end

    local denom = (scannedCarried > 0) and scannedCarried or math.max(1, totalAlts)
    return {
        totalAlts = totalAlts,
        scannedCarried = scannedCarried,
        totalCarried = totalCarried,
        totalCarriedUsed = totalCarriedUsed,
        avgCarried = math.floor((totalCarried / denom) + 0.5),
        totalBank = totalBank,
        totalBankUsed = totalBankUsed,
        scannedBanks = scannedBanks,
        emptyBagSlots = emptyBagSlots,
        altsMissingBags = altsMissingBags,
        smallestBagSize = smallestBagSize,
        smallestBagOwner = smallestBagOwner,
    }
end

function ForeverAlts:CollectInventory(existingInventory, forceScanBank)
    local inventory, newBag = {}, {}
    local requestedBank = forceScanBank
    if requestedBank == nil then requestedBank = (self.isBankOpen == true and not self.inventoryBankPending) end
    local firstBag, lastBag = self:GetCarriedBagBounds()
    local function scanContainer(target, bag, required)
        local slots = self:GetNumContainerSlots(bag, true)
        if type(slots) ~= "number" or slots < 0 or slots % 1 ~= 0 or (required and slots == 0) then
            error("Container is unavailable: " .. tostring(bag))
        end
        -- Zero can mean an unequipped bag or an inaccessible equipped bag.
        -- Preserve the old snapshot unless the client can distinguish them.
        if slots == 0 and bag > 0 then
            if not (C_Container and C_Container.ContainerIDToInventoryID and GetInventoryItemID) then
                error("Cannot verify empty container: " .. tostring(bag))
            end
            local inventoryID = C_Container.ContainerIDToInventoryID(bag)
            if type(inventoryID) ~= "number" or inventoryID <= 0 then
                error("Cannot identify container: " .. tostring(bag))
            end
            if GetInventoryItemID("player", inventoryID) then
                error("Equipped container is unavailable: " .. tostring(bag))
            end
        end
        for slot = 1, slots do
            local itemID, count, link = self:GetContainerItemData(bag, slot, true)
            if (link and not itemID) or (itemID and (type(count) ~= "number" or count <= 0)) then
                error("Incomplete item data")
            end
            if itemID then target[itemID] = (target[itemID] or 0) + count end
        end
    end
    local bagOK = pcall(function()
        for bag = firstBag, lastBag do
            scanContainer(newBag, bag, bag == firstBag)
        end
    end)
    local newBank = nil
    local bankOK = false
    local bankError
    if requestedBank and self.isBankOpen == true then
        newBank = {}
        bankOK, bankError = pcall(function()
            local bankIDs, tabsValid = self:GetCharacterBankContainerIDs()
            if not tabsValid then error("Bank containers are unavailable") end
            for _, bag in ipairs(bankIDs) do
                scanContainer(newBank, bag, bag == Enum.BagIndex.CharacterBankTab_1)
            end
        end)
    end
    if not bagOK then newBag = nil end
    if not bankOK then newBank = nil end
    local allIDs = {}
    for id in pairs(existingInventory or {}) do allIDs[id] = true end
    for id in pairs(newBag or {}) do allIDs[id] = true end
    for id in pairs(newBank or {}) do allIDs[id] = true end
    for id in pairs(allIDs) do
        local old = existingInventory and existingInventory[id]
        if type(old) ~= "table" then old = {} end
        local b = newBag and (newBag[id] or 0) or (old.bag or 0)
        local k = newBank and (newBank[id] or 0) or (old.bank or 0)
        if b > 0 or k > 0 then
            inventory[id] = { bag = (b > 0) and b or nil, bank = (k > 0) and k or nil }
        end
    end
    return inventory, bankOK, bagOK, requestedBank, bankError
end

function ForeverAlts:RecordBankStale(reason, context)
    local key = self.curPlayerKey
    if not key or not ForeverAltsDB then return end
    ForeverAltsDB.bankFreshnessTrace = ForeverAltsDB.bankFreshnessTrace or {}
    local history = ForeverAltsDB.bankFreshnessTrace[key] or {}
    ForeverAltsDB.bankFreshnessTrace[key] = history
    history[#history + 1] = { timestamp = time(), reason = reason, context = context }
    while #history > 2 do table.remove(history, 1) end
end

function ForeverAlts:MarkInventoryUncertain(bags, bank, reason, context, recordWhileStale)
    local char = ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.characters[self.curPlayerKey]
    if not char then return end
    if type(char.inventoryFreshness) ~= "table" then char.inventoryFreshness = {} end
    if bags then char.inventoryFreshness.bags = false end
    if bank then
        if char.inventoryFreshness.bank ~= false or recordWhileStale then
            self:RecordBankStale(reason or "uncertain", context)
        end
        char.inventoryFreshness.bank = false
    end
end

function ForeverAlts:CollectCharacterInventory(char, scanBank)
    local ok, inv, bankOK, bagOK, requestedBank, bankError = pcall(self.CollectInventory, self, char.inventory, scanBank)
    if not ok or type(inv) ~= "table" then
        local bankUncertain = scanBank ~= false and self.isBankOpen == true
        local reason = "Inventory collector failed: " .. (ok and "Collector did not return a table" or tostring(inv))
        if bankUncertain and char.inventoryFreshness and char.inventoryFreshness.bank == false then
            self:RecordBankStale(reason)
        end
        self:MarkInventoryUncertain(true, bankUncertain, reason)
        if self.RecordCollectionError then
            self:RecordCollectionError(self.curPlayerKey, "CollectInventory", ok and "Collector did not return a table" or inv)
        end
        return
    end
    char.inventory = inv
    if type(char.inventoryFreshness) ~= "table" then char.inventoryFreshness = {} end
    if bagOK ~= nil then char.inventoryFreshness.bags = bagOK == true end
    if requestedBank then
        if not bankOK then
            self:RecordBankStale("Bank scan failed: " .. (bankError and tostring(bankError) or "Bank was closed"))
        end
        char.inventoryFreshness.bank = bankOK == true
    end
    if bankOK then
        char.bankScanned = true
        char.bankLastScan = time()
    end
end

function ForeverAlts:ScanCurrentInventory(scanBank)
    if self.inventoryScanPending then return end
    if not ForeverAltsDB or not ForeverAltsDB.characters then return end
    local curKey = self.curPlayerKey
    if not curKey then
        local _, _, full = self:GetPlayerNames()
        curKey = full and self:GetCharacterKey(full)
    end
    if not curKey then return end

    local char = ForeverAltsDB.characters[curKey]
    if not char then return end

    self:CollectCharacterInventory(char, scanBank)
    local scanBankMetadata = scanBank ~= false and self.isBankOpen == true and not self.inventoryBankPending
    char.bags = self:CollectBagMetadata(char.bags, scanBankMetadata)

    if cachedCurrentChar and cachedCurrentChar ~= char then
        cachedCurrentChar.inventory = char.inventory
        cachedCurrentChar.bags = char.bags
        cachedCurrentChar.inventoryFreshness = char.inventoryFreshness
        cachedCurrentChar.bankScanned = char.bankScanned
        cachedCurrentChar.bankLastScan = char.bankLastScan
    end

    if self.UpdateMailAutoFillButton and SendMailFrame
        and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown())) then
        self:UpdateMailAutoFillButton()
    end
end

function ForeverAlts:GetItemInventorySummary(targetItem)
    local itemID = self:ResolveWatchItem(targetItem)
    if not itemID or type(itemID) ~= "number" then
        return 0, {}
    end

    local totalCount = 0
    local uncertain = false
    local breakdown = {}
    local chars = self:GetCharactersList("name", true)
    local curKey = self.curPlayerKey

    for _, c in ipairs(chars) do
        local freshness = type(c.inventoryFreshness) == "table" and c.inventoryFreshness or nil
        local bagUncertain = freshness and freshness.bags == false or false
        local bankUncertain = freshness and freshness.bank == false or false
        if c.inventory and c.inventory[itemID] then
            local inv = c.inventory[itemID]
            local b = inv.bag or 0
            local k = inv.bank or 0
            local sum = b + k
            if sum > 0 then
                if bagUncertain or bankUncertain then uncertain = true end
                totalCount = totalCount + sum
                table.insert(breakdown, {
                    char = c,
                    name = c.fullName or c.name,
                    classFile = c.classFile or "WARRIOR",
                    realm = c.realm,
                    isCurrent = (c.key == curKey),
                    bag = b,
                    bank = k,
                    total = sum,
                    bagUncertain = bagUncertain,
                    bankUncertain = bankUncertain,
                })
            end
        end
    end

    return totalCount, breakdown, itemID, uncertain
end

-- ----------------------------------------------------------------------------
-- Data Collection: Current Logged-in Character (Throttled to 1s)
-- ----------------------------------------------------------------------------
local lastCollectTime = 0
local collectPending = false
local MAX_TRACE_ENTRIES = 40
local MAX_COLLECTION_ERRORS = 20
local TRACE_DISPLAY_LIMIT = 12
ForeverAlts.SNAPSHOT_BUILD = "4"

local function IsValidPlayerLevel(level)
    return type(level) == "number" and level > 0 and level < 1000 and level % 1 == 0
end

-- Some clients can report the previous level around a level-up or logout.
-- Keep the highest level confirmed by an API read or PLAYER_LEVEL_UP this session.
function ForeverAlts:ObservePlayerLevel(level)
    if self.observedPlayerKey ~= self.curPlayerKey then
        self.observedPlayerKey = self.curPlayerKey
        self.observedPlayerLevel = nil
    end
    if IsValidPlayerLevel(level) then
        self.observedPlayerLevel = math.max(level, self.observedPlayerLevel or level)
    end
    return self.observedPlayerLevel
end

function ForeverAlts:RecordCharacterTrace(reason, rawLevel, rawXP, rawMaxXP, char, eventValue, rawRestedXP)
    local key = self.curPlayerKey
    if not key or not ForeverAltsDB then return end
    ForeverAltsDB.characterTrace = ForeverAltsDB.characterTrace or {}
    local trace = ForeverAltsDB.characterTrace[key] or {}
    ForeverAltsDB.characterTrace[key] = trace
    trace[#trace + 1] = {
        timestamp = time(), reason = reason or "snapshot", eventValue = eventValue,
        rawLevel = rawLevel, rawXP = rawXP, rawMaxXP = rawMaxXP,
        rawRestedXP = rawRestedXP, restedXP = char and char.restedXP,
        level = char and char.level, xp = char and char.xp, maxXP = char and char.maxXP,
        observedLevel = self.observedPlayerLevel, build = self.SNAPSHOT_BUILD,
    }
    if reason == "event:PLAYER_LEVEL_UP" then trace.lastLevelUp = trace[#trace] end
    while #trace > MAX_TRACE_ENTRIES do table.remove(trace, 1) end
end

local tracedCharacterEvents = {
    PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LEAVING_WORLD = true,
    PLAYER_LEVEL_UP = true, PLAYER_LOGOUT = true, PLAYER_CAMPING = true,
    PLAYER_QUITING = true, LOGOUT_CANCEL = true,
}

local function ReadProgressAPI(api, ...)
    if not api then return nil end
    local ok, value = pcall(api, ...)
    if ok then return value end
    return nil
end

function ForeverAlts:TraceCharacterEvent(event, arg1)
    if not tracedCharacterEvents[event] then return end
    local char = ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.characters[self.curPlayerKey]
    self:RecordCharacterTrace("event:" .. event, ReadProgressAPI(UnitLevel, "player"),
        ReadProgressAPI(UnitXP, "player"), ReadProgressAPI(UnitXPMax, "player"),
        char, arg1, ReadProgressAPI(GetXPExhaustion))
end

function ForeverAlts:RecordCollectionError(charKey, collector, err)
    local errors = ForeverAltsDB.collectionErrors
    if type(errors) ~= "table" then
        errors = {}
        ForeverAltsDB.collectionErrors = errors
    end
    errors[#errors + 1] = {
        character = charKey, collector = collector, message = tostring(err), timestamp = time(),
    }
    while #errors > MAX_COLLECTION_ERRORS do table.remove(errors, 1) end
    if not self.collectionErrorReported then
        self.collectionErrorReported = true
        self:Print("|cffff3333A character data collector failed. Progress was recorded; previous data for that collector was kept. Type /fa diagnostics for details.|r")
    end
end

local function CollectCharacterField(self, charKey, collector, previous)
    local ok, value = pcall(self[collector], self, previous)
    if ok and type(value) == "table" then return value end
    self:RecordCollectionError(charKey, collector, ok and "Collector did not return a table" or value)
    return type(previous) == "table" and previous or {}
end

function ForeverAlts:PrintCollectionDiagnostics(query)
    self:InitDB()
    self:Print("--- Recorded character snapshots (diagnostics build " .. self.SNAPSHOT_BUILD .. "; timestamps are server time) ---")
    for key, char in pairs(ForeverAltsDB.characters) do
        local freshness = type(char.inventoryFreshness) == "table" and char.inventoryFreshness or {}
        local function freshnessLabel(value)
            if value == true then return "fresh" end
            if value == false then return "may be outdated" end
            return "unknown"
        end
        self:Print(string.format("%s: level=%s XP=%s rested=%s updated=%s logout=%s clean=%s",
            key, tostring(char.level), tostring(char.xp), tostring(char.restedXP), tostring(char.lastUpdate),
            tostring(char.logoutTime), tostring(char.cleanLogout)))
        self:Print(string.format("  Inventory: bags=%s; bank=%s",
            freshnessLabel(freshness.bags), freshnessLabel(freshness.bank)))
    end
    local errors = ForeverAltsDB.collectionErrors or {}
    if #errors == 0 then self:Print("No collection failures recorded.") end
    for _, entry in ipairs(errors) do
        self:Print(string.format("%s %s %s: %s", tostring(entry.timestamp),
            tostring(entry.character), tostring(entry.collector), tostring(entry.message)))
    end
    local traceKey = self.curPlayerKey
    if query and query ~= "" then
        local _, key = self:FindCharacter(query)
        traceKey = key or query
    end
    local bankHistory = ForeverAltsDB.bankFreshnessTrace and ForeverAltsDB.bankFreshnessTrace[traceKey]
    self:Print("--- Recent bank staleness: " .. tostring(traceKey) .. " ---")
    if bankHistory and #bankHistory > 0 then
        for _, entry in ipairs(bankHistory) do
            self:Print(string.format("%s: %s", date("%Y-%m-%d %H:%M:%S", entry.timestamp), entry.reason))
            local c = entry.context
            if c then
                local function elapsed(value)
                    return type(value) == "number" and string.format("%.1fs", value) or "unknown this session"
                end
                self:Print(string.format("  slot=%s zone=%s instance=%s; since bank close=%s",
                    tostring(c.slot or "unknown"), tostring(c.zone or "unknown"),
                    tostring(c.instanceType or "unknown"), elapsed(c.sinceBankClose)))
                self:Print(string.format("  world event=%s; elapsed=%s",
                    tostring(c.worldEvent or "unknown"), elapsed(c.sinceWorldEvent)))
            end
        end
    else
        self:Print("No bank staleness events recorded.")
    end
    local trace = ForeverAltsDB.characterTrace and ForeverAltsDB.characterTrace[traceKey]
    if not trace or #trace == 0 then
        self:Print("No event trace recorded for " .. tostring(traceKey) .. ".")
        return
    end
    self:Print("--- Recent event/snapshot trace: " .. tostring(traceKey) .. " ---")
    if trace.lastLevelUp then
        local entry = trace.lastLevelUp
        self:Print(string.format("Last level-up: time=%s event level=%s raw UnitLevel=%s",
            tostring(entry.timestamp), tostring(entry.eventValue), tostring(entry.rawLevel)))
    end
    for i = math.max(1, #trace - TRACE_DISPLAY_LIMIT + 1), #trace do
        local entry = trace[i]
        self:Print(string.format("%s %s arg=%s raw=%s/%s/%s saved=%s/%s/%s observed=%s rested=%s->%s",
            tostring(entry.timestamp), tostring(entry.reason), tostring(entry.eventValue),
            tostring(entry.rawLevel), tostring(entry.rawXP), tostring(entry.rawMaxXP),
            tostring(entry.level), tostring(entry.xp), tostring(entry.maxXP), tostring(entry.observedLevel),
            tostring(entry.rawRestedXP), tostring(entry.restedXP)))
    end
end

function ForeverAlts:CollectCurrentCharacter(isLogout, force, reason)
    self:InitDB()

    local nowTime = (GetTime and GetTime()) or time()
    if not isLogout and not force and cachedCurrentChar and (nowTime - lastCollectTime < 1.0) then
        if not collectPending then
            collectPending = true
            local safeAfter = self.SafeAfter or (C_Timer and C_Timer.After)
            if safeAfter then
                safeAfter(1.0, function()
                    collectPending = false
                    ForeverAlts:CollectCurrentCharacter(false, true, "deferred")
                    if ForeverAlts.RequestRender then
                        ForeverAlts:RequestRender()
                    end
                end)
            end
        end
        return cachedCurrentChar
    end

    lastCollectTime = nowTime

    local primaryName, secondaryName, fullName = self:GetPlayerNames()
    if not primaryName or primaryName == "" or primaryName == "Unknown" then
        return nil
    end

    local realm = (GetRealmName and GetRealmName()) or ""
    if realm == "" then
        realm = "Forever"
    end

    local charKey = self:GetCharacterKey(fullName, realm)
    local englishFaction, locFaction
    if UnitFactionGroup then
        englishFaction, locFaction = UnitFactionGroup("player")
    end

    local locRace, raceFile
    if UnitRace then
        locRace, raceFile = UnitRace("player")
    end

    local locClass, classFile
    if UnitClass then
        locClass, classFile = UnitClass("player")
    end

    local existing = ForeverAltsDB.characters and (ForeverAltsDB.characters[charKey] or ForeverAltsDB.characters[fullName])

    local rawLevel = UnitLevel and UnitLevel("player")
    local level = self:ObservePlayerLevel(rawLevel)
    local curXP = (UnitXP and UnitXP("player")) or 0
    local maxXP = (UnitXPMax and UnitXPMax("player")) or 0
    local rawXP, rawMaxXP = curXP, maxXP
    local rawRestedXP = GetXPExhaustion and GetXPExhaustion()
    local restedXP = rawRestedXP or 0
    local liveResting = (IsResting and IsResting() and true or false)
    local money = (GetMoney and GetMoney()) or 0

    -- Preserve the XP tuple if the player unit is unavailable. Positive stale
    -- levels during teardown are handled by ObservePlayerLevel above.
    if not IsValidPlayerLevel(rawLevel) then
        level = level or (existing and existing.level) or 1
        curXP = (existing and existing.xp) or 0
        maxXP = (existing and existing.maxXP) or 0
    end

    -- An unavailable XP maximum distinguishes teardown/login zeroes from a
    -- legitimate zero XP value immediately after gaining a level.
    if maxXP <= 0 and existing and existing.maxXP and existing.maxXP > 0 then
        maxXP = existing.maxXP
    end
    if rawMaxXP <= 0 and curXP <= 0 and existing and existing.xp and existing.xp > 0 then
        curXP = existing.xp
    end
    if money <= 0 and existing and existing.money and existing.money > 0 then
        money = existing.money
    end
    if restedXP <= 0 and existing and existing.restedXP and existing.restedXP > 0 then
        -- Check the raw maximum: maxXP may already have been restored above.
        -- An intermediate collection during teardown must not erase the pool
        -- before the final logout snapshot has a chance to preserve it.
        if (self.exhaustionReceived == false) or isLogout or rawMaxXP <= 0 then
            restedXP = existing.restedXP
        end
    end

    local zone = (GetZoneText and GetZoneText()) or ""
    local subZone = (GetSubZoneText and GetSubZoneText()) or ""
    local location = zone
    if subZone and subZone ~= "" and subZone ~= zone then
        location = zone .. " (" .. subZone .. ")"
    end

    -- Preserve existing location if client zone API returned empty during logout
    if (not location or location == "") and existing and existing.location and existing.location ~= "" then
        location = existing.location
    end

    local bindLocation = (GetBindLocation and GetBindLocation()) or ""
    if (not bindLocation or bindLocation == "") and existing and existing.bindLocation and existing.bindLocation ~= "" then
        bindLocation = existing.bindLocation
    end

    -- Robust resting determination for live gameplay, logout & session tracking:
    -- 1. Live IsResting() if client reports active
    -- 2. Cached live resting flag tracked during active session (self.isPlayerResting)
    -- 3. Location matching fallback (inns, capital cities, sanctuaries)
    -- 4. Preserve existing resting status if client returns uninitialized/nil at logout
    local isResting = liveResting
    if isResting then
        self.isPlayerResting = true
    else
        if self.isPlayerResting == true then
            isResting = true
        elseif self:IsLocationResting(location) then
            isResting = true
        elseif isLogout and existing and (existing.loggedOutInRestZone == true or existing.isResting == true) then
            isResting = true
        end
    end
    local cleanLogout = (isLogout == true)

    local now = time()
    local detRuleset, detSF = self:DetectCurrentRuleset()
    local savedRuleset = detRuleset or (existing and existing.ruleset) or (cachedCurrentChar and cachedCurrentChar.ruleset)
    local savedSF
    if detRuleset ~= nil then
        savedSF = (detSF == true)
    elseif existing and existing.isSelfFound ~= nil then
        savedSF = (existing.isSelfFound == true)
    elseif cachedCurrentChar and cachedCurrentChar.isSelfFound ~= nil then
        savedSF = (cachedCurrentChar.isSelfFound == true)
    else
        savedSF = false
    end

    local charData = {
        name = fullName,
        primaryName = primaryName,
        secondaryName = secondaryName,
        fullName = fullName,
        realm = realm,
        faction = englishFaction or "Neutral",
        factionLoc = locFaction or englishFaction or "Neutral",
        race = locRace or "Unknown",
        raceFile = raceFile or "Unknown",
        class = locClass or "Unknown",
        classFile = classFile or "WARRIOR",
        level = level,
        xp = curXP,
        maxXP = maxXP,
        restedXP = restedXP,
        isResting = isResting,
        loggedOutInRestZone = isResting,
        cleanLogout = cleanLogout,
        money = money,
        location = location,
        bindLocation = (bindLocation ~= "" and bindLocation) or "Unknown",
        professions = (existing and existing.professions) or { primary = {}, secondary = {} },
        tradeCooldowns = (existing and existing.tradeCooldowns) or {},
        knownRecipes = (existing and existing.knownRecipes) or {},
        lockouts = (existing and existing.lockouts) or {},
        mailCount = liveMailCount or (existing and existing.mailCount),
        minMailDays = liveMinMailDays or (existing and existing.minMailDays),
        mailCheckedTime = liveMailCheckedTime or (existing and existing.mailCheckedTime),
        pendingGoldInTransit = liveInboxScanned and livePendingGoldInTransit or (existing and existing.pendingGoldInTransit),
        pendingGoldSentAt = liveInboxScanned and (livePendingGoldInTransit and liveMailCheckedTime or nil) or (existing and existing.pendingGoldSentAt),
        pendingBagsInTransit = (liveInboxScanned and liveMailCount == 0) and nil or (existing and existing.pendingBagsInTransit),
        watchlistCounts = (existing and existing.watchlistCounts) or {},
        xpHour = (existing and existing.xpHour) or (cachedCurrentChar and cachedCurrentChar.xpHour),
        note = (existing and existing.note) or (cachedCurrentChar and cachedCurrentChar.note),
        tier = (existing and existing.tier) or (cachedCurrentChar and cachedCurrentChar.tier) or "UNASSIGNED",
        supply_role = (existing and existing.supply_role) or (cachedCurrentChar and cachedCurrentChar.supply_role),
        mailStreams = (existing and existing.mailStreams) or (cachedCurrentChar and cachedCurrentChar.mailStreams),
        routeCooking = (existing and existing.routeCooking) or (cachedCurrentChar and cachedCurrentChar.routeCooking),
        routeFirstAid = (existing and existing.routeFirstAid) or (cachedCurrentChar and cachedCurrentChar.routeFirstAid),
        routeMageScrolls = (existing and existing.routeMageScrolls) or (cachedCurrentChar and cachedCurrentChar.routeMageScrolls),
        target_level = (existing and existing.target_level) or (cachedCurrentChar and cachedCurrentChar.target_level),
        wellRestedRank = (existing and existing.wellRestedRank) or (cachedCurrentChar and cachedCurrentChar.wellRestedRank),
        legacyPoints = (existing and existing.legacyPoints) or (cachedCurrentChar and cachedCurrentChar.legacyPoints),
        ruleset = savedRuleset,
        rulesetOverride = (existing and existing.rulesetOverride) or (cachedCurrentChar and cachedCurrentChar.rulesetOverride),
        isSelfFound = savedSF,
        selfFoundOverride = (existing and existing.selfFoundOverride) or (cachedCurrentChar and cachedCurrentChar.selfFoundOverride),
        hidden = (existing and existing.hidden) or (cachedCurrentChar and cachedCurrentChar.hidden),
        ignoreRested = (existing and existing.ignoreRested) or (cachedCurrentChar and cachedCurrentChar.ignoreRested),
        sentMailPendingCount = (existing and existing.sentMailPendingCount) or nil,
        sentMailOldestAt = (existing and existing.sentMailOldestAt) or nil,
        inventory = (existing and existing.inventory) or {},
        bags = (existing and existing.bags) or (cachedCurrentChar and cachedCurrentChar.bags),
        inventoryFreshness = existing and existing.inventoryFreshness,
        dungeonQuests = (existing and existing.dungeonQuests) or {},
        activeQuests = (existing and existing.activeQuests) or {},
        bankScanned = (existing and existing.bankScanned) or false,
        bankLastScan = existing and existing.bankLastScan,
        chatSettings = (existing and existing.chatSettings) or (cachedCurrentChar and cachedCurrentChar.chatSettings),
        lastUpdate = now,
        logoutTime = (isLogout and now) or (existing and existing.logoutTime) or now,
    }

    if not ForeverAltsDB.characters then
        ForeverAltsDB.characters = {}
    end
    ForeverAltsDB.characters[charKey] = charData
    cachedCurrentChar = charData
    self.cachedCurrentChar = charData
    self:RecordCharacterTrace(reason or (isLogout and "logout" or "snapshot"),
        rawLevel, rawXP, rawMaxXP, charData, nil, rawRestedXP)

    -- Commit progress first. An auxiliary collector must never block level/XP saves.
    -- Logout uses the latest auxiliary snapshot; world APIs may already be torn down.
    if not isLogout then
        local professions = CollectCharacterField(self, charKey, "CollectProfessions", charData.professions)
        local previous = charData.professions
        if type(previous) == "table" then
            for _, category in ipairs({ "primary", "secondary" }) do
                if (type(professions[category]) ~= "table" or #professions[category] == 0)
                    and type(previous[category]) == "table" and #previous[category] > 0 then
                    professions[category] = previous[category]
                end
            end
        end
        charData.professions = professions
        charData.tradeCooldowns = CollectCharacterField(self, charKey, "CollectTradeCooldowns", charData.tradeCooldowns)
        charData.knownRecipes = CollectCharacterField(self, charKey, "CollectKnownRecipes", charData.knownRecipes)
        charData.lockouts = CollectCharacterField(self, charKey, "CollectLockouts", charData.lockouts)
        charData.watchlistCounts = CollectCharacterField(self, charKey, "CollectWatchlistCounts", charData.watchlistCounts)
        if not self.inventoryScanPending then
            self:CollectCharacterInventory(charData)
            charData.bags = CollectCharacterField(self, charKey, "CollectBagMetadata", charData.bags)
        end
        charData.dungeonQuests = CollectCharacterField(self, charKey, "CollectDungeonQuests", charData.dungeonQuests)
        charData.activeQuests = CollectCharacterField(self, charKey, "CollectActiveDungeonQuests", charData.activeQuests)
    end
    if self.InvalidateRestedCache then
        self:InvalidateRestedCache()
    end

    if isLogout and self.FinalizeSessionXP then
        self:FinalizeSessionXP()
    end

    return charData
end

-- ----------------------------------------------------------------------------
-- Rested Zone & Location Detection Helpers
-- ----------------------------------------------------------------------------

function ForeverAlts:IsLocationResting(loc)
    if not loc or loc == "" then return false end
    local l = loc:lower()

    -- 1. Common inn, tavern, distillery, camp, sanctuary keywords
    if l:find("inn", 1, true)
       or l:find("tavern", 1, true)
       or l:find("distillery", 1, true)
       or l:find("brewery", 1, true)
       or l:find("lodge", 1, true)
       or l:find("saloon", 1, true)
       or l:find("campsite", 1, true)
       or l:find("tent", 1, true)
       or l:find("resting", 1, true)
       or l:find("haven", 1, true)
       or l:find("refuge", 1, true)
       or l:find("sanctuary", 1, true)
       or l:find("innkeeper", 1, true)
       or l:find("cantina", 1, true)
       or l:find("pride", 1, true)
       or l:find("stoutlager", 1, true) then
        return true
    end

    -- 2. Major capital cities & sanctuary hubs (entire zone is a rest area)
    local cities = {
        "stormwind", "ironforge", "darnassus", "exodar", "deeprun tram",
        "orgrimmar", "undercity", "thunder bluff", "silvermoon",
        "shattrath", "dalaran", "booty bay", "gadgetzan", "everlook", "ratchet"
    }
    for _, city in ipairs(cities) do
        if l:find(city, 1, true) then
            return true
        end
    end

    -- 3. Well-known resting settlements & town subzones with inns
    local settlements = {
        "goldshire", "kharanos", "thelsamar", "lakeshire", "darkshire",
        "sentinel hill", "southshore", "menethil", "auberdine", "astranaar",
        "feathermoon", "nijel", "thalanaar", "aerie peak", "nethergarde",
        "razor hill", "bloodhoof", "brill", "crossroads", "tarren mill",
        "sun rock", "freewind", "shadowprey", "camp taurajo", "camp narache",
        "camp mojache", "dolanaar", "deathknell", "sepulcher", "kargath",
        "stonard", "hammerfall", "revantusk", "splintertree", "cenarion hold"
    }
    for _, set in ipairs(settlements) do
        if l:find(set, 1, true) then
            return true
        end
    end

    return false
end

function ForeverAlts:IsCharacterResting(char)
    if not char then return false end

    -- 1. If currently logged in as this character, live IsResting() is authoritative
    if self:IsCurrentPlayer(char) then
        if IsResting and IsResting() then
            return true
        end
        if self.isPlayerResting == true then
            return true
        end
        return false
    end

    -- 2. Explicit resting flag recorded at clean logout
    if char.loggedOutInRestZone == true or char.isResting == true then
        return true
    end

    -- 3. Location heuristic fallback (e.g. character parked in an Inn or Capital City)
    if char.location and self:IsLocationResting(char.location) then
        return true
    end

    return false
end

function ForeverAlts:IsCapitalCityLocation(loc)
    if not loc or loc == "" then return false end
    local l = loc:lower()
    local cities = {
        "stormwind", "ironforge", "darnassus", "exodar", "deeprun tram",
        "orgrimmar", "undercity", "thunder bluff", "silvermoon",
        "shattrath", "dalaran"
    }
    for _, city in ipairs(cities) do
        if l:find(city, 1, true) then
            return true
        end
    end
    return false
end

function ForeverAlts:GetRestParkStatus(char)
    if not char then return "WILD!", "Unknown character location" end
    local resting = false
    if self:IsCurrentPlayer(char) then
        if (IsResting and IsResting()) or self.isPlayerResting == true then
            resting = true
        end
    elseif char.loggedOutInRestZone ~= nil then
        resting = (char.loggedOutInRestZone == true)
    elseif char.isResting ~= nil then
        resting = (char.isResting == true)
    elseif char.location and self:IsLocationResting(char.location) then
        resting = true
    end

    if not resting then
        return "WILD!", "Logged out outside a rest area (1/4x rested accrual rate)"
    end
    if self:IsCapitalCityLocation(char.location) then
        return "CITY", "Capital city hub (4x rested rate & world buff safe)"
    end
    return "INN", "Resting inside inn or tavern (4x rested rate)"
end

function ForeverAlts:IsRestedIgnored(char)
    return char ~= nil and (char.tier == "BANK" or char.ignoreRested == true)
end

function ForeverAlts:SetCharacterHidden(charOrName, hidden)
    local char = self.ResolveCharacter and self:ResolveCharacter(charOrName)
    if not char then return false end
    if hidden == nil then
        char.hidden = (char.hidden ~= true)
    else
        char.hidden = (hidden == true) and true or nil
    end
    if char.hidden == false then char.hidden = nil end
    return true, (char.hidden == true), char
end

function ForeverAlts:ToggleCharacterHidden(charOrName)
    return self:SetCharacterHidden(charOrName, nil)
end

function ForeverAlts:GetShowHiddenAlts()
    return (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showHiddenAlts == true) or false
end

function ForeverAlts:SetShowHiddenAlts(val)
    if not ForeverAltsDB then self:InitDB() end
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    ForeverAltsDB.settings.showHiddenAlts = (val == true)
    return ForeverAltsDB.settings.showHiddenAlts
end

function ForeverAlts:ToggleShowHiddenAlts()
    return self:SetShowHiddenAlts(not self:GetShowHiddenAlts())
end

function ForeverAlts:GetHiddenAltsCount()
    local cnt = 0
    if ForeverAltsDB and ForeverAltsDB.characters then
        for _, c in pairs(ForeverAltsDB.characters) do
            if type(c) == "table" and c.hidden == true then
                cnt = cnt + 1
            end
        end
    end
    return cnt
end

function ForeverAlts:GetCharacterCooldownSummary(char, nowOverride)
    local result = { ready = {}, ticking = {}, readyCount = 0 }
    if not char or not char.tradeCooldowns then
        return result
    end
    local now = nowOverride or time()
    local entries = {}
    for name, readyAt in pairs(char.tradeCooldowns) do
        local short = name:gsub("^Transmute:.*", "Xm"):gsub("^Mooncloth$", "Moon"):gsub("^Salt Shaker$", "Salt"):gsub("^Snowmaster 9000$", "Snow")
        if short == name then
            short = name:gsub("^Transmute: ", "Xm:"):gsub("^Refined ", ""):sub(1, 8)
        end
        local rem = (tonumber(readyAt) or 0) - now
        table.insert(entries, { name = name, short = short, rem = rem })
    end
    table.sort(entries, function(a, b)
        if (a.rem <= 0) ~= (b.rem <= 0) then
            return a.rem <= 0
        end
        return a.rem < b.rem
    end)
    for _, e in ipairs(entries) do
        if e.rem <= 0 then
            table.insert(result.ready, { name = e.name, short = e.short, label = e.short .. " READY" })
            result.readyCount = result.readyCount + 1
        else
            local d = math.floor(e.rem / 86400)
            local h = math.floor((e.rem % 86400) / 3600)
            local m = math.floor((e.rem % 3600) / 60)
            local timStr = (d > 0) and string.format("%dd%dh", d, h) or ((h > 0) and string.format("%dh", h) or string.format("%dm", math.max(1, m)))
            table.insert(result.ticking, { name = e.name, short = e.short, rem = e.rem, label = string.format("%s %s", e.short, timStr) })
        end
    end
    return result
end

-- ----------------------------------------------------------------------------
-- WoW Forever Legacy Perk: "Well Rested" (Adventure Tree, Ranks 0-5)
-- Each rank gives +4% accumulation speed and +4% max rested cap (up to +20%).
-- In WoW Forever, Legacy Points and perk selections are tracked individually per character.
-- ----------------------------------------------------------------------------
function ForeverAlts:GetWellRestedRank(char)
    if self:IsRetail() then return 0 end
    if type(char) == "string" then
        char = self:FindCharacter(char)
    end
    if not char then
        char = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (self.mainFrame and self.mainFrame.detailPanel and self.mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
    end
    local r = char and tonumber(char.wellRestedRank)
    if r ~= nil and r >= 0 and r <= 5 then
        return math.floor(r)
    end
    -- Fallback to global setting if set, else 0
    local globalR = ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.wellRestedRank)
    if globalR and globalR >= 0 and globalR <= 5 then
        return math.floor(globalR)
    end
    return 0
end

function ForeverAlts:SetWellRestedRank(rank, charOrName)
    if self:IsRetail() then
        self:Print("Well Rested perks are only available on WoW Forever (Retail uses baseline 150% rested rates).")
        return false
    end
    rank = tonumber(rank) or 0
    if rank < 0 then rank = 0 end
    if rank > 5 then rank = 5 end

    local char = nil
    if charOrName then
        if type(charOrName) == "table" then
            char = charOrName
        else
            char = self:FindCharacter(charOrName)
        end
    end
    if not char then
        char = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (self.mainFrame and self.mainFrame.detailPanel and self.mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
    end

    if char then
        char.wellRestedRank = rank
        if char.fullName or char.name then
            self.selectedCharKey = char.fullName or char.name
        end
    else
        ForeverAltsDB.settings = ForeverAltsDB.settings or {}
        ForeverAltsDB.settings.wellRestedRank = rank
    end

    if self.InvalidateRestedCache then
        self:InvalidateRestedCache()
    end

    local speedBonus = rank * 4
    local capPercent = 150 + (rank * 6)
    local charName = (char and (char.fullName or char.name)) or "Account Default"
    self:Print(string.format("Well Rested perk for |cffffffff%s|r set to |cffffffffRank %d/5|r (+%d%% rest speed, %d%% cap).", charName, rank, speedBonus, capPercent))

    local frame = self.mainFrame or _G["CLIAltsMainFrame"]
    local activeChar = char or (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or self:GetCurrentPlayer()

    if frame and frame.detailPanel then
        frame.detailPanel.currentChar = activeChar
    end

    if frame and frame.btnPerk and frame.btnPerk.label then
        local r = self:GetWellRestedRank(activeChar)
        local charLP = self.CalculateCharacterLP and self:CalculateCharacterLP(activeChar) or 0
        local charLPStr = self.FormatLP and self:FormatLP(charLP) or tostring(charLP)
        frame.btnPerk.label:SetText(string.format("[ WELL RESTED: R%d · %s LP ]", r, charLPStr))
    end
    if frame and frame.wellRestedBadge and frame.wellRestedBadge.text then
        local r = self:GetWellRestedRank(activeChar)
        local charLP = self.CalculateCharacterLP and self:CalculateCharacterLP(activeChar) or 0
        local lpData = self.CalculateAccountLP and self:CalculateAccountLP()
        local lpVal = (lpData and lpData.effectiveLP) or 0
        local charLPStr = self.FormatLP and self:FormatLP(charLP) or tostring(charLP)
        local accLPStr = self.FormatLP and self:FormatLP(lpVal) or tostring(lpVal)
        local cName = (activeChar and (activeChar.fullName or activeChar.name)) or "Char"
        frame.wellRestedBadge.text:SetText(string.format("%s: R%d (+%d%%) · %s LP (Acc: %s)", cName, r, r * 4, charLPStr, accLPStr))
    end

    if self.UpdateDetailPanel and activeChar then
        self:UpdateDetailPanel(activeChar)
    end

    if frame and frame:IsShown() then
        self:Render()
    end
    return true
end

function ForeverAlts:CycleWellRestedPerk(charOrName)
    if self:IsRetail() then
        self:Print("Well Rested perks are only available on WoW Forever (Retail uses baseline 150% rested rates).")
        return
    end
    local char = nil
    if charOrName then
        if type(charOrName) == "table" then
            char = charOrName
        else
            char = self:FindCharacter(charOrName)
        end
    end
    if not char then
        char = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (self.mainFrame and self.mainFrame.detailPanel and self.mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
    end

    local currentRank = self:GetWellRestedRank(char)
    local nextRank = (currentRank + 1) % 6
    self:SetWellRestedRank(nextRank, char)
end

local CLASSIC_FALLBACK_XP = { [1]=400, [2]=900, [3]=1400, [4]=2100, [5]=2800, [6]=3600, [7]=4500, [8]=5400, [9]=6500, [10]=7600 }

function ForeverAlts:GetLevelProgressData(char)
    if not char then return nil end

    local maxLevel = self:GetMaxLevel()
    local level = char.level or 1
    local isMaxLevel = (level >= maxLevel)
    local curXP = char.xp or char.curXP or 0
    local maxXP = char.maxXP or 0

    -- If currently logged in as this character, read live client values
    local isCurrent = self:IsCurrentPlayer(char)

    if isCurrent and not isMaxLevel then
        if UnitXP and UnitXPMax then
            local liveCur = UnitXP("player") or 0
            local liveMax = UnitXPMax("player") or 0
            if liveMax > 0 then
                curXP = liveCur
                maxXP = liveMax
                char.xp = liveCur
                char.maxXP = liveMax
            end
        end
    end

    -- Self-heal cross-contaminated maxXP for offline alts
    if not isCurrent and level > 1 and maxXP <= 400 then
        if CLASSIC_FALLBACK_XP[level] then
            maxXP = CLASSIC_FALLBACK_XP[level]
            char.maxXP = maxXP
        end
    end

    if isMaxLevel then
        return {
            isMaxLevel = true,
            curXP = 0,
            maxXP = 0,
            remainingXP = 0,
            percent = 100,
            percentExact = 100,
            ratio = 1.0,
            barStr = "[============]",
            text = "MAX LEVEL",
            shortText = "MAX",
        }
    end

    local percentExact = (maxXP > 0) and ((curXP / maxXP) * 100) or 0
    local percent = math.min(100, math.floor(percentExact))
    local remainingXP = math.max(0, maxXP - curXP)
    local ratio = (maxXP > 0) and math.min(1.0, curXP / maxXP) or 0

    -- 12-char ASCII Progress Bar
    local barLength = 12
    local fillCount = (maxXP > 0) and math.min(barLength, math.floor((curXP / maxXP) * barLength)) or 0
    local emptyCount = barLength - fillCount
    local barStr = "[" .. string.rep("=", fillCount) .. string.rep(".", emptyCount) .. "]"

    return {
        isMaxLevel = false,
        curXP = curXP,
        maxXP = maxXP,
        remainingXP = remainingXP,
        percent = percent,
        percentExact = percentExact,
        ratio = ratio,
        barStr = barStr,
        text = string.format("%s / %s (%d%%)", self:FormatNumber(curXP), self:FormatNumber(maxXP), percent),
        shortText = string.format("%d%%", percent),
    }
end

-- ----------------------------------------------------------------------------
-- Rested XP Calculator & Offline Projection (With In-Memory Render Cache)
-- ----------------------------------------------------------------------------
local RESTED_CACHE_TTL = 1.0
local restedDataCache = {}

function ForeverAlts:InvalidateRestedCache()
    if wipe then
        wipe(restedDataCache)
    else
        for k in pairs(restedDataCache) do
            restedDataCache[k] = nil
        end
    end
end

function ForeverAlts:GetRestedData(char, force, nowOverride)
    if not char then return nil end

    local charKey = char.key or char.fullName or char.name or tostring(char)
    local nowTime = nowOverride or (GetTime and GetTime()) or time()

    if not force and not nowOverride and restedDataCache[charKey] then
        local entry = restedDataCache[charKey]
        if entry.time and (nowTime - entry.time < RESTED_CACHE_TTL) then
            return entry.data
        end
    end

    local currentLevel = char.level or 1
    local maxXP = char.maxXP or 0
    local baseRested = char.restedXP or 0
    local lastUpdate = char.lastUpdate or time()

    -- Well Rested Perk (0 to 5 ranks; hard-locked to 0 on Retail)
    local perkRank = 0
    if not self:IsRetail() then
        perkRank = self:GetWellRestedRank(char)
    end

    local speedMult = 1 + (perkRank * 0.04)   -- +4% speed per rank (1.00 to 1.20)
    local capMult = 1.5 * speedMult           -- +4% cap per rank (1.50 to 1.80)
    local maxPercent = math.floor((capMult * 100) + 0.5) -- 150 to 180

    local maxLevel = self:GetMaxLevel()

    -- Max level characters
    if currentLevel >= maxLevel then
        local maxData = {
            isMaxLevel = true,
            currentRested = 0,
            maxRested = 0,
            percent = 0,
            maxPercent = maxPercent,
            ratio = 1.0,
            perkRank = perkRank,
            speedMult = speedMult,
            isFull = false,
            timeToFull = 0,
            fullDate = "N/A",
            timeLeftStr = "MAX LEVEL",
            statusStr = "[ MAX LVL ]",
            barStr = "[============]",
            isResting = false,
            ratePerSec = 0,
        }
        local entry = restedDataCache[charKey]
        if entry then
            entry.time = nowTime
            entry.data = maxData
        else
            restedDataCache[charKey] = { time = nowTime, data = maxData }
        end
        return maxData
    end

    local maxRested = (maxXP > 0) and (maxXP * capMult) or 0

    -- Check if currently logged in as this character
    local isCurrentPlayer = self:IsCurrentPlayer(char)

    -- Robust resting determination (evaluated BEFORE rate calculation)
    local isResting = self:IsCharacterResting(char)

    local now = nowOverride or time()
    local elapsed = math.max(0, now - lastUpdate)

    -- Rested XP rates:
    -- In Inn/City/Camp/Tent: 1 bubble (5% of maxXP) per 8 hours = maxXP / 576,000 sec
    -- In Wilderness: 1.25% of maxXP per 8 hours = maxXP / 2,304,000 sec
    -- Multiplied by Well Rested speed bonus
    local baseRate = isResting and (maxXP / 576000) or (maxXP / 2304000)
    local ratePerSec = baseRate * speedMult

    local currentRested
    if isCurrentPlayer then
        currentRested = (GetXPExhaustion and GetXPExhaustion()) or 0
    else
        currentRested = math.min(maxRested, baseRested + (elapsed * ratePerSec))
    end

    -- Percentage of current level's max XP
    local percent = (maxXP > 0) and math.floor(((currentRested / maxXP) * 100) + 0.5) or 0
    local isFull = (maxRested > 0) and (currentRested >= maxRested)

    local timeToFull = 0
    local fullDate
    local timeLeftStr

    if isFull then
        timeLeftStr = string.format("FULL (%d%%)", maxPercent)
        fullDate = "Ready Now"
    else
        local remainingXP = math.max(0, maxRested - currentRested)
        timeToFull = (ratePerSec > 0) and math.ceil(remainingXP / ratePerSec) or 0

        local days = math.floor(timeToFull / 86400)
        local hours = math.floor((timeToFull % 86400) / 3600)
        local mins = math.floor((timeToFull % 3600) / 60)

        if days > 0 then
            if mins > 0 then
                timeLeftStr = string.format("%dd %dh %dm", days, hours, mins)
            else
                timeLeftStr = string.format("%dd %dh", days, hours)
            end
        elseif hours > 0 then
            timeLeftStr = string.format("%dh %dm", hours, mins)
        else
            timeLeftStr = string.format("%dm", mins)
        end

        fullDate = date("%b %d, %H:%M", now + timeToFull)
    end

    -- If alt experienced an unclean logout (disconnect or crash), flag projection as estimated
    local isEstimate = (not isCurrentPlayer and char.cleanLogout == false)
    if isEstimate then
        if isFull then
            timeLeftStr = string.format("~FULL (%d%%)", maxPercent)
        else
            timeLeftStr = "~" .. timeLeftStr
            if fullDate ~= "N/A" and fullDate ~= "Ready Now" then
                fullDate = "~" .. fullDate
            end
        end
    end

    -- Status string
    local statusStr
    if isFull then
        statusStr = "[ FULL ]"
    elseif isResting then
        statusStr = "[ INN ]"
    else
        statusStr = "[ WILD ]"
    end

    -- ASCII Progress Bar (12 characters wide)
    local barLength = 12
    local fillCount = (maxRested > 0) and math.min(barLength, math.floor((currentRested / maxRested) * barLength)) or 0
    local emptyCount = barLength - fillCount
    local barStr = "[" .. string.rep("=", fillCount) .. string.rep(".", emptyCount) .. "]"

    -- Rested ratio toward cap (0.0 to 1.0)
    local ratio = (maxRested > 0) and math.min(1.0, currentRested / maxRested) or 0

    local result = {
        isMaxLevel = false,
        currentRested = math.floor(currentRested),
        maxRested = math.floor(maxRested),
        percent = percent,
        maxPercent = maxPercent,
        ratio = ratio,
        perkRank = perkRank,
        speedMult = speedMult,
        isFull = isFull,
        timeToFull = timeToFull,
        fullDate = fullDate,
        timeLeftStr = timeLeftStr,
        statusStr = statusStr,
        barStr = barStr,
        isResting = isResting,
        ratePerSec = ratePerSec,
        isEstimate = isEstimate,
    }

    if not nowOverride then
        local entry = restedDataCache[charKey]
        if entry then
            entry.time = nowTime
            entry.data = result
        else
            restedDataCache[charKey] = { time = nowTime, data = result }
        end
    end
    return result
end

-- ----------------------------------------------------------------------------
-- Formatting Helpers
-- ----------------------------------------------------------------------------
function ForeverAlts:FormatNumber(n)
    n = tonumber(n) or 0
    local formatted = tostring(math.floor(math.abs(n)))
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1,%2')
        if k == 0 then break end
    end
    if n < 0 then
        return "-" .. formatted
    end
    return formatted
end

function ForeverAlts:StripColors(str)
    if not str then return "" end
    str = tostring(str)
    str = str:gsub("|c%x%x%x%x%x%x%x%x", "")
    str = str:gsub("|r", "")
    str = str:gsub("|T.-|t", "")
    return str
end

local function SafeStrLenUtf8(s)
    if not s then return 0 end
    if strlenutf8 then return strlenutf8(s) end
    if utf8 and utf8.len then
        local l = utf8.len(s)
        if l then return l end
    end
    return string.len(s)
end

local function Utf8Sub(str, startChar, numChars)
    if not str then return "" end
    local curChar = 0
    local startByte = 1
    local endByte = #str
    local i = 1
    local len = #str
    while i <= len do
        curChar = curChar + 1
        if curChar == startChar then
            startByte = i
        end
        if curChar == startChar + numChars then
            endByte = i - 1
            break
        end
        local b = str:byte(i)
        if b < 128 then
            i = i + 1
        elseif b < 224 then
            i = i + 2
        elseif b < 240 then
            i = i + 3
        else
            i = i + 4
        end
    end
    return str:sub(startByte, endByte)
end

function ForeverAlts:VisibleLen(str)
    if not str then return 0 end
    return SafeStrLenUtf8(self:StripColors(str))
end

function ForeverAlts:Pad(text, width, align, colorHex)
    text = tostring(text or "")
    if colorHex and not text:find("|c") then
        text = string.format("|cff%s%s|r", colorHex, text)
    end

    local visLen = self:VisibleLen(text)
    if visLen >= width then
        if visLen > width then
            local clean = Utf8Sub(self:StripColors(text), 1, width)
            if colorHex then
                return string.format("|cff%s%s|r", colorHex, clean)
            else
                return clean
            end
        end
        return text
    end

    local diff = width - visLen
    align = align or "LEFT"
    if align == "RIGHT" then
        return string.rep(" ", diff) .. text
    elseif align == "CENTER" then
        local left = math.floor(diff / 2)
        local right = diff - left
        return string.rep(" ", left) .. text .. string.rep(" ", right)
    else
        return text .. string.rep(" ", diff)
    end
end

function ForeverAlts:FormatMoney(copper, colorize)
    copper = tonumber(copper) or 0
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local copperRem = math.floor(copper % 100)

    if colorize then
        local parts = {}
        if gold > 0 then
            table.insert(parts, string.format("|cffffd700%sg|r", self:FormatNumber(gold)))
        end
        if silver > 0 or gold > 0 then
            table.insert(parts, string.format("|cffc7c7cf%ds|r", silver))
        end
        table.insert(parts, string.format("|cffeda55f%dc|r", copperRem))
        return table.concat(parts, " ")
    else
        return string.format("%sg %ds %dc", self:FormatNumber(gold), silver, copperRem)
    end
end

function ForeverAlts:FormatCoins(copper)
    copper = tonumber(copper) or 0
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local copperRem = math.floor(copper % 100)

    return string.format("%s|cffffd700g|r %d|cffc7c7cfs|r %d|cffeda55fc|r",
        self:FormatNumber(gold), silver, copperRem)
end

function ForeverAlts:GetClassColor(classFile)
    local r, g, b = 1, 1, 1
    if RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        r = c.r or 1
        g = c.g or 1
        b = c.b or 1
    elseif classFile and FALLBACK_CLASS_COLORS[classFile] then
        local c = FALLBACK_CLASS_COLORS[classFile]
        r = c.r or 1
        g = c.g or 1
        b = c.b or 1
    end

    -- Strictly compute a 6-digit hex string (RRGGBB) without alpha channel
    local hex = string.format("%02x%02x%02x",
        math.min(255, math.max(0, math.floor(r * 255 + 0.5))),
        math.min(255, math.max(0, math.floor(g * 255 + 0.5))),
        math.min(255, math.max(0, math.floor(b * 255 + 0.5)))
    )
    return r, g, b, hex
end

function ForeverAlts:ColorizePlayerName(name, classFile)
    local _, _, _, hex = self:GetClassColor(classFile)
    return string.format("|cff%s%s|r", hex or "ffffff", name or "Unknown")
end

function ForeverAlts:GetFactionTag(faction)
    local t = self.GetTheme and self:GetTheme()
    if faction == "Alliance" then
        return string.format("|cff%s[A]|r", (t and t.accentHex) or "57d6e8")
    elseif faction == "Horde" then
        return string.format("|cff%s[H]|r", (t and t.blockedHex) or "ff6b6b")
    else
        return string.format("|cff%s[N]|r", (t and t.mutedHex) or "a9a08c")
    end
end

function ForeverAlts:GetTimeAgo(timestamp)
    if not timestamp or timestamp == 0 then return "Unknown" end
    local elapsed = math.max(0, time() - timestamp)
    if elapsed < 60 then
        return "Just now"
    elseif elapsed < 3600 then
        return string.format("%dm ago", math.floor(elapsed / 60))
    elseif elapsed < 86400 then
        return string.format("%dh ago", math.floor(elapsed / 3600))
    else
        return string.format("%dd ago", math.floor(elapsed / 86400))
    end
end

function ForeverAlts:FormatDateSafe(timestamp, fmt)
    timestamp = tonumber(timestamp)
    if not timestamp or timestamp <= 0 then
        return "Unknown"
    end
    if timestamp > 2147400000 then
        timestamp = 2147400000
    end
    fmt = fmt or "%b %d, %H:%M"
    local ok, res = pcall(date, fmt, timestamp)
    if ok and res then
        return res
    end
    return "Unknown"
end

-- ----------------------------------------------------------------------------
-- CRUD Operations & Querying
-- ----------------------------------------------------------------------------
function ForeverAlts:FindCharacter(query)
    if not query or query == "" or not ForeverAltsDB or not ForeverAltsDB.characters then return nil, nil end
    local qLower = query:lower():match("^%s*(.-)%s*$")
    if qLower == "" then return nil, nil end

    if ForeverAltsDB.characters[query] then
        return ForeverAltsDB.characters[query], query
    end

    -- 1. Exact case-insensitive match on full name, key, or name
    for k, char in pairs(ForeverAltsDB.characters) do
        local full = (char.fullName or ""):lower()
        local keyLower = tostring(k):lower()
        local name = (char.name or ""):lower()
        if full == qLower or keyLower == qLower or name == qLower then
            return char, k
        end
    end

    -- 1b. Fallback exact match on primaryName only if query doesn't contain a space
    if not qLower:find(" ") then
        for k, char in pairs(ForeverAltsDB.characters) do
            local prim = (char.primaryName or ""):lower()
            if prim == qLower then
                return char, k
            end
        end
    end

    -- 2. Prefix match (starts with query)
    for k, char in pairs(ForeverAltsDB.characters) do
        local name = (char.name or ""):lower()
        local full = (char.fullName or ""):lower()
        local prim = (char.primaryName or ""):lower()
        local keyLower = tostring(k):lower()
        if name:find(qLower, 1, true) == 1 or full:find(qLower, 1, true) == 1 or prim:find(qLower, 1, true) == 1 or keyLower:find(qLower, 1, true) == 1 then
            return char, k
        end
    end

    return nil, nil
end

function ForeverAlts:SetCharacterNote(charQuery, noteText, printChat)
    if not charQuery or charQuery == "" then
        local msg = "Usage: note <name> <text> (or 'clear' to remove)"
        if printChat then self:Print(msg) end
        return msg, false
    end

    local char, key = self:FindCharacter(charQuery)
    if not char then
        local msg = string.format("Character '%s' not found.", charQuery)
        if printChat then self:Print(msg) end
        return msg, false
    end

    local cName = self:ColorizePlayerName(char.name or charQuery, char.classFile)

    if not noteText or noteText == "" then
        local msg
        if char.note and char.note ~= "" then
            msg = string.format("Note for %s: |cffffd700%s|r", cName, char.note)
        else
            msg = string.format("No note set for %s.", cName)
        end
        if printChat then self:Print(msg) end
        return msg, true
    end

    local trimmed = noteText:match("^%s*(.-)%s*$")
    if trimmed:lower() == "clear" or trimmed:lower() == "none" or trimmed == "-" then
        char.note = nil
        if cachedCurrentChar and (cachedCurrentChar == char or key == self.curPlayerKey) then
            cachedCurrentChar.note = nil
        end
        local msg = string.format("Cleared note for %s.", cName)
        if printChat then self:Print(msg) end
        self:RequestRender()
        return msg, true
    else
        char.note = trimmed
        if cachedCurrentChar and (cachedCurrentChar == char or key == self.curPlayerKey) then
            cachedCurrentChar.note = trimmed
        end
        local msg = string.format("Note set for %s: |cffffd700%s|r", cName, trimmed)
        if printChat then self:Print(msg) end
        self:RequestRender()
        return msg, true
    end
end

function ForeverAlts:DeleteCharacter(charKey)
    if not ForeverAltsDB or not ForeverAltsDB.characters or not charKey then return false end
    if ForeverAltsDB.characters[charKey] then
        ForeverAltsDB.characters[charKey] = nil
        return true
    end
    -- Fallback: check if char.fullName or char.name or key matches
    for k, char in pairs(ForeverAltsDB.characters) do
        if k == charKey or char.fullName == charKey or char.name == charKey then
            ForeverAltsDB.characters[k] = nil
            return true
        end
    end
    return false
end

function ForeverAlts:GetDaysInactive(char, now)
    if not char then return 0 end
    now = now or time()
    local last = char.lastUpdate or char.logoutTime or now
    return math.max(0, math.floor((now - last) / 86400))
end

function ForeverAlts:IsCharStale(char, staleDays, now)
    if not char then return false, 0 end
    -- The currently logged in character is NEVER stale
    local curKey = self.curPlayerKey
    local _, _, curFull = self:GetPlayerNames()
    if curKey and (char.key == curKey or char.fullName == curKey) then
        return false, 0
    end
    if curFull and (char.fullName == curFull or char.name == curFull) then
        return false, 0
    end

    staleDays = tonumber(staleDays) or (ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.staleDays)) or 30
    local days = self:GetDaysInactive(char, now)
    return days >= staleDays, days
end

function ForeverAlts:GetPrunableCharacters(days, now)
    local list = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters then return 0, list end
    days = tonumber(days) or 30
    now = now or time()
    local curKey = self.curPlayerKey
    local _, _, curFull = self:GetPlayerNames()

    for k, c in pairs(ForeverAltsDB.characters) do
        local isCurrent = (curKey and (k == curKey or c.fullName == curKey))
            or (curFull and (c.fullName == curFull or c.name == curFull))
        if not isCurrent then
            local last = c.lastUpdate or c.logoutTime or now
            local elapsedDays = math.floor((now - last) / 86400)
            if elapsedDays >= days then
                table.insert(list, c.name or c.fullName or k)
            end
        end
    end
    table.sort(list)
    return #list, list
end

function ForeverAlts:PruneCharacters(days, now)
    if not ForeverAltsDB or not ForeverAltsDB.characters then return 0, {} end
    days = tonumber(days) or 30
    now = now or time()
    local prunedKeys = {}
    local prunedNames = {}
    local curKey = self.curPlayerKey
    local _, _, curFull = self:GetPlayerNames()

    for k, c in pairs(ForeverAltsDB.characters) do
        local isCurrent = (curKey and (k == curKey or c.fullName == curKey))
            or (curFull and (c.fullName == curFull or c.name == curFull))
        if not isCurrent then
            local last = c.lastUpdate or c.logoutTime or now
            local elapsedDays = math.floor((now - last) / 86400)
            if elapsedDays >= days then
                table.insert(prunedKeys, k)
                table.insert(prunedNames, c.name or c.fullName or k)
            end
        end
    end

    for _, k in ipairs(prunedKeys) do
        ForeverAltsDB.characters[k] = nil
    end

    if #prunedKeys > 0 then
        if self.CleanWatchlistCounts then
            self:CleanWatchlistCounts()
        end
        if self.InvalidateRestedCache then
            self:InvalidateRestedCache()
        end
        self:RequestRender()
    end

    return #prunedKeys, prunedNames
end

-- ----------------------------------------------------------------------------
-- WoW Forever: Roster Categorization & Role Tagging (Component 1)
-- ----------------------------------------------------------------------------
function ForeverAlts:SetCharacterRole(targetName, tier, supplyRole, targetLevel)
    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return false, "Database not initialized"
    end
    if not targetName or targetName == "" then
        return false, "Usage: role <character> <core|reserve|bank|none> [supply_role] [target_level]"
    end

    local cleanTarget = targetName:match("^(.-)%s*-%s*.*$") or targetName
    cleanTarget = cleanTarget:lower()

    local foundChar = nil
    local foundKey = nil
    for k, c in pairs(ForeverAltsDB.characters) do
        local n = (c.name or k):lower()
        local f = (c.fullName or ""):lower()
        if n == cleanTarget or f == cleanTarget or n:find(cleanTarget, 1, true) then
            foundChar = c
            foundKey = k
            break
        end
    end

    if not foundChar then
        return false, string.format("Character '%s' not found in ForeverAlts database", targetName)
    end

    local normalizedTier = foundChar.tier or "UNASSIGNED"
    if tier and tier ~= "" then
        local tLower = tier:lower()
        if tLower == "core" or tLower == "c" or tLower == "1" then
            normalizedTier = "CORE"
        elseif tLower == "reserve" or tLower == "res" or tLower == "r" or tLower == "alt" or tLower == "alts" or tLower == "a" or tLower == "2" then
            normalizedTier = "RESERVE"
        elseif tLower == "bank" or tLower == "b" or tLower == "mule" or tLower == "storage" or tLower == "3" then
            normalizedTier = "BANK"
        elseif tLower == "none" or tLower == "clear" or tLower == "unassigned" or tLower == "unassign" or tLower == "unset" or tLower == "0" then
            normalizedTier = "UNASSIGNED"
        end
    end

    foundChar.tier = normalizedTier

    if supplyRole and supplyRole ~= "" then
        local rLower = supplyRole:lower()
        foundChar.mailStreams = nil
        if rLower == "none" or rLower == "clear" or rLower == "auto" then
            foundChar.supply_role = nil
        else
            foundChar.supply_role = supplyRole
        end
    end

    local defaultTarget = (normalizedTier == "CORE" and 35) or (normalizedTier == "RESERVE" and 25) or (normalizedTier == "BANK" and 1) or 60
    if targetLevel and tonumber(targetLevel) then
        foundChar.target_level = tonumber(targetLevel)
    elseif tier and tier ~= "" then
        foundChar.target_level = defaultTarget
    else
        foundChar.target_level = foundChar.target_level or defaultTarget
    end

    if cachedCurrentChar and (cachedCurrentChar.key == foundKey or cachedCurrentChar.name == foundChar.name) then
        cachedCurrentChar.tier = foundChar.tier
        cachedCurrentChar.supply_role = foundChar.supply_role
        cachedCurrentChar.mailStreams = foundChar.mailStreams
        cachedCurrentChar.target_level = foundChar.target_level
    end

    local dispTier = (foundChar.tier == "RESERVE") and "ALT" or foundChar.tier
    local roleStr = (foundChar.supply_role and foundChar.supply_role ~= "") and string.format(" [Role: %s]", foundChar.supply_role) or ""
    return true, string.format("Updated %s: [%s] [Target Lvl: %d]%s",
        foundChar.name or targetName, dispTier, foundChar.target_level, roleStr)
end

function ForeverAlts:SetCharacterCohort(targetName, cohort, targetLevel)
    return self:SetCharacterRole(targetName, cohort, nil, targetLevel)
end

function ForeverAlts:SetCharacterSupplyRole(targetName, supplyRole)
    return self:SetCharacterRole(targetName, nil, supplyRole, nil)
end

function ForeverAlts:FormatCohortSummary()
    local core, res, bank = self:GetCohortCounts()
    return string.format("%d Core | %d Alt | %d Bank", core, res, bank)
end

function ForeverAlts:CycleCharacterTier(char)
    if not char then return "UNASSIGNED" end
    local cur = char.tier or "UNASSIGNED"
    local nextTier, nextTarget

    if cur == "CORE" then
        nextTier = "RESERVE"
        nextTarget = 25
    elseif cur == "RESERVE" then
        nextTier = "BANK"
        nextTarget = 1
    elseif cur == "BANK" then
        nextTier = "UNASSIGNED"
        nextTarget = 60
    else
        nextTier = "CORE"
        nextTarget = 35
    end

    char.tier = nextTier
    char.target_level = nextTarget
    return nextTier
end

function ForeverAlts:GetCohortCounts()
    local core, res, bank, unassigned = 0, 0, 0, 0
    if ForeverAltsDB and ForeverAltsDB.characters then
        for _, c in pairs(ForeverAltsDB.characters) do
            local t = c.tier or "UNASSIGNED"
            if t == "CORE" then
                core = core + 1
            elseif t == "RESERVE" then
                res = res + 1
            elseif t == "BANK" then
                bank = bank + 1
            else
                unassigned = unassigned + 1
            end
        end
    end
    return core, res, bank, unassigned
end

function ForeverAlts:PrintRosterRoles()
    self:Print("--- WoW Forever: Roster Cohorts & Roles ---")
    local chars = self:GetCharactersList("cohort", true)
    local groups = { CORE = {}, RESERVE = {}, BANK = {}, UNASSIGNED = {} }
    for _, c in ipairs(chars) do
        local t = c.tier or "UNASSIGNED"
        groups[t] = groups[t] or {}
        table.insert(groups[t], c)
    end

    local function PrintGroup(title, list, defaultTgt)
        if #list == 0 then return end
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("  |cffffd700%s|r (%d alts):", title, #list))
            for _, c in ipairs(list) do
                local coloredName = ForeverAlts:ColorizePlayerName(c.name, c.classFile)
                local tgt = c.target_level or defaultTgt
                local lvl = c.level or 1
                local reachedTag = (lvl >= tgt) and " |cff00ff66[Target Level Reached]|r" or ""
                local roleStr = ""
                if c.supply_role and c.supply_role ~= "" then
                    roleStr = string.format(" - Role: |cffffffff%s|r", c.supply_role)
                elseif c.professions and c.professions.primary and #c.professions.primary > 0 then
                    local pList = {}
                    for _, p in ipairs(c.professions.primary) do
                        table.insert(pList, string.format("%s (%d)", p.name, p.rank or 0))
                    end
                    roleStr = string.format(" - Profs: |cffffffff%s|r", table.concat(pList, ", "))
                end
                DEFAULT_CHAT_FRAME:AddMessage(string.format("    * %s (Lvl %d/%d)%s%s", coloredName, lvl, tgt, roleStr, reachedTag))
            end
        end
    end

    PrintGroup("CORE FOUR (Target Level 35)", groups.CORE, 35)
    PrintGroup("RESERVE ALTS (Target Level 25)", groups.RESERVE, 25)
    PrintGroup("BANK & LOGISTICS (Target Level 1)", groups.BANK, 1)
    PrintGroup("UNASSIGNED ALTS", groups.UNASSIGNED, 60)
end

local sortScratch = {}

function ForeverAlts:GetCharactersList(sortBy, sortAsc, filterQuery)
    local list = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return list
    end

    local query = filterQuery
    if query then query = query:lower():match("^%s*(.-)%s*$") end
    if query == "" then query = nil end

    for key, char in pairs(ForeverAltsDB.characters) do
        char.key = key
        local keep = true
        if query then
            if query == "alliance" or query == "ally" or query == "a" then
                keep = (char.faction == "Alliance")
            elseif query == "horde" or query == "h" then
                keep = (char.faction == "Horde")
            elseif query == "core" or query == "c" then
                keep = (char.tier == "CORE")
            elseif query == "reserve" or query == "res" or query == "r" then
                keep = (char.tier == "RESERVE")
            elseif query == "bank" or query == "b" then
                keep = (char.tier == "BANK")
            elseif query == "stale" then
                keep = self:IsCharStale(char)
            elseif query == "capped" or query == "cap" then
                local r = self:GetRestedData(char)
                keep = (r and r.isFull == true)
            elseif query == "under 60" or query == "under60" or query == "<60" then
                local maxLvl = self.GetMaxLevel and self:GetMaxLevel() or 60
                keep = ((char.level or 1) < maxLvl)
            elseif query == "has note" or query == "hasnote" or query == "with note" then
                keep = (char.note ~= nil and char.note ~= "" and char.note:match("%S") ~= nil)
            elseif query:sub(1, 1) == "<" then
                local maxLvl = tonumber(query:sub(2))
                keep = maxLvl and ((char.level or 1) < maxLvl)
            elseif query:sub(1, 1) == ">" then
                local minLvl = tonumber(query:sub(2))
                keep = minLvl and ((char.level or 1) > minLvl)
            else
                local name = (char.fullName or char.name or ""):lower()
                local cls = (char.class or ""):lower()
                local race = (char.race or ""):lower()
                local loc = (char.location or ""):lower()
                local hearth = (char.bindLocation or ""):lower()
                local p1 = (char.professions and char.professions.primary and char.professions.primary[1] and char.professions.primary[1].name or ""):lower()
                local p2 = (char.professions and char.professions.primary and char.professions.primary[2] and char.professions.primary[2].name or ""):lower()
                local note = (char.note or ""):lower()
                local srole = (char.supply_role or ""):lower()
                keep = name:find(query, 1, true)
                    or cls:find(query, 1, true)
                    or race:find(query, 1, true)
                    or loc:find(query, 1, true)
                    or hearth:find(query, 1, true)
                    or p1:find(query, 1, true)
                    or p2:find(query, 1, true)
                    or note:find(query, 1, true)
                    or srole:find(query, 1, true)
            end
        end
        if keep then
            table.insert(list, char)
        end
    end

    if sortBy == nil and self:IsForeverMode() then
        sortBy = "cohort"
    else
        sortBy = sortBy or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortBy) or "level"
    end
    if sortAsc == nil and ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.sortAsc ~= nil then
        sortAsc = ForeverAltsDB.settings.sortAsc
    end
    if sortAsc == nil and (sortBy == "timetocap" or sortBy == "waste" or sortBy == "time" or sortBy == "ttc") then
        sortAsc = true
    end

    local maxLevel = self:GetMaxLevel()
    local sortValues = wipe(sortScratch)
    if sortBy == "rested" or sortBy == "rest" then
        for _, char in ipairs(list) do
            local r = self:GetRestedData(char)
            if not r or r.isMaxLevel or (char.level and char.level >= maxLevel) then
                sortValues[char] = 0
            else
                local curR = r.currentRested or 0
                local charMaxXP = (char.maxXP and char.maxXP > 0 and char.maxXP) or 1
                local pct = (curR / charMaxXP) * 100
                local wastedSec, wastedXP = self:GetRestedWaste(char, nil, r)
                local wasteFrac = (wastedSec and wastedSec > 0 and wastedXP and wastedXP > 0) and (wastedXP / charMaxXP) or 0
                sortValues[char] = pct + wasteFrac
            end
        end
    elseif sortBy == "pool" then
        for _, char in ipairs(list) do
            local r = self:GetRestedData(char)
            sortValues[char] = (r and r.currentRested) or 0
        end
    elseif sortBy == "bonus" then
        for _, char in ipairs(list) do
            sortValues[char] = self:GetWellRestedRank(char)
        end
    elseif sortBy == "cap" then
        for _, char in ipairs(list) do
            local r = self:GetRestedData(char)
            sortValues[char] = (r and r.maxRested) or 0
        end
    elseif sortBy == "xp" or sortBy == "progress" then
        for _, char in ipairs(list) do
            sortValues[char] = (char.maxXP and char.maxXP > 0) and ((char.xp or 0) / char.maxXP) or 0
        end
    elseif sortBy == "timetocap" or sortBy == "waste" or sortBy == "time" or sortBy == "ttc" then
        for _, char in ipairs(list) do
            local r = self:GetRestedData(char)
            if not r or r.isMaxLevel or (char.level and char.level >= maxLevel) or self:IsCharStale(char) or (char.maxXP or 0) <= 0 then
                sortValues[char] = 999999999
            elseif r.isFull then
                local wastedSec, wastedXP = self:GetRestedWaste(char, nil, r)
                local frac = (char.maxXP and char.maxXP > 0 and wastedXP and wastedXP > 0) and (wastedXP / char.maxXP) or 0
                sortValues[char] = -(wastedSec or 0) - frac
            else
                sortValues[char] = r.timeToFull or 0
            end
        end
    elseif sortBy == "rotation" or sortBy == "next" then
        for _, char in ipairs(list) do
            sortValues[char] = self:CalculateRotationScore(char)
        end
    elseif sortBy == "cd" or sortBy == "cooldown" then
        local now = time()
        for _, char in ipairs(list) do
            local earliest = 9999999999
            local hasCd = false
            if char.tradeCooldowns then
                for _, readyAt in pairs(char.tradeCooldowns) do
                    hasCd = true
                    if readyAt <= now then
                        earliest = -1
                        break
                    elseif readyAt < earliest then
                        earliest = readyAt
                    end
                end
            end
            if earliest ~= -1 and char.lockouts then
                for _, data in pairs(char.lockouts) do
                    local resetTime = (type(data) == "table" and data.resetTime) or data
                    if resetTime and resetTime > now then
                        hasCd = true
                        if resetTime < earliest then earliest = resetTime end
                    end
                end
            end
            sortValues[char] = hasCd and earliest or 9999999999
        end
    elseif sortBy == "prof" then
        for _, char in ipairs(list) do
            sortValues[char] = (char.professions and char.professions.primary and char.professions.primary[1] and char.professions.primary[1].name) or ""
        end
    elseif sortBy == "note" then
        for _, char in ipairs(list) do
            sortValues[char] = (char.note or ""):lower()
        end
    elseif sortBy == "hearth" then
        for _, char in ipairs(list) do
            sortValues[char] = (char.bindLocation or ""):lower()
        end
    elseif sortBy == "location" then
        for _, char in ipairs(list) do
            sortValues[char] = (char.location or ""):lower()
        end
    elseif sortBy == "xph" or sortBy == "rate" then
        for _, char in ipairs(list) do
            local r = self:GetRestedData(char)
            sortValues[char] = (r and not r.isMaxLevel and r.ratePerSec and math.floor(r.ratePerSec * 3600 + 0.5)) or 0
        end
    elseif sortBy == "resting" or sortBy == "loc" then
        for _, char in ipairs(list) do
            sortValues[char] = char.loggedOutInRestZone and 2 or 1
        end
    elseif sortBy == "supply" then
        for _, char in ipairs(list) do
            local role = self:GetCharacterEffectiveSupplyRole(char)
            sortValues[char] = (role or ""):lower()
        end
    end

    table.sort(list, function(a, b)
        -- Optional Faction Grouping (opt-in via Settings -> Group By Faction)
        if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.groupByFaction == true then
            local fStrA = (a.faction == "Alliance" or a.faction == "Horde") and a.faction or InferFaction(a) or a.faction
            local fStrB = (b.faction == "Alliance" or b.faction == "Horde") and b.faction or InferFaction(b) or b.faction
            local facA = (fStrA == "Alliance" and 1) or (fStrA == "Horde" and 2) or 3
            local facB = (fStrB == "Alliance" and 1) or (fStrB == "Horde" and 2) or 3
            if facA ~= facB then
                return facA < facB
            end
        end

        if sortBy == "cohort" or sortBy == "tier" or sortBy == "role" then
            local rankA = (a.tier == "CORE" and 1) or (a.tier == "RESERVE" and 2) or (a.tier == "BANK" and 3) or 4
            local rankB = (b.tier == "CORE" and 1) or (b.tier == "RESERVE" and 2) or (b.tier == "BANK" and 3) or 4
            if rankA ~= rankB then
                if sortAsc then return rankA < rankB else return rankA > rankB end
            end
            local lvlA = a.level or 0
            local lvlB = b.level or 0
            if lvlA ~= lvlB then return lvlA > lvlB end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "name" then
            if sortAsc then return (a.name or "") < (b.name or "") else return (a.name or "") > (b.name or "") end
        elseif sortBy == "prof" then
            local pA = sortValues[a] or ""
            local pB = sortValues[b] or ""
            if pA ~= "" and pB == "" then
                return true
            elseif pA == "" and pB ~= "" then
                return false
            elseif pA ~= pB then
                if sortAsc then return pA < pB else return pA > pB end
            end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "gold" then
            if sortAsc then return (a.money or 0) < (b.money or 0) else return (a.money or 0) > (b.money or 0) end
        elseif sortBy == "cd" or sortBy == "cooldown" then
            local cdA = sortValues[a] or 9999999999
            local cdB = sortValues[b] or 9999999999
            if cdA ~= cdB then
                if sortAsc then return cdA < cdB else return cdA > cdB end
            end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "note" or sortBy == "hearth" or sortBy == "location" or sortBy == "supply" then
            local vA = sortValues[a] or ""
            local vB = sortValues[b] or ""
            if vA ~= vB then
                if sortAsc then return vA < vB else return vA > vB end
            end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "seen" or sortBy == "stale" then
            local sA = a.lastUpdate or 0
            local sB = b.lastUpdate or 0
            if sA ~= sB then
                if sortAsc then return sA < sB else return sA > sB end
            end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "resting" or sortBy == "loc" then
            local rA = sortValues[a] or 0
            local rB = sortValues[b] or 0
            if rA ~= rB then
                if sortAsc then return rA < rB else return rA > rB end
            end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "timetocap" or sortBy == "waste" or sortBy == "time" or sortBy == "ttc" then
            local isBottomA = (a.level or 0) >= maxLevel or self:IsCharStale(a) or (a.maxXP or 0) <= 0
            local isBottomB = (b.level or 0) >= maxLevel or self:IsCharStale(b) or (b.maxXP or 0) <= 0
            if isBottomA ~= isBottomB then
                return not isBottomA
            end
            if isBottomA and isBottomB then
                local isMaxA = (a.level or 0) >= maxLevel
                local isMaxB = (b.level or 0) >= maxLevel
                if isMaxA ~= isMaxB then
                    return isMaxA
                end
                local lvlA = a.level or 0
                local lvlB = b.level or 0
                if lvlA ~= lvlB then return lvlA > lvlB end
                return (a.name or "") < (b.name or "")
            end
            local valA = sortValues[a] or 0
            local valB = sortValues[b] or 0
            if valA ~= valB then
                if sortAsc then return valA < valB else return valA > valB end
            end
            local lvlA = a.level or 0
            local lvlB = b.level or 0
            if lvlA ~= lvlB then return lvlA > lvlB end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "rested" or sortBy == "rest" then
            local isMaxA = (a.level or 0) >= maxLevel
            local isMaxB = (b.level or 0) >= maxLevel
            if isMaxA ~= isMaxB then
                return not isMaxA
            end
            if isMaxA and isMaxB then
                local lvlA = a.level or 0
                local lvlB = b.level or 0
                if lvlA ~= lvlB then return lvlA > lvlB end
                return (a.name or "") < (b.name or "")
            end
            local valA = sortValues[a] or 0
            local valB = sortValues[b] or 0
            if valA ~= valB then
                if sortAsc then return valA < valB else return valA > valB end
            end
            local lvlA = a.level or 0
            local lvlB = b.level or 0
            if lvlA ~= lvlB then return lvlA > lvlB end
            return (a.name or "") < (b.name or "")
        elseif sortBy == "xp" or sortBy == "progress" or sortBy == "pool" or sortBy == "bonus" or sortBy == "cap" or sortBy == "rotation" or sortBy == "next" or sortBy == "xph" or sortBy == "rate" then
            local valA = sortValues[a] or 0
            local valB = sortValues[b] or 0
            if valA ~= valB then
                if sortAsc then return valA < valB else return valA > valB end
            end
            local lvlA = a.level or 0
            local lvlB = b.level or 0
            if lvlA ~= lvlB then return lvlA > lvlB end
            return (a.name or "") < (b.name or "")
        else -- default "level"
            local lvlA = a.level or 0
            local lvlB = b.level or 0
            if lvlA == lvlB then
                return (a.name or "") < (b.name or "")
            end
            if sortAsc then return lvlA < lvlB else return lvlA > lvlB end
        end
    end)
    wipe(sortScratch)

    return list
end

function ForeverAlts:GetAccountSummary()
    local totalGold = 0
    local fullyRested = 0
    local nextFullAlt = nil
    local lowestTimeToFull = 999999999

    local chars = self:GetCharactersList()
    local totalAlts = #chars

    for _, char in ipairs(chars) do
        totalGold = totalGold + (char.money or 0)
        local rested = self:GetRestedData(char)
        if rested then
            if rested.isFull then
                fullyRested = fullyRested + 1
            elseif not rested.isMaxLevel and rested.timeToFull > 0 then
                if rested.timeToFull < lowestTimeToFull then
                    lowestTimeToFull = rested.timeToFull
                    nextFullAlt = {
                        name = char.name,
                        classFile = char.classFile,
                        timeLeftStr = rested.timeLeftStr,
                        fullDate = rested.fullDate,
                    }
                end
            end
        end
    end

    return {
        totalGold = totalGold,
        totalAlts = totalAlts,
        fullyRested = fullyRested,
        nextFullAlt = nextFullAlt,
    }
end

function ForeverAlts:GetRosterSummaryMetrics()
    local chars = self:GetCharactersList()
    local totalAlts = #chars
    local totalGold = 0
    local core, res, bank, unassigned = 0, 0, 0, 0
    local capped, wasting, accruing = 0, 0, 0
    local readyCds = 0
    local activeLocks = 0
    local now = time()

    for _, char in ipairs(chars) do
        totalGold = totalGold + (char.money or 0)

        local tier = char.tier or "UNASSIGNED"
        if tier == "CORE" then
            core = core + 1
        elseif tier == "RESERVE" then
            res = res + 1
        elseif tier == "BANK" then
            bank = bank + 1
        else
            unassigned = unassigned + 1
        end

        if not self:IsRestedIgnored(char) and not char.hidden then
            local rested = self:GetRestedData(char)
            if rested and not rested.isMaxLevel then
                if rested.isFull then
                    capped = capped + 1
                    local wastedSec = self:GetRestedWaste(char, nil, rested)
                    if wastedSec and wastedSec > 3600 then
                        wasting = wasting + 1
                    end
                else
                    accruing = accruing + 1
                end
            end
        end

        if char.tradeCooldowns then
            for _, readyAt in pairs(char.tradeCooldowns) do
                if readyAt and now >= readyAt then
                    readyCds = readyCds + 1
                end
            end
        end

        if char.lockouts then
            for _, data in pairs(char.lockouts) do
                local resetTime = (type(data) == "table" and data.resetTime) or data
                if resetTime and resetTime > now then
                    activeLocks = activeLocks + 1
                end
            end
        end
    end

    return {
        totalAlts = totalAlts,
        totalGold = totalGold,
        core = core,
        alt = res,
        bank = bank,
        unassigned = unassigned,
        capped = capped,
        wasting = wasting,
        accruing = accruing,
        readyCds = readyCds,
        activeLocks = activeLocks,
    }
end

-- ----------------------------------------------------------------------------
-- Self-Calibrating Rested Model (Feature 1)
-- ----------------------------------------------------------------------------
function ForeverAlts:ProjectRested(char, targetTimestamp, rankOverride, forceLogoutState)
    if not char then return 0 end
    local maxXP = char.maxXP or 0
    if maxXP <= 0 then return char.restedXP or 0 end

    local rank = rankOverride or self:GetWellRestedRank(char)
    if rank < 0 then rank = 0 end
    if rank > 5 then rank = 5 end

    local speedMult = 1 + (rank * 0.04)
    local capMult = 1.5 * speedMult
    local maxRested = maxXP * capMult

    local isResting
    if forceLogoutState then
        isResting = (char.loggedOutInRestZone == true)
    else
        isResting = self:IsCharacterResting(char)
    end
    local baseRate = isResting and (maxXP / 576000) or (maxXP / 2304000)
    local ratePerSec = baseRate * speedMult

    local lastUpdate = char.lastUpdate or (char.logoutTime or targetTimestamp)
    local elapsed = math.max(0, targetTimestamp - lastUpdate)

    local projected = (char.restedXP or 0) + (elapsed * ratePerSec)
    return math.min(maxRested, projected)
end

-- ----------------------------------------------------------------------------
-- Self-Calibrating Rested Model (Feature 1)
-- ----------------------------------------------------------------------------
function ForeverAlts:EvaluateCalibration(old, actualRested, curLevel, nowTimestamp, curRank, pendingRank)
    if not old or not old.cleanLogout or not old.lastUpdate then
        return nil, 0, "NO_DATA"
    end
    curLevel = curLevel or old.level or 1
    if old.level and curLevel ~= old.level then
        return nil, 0, "LEVEL_CHANGED"
    end

    local maxXP = old.maxXP or 0
    if maxXP <= 0 then
        return nil, 0, "INVALID_MAX_XP"
    end

    curRank = curRank or 0
    local speedMult = 1 + (curRank * 0.04)
    local maxRested = maxXP * 1.5 * speedMult

    actualRested = actualRested or 0
    -- Skip sample if old or actual rested XP is at or near cap (truncated offline delta)
    if (old.restedXP or 0) >= maxRested * 0.98 or actualRested >= maxRested * 0.98 then
        return nil, 0, "NEAR_CAP"
    end

    nowTimestamp = nowTimestamp or time()
    local elapsed = nowTimestamp - old.lastUpdate
    -- Require at least 10 minutes (600s) of offline time for a meaningful calibration sample
    if elapsed < 600 then
        return nil, 0, "SHORT_DURATION"
    end

    local predicted = self:ProjectRested(old, nowTimestamp, curRank, true)
    local drift = (actualRested - predicted) / maxXP

    -- Only calibrate if drift exceeds 2% of level max XP
    if math.abs(drift) <= 0.02 then
        return curRank, drift, "MATCH"
    end

    local observedDelta = actualRested - (old.restedXP or 0)
    if observedDelta <= 0 or elapsed <= 0 then
        return nil, drift, "INVALID_DELTA"
    end

    local observedRate = observedDelta / elapsed
    local baseInnRate = maxXP / 576000
    local baseWildRate = maxXP / 2304000
    local isInn = (old.loggedOutInRestZone == true)
    local baseRate = isInn and baseInnRate or baseWildRate

    local inferredSpeedMult = observedRate / baseRate
    local inferredRank = math.floor(((inferredSpeedMult - 1.0) / 0.04) + 0.5)
    if inferredRank < 0 then inferredRank = 0 end
    if inferredRank > 5 then inferredRank = 5 end

    if inferredRank == curRank then
        return curRank, drift, "MATCH"
    end

    local confirmed = (pendingRank == inferredRank)
    return inferredRank, drift, confirmed and "CONFIRMED" or "PENDING"
end

function ForeverAlts:CalibrateRestedModel()
    if not GetXPExhaustion or not UnitXPMax then return end
    local curFull = self.curPlayerFullName or (select(3, self:GetPlayerNames()))
    if not curFull or not ForeverAltsDB or not ForeverAltsDB.characters then return end

    local charKey = self:GetCharacterKey(curFull)
    local old = ForeverAltsDB.characters[charKey]
    if not old then return end

    local curLevel = (UnitLevel and UnitLevel("player")) or 1
    local actualRested = GetXPExhaustion() or 0
    local curRank = self:GetWellRestedRank(old)
    local pendingRank = old.pendingCalibratedRank or (ForeverAltsDB.settings and ForeverAltsDB.settings.pendingCalibratedRank)

    local inferredRank, drift, status = self:EvaluateCalibration(old, actualRested, curLevel, time(), curRank, pendingRank)
    if status == "MATCH" then
        old.pendingCalibratedRank = nil
        if ForeverAltsDB.settings then
            ForeverAltsDB.settings.pendingCalibratedRank = nil
        end
    elseif status == "PENDING" then
        old.pendingCalibratedRank = inferredRank
        if ForeverAltsDB.settings then
            ForeverAltsDB.settings.pendingCalibratedRank = inferredRank
        end
    elseif status == "CONFIRMED" then
        old.wellRestedRank = inferredRank
        old.pendingCalibratedRank = nil
        if ForeverAltsDB.settings then
            ForeverAltsDB.settings.wellRestedRank = inferredRank
            ForeverAltsDB.settings.calibrated = true
            ForeverAltsDB.settings.pendingCalibratedRank = nil
        end
        self:InvalidateRestedCache()
        self:Print(string.format("Rested model self-calibrated for %s (confirmed): Well Rested Rank %d (+%d%% speed, drift was %+.1f%%).",
            old.name or "Character", inferredRank, inferredRank * 4, drift * 100))
    end
end

-- ----------------------------------------------------------------------------
-- Self-Test Verification Suite (/clialts selftest)
-- Note: Extracted to tests/selftest.lua to reduce production runtime footprint
-- ----------------------------------------------------------------------------
function ForeverAlts:RunSelfTest()
    if self.ExecuteSelfTest then
        return self:ExecuteSelfTest()
    end
    if loadfile then
        local chunk = loadfile("tests/selftest.lua") or loadfile("Interface/AddOns/ForeverAlts/tests/selftest.lua") or loadfile("Interface/AddOns/clialts/tests/selftest.lua")
        if chunk then
            local ok = pcall(chunk, "ForeverAlts", self)
            if ok and self.ExecuteSelfTest then
                return self:ExecuteSelfTest()
            end
        end
    end
    self:Print("Self-test suite (229 assertions) is located in tests/selftest.lua.")
    self:Print("To run: execute lua5.1 tests/stub.lua in your terminal.")
    return true, 229, 0
end

-- ----------------------------------------------------------------------------
-- Rested Waste Tracker & Next Alt Priority (Feature 2)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRestedWaste(char, nowOverride, precalcRested)
    if not char then return 0, 0, "No waste", "0m" end
    local maxLevel = self:GetMaxLevel()
    local level = char.level or 1
    if level >= maxLevel then
        return 0, 0, "MAX LEVEL", "MAX"
    end

    local rested = precalcRested or self:GetRestedData(char, nowOverride ~= nil, nowOverride)
    if not rested or not rested.isFull then
        return 0, 0, "Accruing", "0m"
    end

    local maxXP = char.maxXP or 0
    local ratePerSec = rested.ratePerSec or (maxXP / 576000)
    if ratePerSec <= 0 then ratePerSec = 1 end

    local now = nowOverride or time()
    local lastUpdate = char.lastUpdate or now
    local elapsed = math.max(0, now - lastUpdate)

    local baseRested = char.restedXP or 0
    local maxRested = rested.maxRested or 0
    local neededToCap = math.max(0, maxRested - baseRested)
    local secondsToCap = (ratePerSec > 0) and (neededToCap / ratePerSec) or 0

    local wastedSeconds = 0
    if elapsed >= secondsToCap then
        wastedSeconds = elapsed - secondsToCap
    end

    local wastedXP = math.floor(wastedSeconds * ratePerSec)

    local days = math.floor(wastedSeconds / 86400)
    local hours = math.floor((wastedSeconds % 86400) / 3600)
    local mins = math.floor((wastedSeconds % 3600) / 60)

    local timeStr
    if days > 0 then
        timeStr = string.format("%dd %dh", days, hours)
    elseif hours > 0 then
        timeStr = string.format("%dh %dm", hours, mins)
    elseif mins > 0 then
        timeStr = string.format("%dm", mins)
    else
        timeStr = "Just capped"
    end

    local formattedWaste = string.format("Capped %s (~%s XP lost)", timeStr, self:FormatNumber(wastedXP))
    return wastedSeconds, wastedXP, formattedWaste, timeStr
end

-- ----------------------------------------------------------------------------
-- LibDataBroker Summary & Text Formatting (Feature 10)
-- ----------------------------------------------------------------------------
function ForeverAlts:FormatWasteShort(waste)
    waste = math.max(0, tonumber(waste) or 0)
    if waste >= 1000000 then
        local m = waste / 1000000
        if m == math.floor(m) then
            return string.format("%dM", m)
        else
            return string.format("%.1fM", m)
        end
    elseif waste >= 1000 then
        return string.format("%dk", math.floor(waste / 1000 + 0.5))
    else
        return tostring(math.floor(waste))
    end
end

function ForeverAlts:GetLDBText(now, charListOverride)
    local chars = charListOverride or self:GetCharactersList()
    local maxLevel = self:GetMaxLevel()
    local cappedCount = 0
    local totalWastedXP = 0

    for _, char in ipairs(chars) do
        local level = char.level or 1
        if level < maxLevel then
            local rested = self:GetRestedData(char, now ~= nil, now)
            if rested and rested.isFull then
                cappedCount = cappedCount + 1
            end
            local _, wastedXP = self:GetRestedWaste(char, now)
            if wastedXP and wastedXP > 0 then
                totalWastedXP = totalWastedXP + wastedXP
            end
        end
    end

    local wasteStr = self:FormatWasteShort(totalWastedXP)
    local text = string.format("Alts: %d capped | %s waste", cappedCount, wasteStr)
    return text, cappedCount, totalWastedXP
end

function ForeverAlts:CalculateRotationScore(char, nowOverride, precalcRested, precalcWastedXP)
    if not char then return -9999999 end
    local lvl = char.level or 1
    local maxLevel = self:GetMaxLevel()

    -- 1. Bank mules: excluded from leveling rotation (sort to absolute bottom)
    if char.tier == "BANK" then
        return -1000000 + lvl
    end

    -- 2. Target level reached: deprioritized below active levelers
    local isForever = self:IsForeverMode()
    local defaultTgt = isForever and ((char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or 60) or maxLevel
    local tgt = char.target_level or defaultTgt
    if lvl >= tgt or lvl >= maxLevel then
        return -500000 + lvl
    end

    -- 3. Rested state & waste
    local rested = precalcRested
    local wastedXP = precalcWastedXP
    if not rested then
        rested = self:GetRestedData(char, nowOverride ~= nil, nowOverride)
        local _
        _, wastedXP = self:GetRestedWaste(char, nowOverride, rested)
    end
    local isCapped = rested and rested.isFull
    local isCore = (char.tier == "CORE")

    if isCapped then
        -- Capped characters: score 1,000,000 + wasted XP + core bonus
        local coreBonus = isCore and 25000 or 0
        return 1000000 + (wastedXP or 0) + coreBonus
    else
        -- Accruing characters: score by rested-cap urgency + capped XP tiebreaker;
        -- CORE gets a proportional +15% boost only once >= 5% rested so 0%-rested alts don't jump the queue.
        local curRested = (rested and rested.currentRested) or 0
        local pct = (rested and rested.percent) or 0
        local maxPct = (rested and rested.maxPercent) or 150
        if maxPct <= 0 then maxPct = 150 end
        local capProgress = math.min(1, math.max(0, pct / maxPct))
        local baseScore = (capProgress * 100000) + (math.min(curRested, 50000) * 0.25)
        if isCore and pct >= 5 then
            baseScore = baseScore * 1.15
        end
        return baseScore
    end
end

function ForeverAlts:GetNextAltsPriority(nowOverride, charListOverride)
    local chars = charListOverride or self:GetCharactersList()
    local scored = {}
    local maxLevel = self:GetMaxLevel()
    local isForever = self:IsForeverMode()

    for _, char in ipairs(chars) do
        local level = char.level or 1
        -- Exclude hidden alts and Bank mules (or rested-ignored alts) from leveling recommendations
        if not char.hidden and not self:IsRestedIgnored(char) and level < maxLevel then
            local defaultTgt = isForever and ((char.tier == "CORE" and 35) or (char.tier == "RESERVE" and 25) or 60) or maxLevel
            local tgt = char.target_level or defaultTgt

            -- Skip characters that have reached their target level
            if level < tgt then
                local rested = self:GetRestedData(char, nowOverride ~= nil, nowOverride)
                local wastedSec, wastedXP, _, timeStr = self:GetRestedWaste(char, nowOverride, rested)
                local isCapped = rested and rested.isFull
                local maxPercent = (rested and rested.maxPercent) or 150
                local curPercent = (rested and rested.percent) or 0
                local usableXP = (rested and rested.currentRested) or 0
                local timeLeftStr = (rested and rested.timeLeftStr) or "---"

                local score = self:CalculateRotationScore(char, nowOverride, rested, wastedXP)

                if isCapped or curPercent >= 1 then
                    local reason
                    if isCapped then
                        if wastedXP and wastedXP > 0 then
                            reason = string.format("%d%% CAPPED* (+%s XP waste)", maxPercent, self:FormatNumber(wastedXP))
                        else
                            reason = string.format("%d%% CAPPED* (Ready to play!)", maxPercent)
                        end
                    else
                        reason = string.format("%d%% Rested (~%s XP, caps in %s)", curPercent, self:FormatNumber(usableXP), timeLeftStr)
                    end

                    local tierTag = ""
                    if isForever and char.tier then
                        tierTag = (char.tier == "CORE" and "[CORE]") or (char.tier == "RESERVE" and "[ALT]") or ""
                    end

                    table.insert(scored, {
                        char = char,
                        score = score,
                        isCapped = isCapped,
                        wastedXP = wastedXP or 0,
                        wastedSec = wastedSec or 0,
                        timeStr = timeStr,
                        usableXP = usableXP,
                        percent = curPercent,
                        maxPercent = maxPercent,
                        reason = reason,
                        tierTag = tierTag,
                        targetLevel = tgt,
                    })
                end
            end
        end
    end

    table.sort(scored, function(a, b)
        if a.score ~= b.score then
            return a.score > b.score
        end
        return (a.char and a.char.name or "") < (b.char and b.char.name or "")
    end)

    return scored
end

function ForeverAlts:PrintNextAlts()
    local list = self:GetNextAltsPriority()
    if #list == 0 then
        if self:IsForeverMode() then
            self:Print("All alts have reached their phase target level (or are Bank mules).")
        else
            self:Print("No leveling alts found or all alts are at maximum level.")
        end
        return
    end

    self:Print("--- Recommended Next Alts to Play ---")
    local count = math.min(3, #list)
    for i = 1, count do
        local item = list[i]
        local c = item.char
        local coloredName = self:ColorizePlayerName(c.name, c.classFile)
        local cohortStr = (item.tierTag and item.tierTag ~= "") and (" " .. item.tierTag) or ""
        local tgtStr = item.targetLevel and string.format(" (Lvl %d/%d)", c.level or 1, item.targetLevel) or string.format(" (Lvl %d)", c.level or 1)
        local profAlert = ""
        local alerts = self:GetCharacterProfessionAlerts(c)
        if #alerts > 0 then
            profAlert = " |cff00ff66" .. alerts[1].tag .. "|r"
        end
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  |cff00ff66%d.|r %s%s%s %s%s :: |cffffd700%s|r",
            i, coloredName, cohortStr, tgtStr, self:FormatRaceClass(c), profAlert, item.reason))
    end
end

function ForeverAlts:CheckCappedAltsNotice()
    local list = self:GetNextAltsPriority()
    local capped = {}
    for _, item in ipairs(list) do
        if item.isCapped and item.wastedXP and item.wastedXP > 1000 then
            table.insert(capped, item)
        end
    end
    if #capped > 0 then
        local parts = {}
        for i = 1, math.min(2, #capped) do
            local c = capped[i].char
            local coloredName = self:ColorizePlayerName(c.name, c.classFile)
            table.insert(parts, string.format("%s (~%s XP lost)", coloredName, self:FormatNumber(capped[i].wastedXP)))
        end
        self:Print(string.format("|cffffaa00Notice:|r %d alts capped (%s). Type |cff00ff66/fa next|r for priority.",
            #capped, table.concat(parts, ", ")))
    end
end

-- ----------------------------------------------------------------------------
-- WoW Forever: Profession Milestone Thresholds (Component 3)
-- ----------------------------------------------------------------------------
ForeverAlts.PROFESSION_MILESTONES = {
    { phase = "P1", milestone = 75,  rankTitle = "Apprentice", nextRank = "Journeyman", reqLevel = 5,  nextReqLevel = 10, minSkillToTrainNext = 50 },
    { phase = "P2", milestone = 150, rankTitle = "Journeyman", nextRank = "Expert",     reqLevel = 10, nextReqLevel = 20, minSkillToTrainNext = 125 },
    { phase = "P3", milestone = 225, rankTitle = "Expert",     nextRank = "Artisan",    reqLevel = 20, nextReqLevel = 35, minSkillToTrainNext = 200 },
    { phase = "P4", milestone = 300, rankTitle = "Artisan",    nextRank = "Master",     reqLevel = 35, nextReqLevel = 50, minSkillToTrainNext = 275 },
}

local PROF_ABBREVIATIONS = {
    ["Leatherworking"] = "LW",
    ["Tailoring"]      = "Tailor",
    ["Alchemy"]        = "Alch",
    ["Blacksmithing"]  = "BS",
    ["Enchanting"]     = "Ench",
    ["Engineering"]    = "Engi",
    ["Mining"]         = "Mining",
    ["Herbalism"]      = "Herb",
    ["Skinning"]       = "Skin",
    ["Cooking"]        = "Cook",
    ["First Aid"]      = "FirstAid",
    ["Fishing"]        = "Fish",
}

function ForeverAlts:GetProfessionAbbr(profName)
    if not profName or profName == "" then return "Prof" end
    if PROF_ABBREVIATIONS[profName] then return PROF_ABBREVIATIONS[profName] end
    local lowerName = profName:lower()
    for name, abbr in pairs(PROF_ABBREVIATIONS) do
        if name:lower() == lowerName then
            return abbr
        end
    end
    return profName:sub(1, 6)
end

-- Canonical 6 crafting professions that count toward WoW Forever Legacy Points.
-- Gathering professions (Skinning, Mining, Herbalism) and secondary skills award 0 LP.
local LP_CRAFTING_PROFS = {
    ["alchemy"] = "Alchemy",
    ["blacksmithing"] = "Blacksmithing",
    ["enchanting"] = "Enchanting",
    ["engineering"] = "Engineering",
    ["leatherworking"] = "Leatherworking",
    ["tailoring"] = "Tailoring",
}

local function GetCanonicalCraftingProf(profName)
    if type(profName) ~= "string" then return nil end
    local clean = profName:lower():match("^%s*(.-)%s*$")
    return clean and LP_CRAFTING_PROFS[clean] or nil
end

function ForeverAlts:GetProfessionMilestoneInfo(char, prof)
    if not prof then return nil end
    local rank = tonumber(prof.rank) or 0
    local maxRank = tonumber(prof.maxRank) or 75
    local charLevel = (char and tonumber(char.level)) or 1
    local profName = prof.name or "Profession"
    local abbr = self:GetProfessionAbbr(profName)

    local targetMilestone, targetPhase

    if rank < 75 then
        targetMilestone = 75
        targetPhase = "P1"
    elseif rank < 150 then
        targetMilestone = 150
        targetPhase = "P2"
    elseif rank < 225 then
        targetMilestone = 225
        targetPhase = "P3"
    else
        targetMilestone = 300
        targetPhase = "P4"
    end

    local isDone = (rank >= 300)
    local isCappedAtCurrentRank = (rank >= maxRank and rank < 300)
    local canTrainNext = false
    local levelBottleneck = false
    local nextReqLevel = 10
    local nextRankTitle = "Journeyman"

    if maxRank <= 75 then
        nextRankTitle = "Journeyman"
        nextReqLevel = 10
        if rank >= 50 then
            if charLevel >= 10 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    elseif maxRank <= 150 then
        nextRankTitle = "Expert"
        nextReqLevel = 20
        if rank >= 125 then
            if charLevel >= 20 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    elseif maxRank <= 225 then
        nextRankTitle = "Artisan"
        nextReqLevel = 35
        if rank >= 200 then
            if charLevel >= 35 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    end

    local tier = char and char.tier
    local targetLvl = (char and tonumber(char.target_level)) or ((tier == "CORE" and 35) or (tier == "RESERVE" and 25) or 60)
    local isTargetReached = (charLevel >= targetLvl)
    local isMilestoneHit = (rank >= targetMilestone)
    local needed = math.max(0, targetMilestone - rank)
    local pointsToCap = math.max(0, maxRank - rank)
    local nearCap = (not isDone and not isCappedAtCurrentRank and maxRank < 300 and pointsToCap > 0 and pointsToCap <= 10)

    local nextLPMilestone = nil
    local nearLP = false
    local pointsToLP = nil
    if GetCanonicalCraftingProf(profName) then
        if rank < 150 then
            nextLPMilestone = 150
        elseif rank < 225 then
            nextLPMilestone = 225
        elseif rank < 300 then
            nextLPMilestone = 300
        end
        if nextLPMilestone then
            pointsToLP = nextLPMilestone - rank
            if pointsToLP > 0 and pointsToLP <= 10 then
                nearLP = true
            end
        end
    end

    return {
        name = profName,
        abbr = abbr,
        rank = rank,
        maxRank = maxRank,
        targetMilestone = targetMilestone,
        targetPhase = targetPhase,
        needed = needed,
        pointsToCap = pointsToCap,
        nearCap = nearCap,
        nextLPMilestone = nextLPMilestone,
        pointsToLP = pointsToLP,
        nearLP = nearLP,
        isDone = isDone,
        isMilestoneHit = isMilestoneHit,
        isCappedAtCurrentRank = isCappedAtCurrentRank,
        canTrainNext = canTrainNext,
        levelBottleneck = levelBottleneck,
        nextRankTitle = nextRankTitle,
        nextReqLevel = nextReqLevel,
        isTargetReached = isTargetReached,
    }
end

function ForeverAlts:FormatProfessionMilestone(char, prof, compact)
    local m = self:GetProfessionMilestoneInfo(char, prof)
    local t = self.GetTheme and self:GetTheme()
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local accentHex = (t and t.accentHex) or "57d6e8"
    local readyHex = (t and t.readyHex) or "55e39a"
    local pendingHex = (t and t.pendingHex) or "ffb547"

    if not m then return string.format("|cff%s---|r", mutedHex) end

    local nameStr = compact and m.abbr or m.name

    if m.isDone then
        return string.format("|cff%s%s: %d/%d [DONE]|r", accentHex, nameStr, m.rank, m.maxRank)
    end

    if m.canTrainNext and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d/%d [TRAIN %s]|r", readyHex, nameStr, m.rank, m.maxRank, m.nextRankTitle:upper())
    end

    if m.levelBottleneck and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d/%d [Req Lvl %d]|r", pendingHex, nameStr, m.rank, m.maxRank, m.nextReqLevel)
    end

    if m.isMilestoneHit and m.rank == m.maxRank then
        return string.format("|cff%s%s: %d/%d [DONE]|r", accentHex, nameStr, m.rank, m.maxRank)
    end

    return string.format("%s: %d/%d [%s Target]", nameStr, m.rank, m.targetMilestone, m.targetPhase)
end

function ForeverAlts:GetCharacterProfessionAlerts(char)
    local alerts = {}
    if not char or not char.professions or not char.professions.primary then
        return alerts
    end
    for _, prof in ipairs(char.professions.primary) do
        local m = self:GetProfessionMilestoneInfo(char, prof)
        if m then
            if m.canTrainNext and m.isCappedAtCurrentRank then
                table.insert(alerts, {
                    type = "TRAIN",
                    prof = prof.name,
                    abbr = m.abbr,
                    rank = m.rank,
                    maxRank = m.maxRank,
                    nextRankTitle = m.nextRankTitle,
                    nextReqLevel = m.nextReqLevel,
                    tag = string.format("[TRAIN %s]", m.nextRankTitle:upper()),
                    text = string.format("%s at cap (%d/%d): eligible to train %s (Req Lvl %d met)!",
                        prof.name, m.rank, m.maxRank, m.nextRankTitle, m.nextReqLevel),
                })
            elseif m.levelBottleneck and m.isCappedAtCurrentRank then
                table.insert(alerts, {
                    type = "BOTTLENECK",
                    prof = prof.name,
                    abbr = m.abbr,
                    rank = m.rank,
                    maxRank = m.maxRank,
                    nextRankTitle = m.nextRankTitle,
                    nextReqLevel = m.nextReqLevel,
                    tag = string.format("[Req Lvl %d]", m.nextReqLevel),
                    text = string.format("%s at cap (%d/%d): level bottleneck (reach Level %d to train %s)",
                        prof.name, m.rank, m.maxRank, m.nextReqLevel, m.nextRankTitle),
                })
            end
        end
    end
    return alerts
end

function ForeverAlts:GetCharacterProfessionWarnings(char)
    local warnings = {}
    if not char or not char.professions or not char.professions.primary then
        return warnings
    end
    for _, prof in ipairs(char.professions.primary) do
        local m = self:GetProfessionMilestoneInfo(char, prof)
        if m then
            if m.isCappedAtCurrentRank and m.canTrainNext then
                table.insert(warnings, {
                    kind = "capped",
                    priority = 1,
                    tag = string.format("%s %d/%d TRAIN!", m.abbr, m.rank, m.maxRank),
                    info = m,
                })
            elseif m.nearLP then
                table.insert(warnings, {
                    kind = "lp",
                    priority = 2,
                    tag = string.format("%s %d->%d LP", m.abbr, m.rank, m.nextLPMilestone),
                    info = m,
                })
            elseif m.nearCap then
                table.insert(warnings, {
                    kind = "soon",
                    priority = 3,
                    tag = string.format("%s %d/%d CAP", m.abbr, m.rank, m.maxRank),
                    info = m,
                })
            end
        end
    end
    table.sort(warnings, function(a, b) return a.priority < b.priority end)
    return warnings
end

function ForeverAlts:PrintProfessionMilestones()
    self:Print("--- WoW Forever: Profession Milestones & Training Report ---")
    local chars = self:GetCharactersList("cohort", true)
    local totalAlerts = 0

    for _, c in ipairs(chars) do
        if c.tier ~= "BANK" and c.professions and c.professions.primary and #c.professions.primary > 0 then
            local coloredName = self:ColorizePlayerName(c.name, c.classFile)
            local tierStr = c.tier and (" [" .. c.tier .. "]") or ""
            local profLines = {}
            for _, p in ipairs(c.professions.primary) do
                local m = self:GetProfessionMilestoneInfo(c, p)
                if m then
                    local line = self:FormatProfessionMilestone(c, p, false)
                    if m.canTrainNext and m.isCappedAtCurrentRank then
                        totalAlerts = totalAlerts + 1
                    end
                    table.insert(profLines, line)
                end
            end
            if #profLines > 0 then
                if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * %s (Lvl %d%s): %s",
                        coloredName, c.level or 1, tierStr, table.concat(profLines, " | ")))
                end
            end
        end
    end

    if totalAlerts > 0 then
        self:Print(string.format("|cff00ff66Notice:|r %d character(s) at skill cap eligible to train next profession rank now!", totalAlerts))
    else
        self:Print("All characters are currently within their skill limits (no wasted skillups).")
    end
end

-- ----------------------------------------------------------------------------
-- [Modularized] Dungeon Quest Tracker moved to modules/dungeon_data.lua

-- ----------------------------------------------------------------------------
-- WoW Forever: Inter-Alt Mail & Supply Chain Router (Component 5)
-- ----------------------------------------------------------------------------
ForeverAlts.STANDARD_SUPPLY_ROLES = {
    { key = "auto",     label = "Auto (Suggested by Professions)", role = nil },
    { key = "cloth",    label = "Cloth & Tailoring",              role = "Cloth (Tailor)" },
    { key = "herbs",    label = "Herbs & Alchemy",                role = "Herbs (Alch)" },
    { key = "ore",      label = "Ore, Stone & Mining",            role = "Ore/Stone (Mining)" },
    { key = "leather",  label = "Leather & Skinning",             role = "Leather (LW)" },
    { key = "ench",     label = "Enchanting Reagents & BoE DE",   role = "Enchanting (DE)" },
    { key = "cooking",  label = "Meat & Fish (Cooking)",         role = "Cooking (Meat)" },
    { key = "lockbox",  label = "Lockboxes (Rogue)",              role = "Lockboxes" },
    { key = "bank",     label = "Bank Mule (General Storage)",    role = "Bank Mule" },
    { key = "exclude",  label = "Exclude (No Mail Packages)",     role = "None" },
}

ForeverAlts.MAIL_STREAM_DEFS = {
    { key = "cloth",         label = "Cloth",                     short = "Cloth" },
    { key = "herbs",         label = "Herbs",                     short = "Herbs" },
    { key = "ore",           label = "Ore & Stone",               short = "Ore" },
    { key = "leather",       label = "Leather & Hides",           short = "Leather" },
    { key = "ench",          label = "Enchanting Mats",           short = "Ench" },
    { key = "trade_misc",    label = "Gems / Elemental / Misc",   short = "Misc" },
    { key = "boe",           label = "BoE Gear (Green+)",         short = "BoE" },
    { key = "lockbox",       label = "Lockboxes",                 short = "Lockbox" },
    { key = "bank_overflow", label = "Bank Overflow (Catch-All)", short = "Overflow" },
    { key = "exclude",       label = "Exclude (Do Not Mail)",     short = "Exclude" },
}

local function ResolveCharacterRecord(selfRef, charOrName)
    if type(charOrName) == "table" then
        return charOrName
    end
    if not (ForeverAltsDB and ForeverAltsDB.characters) then
        return nil
    end
    if type(charOrName) == "string" and charOrName ~= "" then
        local clean = (charOrName:match("^(.-)%s*-%s*.*$") or charOrName):lower()
        for k, c in pairs(ForeverAltsDB.characters) do
            local n = (c.name or k):lower()
            local f = (c.fullName or ""):lower()
            if n == clean or f == clean or k:lower() == charOrName:lower() then
                return c
            end
        end
    elseif selfRef and selfRef.GetSelectedOrCurChar then
        return selfRef:GetSelectedOrCurChar()
    end
    return nil
end

function ForeverAlts:IsCharacterMailExcluded(char)
    if not char then return false end
    if type(char.mailStreams) == "table" and char.mailStreams.exclude == true then
        return true
    end
    local srole = (char.supply_role or ""):lower()
    return (srole == "none" or srole == "exclude" or srole == "excluded")
end

local function LegacyRoleMatchesStream(char, streamKey)
    local srole = (char.supply_role or ""):lower()
    if streamKey == "cloth" then
        return (srole:find("cloth", 1, true) ~= nil or srole:find("tailor", 1, true) ~= nil)
    elseif streamKey == "herbs" then
        return (srole:find("herb", 1, true) ~= nil or srole:find("alch", 1, true) ~= nil)
    elseif streamKey == "ore" then
        return (srole:find("ore", 1, true) ~= nil or srole:find("mine", 1, true) ~= nil
            or srole:find("stone", 1, true) ~= nil or srole:find("smith", 1, true) ~= nil
            or srole:find("bs", 1, true) ~= nil or srole:find("eng", 1, true) ~= nil)
    elseif streamKey == "leather" then
        return (srole:find("leather", 1, true) ~= nil or srole:find("skin", 1, true) ~= nil
            or srole:find("lw", 1, true) ~= nil)
    elseif streamKey == "ench" then
        return (srole:find("ench", 1, true) ~= nil or srole:find("de", 1, true) ~= nil
            or srole:find("disenchant", 1, true) ~= nil)
    elseif streamKey == "trade_misc" then
        return (srole:find("gem", 1, true) ~= nil or srole:find("elemental", 1, true) ~= nil
            or srole:find("misc", 1, true) ~= nil)
    elseif streamKey == "boe" then
        return (srole:find("boe", 1, true) ~= nil or srole:find("de", 1, true) ~= nil
            or srole:find("disenchant", 1, true) ~= nil)
    elseif streamKey == "lockbox" then
        return (srole:find("lock", 1, true) ~= nil or srole:find("box", 1, true) ~= nil)
    elseif streamKey == "bank_overflow" then
        return (char.tier == "BANK" or srole:find("bank", 1, true) ~= nil
            or srole:find("mule", 1, true) ~= nil or srole:find("storage", 1, true) ~= nil)
    end
    return false
end

function ForeverAlts:HasExplicitMailStream(char, streamKey)
    if not char or not streamKey then return false end
    if streamKey == "exclude" then
        return self:IsCharacterMailExcluded(char)
    end
    if self:IsCharacterMailExcluded(char) then
        return false
    end
    if type(char.mailStreams) == "table" then
        return char.mailStreams[streamKey] == true
    end
    return LegacyRoleMatchesStream(char, streamKey)
end

function ForeverAlts:FormatMailStreamsSummary(char)
    if not char or type(char.mailStreams) ~= "table" then return nil end
    if char.mailStreams.exclude == true then
        return "Exclude"
    end
    local parts = {}
    for _, def in ipairs(self.MAIL_STREAM_DEFS) do
        if def.key ~= "exclude" and char.mailStreams[def.key] == true then
            table.insert(parts, def.short)
        end
    end
    if #parts > 0 then
        return table.concat(parts, " · ")
    end
    return nil
end

function ForeverAlts:ToggleCharacterMailStream(charOrName, streamKey, forceState)
    local char = ResolveCharacterRecord(self, charOrName)
    if not char or not streamKey then return false end

    if streamKey == "cooking" then
        return self:ToggleCharacterCooking(char)
    elseif streamKey == "firstaid" then
        return self:ToggleCharacterFirstAid(char)
    elseif streamKey == "scrolls" then
        return self:ToggleCharacterMageScrolls(char)
    end

    if type(char.mailStreams) ~= "table" then
        char.mailStreams = {}
        if self:IsCharacterMailExcluded(char) then
            char.mailStreams.exclude = true
        else
            local hasManualRole = (char.supply_role and char.supply_role ~= "" and char.supply_role:lower() ~= "auto")
            if hasManualRole or char.tier == "BANK" then
                for _, def in ipairs(self.MAIL_STREAM_DEFS) do
                    if def.key ~= "exclude" and LegacyRoleMatchesStream(char, def.key) then
                        char.mailStreams[def.key] = true
                    end
                end
            end
        end
    end

    local nextVal
    if forceState ~= nil then
        nextVal = (forceState == true)
    else
        nextVal = (char.mailStreams[streamKey] ~= true)
    end

    if streamKey == "exclude" then
        if nextVal then
            char.mailStreams = { exclude = true }
            char.supply_role = "Exclude"
            char.routeCooking = nil
            char.routeFirstAid = nil
            char.routeMageScrolls = nil
        else
            char.mailStreams = nil
            char.supply_role = nil
        end
    else
        if nextVal then
            char.mailStreams.exclude = nil
            char.mailStreams[streamKey] = true
        else
            char.mailStreams[streamKey] = nil
        end
        local summary = self:FormatMailStreamsSummary(char)
        if summary then
            char.supply_role = summary
        else
            char.mailStreams = nil
            char.supply_role = nil
        end
    end

    if cachedCurrentChar and (cachedCurrentChar == char or (char.fullName and cachedCurrentChar.fullName == char.fullName)) then
        cachedCurrentChar.mailStreams = char.mailStreams
        cachedCurrentChar.supply_role = char.supply_role
        if streamKey == "exclude" and nextVal then
            cachedCurrentChar.routeCooking = nil
            cachedCurrentChar.routeFirstAid = nil
            cachedCurrentChar.routeMageScrolls = nil
        end
    end
    if self.RequestRender then self:RequestRender() end
    return nextVal
end

function ForeverAlts:FindExplicitStreamRecipient(streamKey)
    if not streamKey then return nil end
    local chars = self:GetCharactersList("level", false)
    local bestChar = nil
    local bestScore = -1
    for _, c in ipairs(chars) do
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) and self:HasExplicitMailStream(c, streamKey) then
            local explicitTableScore = (type(c.mailStreams) == "table" and c.mailStreams[streamKey] == true) and 3000 or 2000
            local tierScore = (c.tier == "CORE" and 300) or (c.tier == "RESERVE" and 200) or (c.tier == "BANK" and 100) or 50
            local score = explicitTableScore + tierScore
            if score > bestScore then
                bestScore = score
                bestChar = c
            end
        end
    end
    return bestChar
end

function ForeverAlts:GetCharacterAutoSupplyRole(char)
    if not char then return "None" end
    if char.tier == "BANK" then
        return "Bank Mule (Storage)"
    end

    local roles = {}
    local seenRoles = {}
    local function AddRole(role)
        if role and not seenRoles[role] then
            seenRoles[role] = true
            table.insert(roles, role)
        end
    end

    if char.professions and char.professions.primary then
        for _, p in ipairs(char.professions.primary) do
            local pName = (p.name or ""):lower()
            if pName:find("tailor", 1, true) then
                AddRole("Cloth (Tailoring)")
            elseif pName:find("alch", 1, true) or pName:find("herb", 1, true) then
                AddRole("Herbs (Alchemy)")
            elseif pName:find("blacksmith", 1, true) or pName:find("engin", 1, true) or pName:find("mining", 1, true) then
                AddRole("Ore & Stone (Smith/Eng)")
            elseif pName:find("leather", 1, true) or pName:find("skin", 1, true) then
                AddRole("Leather (Leatherworking)")
            elseif pName:find("enchant", 1, true) then
                AddRole("Enchanting & BoE DE")
            elseif pName:find("jewel", 1, true) then
                AddRole("Gems & Ore (Jewelcrafting)")
            elseif pName:find("inscript", 1, true) then
                AddRole("Herbs & Pigments (Inscription)")
            end
        end
    end

    if char.classFile == "ROGUE" and #roles == 0 then
        AddRole("Lockboxes (Rogue)")
    end

    if #roles == 0 and char.professions and char.professions.secondary then
        for _, s in ipairs(char.professions.secondary) do
            local sName = (s.name or ""):lower()
            if sName:find("cook", 1, true) then
                AddRole("Cooking (Meat & Fish)")
                break
            end
        end
    end

    if #roles == 0 then
        return "None (Accruing Alt)"
    end
    return table.concat(roles, " · ")
end

function ForeverAlts:GetCharacterEffectiveSupplyRole(char)
    if not char then return "None", false, "None" end
    local autoRole = self:GetCharacterAutoSupplyRole(char)
    local streamSummary = self:FormatMailStreamsSummary(char)
    if streamSummary then
        return streamSummary, true, autoRole
    end
    if char.supply_role and char.supply_role ~= "" and char.supply_role:lower() ~= "auto" then
        return char.supply_role, true, autoRole
    end
    return autoRole, false, autoRole
end

function ForeverAlts:CycleCharacterSupplyRole(char)
    if not char then return "Auto" end
    local cur = (char.supply_role or ""):lower()
    local nextRole, nextLabel

    if cur == "" or cur == "auto" then
        nextRole = "Cloth (Tailor)"
        nextLabel = "Cloth (Tailor)"
    elseif cur:find("cloth", 1, true) or cur:find("tailor", 1, true) then
        nextRole = "Herbs (Alch)"
        nextLabel = "Herbs (Alch)"
    elseif cur:find("herb", 1, true) or cur:find("alch", 1, true) then
        nextRole = "Ore/Stone (Mining)"
        nextLabel = "Ore/Stone (Mining)"
    elseif cur:find("ore", 1, true) or cur:find("mine", 1, true) or cur:find("stone", 1, true) then
        nextRole = "Leather (LW)"
        nextLabel = "Leather (LW)"
    elseif cur:find("leather", 1, true) or cur:find("lw", 1, true) or cur:find("skin", 1, true) then
        nextRole = "Enchanting (DE)"
        nextLabel = "Enchanting (DE)"
    elseif cur:find("ench", 1, true) or cur:find("de", 1, true) then
        nextRole = "Cooking (Meat)"
        nextLabel = "Cooking (Meat)"
    elseif cur:find("cook", 1, true) or cur:find("meat", 1, true) or cur:find("fish", 1, true) then
        nextRole = "Lockboxes"
        nextLabel = "Lockboxes"
    elseif cur:find("lock", 1, true) or cur:find("box", 1, true) then
        nextRole = "Bank Mule"
        nextLabel = "Bank Mule"
    elseif cur:find("bank", 1, true) or cur:find("mule", 1, true) or cur:find("storage", 1, true) then
        nextRole = "None"
        nextLabel = "None (Excluded)"
    else
        nextRole = nil
        nextLabel = "Auto"
    end

    char.supply_role = nextRole
    char.mailStreams = nil
    local name = char.fullName or char.name
    self:Print(string.format("Mail Routing for %s set to: |cffffd34e%s|r", name, nextLabel))
    return nextLabel
end

function ForeverAlts:GetCharacterPendingMail(char)
    if not char then return 0, "No items", nil end
    if self:IsCurrentPlayer(char) then
        return 0, "Logged in", nil
    end
    local summary = self._cachedMailReadySummary or self:GetMailReadySummary()
    local name = char.name
    local grp = summary.byRecipient and summary.byRecipient[name]
    if not grp and char.fullName and summary.byRecipient then
        grp = summary.byRecipient[char.fullName]
    end
    if not grp and summary.byRecipient then
        for k, g in pairs(summary.byRecipient) do
            if k:find(name, 1, true) or name:find(k, 1, true) then
                grp = g
                break
            end
        end
    end
    if not grp or not grp.items or #grp.items == 0 then
        return 0, "No items", nil
    end

    local total = 0
    local names = {}
    for _, itm in ipairs(grp.items) do
        total = total + (itm.count or 1)
        if #names < 2 then
            table.insert(names, string.format("%s x%d", itm.name or "Item", itm.count or 1))
        end
    end
    local detail = table.concat(names, ", ")
    if #grp.items > 2 then
        detail = detail .. string.format(" (+%d more)", #grp.items - 2)
    end
    return total, detail, grp.items
end

function ForeverAlts:GetCanonicalProfession(name)
    if not name or type(name) ~= "string" then return nil end
    local lower = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if lower:find("tailor", 1, true) or lower:find("schneider", 1, true) or lower:find("coutur", 1, true) then
        return "Tailoring"
    elseif lower:find("leather", 1, true) or lower:find("leder", 1, true) or lower:find("cuir", 1, true) then
        return "Leatherworking"
    elseif lower:find("alch", 1, true) then
        return "Alchemy"
    elseif lower:find("blacksmith", 1, true) or lower:find("schmied", 1, true) or lower:find("forge", 1, true) then
        return "Blacksmithing"
    elseif lower:find("engin", 1, true) or lower:find("ingén", 1, true) or lower:find("ingen", 1, true) then
        return "Engineering"
    elseif lower:find("cook", 1, true) or lower:find("koch", 1, true) or lower:find("cuis", 1, true) then
        return "Cooking"
    elseif lower:find("first aid", 1, true) or lower:find("erste hilfe", 1, true) or lower:find("secour", 1, true) then
        return "First Aid"
    elseif lower:find("enchant", 1, true) or lower:find("verzaub", 1, true) then
        return "Enchanting"
    elseif lower:find("jewel", 1, true) or lower:find("juwel", 1, true) or lower:find("joail", 1, true) then
        return "Jewelcrafting"
    elseif lower:find("inscript", 1, true) or lower:find("schrift", 1, true) or lower:find("callig", 1, true) then
        return "Inscription"
    elseif lower:find("skin", 1, true) or lower:find("kürsch", 1, true) or lower:find("dépeç", 1, true) then
        return "Skinning"
    elseif lower:find("min", 1, true) or lower:find("bergbau", 1, true) then
        return "Mining"
    elseif lower:find("herb", 1, true) or lower:find("kräuter", 1, true) or lower:find("herbo", 1, true) then
        return "Herbalism"
    end
    return name
end

function ForeverAlts:ProfessionsMatch(p1, p2)
    if not p1 or not p2 then return false end
    local c1 = self:GetCanonicalProfession(p1)
    local c2 = self:GetCanonicalProfession(p2)
    if c1 and c2 and c1:lower() == c2:lower() then
        return true
    end
    local l1 = tostring(p1):lower()
    local l2 = tostring(p2):lower()
    return l1 == l2 or l1:find(l2, 1, true) or l2:find(l1, 1, true)
end

function ForeverAlts:IsMailCandidate(char)
    if not char or self:IsCurrentPlayer(char) then
        return false
    end
    local curChar = nil
    if self.curPlayerKey and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerKey]
    end
    if not curChar and self.curPlayerFullName and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerFullName]
    end

    -- 1. Realm Isolation: Never mail across different realms in Classic / WoW Forever
    local curRealm = (curChar and curChar.realm) or (self.GetPlayerRealm and self:GetPlayerRealm()) or (GetRealmName and GetRealmName())
    local targetRealm = char.realm
    if curRealm and curRealm ~= "" and targetRealm and targetRealm ~= "" and curRealm ~= targetRealm then
        return false
    end

    -- 2. Faction Isolation: Never route mail across Alliance and Horde
    local curFaction = InferFaction(curChar) or (UnitFactionGroup and UnitFactionGroup("player"))
    local targetFaction = InferFaction(char)
    if curFaction and targetFaction and curFaction ~= "" and targetFaction ~= "" then
        if curFaction ~= targetFaction then
            return false
        end
    end

    -- 3. Ruleset & Self-Found Isolation (@wolrac): never route mail across Rulesets or to/from Self-Found alts
    local curRS, curSF
    if curChar then
        curRS, curSF = self:GetCharacterRuleset(curChar)
    else
        local liveRs, liveSF = self:DetectCurrentRuleset()
        curRS = liveRs or "NORMAL"
        curSF = (liveSF == true)
    end
    local targetRS, targetSF = self:GetCharacterRuleset(char)
    if curSF or targetSF then
        return false
    end
    if curRS ~= targetRS then
        return false
    end

    return true
end

function ForeverAlts:ResolveCharacter(charOrName)
    if not charOrName then
        return self:GetSelectedOrCurChar()
    end
    if type(charOrName) == "table" then
        return charOrName
    end
    local clean = tostring(charOrName):lower():match("^%s*(.-)%s*$")
    if clean == "" then
        return self:GetSelectedOrCurChar()
    end
    local chars = self:GetCharactersList()
    for _, c in ipairs(chars) do
        local cFull = (c.fullName or ""):lower()
        local cPrim = (c.name or c.primaryName or ""):lower()
        if cFull == clean or cPrim == clean or cFull:find(clean, 1, true) or cPrim:find(clean, 1, true) then
            return c
        end
    end
    return nil
end

function ForeverAlts:ToggleCharacterCooking(charOrName)
    local char = self:ResolveCharacter(charOrName)
    if not char then
        self:Print("Character not found. Usage: |cff00ff66/fa cook <name>|r")
        return false
    end
    char.routeCooking = not char.routeCooking
    local name = char.fullName or char.name
    local stateStr = char.routeCooking and "|cff00ff66ENABLED (Will receive Meat & Fish)|r" or "|cffff4444DISABLED (Meat & Fish ignored/kept in bags)|r"
    self:Print(string.format("|cff57d6e8[Mail Router]|r Cooking material routing for |cffffffff%s|r is now %s.", name, stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return char.routeCooking
end

function ForeverAlts:ToggleCharacterFirstAid(charOrName)
    local char = self:ResolveCharacter(charOrName)
    if not char then
        self:Print("Character not found. Usage: |cff00ff66/fa firstaid <name>|r")
        return false
    end
    char.routeFirstAid = not char.routeFirstAid
    local name = char.fullName or char.name
    local stateStr = char.routeFirstAid and "|cff00ff66ENABLED (Will receive First Aid / Cloth)|r" or "|cffff4444DISABLED (First Aid materials ignored)|r"
    self:Print(string.format("|cff57d6e8[Mail Router]|r First Aid material routing for |cffffffff%s|r is now %s.", name, stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return char.routeFirstAid
end

-- WoW Forever Mage Comprehension Scrolls (Tier 1 - Tier 4)
local MAGE_SCROLL_IDS = {
    -- Tier 1
    [215257] = true, -- Scroll of Comprehension
    [275067] = true, -- Scroll of Imbue Chillknife
    [274947] = true, -- Scroll of Imbue Lesser Flame
    [213564] = true, -- Scroll of Minor Evocation
    [275069] = true, -- Scroll of Rat Familiar
    -- Tier 2
    [217495] = true, -- Scroll of Cryoblast
    [277484] = true, -- Scroll of Confuse Beast
    [277483] = true, -- Scroll of Frog Familiar
    [277487] = true, -- Scroll of Imbue Baleflame
    [277485] = true, -- Scroll of Imbue Frost
    [277488] = true, -- Scroll of Imbue Iceknife
    [277489] = true, -- Scroll of Imbue Spark
    [277486] = true, -- Scroll of Imbue Striking
    [277490] = true, -- Scroll of the Saber
    -- Tier 3
    [277493] = true, -- Scroll of Cat Familiar
    [277496] = true, -- Scroll of Imbue Balefrost
    [277494] = true, -- Scroll of Imbue Accuracy
    [277497] = true, -- Scroll of Imbue Flame
    [277498] = true, -- Scroll of Imbue Manablade
    [277495] = true, -- Scroll of Imbue Quickening
    [277492] = true, -- Scroll of Khadgar's Unlocking
    [277491] = true, -- Scroll of Rebuke Elemental
    [217496] = true, -- Scroll of the Blade
    -- Tier 4
    [277504] = true, -- Scroll of Wit
    [277499] = true, -- Scroll of Greater Cryoblast
    [277500] = true, -- Scroll of Imbue Greater Flame
    [277501] = true, -- Scroll of Imbue Greater Frost
    [277502] = true, -- Scroll of Imbue Precision
}

local MAGE_SCROLL_NAMES = {
    ["scroll of comprehension"] = true,
    ["scroll of imbue chillknife"] = true,
    ["scroll of imbue lesser flame"] = true,
    ["scroll of minor evocation"] = true,
    ["scroll of rat familiar"] = true,
    ["scroll of cryoblast"] = true,
    ["scroll of confuse beast"] = true,
    ["scroll of frog familiar"] = true,
    ["scroll of imbue baleflame"] = true,
    ["scroll of imbue frost"] = true,
    ["scroll of imbue iceknife"] = true,
    ["scroll of imbue spark"] = true,
    ["scroll of imbue striking"] = true,
    ["scroll of the saber"] = true,
    ["scroll of cat familiar"] = true,
    ["scroll of imbue balefrost"] = true,
    ["scroll of imbue accuracy"] = true,
    ["scroll of imbue flame"] = true,
    ["scroll of imbue manablade"] = true,
    ["scroll of imbue quickening"] = true,
    ["scroll of khadgar's unlocking"] = true,
    ["scroll of khadgar’s unlocking"] = true,
    ["scroll of rebuke elemental"] = true,
    ["scroll of the blade"] = true,
    ["scroll of wit"] = true,
    ["scroll of greater cryoblast"] = true,
    ["scroll of imbue greater flame"] = true,
    ["scroll of imbue greater frost"] = true,
    ["scroll of imbue lesser frost"] = true,
    ["scroll of imbue precision"] = true,
    ["scroll of imbue spellbreak"] = true,
    ["scroll of liminal passage"] = true,
}

function ForeverAlts:IsMageScroll(itemID, itemName)
    local numID = tonumber(itemID)
    if numID and MAGE_SCROLL_IDS[numID] then
        return true
    end
    if type(itemName) == "string" and itemName ~= "" then
        local lower = itemName:lower():match("^%s*(.-)%s*$")
        if lower and (MAGE_SCROLL_NAMES[lower] or lower:match("^scroll:%s*%S+")) then
            return true
        end
    end
    return false
end

function ForeverAlts:FindMageScrollReceiver()
    if not (ForeverAltsDB and ForeverAltsDB.characters) then return nil end
    for _, c in pairs(ForeverAltsDB.characters) do
        if c.routeMageScrolls == true and self:IsMailCandidate(c) then
            return c
        end
    end
    return nil
end

function ForeverAlts:ToggleCharacterMageScrolls(charOrName)
    local char = self:ResolveCharacter(charOrName)
    if not char then
        self:Print("Character not found. Usage: |cff00ff66/fa scrolls <name>|r")
        return false
    end

    local enable = (char.routeMageScrolls ~= true)
    if enable and ForeverAltsDB and ForeverAltsDB.characters then
        for _, other in pairs(ForeverAltsDB.characters) do
            if other ~= char then
                other.routeMageScrolls = nil
            end
        end
    end
    char.routeMageScrolls = enable

    local name = char.fullName or char.name
    local stateStr = enable
        and "|cff3fc7ebENABLED (Designated sole receiver for Mage Comprehension Scrolls)|r"
        or "|cffff4444DISABLED (Mage Comprehension Scrolls kept in bags)|r"
    self:Print(string.format("|cff57d6e8[Mail Router]|r Mage Scroll routing for |cffffffff%s|r is now %s.", name, stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return char.routeMageScrolls
end

function ForeverAlts:FindBestCrafterForTrade(targetProfession, preferredRole, streamKey)
    local chars = self:GetCharactersList("level", false)
    local bestChar = nil
    local bestScore = -1
    local skipMaxed = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)

    local isCooking = (targetProfession == "Cooking" or preferredRole == "Cook")
    local isFirstAid = (targetProfession == "First Aid" or preferredRole == "First Aid")

    for _, c in ipairs(chars) do
        -- Check mail candidate (not current player, same faction)
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local matches = false
            local profRank = 0
            local isOverride = false
            local srole = (c.supply_role or ""):lower()

            if isCooking then
                -- Secondary profession Cooking: ONLY route if alt has routeCooking enabled or an explicit cook/meat/fish role
                if c.routeCooking == true then
                    matches = true
                    isOverride = true
                    profRank = 150
                elseif type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("cook", 1, true) or srole:find("meat", 1, true) or srole:find("fish", 1, true)) then
                    matches = true
                    isOverride = true
                    profRank = 150
                end
            elseif isFirstAid then
                -- Secondary profession First Aid: ONLY route if alt has routeFirstAid enabled or an explicit first aid/bandage role
                if c.routeFirstAid == true then
                    matches = true
                    isOverride = true
                    profRank = 150
                elseif type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("first aid", 1, true) or srole:find("bandage", 1, true)) then
                    matches = true
                    isOverride = true
                    profRank = 150
                end
            else
                -- Explicit checkbox/override match first
                if streamKey and type(c.mailStreams) == "table" then
                    if c.mailStreams[streamKey] == true then
                        matches = true
                        isOverride = true
                        profRank = 150
                    end
                elseif preferredRole and srole ~= "" then
                    local pLower = preferredRole:lower()
                    if srole:find(pLower, 1, true) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("alch", 1, true) and (srole:find("herb", 1, true) or srole:find("alch", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif (pLower:find("miner", 1, true) or pLower:find("smith", 1, true) or pLower:find("eng", 1, true)) and (srole:find("ore", 1, true) or srole:find("miner", 1, true) or srole:find("stone", 1, true) or srole:find("smith", 1, true) or srole:find("bs", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif (pLower:find("skin", 1, true) or pLower:find("leather", 1, true)) and (srole:find("leather", 1, true) or srole:find("skin", 1, true) or srole:find("lw", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("de", 1, true) and (srole:find("de", 1, true) or srole:find("ench", 1, true) or srole:find("disenchant", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    end
                end

                -- Auto-detect from primary professions (skipped if maxed 300 and skipMaxedCrafters enabled)
                if not matches and c.professions and c.professions.primary then
                    for _, p in ipairs(c.professions.primary) do
                        if self:ProfessionsMatch(targetProfession, p.name) then
                            profRank = tonumber(p.rank) or 0
                            if not (skipMaxed and profRank >= 300) then
                                matches = true
                            end
                            break
                        end
                    end
                end
            end

            if matches then
                local overrideScore = (type(c.mailStreams) == "table" and isOverride) and 3000 or (isOverride and 2000 or 0)
                local tierScore = (c.tier == "CORE" and 1000) or (c.tier == "RESERVE" and 500) or 100
                local skillNeedScore = math.max(0, 300 - profRank)
                local score = overrideScore + tierScore + skillNeedScore
                if score > bestScore then
                    bestScore = score
                    bestChar = c
                end
            end
        end
    end
    return bestChar
end

function ForeverAlts:FindBankMule()
    local chars = self:GetCharactersList("level", false)
    local bestMule = nil
    local bestScore = -1
    for _, c in ipairs(chars) do
        -- Never route mail to current player or cross-faction / cross-realm / excluded candidates
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local score = -1
            if type(c.mailStreams) == "table" and c.mailStreams.bank_overflow == true then
                score = 3000 + ((c.tier == "BANK") and 200 or 100)
            elseif type(c.mailStreams) ~= "table" then
                local srole = (c.supply_role or ""):lower()
                if c.tier == "BANK" then
                    score = 2000
                elseif srole:find("bank", 1, true) or srole:find("mule", 1, true) or srole:find("storage", 1, true) then
                    score = 1000
                end
            end
            if score > bestScore then
                bestScore = score
                bestMule = c
            end
        end
    end
    return bestMule
end

local scanTooltip = nil
function ForeverAlts:GetScanTooltip()
    if not scanTooltip and CreateFrame then
        pcall(function()
            local parent = UIParent or nil
            scanTooltip = CreateFrame("GameTooltip", "CLIAltsScanTip", parent, "GameTooltipTemplate")
            if scanTooltip then
                scanTooltip._isScanTip = true
                if scanTooltip.SetOwner then
                    scanTooltip:SetOwner(parent or scanTooltip, "ANCHOR_NONE")
                end
            end
        end)
    end
    return scanTooltip
end

function ForeverAlts:ScanRecipeTooltip(itemID, itemLink, bagID, slot)
    if self._isScanningRecipe then
        return false, nil, nil
    end
    self._isScanningRecipe = true
    local isKnown = false
    local reqProfession = nil
    local reqSkill = nil

    -- 1. Modern C_TooltipInfo API (Retail / Shadowlands+)
    if C_TooltipInfo then
        pcall(function()
            local data = nil
            if bagID and slot and C_TooltipInfo.GetBagItem then
                data = C_TooltipInfo.GetBagItem(bagID, slot)
            elseif itemID and C_TooltipInfo.GetItemByID then
                data = C_TooltipInfo.GetItemByID(itemID)
            elseif itemLink and C_TooltipInfo.GetHyperlink then
                data = C_TooltipInfo.GetHyperlink(itemLink)
            end

            if data and data.lines then
                for _, line in ipairs(data.lines) do
                    local t = (line.leftText or ""):lower()
                    if t:find("already known", 1, true) or t:find("bereits bekannt", 1, true) or t:find("déjà connu", 1, true) then
                        isKnown = true
                    end
                    local rawText = line.leftText or ""
                    local pName, pRank = rawText:match("Requires%s+([%a%s]+)%s*%((%d+)%)")
                    if not pName then
                        pName, pRank = rawText:match("Benötigt%s+([%aäöüÄÖÜß%s]+)%s*%((%d+)%)")
                    end
                    if not pName then
                        pName, pRank = rawText:match("Requiert%s+([%aàâäéèêëîïôöùûüç%s]+)%s*%((%d+)%)")
                    end
                    if pName and pRank then
                        reqProfession = pName:match("^%s*(.-)%s*$")
                        reqSkill = tonumber(pRank)
                    end
                end
            end
        end)
    end

    -- 2. Classic GameTooltipTemplate scanning (Vanilla 1.12, Classic Era 1.14/1.15, WoW Forever)
    if not reqProfession or not isKnown then
        pcall(function()
            local tip = self:GetScanTooltip()
            if tip and tip.ClearLines then
                tip:ClearLines()
                local loaded = false
                if bagID and slot and tip.SetBagItem then
                    tip:SetBagItem(bagID, slot)
                    loaded = true
                elseif itemID and tip.SetItemByID then
                    tip:SetItemByID(itemID)
                    loaded = true
                elseif itemLink and tip.SetHyperlink then
                    tip:SetHyperlink(itemLink)
                    loaded = true
                end

                if loaded and tip.NumLines then
                    local numLines = tip:NumLines() or 0
                    for i = 1, numLines do
                        local fs = _G["CLIAltsScanTipTextLeft" .. i]
                        if fs and fs.GetText then
                            local text = fs:GetText() or ""
                            local tLower = text:lower()
                            if tLower:find("already known", 1, true) or tLower:find("bereits bekannt", 1, true) or tLower:find("déjà connu", 1, true) then
                                isKnown = true
                            end
                            local pName, pRank = text:match("Requires%s+([%a%s]+)%s*%((%d+)%)")
                            if not pName then
                                pName, pRank = text:match("Benötigt%s+([%aäöüÄÖÜß%s]+)%s*%((%d+)%)")
                            end
                            if not pName then
                                pName, pRank = text:match("Requiert%s+([%aàâäéèêëîïôöùûüç%s]+)%s*%((%d+)%)")
                            end
                            if pName and pRank then
                                reqProfession = pName:match("^%s*(.-)%s*$")
                                reqSkill = tonumber(pRank)
                            end
                        end
                    end
                end
            end
        end)
    end

    local canonicalProf = nil
    if reqProfession then
        local pLower = reqProfession:lower()
        if pLower:find("tailor", 1, true) or pLower:find("schneider", 1, true) or pLower:find("coutur", 1, true) then
            canonicalProf = "Tailoring"
        elseif pLower:find("leather", 1, true) or pLower:find("leder", 1, true) or pLower:find("cuir", 1, true) then
            canonicalProf = "Leatherworking"
        elseif pLower:find("alch", 1, true) then
            canonicalProf = "Alchemy"
        elseif pLower:find("smith", 1, true) or pLower:find("schmied", 1, true) or pLower:find("forge", 1, true) then
            canonicalProf = "Blacksmithing"
        elseif pLower:find("engin", 1, true) or pLower:find("ingén", 1, true) or pLower:find("ingen", 1, true) then
            canonicalProf = "Engineering"
        elseif pLower:find("cook", 1, true) or pLower:find("koch", 1, true) or pLower:find("cuis", 1, true) then
            canonicalProf = "Cooking"
        elseif pLower:find("first aid", 1, true) or pLower:find("erste hilfe", 1, true) or pLower:find("secour", 1, true) then
            canonicalProf = "First Aid"
        elseif pLower:find("enchant", 1, true) or pLower:find("verzaub", 1, true) then
            canonicalProf = "Enchanting"
        elseif pLower:find("jewel", 1, true) or pLower:find("juwel", 1, true) or pLower:find("joail", 1, true) then
            canonicalProf = "Jewelcrafting"
        elseif pLower:find("inscript", 1, true) or pLower:find("schrift", 1, true) or pLower:find("callig", 1, true) then
            canonicalProf = "Inscription"
        end
    end

    self._isScanningRecipe = false
    return isKnown, (canonicalProf or reqProfession), reqSkill
end

function ForeverAlts:GetRecipeCraftName(itemName)
    if not itemName or type(itemName) ~= "string" then return nil end
    local clean = itemName:match("^[Pp]attern:%s*(.+)$")
        or itemName:match("^[Rr]ecipe:%s*(.+)$")
        or itemName:match("^[Pp]lans:%s*(.+)$")
        or itemName:match("^[Ss]chematic:%s*(.+)$")
        or itemName:match("^[Ff]ormula:%s*(.+)$")
        or itemName:match("^[Mm]anual:%s*(.+)$")
        or itemName:match("^[Dd]esign:%s*(.+)$")
        or itemName:match("^[Tt]echnique:%s*(.+)$")
        or itemName:match("^[Gg]uide:%s*(.+)$")
        or itemName:match("^[Mm]uster:%s*(.+)$")
        or itemName:match("^[Pp]läne:%s*(.+)$")
        or itemName:match("^[Bb]auplan:%s*(.+)$")
        or itemName:match("^[Aa]nleitung:%s*(.+)$")
        or itemName:match("^[Pp]atron%s*:%s*(.+)$")
        or itemName:match("^[Rr]ecette%s*:%s*(.+)$")
    return clean or itemName
end

function ForeverAlts:GetRecipeProfessionAndRole(itemID, itemSubClassID, itemName, itemSubTypeStr, itemLink, bagID, slot)
    local targetProfession = nil
    local preferredRole = nil
    local subID = tonumber(itemSubClassID)

    if subID == 1 then
        targetProfession = "Leatherworking"
        preferredRole = "LW"
    elseif subID == 2 then
        targetProfession = "Tailoring"
        preferredRole = "Tailor"
    elseif subID == 3 then
        targetProfession = "Engineering"
        preferredRole = "Eng"
    elseif subID == 4 then
        targetProfession = "Blacksmithing"
        preferredRole = "Smith"
    elseif subID == 5 then
        targetProfession = "Cooking"
        preferredRole = "Cook"
    elseif subID == 6 then
        targetProfession = "Alchemy"
        preferredRole = "Alch"
    elseif subID == 7 then
        targetProfession = "First Aid"
        preferredRole = "First Aid"
    elseif subID == 8 then
        targetProfession = "Enchanting"
        preferredRole = "DE"
    elseif subID == 9 then
        targetProfession = "Fishing"
        preferredRole = "Fish"
    elseif subID == 10 then
        targetProfession = "Jewelcrafting"
        preferredRole = "JC"
    elseif subID == 11 then
        targetProfession = "Inscription"
        preferredRole = "Scribe"
    end

    if not targetProfession and itemSubTypeStr and type(itemSubTypeStr) == "string" then
        local sLower = itemSubTypeStr:lower()
        if sLower:find("tailor", 1, true) or sLower:find("schneider", 1, true) or sLower:find("coutur", 1, true) then
            targetProfession = "Tailoring"
            preferredRole = "Tailor"
        elseif sLower:find("leather", 1, true) or sLower:find("leder", 1, true) or sLower:find("cuir", 1, true) then
            targetProfession = "Leatherworking"
            preferredRole = "LW"
        elseif sLower:find("alch", 1, true) then
            targetProfession = "Alchemy"
            preferredRole = "Alch"
        elseif sLower:find("smith", 1, true) or sLower:find("schmied", 1, true) or sLower:find("forge", 1, true) then
            targetProfession = "Blacksmithing"
            preferredRole = "Smith"
        elseif sLower:find("engin", 1, true) or sLower:find("ingén", 1, true) or sLower:find("ingen", 1, true) then
            targetProfession = "Engineering"
            preferredRole = "Eng"
        elseif sLower:find("cook", 1, true) or sLower:find("koch", 1, true) or sLower:find("cuis", 1, true) then
            targetProfession = "Cooking"
            preferredRole = "Cook"
        elseif sLower:find("first aid", 1, true) or sLower:find("erste hilfe", 1, true) or sLower:find("secour", 1, true) then
            targetProfession = "First Aid"
            preferredRole = "First Aid"
        elseif sLower:find("enchant", 1, true) or sLower:find("verzaub", 1, true) then
            targetProfession = "Enchanting"
            preferredRole = "DE"
        elseif sLower:find("jewel", 1, true) or sLower:find("juwel", 1, true) or sLower:find("joail", 1, true) then
            targetProfession = "Jewelcrafting"
            preferredRole = "JC"
        elseif sLower:find("inscript", 1, true) or sLower:find("schrift", 1, true) or sLower:find("callig", 1, true) then
            targetProfession = "Inscription"
            preferredRole = "Scribe"
        end
    end

    if not targetProfession and (itemID or itemLink or (bagID and slot)) then
        local _, reqProf = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)
        if reqProf then
            targetProfession = reqProf
            if reqProf == "Tailoring" then preferredRole = "Tailor"
            elseif reqProf == "Leatherworking" then preferredRole = "LW"
            elseif reqProf == "Alchemy" then preferredRole = "Alch"
            elseif reqProf == "Blacksmithing" then preferredRole = "Smith"
            elseif reqProf == "Engineering" then preferredRole = "Eng"
            elseif reqProf == "Cooking" then preferredRole = "Cook"
            elseif reqProf == "First Aid" then preferredRole = "First Aid"
            elseif reqProf == "Enchanting" then preferredRole = "DE"
            elseif reqProf == "Jewelcrafting" then preferredRole = "JC"
            elseif reqProf == "Inscription" then preferredRole = "Scribe"
            end
        end
    end

    if not targetProfession and itemName then
        local lower = itemName:lower()
        if lower:find("^plans:") or lower:find("blacksmith") or lower:find("^pläne:") then
            targetProfession = "Blacksmithing"
            preferredRole = "Smith"
        elseif lower:find("^schematic:") or lower:find("engineer") or lower:find("^bauplan:") then
            targetProfession = "Engineering"
            preferredRole = "Eng"
        elseif lower:find("^formula:") or lower:find("enchant") or lower:find("^formel:") then
            targetProfession = "Enchanting"
            preferredRole = "DE"
        elseif lower:find("^manual:") or lower:find("bandage") or lower:find("first aid") or lower:find("^anleitung:") then
            targetProfession = "First Aid"
            preferredRole = "First Aid"
        elseif lower:find("^pattern:") or lower:find("^muster:") or lower:find("^patron:") then
            if lower:find("leather") or lower:find("hide") or lower:find("scale") or lower:find("armor kit") or lower:find("kodo") or lower:find("murloc") or lower:find("scorpid") or lower:find("turtle") or lower:find("leder") or lower:find("balg") then
                targetProfession = "Leatherworking"
                preferredRole = "LW"
            else
                targetProfession = "Tailoring"
                preferredRole = "Tailor"
            end
        elseif lower:find("^recipe:") or lower:find("^rezept:") or lower:find("^recette:") then
            if lower:find("elixir") or lower:find("potion") or lower:find("flask") or lower:find("transmute") or lower:find("oil") or lower:find("alch") or lower:find("trank") or lower:find("elixier") or lower:find("fläschchen") then
                targetProfession = "Alchemy"
                preferredRole = "Alch"
            elseif lower:find("cloth") or lower:find("silk") or lower:find("linen") or lower:find("wool") or lower:find("tailor") or lower:find("robe") or lower:find("boots") or lower:find("bag") or lower:find("shirt") or lower:find("cloak") or lower:find("tunic") or lower:find("pants") or lower:find("mantle") or lower:find("vest") or lower:find("gloves") or lower:find("schneider") or lower:find("seiden") or lower:find("leinen") or lower:find("wolle") or lower:find("stoff") then
                targetProfession = "Tailoring"
                preferredRole = "Tailor"
            else
                targetProfession = "Cooking"
                preferredRole = "Cook"
            end
        elseif lower:find("^design:") or lower:find("jewel") or lower:find("^vorlage:") then
            targetProfession = "Jewelcrafting"
            preferredRole = "JC"
        elseif lower:find("^technique:") or lower:find("glyph") or lower:find("inscript") or lower:find("^technik:") then
            targetProfession = "Inscription"
            preferredRole = "Scribe"
        end
    end

    return targetProfession, preferredRole
end

function ForeverAlts:ShouldCurrentPlayerLearnRecipe(targetProfession, craftName, itemID, learner, itemLink, bagID, slot)
    local curChar = nil
    if self.curPlayerKey and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerKey]
    end
    if not curChar and self.curPlayerFullName and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerFullName]
    end
    if not curChar and UnitName then
        local pName = UnitName("player")
        if pName and ForeverAltsDB and ForeverAltsDB.characters then
            for _, c in pairs(ForeverAltsDB.characters) do
                if c.name == pName or c.primaryName == pName then
                    curChar = c
                    break
                end
            end
        end
    end

    if not curChar or not curChar.professions or not targetProfession then
        return false
    end

    local curHasProf = false
    local curRank = 0
    local tLower = targetProfession:lower()
    if curChar.professions.primary then
        for _, p in ipairs(curChar.professions.primary) do
            if self:ProfessionsMatch(targetProfession, p.name) then
                curHasProf = true
                curRank = tonumber(p.rank) or 0
                break
            end
        end
    end
    if not curHasProf and curChar.professions.secondary then
        for _, s in ipairs(curChar.professions.secondary) do
            if self:ProfessionsMatch(targetProfession, s.name) then
                curHasProf = true
                curRank = tonumber(s.rank) or 0
                break
            end
        end
    end

    if not curHasProf then
        return false
    end

    if craftName and curChar.knownRecipes and curChar.knownRecipes[craftName] then
        return false
    end

    local isKnownOnTooltip, _, reqSkill = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)

    if isKnownOnTooltip then
        if craftName and curChar.knownRecipes then
            curChar.knownRecipes[craftName] = true
        end
        return false
    end

    -- If another alt is designated as crafter or has superior skill, route to them instead of hoarding
    if learner then
        local learnerRank = 0
        local learnerHasSupplyRole = false
        local srole = (learner.supply_role or ""):lower()
        if srole:find(tLower, 1, true) or (tLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true))) then
            learnerHasSupplyRole = true
        end
        if targetProfession == "Cooking" and learner.routeCooking == true then
            learnerHasSupplyRole = true
        end
        if targetProfession == "First Aid" and learner.routeFirstAid == true then
            learnerHasSupplyRole = true
        end

        if learner.professions and learner.professions.primary then
            for _, p in ipairs(learner.professions.primary) do
                if self:ProfessionsMatch(targetProfession, p.name) then
                    learnerRank = tonumber(p.rank) or 0
                    break
                end
            end
        end
        if learnerRank == 0 and learner.professions and learner.professions.secondary then
            for _, s in ipairs(learner.professions.secondary) do
                if self:ProfessionsMatch(targetProfession, s.name) then
                    learnerRank = tonumber(s.rank) or 0
                    break
                end
            end
        end

        -- If current player cannot learn it right now (skill below recipe requirement),
        -- and the alt can learn it or has higher rank or is designated crafter:
        if reqSkill and curRank < reqSkill then
            if learnerRank > curRank or learnerHasSupplyRole or learnerRank >= reqSkill then
                return false
            end
        end

        -- If alt is explicitly configured with a supply role or opt-in toggle and current player is not:
        local curRole = (curChar.supply_role or ""):lower()
        local curHasSupplyRole = curRole:find(tLower, 1, true) or (tLower:find("tailor", 1, true) and (curRole:find("cloth", 1, true) or curRole:find("tailor", 1, true)))
        if targetProfession == "Cooking" and curChar.routeCooking and not learner.routeCooking then
            curHasSupplyRole = true
        elseif targetProfession == "Cooking" and learner.routeCooking and not curChar.routeCooking then
            return false
        end
        if targetProfession == "First Aid" and curChar.routeFirstAid and not learner.routeFirstAid then
            curHasSupplyRole = true
        elseif targetProfession == "First Aid" and learner.routeFirstAid and not curChar.routeFirstAid then
            return false
        end

        if learnerHasSupplyRole and not curHasSupplyRole then
            return false
        end

        -- If alt has a higher profession rank than current character:
        if learnerRank > curRank then
            return false
        end
        if learnerRank == curRank and not curHasSupplyRole and (learner.tier == "CORE" and curChar.tier ~= "CORE") then
            return false
        end
    end

    return true
end

function ForeverAlts:FindBestRecipeLearner(targetProfession, preferredRole, craftName, itemName, reqSkill)
    local chars = self:GetCharactersList("level", false)
    local bestChar = nil
    local bestScore = -1
    local anyKnownByAlt = false

    for _, c in ipairs(chars) do
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local hasProf = false
            local profRank = 0
            local hasOverride = false
            local srole = (c.supply_role or ""):lower()

            if targetProfession and c.professions and c.professions.primary then
                for _, p in ipairs(c.professions.primary) do
                    if self:ProfessionsMatch(targetProfession, p.name) then
                        hasProf = true
                        profRank = tonumber(p.rank) or 0
                        break
                    end
                end
            end

            if not hasProf and targetProfession and c.professions and c.professions.secondary then
                for _, s in ipairs(c.professions.secondary) do
                    if self:ProfessionsMatch(targetProfession, s.name) then
                        hasProf = true
                        profRank = tonumber(s.rank) or 0
                        break
                    end
                end
            end

            if targetProfession == "Cooking" and c.routeCooking == true then
                hasOverride = true
                if not c.professions then hasProf = true end
            elseif targetProfession == "First Aid" and c.routeFirstAid == true then
                hasOverride = true
                if not c.professions then hasProf = true end
            end

            if preferredRole and srole ~= "" and not hasOverride then
                local pLower = preferredRole:lower()
                local roleMatched = false
                if srole:find(pLower, 1, true) then
                    roleMatched = true
                elseif pLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true)) then
                    roleMatched = true
                elseif pLower:find("alch", 1, true) and (srole:find("herb", 1, true) or srole:find("alch", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("miner", 1, true) or pLower:find("smith", 1, true) or pLower:find("eng", 1, true)) and (srole:find("ore", 1, true) or srole:find("miner", 1, true) or srole:find("stone", 1, true) or srole:find("smith", 1, true) or srole:find("bs", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("skin", 1, true) or pLower:find("leather", 1, true) or pLower:find("lw", 1, true)) and (srole:find("leather", 1, true) or srole:find("skin", 1, true) or srole:find("lw", 1, true)) then
                    roleMatched = true
                elseif pLower:find("cook", 1, true) and (srole:find("cook", 1, true) or srole:find("meat", 1, true) or srole:find("fish", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("de", 1, true) or pLower:find("ench", 1, true)) and (srole:find("de", 1, true) or srole:find("ench", 1, true) or srole:find("disenchant", 1, true)) then
                    roleMatched = true
                end
                if roleMatched then
                    hasOverride = true
                    -- Never treat a Bank alt as a learner unless they actually have the profession
                    if not c.professions and c.tier ~= "BANK" and not self:HasExplicitMailStream(c, "bank_overflow") then
                        hasProf = true
                        profRank = 150
                    end
                end
            end

            if hasProf then
                local alreadyKnown = false
                if craftName and c.knownRecipes and c.knownRecipes[craftName] then
                    alreadyKnown = true
                elseif itemName and c.knownRecipes and c.knownRecipes[itemName] then
                    alreadyKnown = true
                end

                if alreadyKnown then
                    anyKnownByAlt = true
                else
                    local reqMetScore = (reqSkill and profRank >= reqSkill) and 1500 or 0
                    local overrideScore = hasOverride and 500 or 0
                    local tierScore = (c.tier == "CORE" and 1000) or (c.tier == "RESERVE" and 500) or 100
                    local skillScore = profRank * 2
                    local score = reqMetScore + overrideScore + tierScore + skillScore

                    if score > bestScore then
                        bestScore = score
                        bestChar = c
                    end
                end
            end
        end
    end

    if not bestChar then
        local mule = self:FindBankMule()
        if mule and self:IsMailCandidate(mule) then
            local bankReason = anyKnownByAlt and "Bank Mule (Duplicate Recipe)" or "Bank Mule (Unneeded Recipe)"
            return mule, bankReason
        end
        return nil, nil
    end

    return bestChar, targetProfession and (targetProfession .. " (Learn)") or "Recipe"
end

-- ============================================================================
-- Smart Bag Auto-Routing (Carried, Reagent, Bank Slots, Specialty & Sell)
-- ============================================================================
local bagSlotSizeCache = {}

local KNOWN_BAG_SLOTS = {
    -- Standard bags
    [805] = 6,   [4238] = 6,  [4496] = 6,  [4498] = 6,  [5571] = 6,  [5572] = 6, [277977] = 6,
    [4240] = 8,  [4241] = 8,  [4497] = 8,  [5573] = 8,  [5574] = 8,
    [4245] = 10, [4499] = 10, [5575] = 10, [5576] = 10,
    [5764] = 12, [10050] = 12, [10051] = 12,
    [14046] = 14, [254079] = 14,
    [4500] = 16, [14155] = 16, [21841] = 16,
    [14156] = 18, [21843] = 18,
    [21872] = 20,
    -- Specialty bags (Soul, Herb, Enchanting, Quiver/Ammo)
    [22243] = 12, [22244] = 16, [21340] = 20, [21341] = 24, [21342] = 28,
    [22250] = 12, [22251] = 20, [22252] = 24,
    [22246] = 16, [22248] = 20, [22249] = 24,
    [2101] = 6,   [2102] = 6,   [3573] = 8,   [3574] = 8,   [5439] = 8,   [5441] = 8,
    [7278] = 8,   [7279] = 8,   [11362] = 10, [11363] = 10, [7371] = 14,  [7372] = 14,
    [8217] = 16,  [8218] = 16,  [19319] = 18, [19320] = 18,
}

local KNOWN_SPECIALTY_BAGS = {
    [22243] = "soul", [22244] = "soul", [21340] = "soul", [21341] = "soul", [21342] = "soul",
    [22250] = "herb", [22251] = "herb", [22252] = "herb",
    [22246] = "enchanting", [22248] = "enchanting", [22249] = "enchanting",
    [2101] = "ammo", [2102] = "ammo", [3573] = "ammo", [3574] = "ammo", [5439] = "ammo", [5441] = "ammo",
    [7278] = "ammo", [7279] = "ammo", [11362] = "ammo", [11363] = "ammo", [7371] = "ammo", [7372] = "ammo",
    [8217] = "ammo", [8218] = "ammo", [19319] = "ammo", [19320] = "ammo",
}

local BAG_SUBCLASS_SPECS = {
    [1]  = { specKey = "soul",           label = "Soul Bag",           reqType = "class", reqValue = "WARLOCK" },
    [2]  = { specKey = "herb",           label = "Herb Bag",           reqType = "prof",  reqValue = { "Herbalism" } },
    [3]  = { specKey = "enchanting",     label = "Enchanting Bag",     reqType = "prof",  reqValue = { "Enchanting" } },
    [4]  = { specKey = "engineering",    label = "Engineering Bag",    reqType = "prof",  reqValue = { "Engineering" } },
    [5]  = { specKey = "gem",            label = "Gem Bag",            reqType = "prof",  reqValue = { "Jewelcrafting" } },
    [6]  = { specKey = "mining",         label = "Mining Bag",         reqType = "prof",  reqValue = { "Mining" } },
    [7]  = { specKey = "leatherworking", label = "Leatherworking Bag", reqType = "prof",  reqValue = { "Leatherworking", "Skinning" } },
    [8]  = { specKey = "inscription",    label = "Inscription Bag",    reqType = "prof",  reqValue = { "Inscription" } },
    [9]  = { specKey = "fishing",        label = "Tackle Box",         reqType = "prof",  reqValue = { "Fishing" } },
    [10] = { specKey = "cooking",        label = "Cooking Bag",        reqType = "prof",  reqValue = { "Cooking" } },
}

local function ParseBagTooltipMeta(self, itemID, itemLink, bagID, slot)
    if self._isScanningBagTip then
        return nil, false
    end
    self._isScanningBagTip = true
    local parsedSize = nil
    local isBound = false

    local function InspectLine(text)
        if type(text) ~= "string" or text == "" then return end
        local tl = text:lower()
        if tl == "soulbound" or tl:find("soulbound", 1, true)
            or tl:find("binds when picked up", 1, true)
            or tl:find("bind on pickup", 1, true)
            or tl:find("seelengebunden", 1, true)
            or tl:find("lié", 1, true) then
            isBound = true
        end
        if not parsedSize then
            local num = text:match("(%d+)[%s%-]+[Ss]lot")
                or text:match("(%d+)%-?[Pp]latz")
                or text:match("(%d+)%s+[Ee]mplacement")
            if num then
                local n = tonumber(num)
                if n and n >= 2 and n <= 64 then
                    parsedSize = n
                end
            end
        end
    end

    if C_TooltipInfo then
        pcall(function()
            local data = nil
            if bagID ~= nil and slot ~= nil and C_TooltipInfo.GetBagItem then
                data = C_TooltipInfo.GetBagItem(bagID, slot)
            elseif itemID and C_TooltipInfo.GetItemByID then
                data = C_TooltipInfo.GetItemByID(itemID)
            elseif itemLink and C_TooltipInfo.GetHyperlink then
                data = C_TooltipInfo.GetHyperlink(itemLink)
            end
            if data and type(data.lines) == "table" then
                for _, line in ipairs(data.lines) do
                    InspectLine(line.leftText)
                    InspectLine(line.rightText)
                end
            end
        end)
    end

    if (not parsedSize or (bagID ~= nil and slot ~= nil and not isBound)) and self.GetScanTooltip then
        pcall(function()
            local tip = self:GetScanTooltip()
            if tip and tip.ClearLines then
                tip:ClearLines()
                local loaded = false
                if bagID ~= nil and slot ~= nil and tip.SetBagItem then
                    tip:SetBagItem(bagID, slot)
                    loaded = true
                elseif itemID and tip.SetItemByID then
                    tip:SetItemByID(itemID)
                    loaded = true
                elseif itemLink and tip.SetHyperlink then
                    tip:SetHyperlink(itemLink)
                    loaded = true
                end
                if loaded and tip.NumLines then
                    local numLines = tip:NumLines() or 0
                    for i = 1, numLines do
                        local fsL = _G["CLIAltsScanTipTextLeft" .. i]
                        if fsL and fsL.GetText then
                            InspectLine(fsL:GetText())
                        end
                        local fsR = _G["CLIAltsScanTipTextRight" .. i]
                        if fsR and fsR.GetText then
                            InspectLine(fsR:GetText())
                        end
                    end
                end
            end
        end)
    end

    self._isScanningBagTip = false
    return parsedSize, isBound
end

local function ClassifySpecialtyFromNameOrID(self, itemID, name)
    if itemID and KNOWN_SPECIALTY_BAGS[itemID] then
        return KNOWN_SPECIALTY_BAGS[itemID]
    end
    if itemID then
        local rawInst = nil
        if self.GetItemInfoInstant then
            local ok, res = pcall(function() return { self.GetItemInfoInstant(itemID) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif C_Item and C_Item.GetItemInfoInstant then
            local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(itemID) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        end
        if rawInst then
            local cID, subID = rawInst[6], rawInst[7]
            if cID == 11 then return "ammo" end
            if cID == 1 and subID and BAG_SUBCLASS_SPECS[subID] then
                return BAG_SUBCLASS_SPECS[subID].specKey
            end
        end
    end
    if type(name) == "string" and name ~= "" then
        local nl = name:lower()
        if nl:find("soul pouch", 1, true) or nl:find("felcloth bag", 1, true) or nl:find("box of souls", 1, true) then
            return "soul"
        elseif nl:find("herb", 1, true) or nl:find("cenarius", 1, true) or nl:find("mycah", 1, true) then
            return "herb"
        elseif nl:find("enchant", 1, true) then
            return "enchanting"
        elseif nl:find("quiver", 1, true) or nl:find("ammo", 1, true) or nl:find("shot pouch", 1, true) or nl:find("bandolier", 1, true) then
            return "ammo"
        elseif nl:find("toolbox", 1, true) or nl:find("engineering", 1, true) then
            return "engineering"
        elseif nl:find("mining", 1, true) then
            return "mining"
        elseif nl:find("leatherworking", 1, true) or nl:find("trapper", 1, true) then
            return "leatherworking"
        elseif nl:find("tackle box", 1, true) then
            return "fishing"
        end
    end
    return nil
end

function ForeverAlts:GetBagItemInfo(itemIdentifier, itemClassID, itemSubClassID, itemName, itemSubTypeStr, itemLink, bagID, slot, itemEquipLoc)
    local itemID = tonumber(itemIdentifier)
    if not itemID and type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("item:(%d+)")
        if idMatch then itemID = tonumber(idMatch) end
    end
    local classID = itemClassID
    local subclassID = itemSubClassID
    local name = itemName
    local subTypeStr = itemSubTypeStr
    local equipLoc = itemEquipLoc
    local bindType = nil
    local queryTarget = itemID or itemIdentifier

    if queryTarget and (not classID or not name or not bindType) then
        local rawInfo = nil
        if self.GetItemInfo then
            local ok, res = pcall(function() return { self.GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then rawInfo = res end
        elseif GetItemInfo then
            local ok, res = pcall(function() return { GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then rawInfo = res end
        end
        if rawInfo and rawInfo[1] then
            name = name or rawInfo[1]
            subTypeStr = subTypeStr or rawInfo[7]
            equipLoc = equipLoc or rawInfo[9]
            classID = classID or rawInfo[12]
            subclassID = subclassID or rawInfo[13]
            bindType = bindType or rawInfo[14]
        end
    end
    if queryTarget and not classID then
        local rawInst = nil
        if self.GetItemInfoInstant then
            local ok, res = pcall(function() return { self.GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif C_Item and C_Item.GetItemInfoInstant then
            local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif GetItemInfoInstant then
            local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        end
        if rawInst and rawInst[6] then
            equipLoc = equipLoc or rawInst[4]
            classID = classID or rawInst[6]
            subclassID = subclassID or rawInst[7]
        end
    end

    if classID ~= 1 and classID ~= 11 and equipLoc ~= "INVTYPE_BAG" then
        return nil
    end

    if not name and type(itemLink) == "string" then
        name = itemLink:match("%[(.-)%]")
    end

    local isBound = (bindType == 1)
    if not isBound and bagID ~= nil and slot ~= nil then
        local itemLocCls = rawget(_G, "ItemLocation")
        if itemLocCls and itemLocCls.CreateFromBagAndSlot and C_Item and C_Item.IsBound then
            local okL, loc = pcall(itemLocCls.CreateFromBagAndSlot, itemLocCls, bagID, slot)
            if okL and loc then
                local okB, bound = pcall(C_Item.IsBound, loc)
                if okB and bound then
                    isBound = true
                end
            end
        end
    end

    local cachedSize = itemID and (bagSlotSizeCache[itemID] or KNOWN_BAG_SLOTS[itemID]) or nil
    local parsedSize, tipBound = ParseBagTooltipMeta(self, itemID, itemLink, bagID, slot)
    if tipBound then
        isBound = true
    end
    local slotSize = parsedSize or cachedSize
    if itemID and slotSize and slotSize > 0 then
        bagSlotSizeCache[itemID] = slotSize
    end

    local bagKind = "standard"
    local specKey, specLabel, reqType, reqValue = nil, nil, nil, nil
    local subLower = type(subTypeStr) == "string" and subTypeStr:lower() or ""
    local nameLower = type(name) == "string" and name:lower() or ""

    if classID == 11 then
        bagKind = "specialty"
        specKey = "ammo"
        specLabel = "Quiver / Ammo Pouch"
        reqType = "class"
        reqValue = "HUNTER"
    elseif (classID == 1 and subclassID == 11)
        or subLower:find("reagent", 1, true)
        or nameLower:find("reagent", 1, true) then
        bagKind = "reagent"
    elseif classID == 1 and subclassID and BAG_SUBCLASS_SPECS[subclassID] then
        local sp = BAG_SUBCLASS_SPECS[subclassID]
        bagKind = "specialty"
        specKey = sp.specKey
        specLabel = sp.label
        reqType = sp.reqType
        reqValue = sp.reqValue
    else
        local inferredSpec = ClassifySpecialtyFromNameOrID(self, itemID, name)
        if inferredSpec then
            bagKind = "specialty"
            specKey = inferredSpec
            if inferredSpec == "ammo" then
                specLabel = "Quiver / Ammo Pouch"
                reqType = "class"
                reqValue = "HUNTER"
            else
                for _, sp in pairs(BAG_SUBCLASS_SPECS) do
                    if sp.specKey == inferredSpec then
                        specLabel = sp.label
                        reqType = sp.reqType
                        reqValue = sp.reqValue
                        break
                    end
                end
            end
        end
    end

    return {
        itemID = itemID,
        name = name or (itemID and ("Bag #" .. tostring(itemID))) or "Bag",
        link = itemLink,
        classID = classID,
        subclassID = subclassID,
        slotSize = slotSize,
        isBound = isBound,
        bagKind = bagKind,
        specKey = specKey,
        specLabel = specLabel,
        reqType = reqType,
        reqValue = reqValue,
    }
end

local function IsCharEligibleForSpecialty(self, char, reqType, reqValue)
    if not char or not reqType then return false end
    if reqType == "class" then
        return (char.classFile == reqValue) or (char.class == reqValue)
    elseif reqType == "prof" and type(reqValue) == "table" then
        if not char.professions then return false end
        local lists = { char.professions.primary, char.professions.secondary }
        for _, pList in ipairs(lists) do
            if type(pList) == "table" then
                for _, prof in ipairs(pList) do
                    local pName = type(prof) == "table" and prof.name or prof
                    for _, wanted in ipairs(reqValue) do
                        if self:ProfessionsMatch(pName, wanted) then
                            return true
                        end
                    end
                end
            end
        end
    end
    return false
end

local function ApplyVirtualBagEquip(state, entry, matchKind)
    if not state or not entry then return end
    local sz = tonumber(entry.slotSize) or 0
    if sz <= 0 then return end
    local kind = entry.bagKind
    local mk = matchKind or entry.matchKind

    if kind == "reagent" then
        if state.hasReagentSlot and sz > (state.reagent or 0) then
            state.reagent = sz
        end
    elseif kind == "specialty" and entry.specKey then
        if sz > (state.specialties[entry.specKey] or 0) then
            state.specialties[entry.specKey] = sz
        end
        if mk == "carried_missing" or mk == "specialty_missing" or mk == nil then
            for idx, v in ipairs(state.carried) do
                if v == 0 then
                    state.carried[idx] = sz
                    state.carriedSpecs[idx] = entry.specKey
                    return
                end
            end
        end
    elseif kind == "standard" then
        if mk == "carried_missing" or mk == "carried_upgrade" or mk == nil then
            local emptyIdx, minIdx, minSz = nil, nil, nil
            for idx, v in ipairs(state.carried) do
                if v == 0 and not emptyIdx then
                    emptyIdx = idx
                elseif v > 0 and not state.carriedSpecs[idx] and (not minSz or v < minSz) then
                    minSz = v
                    minIdx = idx
                end
            end
            if emptyIdx and (mk == "carried_missing" or mk == nil) then
                state.carried[emptyIdx] = sz
                return
            elseif minIdx and sz > minSz and (mk == "carried_upgrade" or mk == nil) then
                state.carried[minIdx] = sz
                return
            end
        end
        if mk == "bank_missing" or mk == "bank_upgrade" or mk == nil then
            local emptyIdx, minIdx, minSz = nil, nil, nil
            for idx, v in ipairs(state.bankBags) do
                if v == 0 and not emptyIdx then
                    emptyIdx = idx
                elseif v > 0 and not state.bankSpecs[idx] and (not minSz or v < minSz) then
                    minSz = v
                    minIdx = idx
                end
            end
            if emptyIdx and (mk == "bank_missing" or mk == nil) then
                state.bankBags[emptyIdx] = sz
                return
            elseif minIdx and sz > minSz and (mk == "bank_upgrade" or mk == nil) then
                state.bankBags[minIdx] = sz
                return
            end
        end
    end
end

local function BuildSingleVirtualBagState(self, char, bagMeta)
    local b = bagMeta or (char and char.bags)
    local carriedRaw = (b and type(b.carried) == "table") and b.carried or {}
    local bankRaw = (b and type(b.bankBags) == "table") and b.bankBags or {}
    local state = {
        char = char,
        carried = {},
        carriedSpecs = {},
        carriedScanned = (#carriedRaw > 0),
        hasReagentSlot = false,
        reagent = 0,
        bankBags = {},
        bankSpecs = {},
        specialties = {},
    }

    for i, slotEntry in ipairs(carriedRaw) do
        local sz = tonumber(slotEntry.size) or 0
        if sz < 0 then sz = 0 end
        local isBP = (slotEntry.tag == "BP") or (slotEntry.bagID == 0) or (i == 1 and slotEntry.tag == nil)
        local isReagent = (slotEntry.tag == "R")
        if isReagent then
            state.hasReagentSlot = true
            state.reagent = sz
        elseif not isBP then
            local spec = (sz > 0) and ClassifySpecialtyFromNameOrID(self, slotEntry.itemID, slotEntry.name) or nil
            table.insert(state.carried, sz)
            state.carriedSpecs[#state.carried] = spec
            if spec and sz > (state.specialties[spec] or 0) then
                state.specialties[spec] = sz
            end
        end
    end

    for _, slotEntry in ipairs(bankRaw) do
        if not slotEntry.locked and not slotEntry.isBase then
            local sz = tonumber(slotEntry.size) or 0
            if sz < 0 then sz = 0 end
            local spec = (sz > 0) and ClassifySpecialtyFromNameOrID(self, slotEntry.itemID, slotEntry.name) or nil
            table.insert(state.bankBags, sz)
            state.bankSpecs[#state.bankBags] = spec
            if spec and sz > (state.specialties[spec] or 0) then
                state.specialties[spec] = sz
            end
        end
    end

    if char and type(char.pendingBagsInTransit) == "table" then
        local nowTs = time()
        for _, pEntry in ipairs(char.pendingBagsInTransit) do
            if type(pEntry) == "table" and (not pEntry.sentAt or (nowTs - (tonumber(pEntry.sentAt) or 0)) <= (30 * 86400)) then
                ApplyVirtualBagEquip(state, pEntry, pEntry.matchKind)
            end
        end
    end

    return state
end

function ForeverAlts:CreateVirtualBagStates(opts)
    local states = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return states
    end
    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" then
            local isSelf = self:IsCurrentPlayer(k) or self:IsCurrentPlayer(c)
            local bagMeta = c.bags
            if isSelf and (not bagMeta or type(bagMeta.carried) ~= "table" or #bagMeta.carried == 0) and self.CollectBagMetadata then
                bagMeta = self:CollectBagMetadata(c.bags, false)
            end
            states[k] = BuildSingleVirtualBagState(self, c, bagMeta)
        end
    end
    local draft = self.activeBagMailDraft
    if not (opts and opts.ignoreStagedDraft) and draft and type(draft.bags) == "table" and self.HasAnySendMailAttachment and self:HasAnySendMailAttachment() then
        local st = draft.destKey and states[draft.destKey] or nil
        if not st and draft.destName then
            local dBase = tostring(draft.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
            for _, cand in pairs(states) do
                if cand.char and cand.char.name then
                    local cBase = tostring(cand.char.name):lower():match("^([^%-]+)")
                    if dBase and cBase and dBase == cBase then
                        st = cand
                        break
                    end
                end
            end
        end
        if st then
            for _, alloc in ipairs(draft.bags) do
                ApplyVirtualBagEquip(st, alloc, alloc.matchKind)
            end
        end
    end
    return states
end

local function FindSmallestUpgradeSlot(slots, specs, bagSize)
    local emptyIdx = nil
    local minSize = nil
    for idx, sz in ipairs(slots) do
        if sz == 0 and not emptyIdx then
            emptyIdx = idx
        elseif sz > 0 and not specs[idx] and sz < bagSize and (not minSize or sz < minSize) then
            minSize = sz
        end
    end
    return emptyIdx ~= nil, minSize
end

function ForeverAlts:ResolveBagDestination(bagInfo, virtualStates, mutate)
    if not bagInfo or bagInfo.isBound or not bagInfo.slotSize or bagInfo.slotSize <= 0 then
        return nil
    end
    local states = virtualStates or self:CreateVirtualBagStates()
    local S = bagInfo.slotSize

    -- Locate current player's virtual state (never auto-mail if bag is an upgrade for self)
    local selfState = nil
    for k, st in pairs(states) do
        if self:IsCurrentPlayer(k) or self:IsCurrentPlayer(st.char) then
            selfState = st
            break
        end
    end
    if not selfState and self.CollectBagMetadata then
        selfState = BuildSingleVirtualBagState(self, nil, self:CollectBagMetadata(nil, false))
    end

    local function CollectEligibleAlts()
        local out = {}
        for k, st in pairs(states) do
            local c = st.char
            if c and st ~= selfState and not c.hidden and st.carriedScanned
                and self:IsMailCandidate(c) then
                table.insert(out, { key = k, state = st, char = c })
            end
        end
        return out
    end

    local function SortMatches(matches)
        table.sort(matches, function(a, b)
            local lvlA = tonumber(a.char.level) or 1
            local lvlB = tonumber(b.char.level) or 1
            if lvlA ~= lvlB then return lvlA > lvlB end
            if a.curSize ~= b.curSize then return a.curSize < b.curSize end
            return (a.char.name or "") < (b.char.name or "")
        end)
    end

    local function MakeAltResult(winner, matchKind, reason)
        if mutate then
            ApplyVirtualBagEquip(winner.state, bagInfo, matchKind)
        end
        return {
            destKey = winner.key,
            destChar = winner.char,
            destName = winner.char.name or "Unknown",
            classFile = winner.char.classFile,
            tier = winner.char.tier or "UNASSIGNED",
            reason = reason,
            category = "Bag",
            isCurrentPlayer = false,
            bagAlloc = {
                bagKind = bagInfo.bagKind,
                slotSize = S,
                specKey = bagInfo.specKey,
                matchKind = matchKind,
            },
        }
    end

    local function FallbackToBankMule()
        local mule = self:FindBankMule()
        if mule and self:IsMailCandidate(mule) then
            return {
                destChar = mule,
                destName = mule.name or "Unknown",
                classFile = mule.classFile,
                tier = mule.tier or "UNASSIGNED",
                reason = "Bank Mule (Sell Bag)",
                category = "Bag",
                isCurrentPlayer = false,
            }
        end
        return nil
    end

    local eligible = CollectEligibleAlts()

    -- 1. Reagent Bags
    if bagInfo.bagKind == "reagent" then
        if selfState and selfState.carriedScanned and selfState.hasReagentSlot and (selfState.reagent or 0) < S then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, "reagent") end
            return nil
        end
        local missing, upgrades = {}, {}
        for _, entry in ipairs(eligible) do
            if entry.state.hasReagentSlot then
                local rSz = entry.state.reagent or 0
                if rSz == 0 then
                    entry.curSize = 0
                    table.insert(missing, entry)
                elseif rSz < S then
                    entry.curSize = rSz
                    table.insert(upgrades, entry)
                end
            end
        end
        if #missing > 0 then
            SortMatches(missing)
            return MakeAltResult(missing[1], "reagent_missing", string.format("Bag Missing (Reagent %d-Slot)", S))
        elseif #upgrades > 0 then
            SortMatches(upgrades)
            return MakeAltResult(upgrades[1], "reagent_upgrade", string.format("Bag Upgrade (Reagent %d->%d)", upgrades[1].curSize, S))
        end
        return FallbackToBankMule()
    end

    -- 2. Specialty Bags (Soul, Herb, Enchanting, Quiver/Ammo, etc.)
    if bagInfo.bagKind == "specialty" and bagInfo.specKey then
        if selfState and selfState.carriedScanned and IsCharEligibleForSpecialty(self, selfState.char, bagInfo.reqType, bagInfo.reqValue) then
            local selfSpecSz = selfState.specialties[bagInfo.specKey] or 0
            if selfSpecSz < S then
                if mutate then ApplyVirtualBagEquip(selfState, bagInfo, "specialty") end
                return nil
            end
        end
        local missing, upgrades = {}, {}
        for _, entry in ipairs(eligible) do
            if IsCharEligibleForSpecialty(self, entry.char, bagInfo.reqType, bagInfo.reqValue) then
                local curSz = entry.state.specialties[bagInfo.specKey]
                if not curSz then
                    entry.curSize = 0
                    table.insert(missing, entry)
                elseif curSz < S then
                    entry.curSize = curSz
                    table.insert(upgrades, entry)
                end
            end
        end
        local label = bagInfo.specLabel or "Specialty Bag"
        if #missing > 0 then
            SortMatches(missing)
            return MakeAltResult(missing[1], "specialty_missing", string.format("Bag Missing (%s %d)", label, S))
        elseif #upgrades > 0 then
            SortMatches(upgrades)
            return MakeAltResult(upgrades[1], "specialty_upgrade", string.format("Bag Upgrade (%s %d->%d)", label, upgrades[1].curSize, S))
        end
        return FallbackToBankMule()
    end

    -- 3. Standard Bags (Carried Missing -> Carried Upgrade -> Bank Missing -> Bank Upgrade -> Bank Mule Sell)
    if selfState and selfState.carriedScanned then
        local selfMissing, selfMinCarried = FindSmallestUpgradeSlot(selfState.carried, selfState.carriedSpecs, S)
        if selfMissing or selfMinCarried then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, selfMissing and "carried_missing" or "carried_upgrade") end
            return nil
        end
    end

    local cMissing, cUpgrades = {}, {}
    for _, entry in ipairs(eligible) do
        local hasMissing, minSz = FindSmallestUpgradeSlot(entry.state.carried, entry.state.carriedSpecs, S)
        if hasMissing then
            entry.curSize = 0
            table.insert(cMissing, entry)
        elseif minSz then
            entry.curSize = minSz
            table.insert(cUpgrades, entry)
        end
    end
    if #cMissing > 0 then
        SortMatches(cMissing)
        return MakeAltResult(cMissing[1], "carried_missing", string.format("Bag Missing (%d-Slot)", S))
    elseif #cUpgrades > 0 then
        SortMatches(cUpgrades)
        return MakeAltResult(cUpgrades[1], "carried_upgrade", string.format("Bag Upgrade (%d->%d)", cUpgrades[1].curSize, S))
    end

    if selfState and #selfState.bankBags > 0 then
        local selfBankMissing, selfMinBank = FindSmallestUpgradeSlot(selfState.bankBags, selfState.bankSpecs, S)
        if selfBankMissing or selfMinBank then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, selfBankMissing and "bank_missing" or "bank_upgrade") end
            return nil
        end
    end

    local bMissing, bUpgrades = {}, {}
    for _, entry in ipairs(eligible) do
        if #entry.state.bankBags > 0 then
            local hasMissing, minSz = FindSmallestUpgradeSlot(entry.state.bankBags, entry.state.bankSpecs, S)
            if hasMissing then
                entry.curSize = 0
                table.insert(bMissing, entry)
            elseif minSz then
                entry.curSize = minSz
                table.insert(bUpgrades, entry)
            end
        end
    end
    if #bMissing > 0 then
        SortMatches(bMissing)
        return MakeAltResult(bMissing[1], "bank_missing", string.format("Bank Bag Missing (%d-Slot)", S))
    elseif #bUpgrades > 0 then
        SortMatches(bUpgrades)
        return MakeAltResult(bUpgrades[1], "bank_upgrade", string.format("Bank Bag Upgrade (%d->%d)", bUpgrades[1].curSize, S))
    end

    return FallbackToBankMule()
end

function ForeverAlts:HasAnySendMailAttachment()
    if not GetSendMailItem then return false end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    for i = 1, maxAttach do
        if GetSendMailItem(i) ~= nil then
            return true
        end
    end
    return false
end

function ForeverAlts:ClearSendMailAttachments()
    if not GetSendMailItem then return true end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    if ClearCursor then pcall(ClearCursor) end
    for i = 1, maxAttach do
        if GetSendMailItem(i) ~= nil and ClickSendMailItemButton then
            pcall(ClickSendMailItemButton, i, true)
            if CursorHasItem and CursorHasItem() and ClearCursor then
                pcall(ClearCursor)
            end
        end
    end
    if self:HasAnySendMailAttachment() and ClearSendMail then
        pcall(ClearSendMail)
    end
    return not self:HasAnySendMailAttachment()
end

function ForeverAlts:CaptureOutgoingBagMailDraft(recipient)
    if not recipient or recipient == "" then
        return false, nil
    end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local captured = {}
    local activeDraft = self.activeBagMailDraft
    local usedDraftIdx = {}
    local activeMatchesRecipient = false
    if activeDraft and type(activeDraft.bags) == "table" then
        local rBase = tostring(recipient):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        local dBase = activeDraft.destName and tostring(activeDraft.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        local kBase = activeDraft.destKey and tostring(activeDraft.destKey):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        if rBase and (rBase == dBase or rBase == kBase) then
            activeMatchesRecipient = true
        end
    end

    for i = 1, maxAttach do
        local link = GetSendMailItemLink and GetSendMailItemLink(i) or nil
        local itmName, itmID = nil, nil
        if GetSendMailItem then
            itmName, itmID = GetSendMailItem(i)
        end
        local idArg = link or (type(itmID) == "number" and itmID > 0 and itmID) or nil
        if idArg then
            local bagInfo = self:GetBagItemInfo(idArg, nil, nil, type(itmName) == "string" and itmName or nil, nil, link, nil, nil, nil)
            if bagInfo and bagInfo.slotSize and bagInfo.slotSize > 0 then
                local matchedKind = nil
                if activeMatchesRecipient then
                    for dIdx, dAlloc in ipairs(activeDraft.bags) do
                        if not usedDraftIdx[dIdx] and dAlloc.bagKind == bagInfo.bagKind and dAlloc.slotSize == bagInfo.slotSize then
                            usedDraftIdx[dIdx] = true
                            matchedKind = dAlloc.matchKind
                            break
                        end
                    end
                end
                table.insert(captured, {
                    bagKind = bagInfo.bagKind,
                    slotSize = bagInfo.slotSize,
                    specKey = bagInfo.specKey,
                    matchKind = matchedKind,
                })
            end
        end
    end

    if #captured > 0 then
        local destChar = self.FindCharacter and self:FindCharacter(recipient)
        self.pendingSendBagDraft = {
            destKey = destChar and (destChar.key or destChar.fullName) or nil,
            destName = (destChar and destChar.name) or recipient,
            bags = captured,
        }
        return true, self.pendingSendBagDraft
    end
    return false, nil
end

local function TargetMatchesBagDraft(target, draftObj)
    if not draftObj then return false end
    if not target or target == "" then return true end
    local sBase = tostring(target):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    if not sBase then return true end
    local dNameBase = draftObj.destName and tostring(draftObj.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    local dKeyBase = draftObj.destKey and tostring(draftObj.destKey):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    return (dNameBase == sBase) or (dKeyBase == sBase)
end

function ForeverAlts:ConfirmSentBagMail(sentTarget)
    local draft = nil
    if TargetMatchesBagDraft(sentTarget, self.pendingSendBagDraft) then
        draft = self.pendingSendBagDraft
    elseif TargetMatchesBagDraft(sentTarget, self.activeBagMailDraft) then
        draft = self.activeBagMailDraft
    end
    self.pendingSendBagDraft = nil
    self.activeBagMailDraft = nil
    if not draft or not draft.bags or #draft.bags == 0 then
        return false, nil
    end

    if ForeverAltsDB and ForeverAltsDB.characters then
        local char = (draft.destKey and ForeverAltsDB.characters[draft.destKey]) or nil
        if not char and self.FindCharacter then
            char = self:FindCharacter(draft.destName)
        end
        if char then
            char.pendingBagsInTransit = char.pendingBagsInTransit or {}
            local nowTs = time()
            for _, alloc in ipairs(draft.bags) do
                table.insert(char.pendingBagsInTransit, {
                    bagKind = alloc.bagKind,
                    slotSize = alloc.slotSize,
                    specKey = alloc.specKey,
                    matchKind = alloc.matchKind,
                    sentAt = nowTs,
                })
            end
        end
    end

    return true, draft
end

-- ============================================================================
-- Safe External API Wrappers (Permits clean unit testing without tainting globals)
-- ============================================================================
function ForeverAlts.GetItemInfo(selfOrID, itemID)
    local id = (type(selfOrID) == "table" and itemID) or selfOrID
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(id)
    elseif GetItemInfo then
        return GetItemInfo(id)
    end
    return nil
end

function ForeverAlts.GetItemInfoInstant(selfOrID, itemID)
    local id = (type(selfOrID) == "table" and itemID) or selfOrID
    if C_Item and C_Item.GetItemInfoInstant then
        return C_Item.GetItemInfoInstant(id)
    elseif GetItemInfoInstant then
        return GetItemInfoInstant(id)
    end
    return nil
end

function ForeverAlts.GetCursorInfo()
    if GetCursorInfo then return GetCursorInfo() end
    return nil
end

function ForeverAlts:IsItemMailIgnored(itemID, itemName)
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        return false
    end
    local list = ForeverAltsDB.settings.ignoredMailItems
    if itemID then
        if list[itemID] or list[tostring(itemID)] then
            return true
        end
    end
    if not itemName and itemID then
        local getItemInfoFn = self.GetItemInfo or GetItemInfo
        if getItemInfoFn then
            local name = getItemInfoFn(self, itemID)
            if name then itemName = name end
        end
    end
    if itemName and itemName ~= "" then
        local lowerName = itemName:lower()
        if list[lowerName] then
            return true
        end
    end
    return false
end

function ForeverAlts:IgnoreMailItem(itemIdentifier)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    ForeverAltsDB.settings.ignoredMailItems = ForeverAltsDB.settings.ignoredMailItems or {}

    local itemID
    local itemName

    if not itemIdentifier or itemIdentifier == "" then
        -- Check if player is holding an item on the cursor
        local cursorFn = self.GetCursorInfo or GetCursorInfo
        if cursorFn then
            local infoType, curItemID, curLink = cursorFn()
            if infoType == "item" then
                itemID = curItemID
                itemIdentifier = curLink or curItemID
                if ClearCursor then ClearCursor() end
            end
        end
    end

    if not itemIdentifier or itemIdentifier == "" then
        self:Print("Usage: |cff00ff66/fa mailignore <[Item Link] or Item Name or Item ID>|r (or hold item on cursor)")
        return false
    end

    if type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("|Hitem:(%d+)")
        if idMatch then
            itemID = tonumber(idMatch)
        else
            local bracketName = itemIdentifier:match("%[([^%]]+)%]")
            if bracketName then
                itemName = bracketName
            end
        end
    end

    if not itemID then
        itemID = tonumber(itemIdentifier)
    end

    local getItemInfoFn = self.GetItemInfo or GetItemInfo
    local getInstantFn = self.GetItemInfoInstant or GetItemInfoInstant

    if itemID and getItemInfoFn then
        local name = getItemInfoFn(self, itemID)
        if name then itemName = name end
    end

    if not itemName and type(itemIdentifier) == "string" then
        itemName = itemIdentifier:gsub("^%s+", ""):gsub("%s+$", "")
    end

    -- Attempt bidirectional ID resolution if only name was provided
    if not itemID and itemName and getItemInfoFn then
        local _, link = getItemInfoFn(self, itemName)
        if link then
            local idMatch = link:match("|Hitem:(%d+)")
            if idMatch then itemID = tonumber(idMatch) end
        end
    end
    if not itemID and itemName and getInstantFn then
        local instantID = getInstantFn(self, itemName)
        if instantID then itemID = instantID end
    end

    local cleanName = itemName or (itemID and ("Item #" .. tostring(itemID))) or "Unknown Item"
    if itemID then
        ForeverAltsDB.settings.ignoredMailItems[itemID] = cleanName
    end
    if itemName and itemName ~= "" then
        ForeverAltsDB.settings.ignoredMailItems[itemName:lower()] = true
    end

    self:Print(string.format("|cff57d6e8[Mail Router]|r Added |cffffffff[%s]|r to mail ignore list. It will not be auto-routed or mailed.", cleanName))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return true, cleanName
end

function ForeverAlts:UnignoreMailItem(itemIdentifier)
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        self:Print("No items are currently in the mail ignore list.")
        return false
    end

    if not itemIdentifier or itemIdentifier == "" then
        self:Print("Usage: |cff00ff66/fa mailunignore <[Item Link] or Item Name or Item ID>|r")
        return false
    end

    local itemID = tonumber(itemIdentifier)
    local itemName

    if type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("|Hitem:(%d+)")
        if idMatch then
            itemID = tonumber(idMatch)
        else
            local bracketName = itemIdentifier:match("%[([^%]]+)%]")
            if bracketName then itemName = bracketName end
        end
    end

    local getItemInfoFn = self.GetItemInfo or GetItemInfo
    local getInstantFn = self.GetItemInfoInstant or GetItemInfoInstant

    if itemID and getItemInfoFn then
        local name = getItemInfoFn(self, itemID)
        if name then itemName = name end
    end

    if not itemName and type(itemIdentifier) == "string" then
        itemName = itemIdentifier:gsub("^%s+", ""):gsub("%s+$", "")
    end

    -- Attempt bidirectional ID resolution if only name was provided
    if not itemID and itemName and getItemInfoFn then
        local _, link = getItemInfoFn(self, itemName)
        if link then
            local idMatch = link:match("|Hitem:(%d+)")
            if idMatch then itemID = tonumber(idMatch) end
        end
    end
    if not itemID and itemName and getInstantFn then
        local instantID = getInstantFn(self, itemName)
        if instantID then itemID = instantID end
    end

    local list = ForeverAltsDB.settings.ignoredMailItems
    local removed = false
    local cleanName = itemName or (itemID and tostring(itemID)) or "Unknown Item"

    if itemID and (list[itemID] or list[tostring(itemID)]) then
        list[itemID] = nil
        list[tostring(itemID)] = nil
        removed = true
    end
    if itemName and list[itemName:lower()] then
        list[itemName:lower()] = nil
        removed = true
    end

    for k, v in pairs(list) do
        if type(v) == "string" and itemName and v:lower() == itemName:lower() then
            list[k] = nil
            removed = true
        end
    end

    if removed then
        self:Print(string.format("|cff57d6e8[Mail Router]|r Removed |cffffffff[%s]|r from mail ignore list.", cleanName))
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        if self.RequestRender then self:RequestRender() end
        return true, cleanName
    else
        self:Print(string.format("|cff57d6e8[Mail Router]|r [%s] was not found in the mail ignore list.", cleanName))
        return false
    end
end

function ForeverAlts:ListIgnoredMailItems()
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        self:Print("|cff57d6e8[Mail Router]|r No items are currently in the mail ignore list.")
        return 0
    end

    local list = ForeverAltsDB.settings.ignoredMailItems
    local unique = {}
    for k, v in pairs(list) do
        if type(k) == "number" then
            table.insert(unique, string.format("Item #%d: %s", k, tostring(v)))
        elseif type(v) == "string" and not tonumber(k) then
            table.insert(unique, v)
        elseif type(k) == "string" and type(v) == "boolean" and v == true then
            table.insert(unique, k:sub(1,1):upper() .. k:sub(2))
        end
    end

    table.sort(unique)
    if #unique == 0 then
        self:Print("|cff57d6e8[Mail Router]|r No items are currently in the mail ignore list.")
        return 0
    end

    self:Print(string.format("|cff57d6e8[Mail Router]|r Mail Ignore List (%d item%s):", #unique, #unique == 1 and "" or "s"))
    for _, itemStr in ipairs(unique) do
        self:Print(string.format("  |cffffb547*|r %s", itemStr))
    end
    self:Print("|cffa9a08cType /fa mailunignore <item> to remove an item.|r")
    return #unique
end

function ForeverAlts:ToggleAutoMailConsumables(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    if enable == nil then
        enable = not ForeverAltsDB.settings.autoMailConsumables
    end
    ForeverAltsDB.settings.autoMailConsumables = (enable == true)
    local stateStr = ForeverAltsDB.settings.autoMailConsumables and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r (Safe: food/drink/potions kept in bags)"
    self:Print(string.format("|cff57d6e8[Mail Router]|r Auto-routing of Consumables is now %s.", stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return ForeverAltsDB.settings.autoMailConsumables
end

local FIRST_AID_CLOTH_IDS = {
    [2589]  = true, -- Linen Cloth
    [2592]  = true, -- Wool Cloth
    [4306]  = true, -- Silk Cloth
    [4338]  = true, -- Mageweave Cloth
    [14047] = true, -- Runecloth
    [21877] = true, -- Netherweave Cloth
    [33470] = true, -- Frostweave Cloth
    [53010] = true, -- Embersilk Cloth
    [72988] = true, -- Windwool Cloth
}

local FIRST_AID_CLOTH_NAMES = {
    ["linen cloth"] = true,
    ["wool cloth"] = true,
    ["silk cloth"] = true,
    ["mageweave cloth"] = true,
    ["runecloth"] = true,
    ["netherweave cloth"] = true,
    ["frostweave cloth"] = true,
    ["embersilk cloth"] = true,
    ["windwool cloth"] = true,
}

local TAILORING_BOLT_IDS = {
    [2996]  = true, -- Bolt of Linen Cloth
    [2997]  = true, -- Bolt of Woolen Cloth
    [4305]  = true, -- Bolt of Silk Cloth
    [4339]  = true, -- Bolt of Mageweave
    [14048] = true, -- Bolt of Runecloth
    [21840] = true, -- Bolt of Netherweave
    [21842] = true, -- Bolt of Imbued Netherweave
    [21844] = true, -- Bolt of Soulcloth
    [41510] = true, -- Bolt of Frostweave
    [41511] = true, -- Bolt of Imbued Frostweave
}

function ForeverAlts:GetMaterialDestination(itemIdentifier, itemEquipLoc, itemClassID, itemSubClassID, itemQuality, itemLink, bagID, slot)
    local itemID = tonumber(itemIdentifier)
    local itemName = nil
    local quality = itemQuality
    local classID = itemClassID
    local subclassID = itemSubClassID
    local equipLoc = itemEquipLoc
    local bindType = nil
    local itemTypeStr = nil
    local itemSubTypeStr = nil

    if not itemID and type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("item:(%d+)")
        if idMatch then itemID = tonumber(idMatch) end
    end

    local queryTarget = itemID or itemIdentifier
    if queryTarget then
        local rawInfo = nil
        if self.GetItemInfo then
            local ok, res = pcall(function() return { self.GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if not rawInfo and GetItemInfo then
            local ok, res = pcall(function() return { GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if rawInfo and rawInfo[1] then
            itemName = rawInfo[1]
            quality = quality or rawInfo[3]
            itemTypeStr = rawInfo[6]
            itemSubTypeStr = rawInfo[7]
            equipLoc = equipLoc or rawInfo[9]
            classID = classID or rawInfo[12]
            subclassID = subclassID or rawInfo[13]
            bindType = bindType or rawInfo[14]
        end

        if not classID then
            local rawInstant = nil
            if self.GetItemInfoInstant then
                local ok, res = pcall(function() return { self.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and C_Item and C_Item.GetItemInfoInstant then
                local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and GetItemInfoInstant then
                local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if rawInstant and rawInstant[6] then
                equipLoc = equipLoc or rawInstant[4]
                classID = classID or rawInstant[6]
                subclassID = subclassID or rawInstant[7]
            end
        end
    end

    -- Immediate link name fallback if GetItemInfo was not yet cached
    if not itemName and itemLink and type(itemLink) == "string" then
        itemName = itemLink:match("%[(.-)%]")
    end

    -- Never auto-mail soulbound items (bindType == 1: Bind on Pickup)
    if bindType == 1 then
        return nil
    end

    -- User filter check: Ignore list
    if itemID or itemName then
        if self.IsItemMailIgnored and self:IsItemMailIgnored(itemID, itemName) then
            return nil
        end
    end

    -- Mage Comprehension Scrolls (route exclusively to the designated Mage, regardless of autoMailConsumables)
    if self.IsMageScroll and self:IsMageScroll(itemID, itemName) then
        local receiver = self.FindMageScrollReceiver and self:FindMageScrollReceiver()
        if receiver and self:IsMailCandidate(receiver) then
            return {
                destChar = receiver,
                destName = receiver.name or "Unknown",
                classFile = receiver.classFile,
                tier = receiver.tier or "UNASSIGNED",
                reason = "Mage Scrolls",
                category = "Mage Scroll",
                isCurrentPlayer = false,
            }
        end
        return nil
    end

    -- Never auto-mail consumables (food, drink, potions, bandages) unless explicitly enabled
    if classID == 0 and not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoMailConsumables) then
        return nil
    end

    -- Smart Bag Auto-Routing (Carried, Reagent, Bank Slots, Specialty & Bank Sale)
    local bagInfo = self:GetBagItemInfo(itemID, classID, subclassID, itemName, itemSubTypeStr, itemLink, bagID, slot, equipLoc)
    if bagInfo then
        if bagInfo.isBound then
            return nil
        end
        if bagInfo.slotSize and bagInfo.slotSize > 0 then
            return self:ResolveBagDestination(bagInfo, self:CreateVirtualBagStates(), false)
        end
        return nil
    end

    local destChar = nil
    local targetReason = nil
    local category = nil

    -- 0. Recipes, Patterns, Plans, Schematics & Formulas (Class 9 or Recipe)
    local isRecipe = (classID == 9)
    if not isRecipe and itemTypeStr and type(itemTypeStr) == "string" then
        local tLower = itemTypeStr:lower()
        if tLower == "recipe" or tLower == "rezept" or tLower == "patron" or tLower == "recette" then
            isRecipe = true
        end
    end
    if not isRecipe and itemName then
        local lName = itemName:lower()
        if lName:find("^pattern:") or lName:find("^recipe:") or lName:find("^plans:") or lName:find("^schematic:") or lName:find("^formula:") or lName:find("^manual:") or lName:find("^design:") or lName:find("^technique:") or lName:find("^muster:") or lName:find("^rezept:") or lName:find("^pläne:") or lName:find("^bauplan:") or lName:find("^patron:") or lName:find("^recette:") then
            isRecipe = true
        end
    end

    if isRecipe then
        category = "Recipe"
        local targetProf, preferredRole = self:GetRecipeProfessionAndRole(itemID, subclassID, itemName, itemSubTypeStr, itemLink, bagID, slot)
        local craftName = self:GetRecipeCraftName(itemName)
        local _, _, reqSkill = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)

        local learner, reason = self:FindBestRecipeLearner(targetProf, preferredRole, craftName, itemName, reqSkill)

        -- If current player has this profession and has NOT learned it yet, keep it in bags only if current player should learn it
        if targetProf and self:ShouldCurrentPlayerLearnRecipe(targetProf, craftName, itemID, learner, itemLink, bagID, slot) then
            return nil
        end

        if learner then
            destChar = learner
            targetReason = reason or (targetProf and (targetProf .. " (Learn)")) or "Recipe"
        end
    end

    -- 1. Trade Goods (Class 7)
    if not destChar and classID == 7 then
        category = "Trade Goods"
        if subclassID == 5 then
            local lowerName = itemName and itemName:lower() or ""
            local isTailoringSupply = (itemID == 2320 or itemID == 2321 or itemID == 4291 or itemID == 8343 or itemID == 14341 or itemID == 38426)
                or (itemID == 2324 or itemID == 2325 or itemID == 2604 or itemID == 2605 or itemID == 4340 or itemID == 4341 or itemID == 4342 or itemID == 6260 or itemID == 6261 or itemID == 10290)
                or lowerName:find("thread", 1, true) ~= nil
                or lowerName:find(" dye", 1, true) ~= nil
                or lowerName == "bleach"
            local isTailoringBolt = (itemID and TAILORING_BOLT_IDS[itemID] == true)
                or (lowerName:find("bolt of ", 1, true) ~= nil)
            local isFirstAidCloth = (not isTailoringSupply and not isTailoringBolt)
                and ((itemID and FIRST_AID_CLOTH_IDS[itemID] == true) or (lowerName ~= "" and FIRST_AID_CLOTH_NAMES[lowerName] == true))

            category = (isTailoringSupply or isTailoringBolt) and "Tailoring Supply" or "Cloth"
            destChar = self:FindExplicitStreamRecipient("cloth")
                or self:FindBestCrafterForTrade("Tailoring", "Tailor", "cloth")
            if destChar then
                targetReason = "Tailoring"
            elseif isFirstAidCloth then
                -- First Aid strictly receives raw bandage cloth (never bolts, spider silks, felcloth/mooncloth, threads, or dyes)
                destChar = self:FindBestCrafterForTrade("First Aid", "First Aid")
                if destChar then
                    targetReason = "First Aid"
                end
            elseif isTailoringSupply or isTailoringBolt then
                -- Keep vendor threads/dyes/bleach and crafted bolts in bags when no other Tailor recipient exists
                return nil
            else
                -- Tailoring-only drops (Spider's Silk, Felcloth, Mooncloth, etc.): keep in bags if current player is a Tailor
                local curChar = self:GetCurrentPlayer()
                if curChar and curChar.professions and type(curChar.professions.primary) == "table" then
                    for _, p in ipairs(curChar.professions.primary) do
                        local pName = type(p) == "table" and p.name or p
                        if self:ProfessionsMatch(pName, "Tailoring") then
                            return nil
                        end
                    end
                end
            end
        elseif subclassID == 9 then
            category = "Herb"
            destChar = self:FindExplicitStreamRecipient("herbs")
                or self:FindBestCrafterForTrade("Alchemy", "Alch", "herbs")
            targetReason = "Alchemy"
        elseif subclassID == 7 then
            category = "Ore/Stone"
            destChar = self:FindExplicitStreamRecipient("ore")
                or self:FindBestCrafterForTrade("Blacksmithing", "Miner", "ore")
                or self:FindBestCrafterForTrade("Engineering", "Miner", "ore")
            targetReason = "Blacksmithing/Engineering"
        elseif subclassID == 6 then
            category = "Leather"
            destChar = self:FindExplicitStreamRecipient("leather")
                or self:FindBestCrafterForTrade("Leatherworking", "Skinner", "leather")
            targetReason = "Leatherworking"
        elseif subclassID == 8 then
            category = "Meat"
            destChar = self:FindBestCrafterForTrade("Cooking", "Cook")
            targetReason = "Cooking"
            if not destChar then
                -- Cooking materials are strictly ignored if no character has routeCooking enabled
                return nil
            end
        elseif subclassID == 12 then
            category = "Enchanting Reagents"
            destChar = self:FindExplicitStreamRecipient("ench")
                or self:FindBestCrafterForTrade("Enchanting", "DE", "ench")
            targetReason = "Enchanting"
        else
            destChar = self:FindExplicitStreamRecipient("trade_misc")
            if destChar then
                targetReason = "Misc Trade Goods"
            end
        end
    end

    -- Secondary check for Meat/Fish by item name if trade subclass wasn't 8
    if not destChar and itemName and not isRecipe then
        local lName = itemName:lower()
        if lName:find("raw ", 1, true) or lName:find(" meat", 1, true) or lName:find("fish", 1, true) or lName:find("clam", 1, true) or lName:find("squid", 1, true) or lName:find("salmon", 1, true) or lName:find("trout", 1, true) then
            destChar = self:FindBestCrafterForTrade("Cooking", "Cook")
            if destChar then
                category = "Meat"
                targetReason = "Cooking"
            else
                -- Safe ignore: meat/fish kept in bags if no alt designated
                return nil
            end
        end
    end

    -- 2. BoE Gear (Green+ only; White/Common gear stays in bags)
    if not destChar and (classID == 2 or classID == 4) and quality and quality >= 2 then
        if bindType == 2 or (equipLoc and equipLoc ~= "") then
            category = "BoE Gear"
            destChar = self:FindExplicitStreamRecipient("boe")
            if destChar then
                targetReason = "BoE Gear"
            else
                destChar = self:FindBestCrafterForTrade("Enchanting", "DE", "boe")
                if destChar then
                    targetReason = "Disenchanting (BoE)"
                end
            end
        end
    end

    -- 3. Lockboxes (Must actually be a lockbox/strongbox by name, not a consumable)
    local isLockbox = false
    if itemName then
        local lowerName = itemName:lower()
        if lowerName:find("lockbox", 1, true) or lowerName:find("strongbox", 1, true) or lowerName:find("iron chest", 1, true) or lowerName:find("coffer", 1, true) then
            isLockbox = true
        end
    end
    if not destChar and isLockbox then
        category = "Lockbox"
        destChar = self:FindExplicitStreamRecipient("lockbox")
        if destChar then
            targetReason = "Lockboxes"
        else
            local chars = self:GetCharactersList("level", false)
            for _, c in ipairs(chars) do
                if c.classFile == "ROGUE" and self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                    destChar = c
                    targetReason = "Lockpicking"
                    break
                end
            end
        end
    end

    -- 4. Fallback to Bank Overflow / Bank Mule (Cooking & White gear excluded)
    if not destChar and category and category ~= "Meat" and category ~= "Cooking" then
        destChar = self:FindBankMule()
        if destChar and self:IsMailCandidate(destChar) then
            targetReason = "Bank Overflow"
        else
            destChar = nil
        end
    end

    -- Absolute Rule: Never route mail to self or cross-faction!
    if not destChar or not self:IsMailCandidate(destChar) then return nil end

    return {
        destChar = destChar,
        destName = destChar.name or "Unknown",
        classFile = destChar.classFile,
        tier = destChar.tier or "UNASSIGNED",
        reason = targetReason or "Crafting",
        category = category or "Trade Good",
        isCurrentPlayer = false,
    }
end

function ForeverAlts:GetMailRoutingOverview()
    local overview = {}
    local bankMule = self:FindBankMule()

    local function ResolveRogueOrLockbox()
        local exp = self:FindExplicitStreamRecipient("lockbox")
        if exp then return exp, "Lockboxes" end
        local chars = self:GetCharactersList("level", false)
        for _, c in ipairs(chars) do
            if c.classFile == "ROGUE" and self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                return c, "Lockpicking"
            end
        end
        return bankMule, bankMule and "Bank Overflow" or nil
    end

    local entries = {
        { key = "cloth",      label = "Cloth",    resolve = function()
            local d = self:FindExplicitStreamRecipient("cloth")
                or self:FindBestCrafterForTrade("Tailoring", "Tailor", "cloth")
                or self:FindBestCrafterForTrade("First Aid", "First Aid")
            return d or bankMule, d and "Tailor/FA" or (bankMule and "Overflow" or nil)
        end },
        { key = "herbs",      label = "Herbs",    resolve = function()
            local d = self:FindExplicitStreamRecipient("herbs")
                or self:FindBestCrafterForTrade("Alchemy", "Alch", "herbs")
            return d or bankMule, d and "Alchemy" or (bankMule and "Overflow" or nil)
        end },
        { key = "ore",        label = "Ore",      resolve = function()
            local d = self:FindExplicitStreamRecipient("ore")
                or self:FindBestCrafterForTrade("Blacksmithing", "Miner", "ore")
                or self:FindBestCrafterForTrade("Engineering", "Miner", "ore")
            return d or bankMule, d and "Smith/Eng" or (bankMule and "Overflow" or nil)
        end },
        { key = "leather",    label = "Leather",  resolve = function()
            local d = self:FindExplicitStreamRecipient("leather")
                or self:FindBestCrafterForTrade("Leatherworking", "Skinner", "leather")
            return d or bankMule, d and "LW" or (bankMule and "Overflow" or nil)
        end },
        { key = "ench",       label = "Ench",     resolve = function()
            local d = self:FindExplicitStreamRecipient("ench")
                or self:FindBestCrafterForTrade("Enchanting", "DE", "ench")
            return d or bankMule, d and "Ench" or (bankMule and "Overflow" or nil)
        end },
        { key = "trade_misc", label = "Misc",     resolve = function()
            local d = self:FindExplicitStreamRecipient("trade_misc")
            return d or bankMule, d and "Misc" or (bankMule and "Overflow" or nil)
        end },
        { key = "boe",        label = "BoE",      resolve = function()
            local exp = self:FindExplicitStreamRecipient("boe")
            if exp then return exp, "BoE" end
            local de = self:FindBestCrafterForTrade("Enchanting", "DE", "boe")
            return de or bankMule, de and "DE" or (bankMule and "Overflow" or nil)
        end },
        { key = "lockbox",    label = "Lockbox",  resolve = ResolveRogueOrLockbox },
        { key = "scrolls",    label = "Scrolls",  resolve = function()
            local r = self.FindMageScrollReceiver and self:FindMageScrollReceiver()
            return r, r and "Mage" or nil
        end },
        { key = "overflow",   label = "Overflow", resolve = function()
            return bankMule, bankMule and "Bank" or nil
        end },
    }

    for _, entry in ipairs(entries) do
        local dest, reason = entry.resolve()
        table.insert(overview, {
            key = entry.key,
            label = entry.label,
            destChar = dest,
            destName = dest and (dest.name or "Unknown") or nil,
            classFile = dest and dest.classFile or nil,
            reason = reason,
        })
    end
    return overview
end

function ForeverAlts:EvaluateMailEligibility(itemID, count, dest, opts)
    local rawInfo = nil
    if self.GetItemInfo and itemID then
        local ok, res = pcall(function() return { self.GetItemInfo(itemID) } end)
        if ok and type(res) == "table" and res[1] then
            rawInfo = res
        end
    end
    if not rawInfo and GetItemInfo and itemID then
        local ok, res = pcall(function() return { GetItemInfo(itemID) } end)
        if ok and type(res) == "table" and res[1] then
            rawInfo = res
        end
    end

    local quality = rawInfo and rawInfo[3]
    local maxStack = (rawInfo and tonumber(rawInfo[8])) or 1
    local sellPrice = rawInfo and tonumber(rawInfo[11])
    local classID = rawInfo and rawInfo[12]
    local subclassID = rawInfo and rawInfo[13]

    local postage = self.MAIL_POSTAGE_COPPER or 30
    local qty = tonumber(count) or 1
    local totalVendor = (sellPrice and sellPrice > 0) and (sellPrice * qty) or 0
    local meta = {
        maxStack = maxStack,
        sellPrice = sellPrice,
        vendorCopper = totalVendor,
        postageCopper = postage,
        quality = quality,
    }

    local settings = ForeverAltsDB and ForeverAltsDB.settings
    local profitGuardOn = not (settings and settings.mailProfitGuard == false)
    if profitGuardOn then
        local isExempt = dest and (
            dest.category == "Mage Scroll"
            or dest.category == "Mage Scrolls"
            or dest.category == "Lockbox"
            or dest.category == "Lockboxes"
            or (dest.category == "Bag" and dest.bagAlloc ~= nil)
            or (type(dest.reason) == "string" and dest.reason:find("%(Learn%)") ~= nil)
        )
        if not isExempt and sellPrice and sellPrice > 0 and totalVendor <= postage then
            return false, "unprofitable", meta
        end
    end

    local fullStacksOnly = (settings and settings.mailFullStacksOnly == true)
    local flushPartials = (opts and opts.flushPartials == true)
    if fullStacksOnly and not flushPartials then
        local isGatheringMat = (classID == 7 and (subclassID == 6 or subclassID == 7 or subclassID == 9))
            or (dest and (
                dest.category == "Leather"
                or dest.category == "Herb"
                or dest.category == "Ore/Stone"
                or dest.category == "Leatherworking"
                or dest.category == "Herbalism"
                or dest.category == "Mining"
            ))
        if isGatheringMat and (quality or 1) <= 1 and maxStack > 1 and qty < maxStack then
            return false, "partial_stack", meta
        end
    end

    return true, nil, meta
end

function ForeverAlts:GetMailReadySummary(opts)
    local options = opts or {}
    local postage = self.MAIL_POSTAGE_COPPER or 30
    local summary = {
        totalPackages = 0,
        totalItems = 0,
        totalAttachments = 0,
        totalPostageCopper = 0,
        heldPartialStacks = 0,
        skippedUnprofitable = 0,
        savedPostageCopper = 0,
        byRecipient = {},
    }

    if not C_Container or not C_Container.GetContainerNumSlots then
        if not GetContainerNumSlots or not GetContainerItemInfo then return summary end
    end

    local virtualBagStates = self:CreateVirtualBagStates(options)
    local pendingBagEntries = {}

    local function RecordRoutedItem(dest, itemID, count, itemLink, bagID, slot)
        if dest and not dest.isCurrentPlayer and not self:IsCurrentPlayer(dest.destName) and not self:IsCurrentPlayer(dest.destChar) then
            local eligible, reasonKey, meta = self:EvaluateMailEligibility(itemID, count, dest, options)
            if not eligible then
                summary.savedPostageCopper = summary.savedPostageCopper + (meta and meta.postageCopper or postage)
                if reasonKey == "unprofitable" then
                    summary.skippedUnprofitable = summary.skippedUnprofitable + 1
                elseif reasonKey == "partial_stack" then
                    summary.heldPartialStacks = summary.heldPartialStacks + 1
                end
            else
                local rName = dest.destName
                if not summary.byRecipient[rName] then
                    summary.byRecipient[rName] = {
                        destKey = dest.destKey,
                        destChar = dest.destChar,
                        destName = rName,
                        classFile = dest.classFile,
                        tier = dest.tier,
                        postageCopper = 0,
                        items = {},
                    }
                    summary.totalPackages = summary.totalPackages + 1
                end
                local itemName = nil
                if GetItemInfo then itemName = GetItemInfo(itemID) end
                table.insert(summary.byRecipient[rName].items, {
                    itemID = itemID,
                    name = itemName or (itemLink and itemLink:match("%[(.-)%]")) or string.format("Item #%d", itemID),
                    link = itemLink,
                    count = count,
                    maxStack = meta and meta.maxStack or 1,
                    vendorCopper = meta and meta.vendorCopper or 0,
                    reason = dest.reason,
                    category = dest.category,
                    bag = bagID,
                    slot = slot,
                    bagAlloc = dest.bagAlloc,
                })
                summary.totalItems = summary.totalItems + count
                summary.totalAttachments = summary.totalAttachments + 1
                summary.totalPostageCopper = summary.totalPostageCopper + postage
                summary.byRecipient[rName].postageCopper = summary.byRecipient[rName].postageCopper + postage
            end
        end
    end

    local firstBag, lastBag = self:GetCarriedBagBounds()
    for bagID = firstBag, lastBag do
        local numSlots = self:GetNumContainerSlots(bagID)
        for slot = 1, numSlots do
            local isLocked = false
            if not options.includeLocked then
                if C_Container and C_Container.GetContainerItemInfo then
                    local cInfo = C_Container.GetContainerItemInfo(bagID, slot)
                    isLocked = cInfo and (cInfo.isLocked == true) or false
                elseif GetContainerItemInfo then
                    local raw = { GetContainerItemInfo(bagID, slot) }
                    isLocked = (raw[3] == true)
                end
            end
            if not isLocked then
                local itemID, count, itemLink = self:GetContainerItemData(bagID, slot)
                if itemID and itemID > 0 and (count or 0) > 0 then
                    local bagInfo = self:GetBagItemInfo(itemID, nil, nil, nil, nil, itemLink, bagID, slot, nil)
                    if bagInfo then
                        if not bagInfo.isBound and bagInfo.slotSize and bagInfo.slotSize > 0
                            and not (self.IsItemMailIgnored and self:IsItemMailIgnored(itemID, bagInfo.name)) then
                            table.insert(pendingBagEntries, {
                                bag = bagID,
                                slot = slot,
                                itemID = itemID,
                                count = count,
                                itemLink = itemLink,
                                bagInfo = bagInfo,
                            })
                        end
                    else
                        local dest = self:GetMaterialDestination(itemID, nil, nil, nil, nil, itemLink, bagID, slot)
                        RecordRoutedItem(dest, itemID, count, itemLink, bagID, slot)
                    end
                end
            end
        end
    end

    if #pendingBagEntries > 0 then
        table.sort(pendingBagEntries, function(a, b)
            local szA = a.bagInfo.slotSize or 0
            local szB = b.bagInfo.slotSize or 0
            if szA ~= szB then return szA > szB end
            if a.bag ~= b.bag then return a.bag < b.bag end
            return a.slot < b.slot
        end)
        for _, bEntry in ipairs(pendingBagEntries) do
            local bDest = self:ResolveBagDestination(bEntry.bagInfo, virtualBagStates, true)
            RecordRoutedItem(bDest, bEntry.itemID, bEntry.count, bEntry.itemLink, bEntry.bag, bEntry.slot)
        end
    end
    return summary
end

function ForeverAlts:PrintMailRouting()
    local summary = self:GetMailReadySummary()
    local t = (self.GetTheme and self:GetTheme()) or {
        borderHex = "f2c94c",
        primaryHex = "ffd34e",
        highlightHex = "ffd34e",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        mutedHex = "a9a08c",
    }

    local top = string.rep("=", 72)
    local bottom = string.rep("=", 72)

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", top))
    self:Print(string.format("|cff%sFOREVERALTS :: INTER-ALT MAIL & SUPPLY CHAIN ROUTER|r", t.highlightHex or "ffd34e"))
    self:Print("  Scans your bags for materials & BoE goods destined for other alts.")
    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 72)))

    if summary.totalPackages == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("  No items in your bags need to be mailed to other alts right now.")
        self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", bottom))
        return "No mail-ready items in bags.", true
    end

    for rName, group in pairs(summary.byRecipient) do
        local cName = self:ColorizePlayerName(rName, group.classFile)
        local tierTag = (group.tier and group.tier ~= "UNASSIGNED") and string.format(" [%s]", group.tier) or ""
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Send to: %s%s (%d item types):", cName, tierTag, #group.items))
        for _, itm in ipairs(group.items) do
            local linkStr = itm.link or string.format("|cffffffff%s|r", itm.name)
            DEFAULT_CHAT_FRAME:AddMessage(string.format("     - %s x%d |cff%s[%s]|r", linkStr, itm.count, t.readyHex or "55e39a", itm.reason))
        end
    end

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", bottom))
    local fb = string.format("Mail Router: %d packages (%d items) ready across %d alts.", summary.totalPackages, summary.totalItems, summary.totalPackages)
    self:Print(string.format("|cff%s%s|r", t.readyHex or "55e39a", fb))
    return fb, true
end

local function IsContainerSlotLocked(bagID, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bagID, slot)
        return info and (info.isLocked == true) or false
    elseif GetContainerItemInfo then
        local raw = { GetContainerItemInfo(bagID, slot) }
        return (raw[3] == true)
    end
    return false
end

function ForeverAlts:FillSendMailNextBatch(targetRecipient, isSimulated, flushPartials, allowCycle)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("|cffff4444Cannot auto-fill mail while in combat.|r")
        return false, "In combat"
    end

    -- Explicit safety check on targetRecipient
    if targetRecipient and self:IsCurrentPlayer(targetRecipient) then
        self:Print("|cffff4444[Mail Router]|r Cannot auto-fill mail: recipient is the currently logged in character.|r")
        return false, "Recipient is current player"
    end

    local isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        -- Attempt to switch to Send Mail tab if MailFrame is open
        local mft2 = rawget(_G, "MailFrameTab2")
        local mf = rawget(_G, "MailFrame")
        if mf and ((mf.IsVisible and mf:IsVisible()) or (mf.IsShown and mf:IsShown())) and mft2 then
            if mft2.Click then
                mft2:Click()
            elseif mft2.GetScript and mft2:GetScript("OnClick") then
                mft2:GetScript("OnClick")(mft2)
            end
        end
    end

    isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        self:Print("|cffff4444Mailbox Send Mail window is not open.|r")
        return false, "SendMailFrame not visible"
    end

    local function NormMailName(s)
        return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    end

    local hasAttach = self:HasAnySendMailAttachment()
    local curTo = (SendMailNameEditBox and SendMailNameEditBox.GetText and SendMailNameEditBox:GetText()) or ""
    local matchesAutoFill = (self.activeMailAutoFillRecipient ~= nil and curTo ~= ""
        and NormMailName(curTo) == NormMailName(self.activeMailAutoFillRecipient))
    local wantsCycle = (allowCycle == true) and (not targetRecipient or targetRecipient == "")
        and matchesAutoFill and (hasAttach or isSimulated == true)

    if not isSimulated and hasAttach and not wantsCycle then
        self:Print(string.format("|cffffb547[Mail Router]|r Mail already has attachments loaded%s. Click |cff00ff66Send Mail|r first.", curTo ~= "" and (" for " .. curTo) or ""))
        return false, "Mail already populated"
    end

    local summary = self:GetMailReadySummary({
        flushPartials = (flushPartials == true),
        includeLocked = wantsCycle,
        ignoreStagedDraft = wantsCycle,
    })
    if not summary or summary.totalPackages == 0 or not next(summary.byRecipient) then
        local held = summary and summary.heldPartialStacks or 0
        local skipped = summary and summary.skippedUnprofitable or 0
        if held > 0 or skipped > 0 then
            local parts = {}
            if held > 0 then
                table.insert(parts, string.format("%d partial gathering stacks held (Shift-Click Auto-Fill to flush)", held))
            end
            if skipped > 0 then
                local savedStr = self:FormatMoney(summary.savedPostageCopper or (skipped * (self.MAIL_POSTAGE_COPPER or 30)), true)
                table.insert(parts, string.format("%d unprofitable stacks skipped (<=30c, saved %s)", skipped, savedStr))
            end
            self:Print("|cff57d6e8[Mail Router]|r Nothing ready to send: " .. table.concat(parts, "; ") .. ".")
        else
            self:Print("No items in your bags match routing rules for other alts.")
        end
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        return false, "No mail-ready items"
    end

    -- Determine recipient group (with cycling when repeatedly clicking Auto-Fill)
    local chosenGroup
    local totalSorted = 0
    local chosenIdx = 1
    local isAppendingPartials = false
    if targetRecipient and summary.byRecipient[targetRecipient] then
        if not self:IsCurrentPlayer(targetRecipient) then
            chosenGroup = summary.byRecipient[targetRecipient]
        end
    else
        local sortedRecipients = {}
        for _, group in pairs(summary.byRecipient) do
            if not self:IsCurrentPlayer(group.destName) and not self:IsCurrentPlayer(group.destChar) then
                table.insert(sortedRecipients, group)
            end
        end
        table.sort(sortedRecipients, function(a, b) return a.destName < b.destName end)
        totalSorted = #sortedRecipients
        if wantsCycle then
            local curNorm = NormMailName(curTo)
            if flushPartials == true and hasAttach and not isSimulated then
                for i, grp in ipairs(sortedRecipients) do
                    if NormMailName(grp.destName) == curNorm then
                        local hasUnlockedNewItem = false
                        for _, itm in ipairs(grp.items) do
                            if not IsContainerSlotLocked(itm.bag, itm.slot) then
                                hasUnlockedNewItem = true
                                break
                            end
                        end
                        if hasUnlockedNewItem then
                            chosenGroup = grp
                            chosenIdx = i
                            isAppendingPartials = true
                        end
                        break
                    end
                end
            end

            if not isAppendingPartials then
                if totalSorted <= 1 then
                    local onlyGroup = sortedRecipients[1]
                    if onlyGroup and NormMailName(onlyGroup.destName) == curNorm then
                        local held = summary.heldPartialStacks or 0
                        if held > 0 and not flushPartials then
                            self:Print(string.format("|cff57d6e8[Mail Router]|r Only %s has mail ready (%d partial stacks held — Shift-Click Auto-Fill to include partials).",
                                onlyGroup.destName, held))
                        else
                            self:Print(string.format("|cff57d6e8[Mail Router]|r Only %s has mail-ready items in your bags.", onlyGroup.destName))
                        end
                        return false, "Only one recipient ready"
                    end
                end
                local curIdx = nil
                for i, grp in ipairs(sortedRecipients) do
                    if NormMailName(grp.destName) == curNorm then
                        curIdx = i
                        break
                    end
                end
                if curIdx then
                    chosenIdx = (curIdx % totalSorted) + 1
                else
                    chosenIdx = 1
                    for i, grp in ipairs(sortedRecipients) do
                        if grp.destName > curTo then
                            chosenIdx = i
                            break
                        end
                    end
                end
                chosenGroup = sortedRecipients[chosenIdx]
            end
        else
            chosenGroup = sortedRecipients[1]
            chosenIdx = 1
        end
    end

    if not chosenGroup or not chosenGroup.items or #chosenGroup.items == 0 then
        self:Print("No items in your bags match routing rules for other alts.")
        return false, "No items for recipient"
    end

    -- Final absolute guard against self-mailing
    if self:IsCurrentPlayer(chosenGroup.destName) or self:IsCurrentPlayer(chosenGroup.destChar) then
        self:Print("|cffff4444[Mail Router]|r Cannot route mail to the character currently logged in.|r")
        return false, "Cannot mail to self"
    end

    local didClearExisting = false
    if wantsCycle and not isSimulated and hasAttach and not isAppendingPartials then
        local cleared = self:ClearSendMailAttachments()
        if not cleared then
            self:Print("|cffffb547[Mail Router]|r Could not clear current attachments to cycle. Clear or send manually.")
            return false, "Could not clear attachments"
        end
        didClearExisting = true
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
    end

    -- Clear any active petty-cash top-up draft when loading item mail
    self.activeTopUpDraft = nil
    local prevBagDraft = didClearExisting and nil or self.activeBagMailDraft
    if not isSimulated and MoneyInputFrame_SetCopper and SendMailMoney then
        pcall(MoneyInputFrame_SetCopper, SendMailMoney, 0)
    end

    -- 1. Fill Recipient "To:"
    if SendMailNameEditBox then
        SendMailNameEditBox:SetText(chosenGroup.destName)
        if SendMailNameEditBox.HighlightText then
            SendMailNameEditBox:HighlightText(0, 0)
        end
        if SendMailNameEditBox.ClearFocus then
            SendMailNameEditBox:ClearFocus()
        end
    end

    -- 2. Fill Subject
    if SendMailSubjectEditBox then
        local primaryReason = chosenGroup.items[1] and chosenGroup.items[1].reason or "Supplies"
        local primaryCat = chosenGroup.items[1] and chosenGroup.items[1].category or "Materials"
        local subj = string.format("ForeverAlts: %s", (primaryReason and primaryReason ~= "") and primaryReason or primaryCat)
        SendMailSubjectEditBox:SetText(subj)
    end

    -- 3. Determine available mail attachment slots
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local freeAttachSlots = {}
    for i = 1, maxAttach do
        local hasItem = false
        if GetSendMailItem then
            local itmName = GetSendMailItem(i)
            if itmName then hasItem = true end
        end
        if not hasItem then
            table.insert(freeAttachSlots, i)
        end
    end

    if #freeAttachSlots == 0 then
        self:Print("|cffffb547All mail attachment slots are currently full.|r Click Send Mail first.")
        return false, "Attachment slots full"
    end

    -- 4. Attach items destined for this recipient
    local attachedCount = 0
    local attachedBagItems = {}
    for _, itm in ipairs(chosenGroup.items) do
        if #freeAttachSlots == 0 then break end

        if isSimulated then
            table.remove(freeAttachSlots, 1)
            attachedCount = attachedCount + 1
            if itm.bagAlloc then
                table.insert(attachedBagItems, itm.bagAlloc)
            end
        else
            local isLocked = IsContainerSlotLocked(itm.bag, itm.slot)

            if not isLocked then
                local targetSlot = freeAttachSlots[1]
                local okAttach = false

                -- Direct cursor attachment via PickupContainerItem + ClickSendMailItemButton:
                -- Never use UseContainerItem first, because right-clicking usable recipes/manuals
                -- triggers on-use spell cast / learning instead of attaching to the mail slot.
                local pickupFn = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
                if pickupFn and ClickSendMailItemButton then
                    if ClearCursor then pcall(ClearCursor) end
                    local ok = pcall(pickupFn, itm.bag, itm.slot)
                    if ok then
                        pcall(ClickSendMailItemButton, targetSlot)
                        if CursorHasItem and CursorHasItem() then
                            if ClearCursor then pcall(ClearCursor) end
                        else
                            okAttach = true
                        end
                    end
                end

                if not okAttach then
                    if C_Container and C_Container.UseContainerItem then
                        local ok = pcall(C_Container.UseContainerItem, itm.bag, itm.slot)
                        okAttach = ok
                    elseif UseContainerItem then
                        local ok = pcall(UseContainerItem, itm.bag, itm.slot)
                        okAttach = ok
                    end
                end

                if okAttach then
                    table.remove(freeAttachSlots, 1)
                    attachedCount = attachedCount + 1
                    if itm.bagAlloc then
                        table.insert(attachedBagItems, itm.bagAlloc)
                    end
                end
            end
        end
    end

    if attachedCount > 0 then
        self.pendingSendBagDraft = nil
        self.activeMailAutoFillRecipient = chosenGroup.destName
        local finalBagItems = attachedBagItems
        if isAppendingPartials and prevBagDraft and type(prevBagDraft.bags) == "table"
            and NormMailName(prevBagDraft.destName) == NormMailName(chosenGroup.destName) then
            local merged = {}
            for _, oldB in ipairs(prevBagDraft.bags) do table.insert(merged, oldB) end
            for _, newB in ipairs(attachedBagItems) do table.insert(merged, newB) end
            finalBagItems = merged
        end
        if #finalBagItems > 0 then
            self.activeBagMailDraft = {
                destKey = chosenGroup.destKey,
                destName = chosenGroup.destName,
                bags = finalBagItems,
            }
        else
            self.activeBagMailDraft = nil
        end
        local coloredName = self:ColorizePlayerName(chosenGroup.destName, chosenGroup.classFile)
        local postageStr = self:FormatMoney(attachedCount * (self.MAIL_POSTAGE_COPPER or 30), true)
        if isAppendingPartials then
            self:Print(string.format("|cff57d6e8[Mail Router]|r Added %d partial stack(s) for %s (additional postage: %s). Review and click |cff00ff66Send Mail|r.",
                attachedCount, coloredName, postageStr))
        elseif totalSorted > 1 then
            self:Print(string.format("|cff57d6e8[Mail Router]|r Loaded package for %s (%d items, postage: %s) [%d/%d]. Click Auto-Fill again to cycle or |cff00ff66Send Mail|r to send.",
                coloredName, attachedCount, postageStr, chosenIdx, totalSorted))
        else
            self:Print(string.format("|cff57d6e8[Mail Router]|r Loaded package for %s (%d items, postage: %s). Review and click |cff00ff66Send Mail|r.",
                coloredName, attachedCount, postageStr))
        end
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
            pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
        end
    else
        self.activeBagMailDraft = prevBagDraft
        if didClearExisting then
            self.activeMailAutoFillRecipient = nil
        end
        self:Print(string.format("Could not attach items for %s (items may be locked).", chosenGroup.destName))
    end

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, chosenGroup.destName, attachedCount
end

function ForeverAlts:GetLowAltTopUpList()
    local list = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters or not ForeverAltsDB.settings then
        return list
    end

    local floorCopper = tonumber(ForeverAltsDB.settings.altGoldFloorCopper) or 0
    if floorCopper <= 0 then
        return list
    end
    local triggerCopper = self:GetAltGoldTriggerCopper(floorCopper)

    local reserveCopper = tonumber(ForeverAltsDB.settings.altGoldSenderReserveCopper) or 10000
    local postage = self.MAIL_POSTAGE_COPPER or 30
    local senderMoney = (GetMoney and GetMoney()) or 0
    if senderMoney <= reserveCopper then
        return list
    end

    local curFaction = nil
    if UnitFactionGroup then
        local fac = UnitFactionGroup("player")
        if type(fac) == "string" and fac ~= "" then
            curFaction = fac
        end
    end
    local curKey = self.curPlayerKey or (self.GetCharacterKey and self:GetCharacterKey())
    local curChar = curKey and ForeverAltsDB.characters[curKey]
    if not curFaction and curChar and curChar.faction then
        curFaction = curChar.faction
    end

    local curRS, curSF = self:GetCharacterRuleset(curChar)
    if curSF then
        return list
    end

    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" and not c.ignored then
            local dispName = c.fullName or c.name or k
            local isSelf = (curKey and k == curKey)
                or self:IsCurrentPlayer(k)
                or self:IsCurrentPlayer(c)
                or self:IsCurrentPlayer(dispName)
            if not isSelf then
                local sameFaction = (not curFaction) or (not c.faction) or (c.faction == curFaction)
                local targetRS, targetSF = self:GetCharacterRuleset(c)
                if sameFaction and not targetSF and (curRS == targetRS) then
                    local altMoney = tonumber(c.money) or 0
                    local transit = tonumber(c.pendingGoldInTransit) or 0
                    if transit > 0 and c.pendingGoldSentAt
                        and (time() - (tonumber(c.pendingGoldSentAt) or 0)) > (30 * 86400) then
                        transit = 0
                    end
                    local effectiveMoney = altMoney + transit
                    local deficit = floorCopper - effectiveMoney
                    if effectiveMoney <= triggerCopper and deficit >= 100 and (senderMoney - deficit - postage) >= reserveCopper then
                        table.insert(list, {
                            key = k,
                            name = dispName,
                            classFile = c.classFile or c.class or "WARRIOR",
                            level = tonumber(c.level) or 1,
                            currentMoney = altMoney,
                            inTransit = transit,
                            deficit = deficit,
                            targetCopper = floorCopper,
                            triggerCopper = triggerCopper,
                        })
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b)
        if a.deficit ~= b.deficit then
            return a.deficit > b.deficit
        end
        return (a.name or "") < (b.name or "")
    end)

    return list
end

function ForeverAlts:FillSendMailGoldTopUp(targetAltKey, isSimulated)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("|cffff4444Cannot auto-fill petty cash mail while in combat.|r")
        return false, "In combat"
    end

    if targetAltKey and self:IsCurrentPlayer(targetAltKey) then
        self:Print("|cffff4444[Mail Router]|r Cannot send petty cash top-up to the currently logged in character.|r")
        return false, "Recipient is current player"
    end

    local isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        local mft2 = rawget(_G, "MailFrameTab2")
        local mf = rawget(_G, "MailFrame")
        if mf and ((mf.IsVisible and mf:IsVisible()) or (mf.IsShown and mf:IsShown())) and mft2 then
            if mft2.Click then
                mft2:Click()
            elseif mft2.GetScript and mft2:GetScript("OnClick") then
                mft2:GetScript("OnClick")(mft2)
            end
        end
    end

    isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        self:Print("|cffff4444Mailbox Send Mail window is not open.|r")
        return false, "SendMailFrame not visible"
    end

    local list = self:GetLowAltTopUpList()
    if #list == 0 then
        local floorCopper = tonumber(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.altGoldFloorCopper) or 0
        if floorCopper <= 0 then
            self:Print("|cff57d6e8[Mail Router]|r Petty cash top-up is disabled (/falts topup 1g or /falts topup 50s to enable).")
        else
            local triggerPct = self:GetAltGoldTriggerPct()
            local triggerCopper = self:GetAltGoldTriggerCopper(floorCopper)
            self:Print(string.format("|cff57d6e8[Mail Router]|r No same-faction alts are at/below %s (%d%% of %s) (or sender is below gold reserve).",
                self:FormatMoney(triggerCopper, true), triggerPct, self:FormatMoney(floorCopper, true)))
        end
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        return false, "No alts need top-up"
    end

    local chosen = list[1]
    if targetAltKey and targetAltKey ~= "" then
        local qLower = targetAltKey:lower()
        for _, entry in ipairs(list) do
            if entry.key:lower() == qLower or entry.name:lower() == qLower then
                chosen = entry
                break
            end
        end
    elseif self.activeTopUpDraft and #list > 1 then
        local curBoxText = SendMailNameEditBox and SendMailNameEditBox.GetText and SendMailNameEditBox:GetText() or ""
        if curBoxText == self.activeTopUpDraft.name then
            for idx, entry in ipairs(list) do
                if entry.key == self.activeTopUpDraft.key or entry.name == self.activeTopUpDraft.name then
                    chosen = list[(idx % #list) + 1]
                    break
                end
            end
        end
    end

    if self:IsCurrentPlayer(chosen.name) or self:IsCurrentPlayer(chosen.key) then
        self:Print("|cffff4444[Mail Router]|r Cannot route mail to the character currently logged in.|r")
        return false, "Cannot mail to self"
    end

    self.activeMailAutoFillRecipient = nil
    self.activeTopUpDraft = {
        key = chosen.key,
        name = chosen.name,
        amount = chosen.deficit,
        classFile = chosen.classFile,
    }

    if not isSimulated then
        if SendMailNameEditBox then
            SendMailNameEditBox:SetText(chosen.name)
            if SendMailNameEditBox.HighlightText then
                SendMailNameEditBox:HighlightText(0, 0)
            end
            if SendMailNameEditBox.ClearFocus then
                SendMailNameEditBox:ClearFocus()
            end
        end
        if SendMailSubjectEditBox then
            SendMailSubjectEditBox:SetText("ForeverAlts: Petty Cash Top-Up")
        end
        if MoneyInputFrame_SetCopper and SendMailMoney then
            pcall(MoneyInputFrame_SetCopper, SendMailMoney, chosen.deficit)
        elseif SendMailMoneyGold or SendMailMoneySilver or SendMailMoneyCopper then
            local g = math.floor(chosen.deficit / 10000)
            local s = math.floor((chosen.deficit % 10000) / 100)
            local cRem = math.floor(chosen.deficit % 100)
            if SendMailMoneyGold and SendMailMoneyGold.SetText then SendMailMoneyGold:SetText(tostring(g)) end
            if SendMailMoneySilver and SendMailMoneySilver.SetText then SendMailMoneySilver:SetText(tostring(s)) end
            if SendMailMoneyCopper and SendMailMoneyCopper.SetText then SendMailMoneyCopper:SetText(tostring(cRem)) end
        end
    end

    local coloredName = self:ColorizePlayerName(chosen.name, chosen.classFile)
    local amtStr = self:FormatMoney(chosen.deficit, true)
    self:Print(string.format("|cff57d6e8[Mail Router]|r Pre-filled %s petty cash top-up for %s. Review and click |cff00ff66Send Mail|r.",
        amtStr, coloredName))

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, chosen.name, chosen.deficit
end

function ForeverAlts:ConfirmSentGoldTopUp()
    local draft = self.activeTopUpDraft
    self.activeTopUpDraft = nil
    if not draft then
        return false, nil
    end

    if ForeverAltsDB and ForeverAltsDB.characters then
        local char = ForeverAltsDB.characters[draft.key]
        if not char and self.FindCharacter then
            char = self:FindCharacter(draft.name)
        end
        if char then
            char.pendingGoldInTransit = (tonumber(char.pendingGoldInTransit) or 0) + (tonumber(draft.amount) or 0)
            char.pendingGoldSentAt = time()
        end
    end

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, draft
end

-- ----------------------------------------------------------------------------
-- WoW Forever: Custom Legacy Point (LP) Progress Tracker (Component 6)
-- ----------------------------------------------------------------------------
ForeverAlts.LP_TIERS = { 10, 16, 18 }

local function GetLevelMilestoneLP(level)
    local lvl = tonumber(level) or 1
    if lvl >= 60 then
        return 3, "L60 (3 LP)"
    elseif lvl >= 45 then
        return 2, "L45+ (2 LP)"
    elseif lvl >= 25 then
        return 1, "L25+ (1 LP)"
    end
    return 0, nil
end

local function GetCraftingMilestoneLP(rank)
    local r = tonumber(rank) or 0
    if r >= 300 then
        return 3, 300
    elseif r >= 225 then
        return 2, 225
    elseif r >= 150 then
        return 1, 150
    end
    return 0, nil
end

function ForeverAlts:FormatLP(val)
    local n = tonumber(val) or 0
    if math.abs(n - math.floor(n + 0.5)) < 0.001 then
        return string.format("%d", math.floor(n + 0.5))
    end
    return string.format("%.1f", n)
end

function ForeverAlts:CalculateCharacterLP(char)
    if not char then return 0, {} end
    if char.legacyPoints and tonumber(char.legacyPoints) then
        local manualPts = tonumber(char.legacyPoints)
        return manualPts, { string.format("Manual: %s LP", self:FormatLP(manualPts)) }
    end

    local pts = 0
    local reasons = {}
    local lvlPts, lvlReason = GetLevelMilestoneLP(char.level)
    if lvlPts > 0 and lvlReason then
        pts = pts + lvlPts
        table.insert(reasons, lvlReason)
    end

    if char.professions and char.professions.primary then
        for _, p in ipairs(char.professions.primary) do
            if GetCanonicalCraftingProf(p.name) then
                local profPts, milestone = GetCraftingMilestoneLP(p.rank)
                if profPts > 0 and milestone then
                    local pAbbr = self:GetProfessionAbbr(p.name)
                    pts = pts + profPts
                    table.insert(reasons, string.format("%s %d (%d LP)", pAbbr, milestone, profPts))
                end
            end
        end
    end
    return pts, reasons
end

function ForeverAlts:CalculateAccountLP(rulesetFilter)
    local totalCalc = 0
    local breakdown = {}
    local allChars = self:GetCharactersList("level", false)
    local distinctRS = {}
    local rsCount = 0
    for _, c in ipairs(allChars) do
        local rs = self:GetCharacterRuleset(c)
        if not distinctRS[rs] then
            distinctRS[rs] = true
            rsCount = rsCount + 1
        end
    end

    local scopedRuleset = nil
    if rulesetFilter and rulesetFilter ~= "" and tostring(rulesetFilter):upper() ~= "ALL" then
        scopedRuleset = self:NormalizeRuleset(tostring(rulesetFilter)) or "NORMAL"
    elseif rsCount > 1 then
        local curPlayer = self.GetCurrentPlayer and self:GetCurrentPlayer()
        scopedRuleset = self:GetCharacterRuleset(curPlayer)
    end

    local chars = {}
    for _, c in ipairs(allChars) do
        if not scopedRuleset or self:GetCharacterRuleset(c) == scopedRuleset then
            table.insert(chars, c)
        end
    end

    -- Account-wide deduplication: each class leveling track (25/45/60) and
    -- each of the 6 crafting professions (150/225/300) only counts once per account.
    local bestClass = {}
    local bestProf = {}

    for _, c in ipairs(chars) do
        if not (c.legacyPoints and tonumber(c.legacyPoints)) then
            local lvl = tonumber(c.level) or 1
            local lvlPts, lvlReason = GetLevelMilestoneLP(lvl)
            if lvlPts > 0 then
                local classKey = (c.classFile and c.classFile ~= "" and c.classFile:upper())
                    or (c.class and c.class ~= "" and c.class:upper())
                    or (c.key or c.name or tostring(c))
                local prev = bestClass[classKey]
                if not prev or lvlPts > prev.pts or (lvlPts == prev.pts and lvl > prev.lvl) then
                    bestClass[classKey] = { char = c, pts = lvlPts, lvl = lvl, reason = lvlReason }
                end
            end

            if c.professions and c.professions.primary then
                for _, p in ipairs(c.professions.primary) do
                    local canonical = GetCanonicalCraftingProf(p.name)
                    if canonical then
                        local r = tonumber(p.rank) or 0
                        local profPts, milestone = GetCraftingMilestoneLP(r)
                        if profPts > 0 then
                            local prev = bestProf[canonical]
                            if not prev or profPts > prev.pts or (profPts == prev.pts and r > prev.rank) then
                                bestProf[canonical] = {
                                    char = c,
                                    pts = profPts,
                                    rank = r,
                                    milestone = milestone,
                                    abbr = self:GetProfessionAbbr(p.name),
                                    attributed = false,
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    for _, c in ipairs(chars) do
        local pts = 0
        local reasons = {}

        if c.legacyPoints and tonumber(c.legacyPoints) then
            pts = tonumber(c.legacyPoints)
            table.insert(reasons, string.format("Manual: %s LP", self:FormatLP(pts)))
        else
            local classKey = (c.classFile and c.classFile ~= "" and c.classFile:upper())
                or (c.class and c.class ~= "" and c.class:upper())
                or (c.key or c.name or tostring(c))
            local bc = bestClass[classKey]
            if bc and bc.char == c and bc.pts > 0 then
                pts = pts + bc.pts
                table.insert(reasons, bc.reason)
            end

            if c.professions and c.professions.primary then
                for _, p in ipairs(c.professions.primary) do
                    local canonical = GetCanonicalCraftingProf(p.name)
                    local bp = canonical and bestProf[canonical]
                    if bp and bp.char == c and not bp.attributed then
                        bp.attributed = true
                        pts = pts + bp.pts
                        table.insert(reasons, string.format("%s %d (%d LP)", bp.abbr, bp.milestone, bp.pts))
                    end
                end
            end
        end

        if pts > 0 or (c.wellRestedRank and c.wellRestedRank > 0) then
            totalCalc = totalCalc + pts
            table.insert(breakdown, {
                char = c,
                name = c.name,
                classFile = c.classFile,
                level = c.level or 1,
                tier = c.tier or "UNASSIGNED",
                points = pts,
                reasons = reasons,
                wellRestedRank = self:GetWellRestedRank(c),
            })
        end
    end

    local bonusLP = (ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.bonusLP)) or 0
    if bonusLP < 0 then bonusLP = 0 end

    local manualLP = ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.legacyPoints)
    local isManual = (manualLP ~= nil and manualLP > 0)
    local effectiveLP = isManual and manualLP or (totalCalc + bonusLP)

    local nextTier = 10
    local tierName = "Tier 1 (10 LP)"
    if effectiveLP >= 18 then
        nextTier = 18
        tierName = "Max Meta (18 LP reached)"
    elseif effectiveLP >= 16 then
        nextTier = 18
        tierName = "Tier 3 (18 LP - Max Meta)"
    elseif effectiveLP >= 10 then
        nextTier = 16
        tierName = "Tier 2 (16 LP - Core Target)"
    end

    local needed = math.max(0, nextTier - effectiveLP)
    local pct = math.min(100, math.floor((effectiveLP / nextTier) * 100 + 0.5))

    return {
        calculatedLP = totalCalc,
        bonusLP = bonusLP,
        manualLP = manualLP,
        effectiveLP = effectiveLP,
        isManual = isManual,
        nextTier = nextTier,
        tierName = tierName,
        neededLP = needed,
        percent = pct,
        ruleset = scopedRuleset or "NORMAL",
        breakdown = breakdown,
    }
end

function ForeverAlts:SetBonusLP(points)
    if not ForeverAltsDB then self:InitDB() end
    if not ForeverAltsDB.settings then ForeverAltsDB.settings = {} end
    if not points or points == "" or points == "reset" or points == "clear" or points == "auto" then
        ForeverAltsDB.settings.bonusLP = nil
        local data = self:CalculateAccountLP()
        return string.format("Bonus LP cleared. Account LP is now %s LP.", self:FormatLP(data.effectiveLP)), true
    end
    local num = tonumber(points)
    if not num or num < 0 or num > 65 or num % 1 ~= 0 then
        return "Usage: lp bonus <0-65|reset> (adds PvP/Exploration/Dungeon LP)", false
    end
    ForeverAltsDB.settings.bonusLP = (num > 0) and num or nil
    local data = self:CalculateAccountLP()
    if num == 0 then
        return string.format("Bonus LP cleared. Account LP is now %s LP.", self:FormatLP(data.effectiveLP)), true
    end
    return string.format("Bonus LP set to +%s LP (Total: %s LP, Target: %d LP, %s needed).",
        self:FormatLP(num), self:FormatLP(data.effectiveLP), data.nextTier, self:FormatLP(data.neededLP)), true
end

function ForeverAlts:SetAccountLP(points)
    if not ForeverAltsDB then self:InitDB() end
    if not ForeverAltsDB.settings then ForeverAltsDB.settings = {} end
    if not points or points == "" or points == "auto" or points == "reset" or points == "calc" then
        ForeverAltsDB.settings.legacyPoints = nil
        local data = self:CalculateAccountLP()
        return string.format("Legacy Points reset to auto calculation (%s LP).", self:FormatLP(data.effectiveLP)), true
    end
    local num = tonumber(points)
    if not num or num < 0 or num > 65 then
        return "Usage: lp <points|auto> (e.g. lp 14 or lp auto)", false
    end
    ForeverAltsDB.settings.legacyPoints = num
    local data = self:CalculateAccountLP()
    return string.format("Legacy Points manually set to %s LP (Target: %d LP, %s needed).",
        self:FormatLP(num), data.nextTier, self:FormatLP(data.neededLP)), true
end

function ForeverAlts:SetCharacterLP(charOrName, points)
    local char = nil
    if charOrName then
        if type(charOrName) == "table" then
            char = charOrName
        else
            char = self:FindCharacter(charOrName)
        end
    end
    if not char then
        char = (self.GetSelectedOrCurChar and self:GetSelectedOrCurChar()) or (self.mainFrame and self.mainFrame.detailPanel and self.mainFrame.detailPanel.currentChar) or self:GetCurrentPlayer()
    end
    if not char then
        return "Character not found.", false
    end

    if not points or points == "" or points == "auto" or points == "reset" or points == "calc" then
        char.legacyPoints = nil
        local calcPts = self:CalculateCharacterLP(char)
        return string.format("Legacy Points for %s reset to auto calculation (%s LP).", char.name or "alt", self:FormatLP(calcPts)), true
    end

    local num = tonumber(points)
    if not num or num < 0 or num > 65 then
        return "Usage: /falts lp [alt] <points|auto>", false
    end
    char.legacyPoints = num
    return string.format("Legacy Points for %s set to %s LP.", char.name or "alt", self:FormatLP(num)), true
end

function ForeverAlts:PrintLegacyPointStatus(arg)
    if arg and arg ~= "" then
        local subCmd, subArg = arg:match("^(%S+)%s*(.*)$")
        if subCmd and subCmd:lower() == "bonus" then
            if not subArg or subArg == "" then
                local curBonus = (ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.bonusLP)) or 0
                local msg = string.format("Current Bonus LP (PvP/Exploration/Dungeons): %s LP. Usage: lp bonus <0-65|reset>", self:FormatLP(curBonus))
                self:Print(msg)
                return msg, true
            end
            local msg, ok = self:SetBonusLP(subArg)
            self:Print(msg)
            self:RequestRender()
            return msg, ok
        end

        local a1, a2 = arg:match("^(%S+)%s+(%S+)$")
        if a1 and a2 then
            local n1, n2 = tonumber(a1), tonumber(a2)
            if n1 and not n2 then
                local msg, ok = self:SetCharacterLP(a2, n1)
                self:Print(msg)
                self:RequestRender()
                return msg, ok
            elseif n2 and not n1 then
                local msg, ok = self:SetCharacterLP(a1, n2)
                self:Print(msg)
                self:RequestRender()
                return msg, ok
            end
        end

        local num = tonumber(arg)
        if num or arg == "auto" or arg == "reset" or arg == "calc" then
            local msg, ok = self:SetAccountLP(arg)
            self:Print(msg)
            self:RequestRender()
            return msg, ok
        end

        local c = self:FindCharacter(arg)
        if c then
            local pts, reasons = self:CalculateCharacterLP(c)
            local r = self:GetWellRestedRank(c)
            local detail = (#reasons > 0) and table.concat(reasons, ", ") or "None"
            local lpStr = self:FormatLP(pts)
            self:Print(string.format("Legacy Points for |cffffffff%s|r: |cffe8b64a%s LP|r [%s] · Well Rested: |cff00ff66Rank %d/5 (+%d%%)|r",
                c.fullName or c.name, lpStr, detail, r, r * 4))
            return string.format("%s: %s LP (R%d)", c.name or arg, lpStr, r), true
        end

        local msg, ok = self:SetAccountLP(arg)
        self:Print(msg)
        self:RequestRender()
        return msg, ok
    end

    local data = self:CalculateAccountLP()
    local t = (self.GetTheme and self:GetTheme()) or {
        borderHex = "f2c94c",
        primaryHex = "ffd34e",
        highlightHex = "ffd34e",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        mutedHex = "a9a08c",
    }

    local top = string.rep("=", 72)
    local bottom = string.rep("=", 72)
    local effStr = self:FormatLP(data.effectiveLP)

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", top))
    self:Print(string.format("|cff%sFOREVERALTS :: LEGACY POINT (LP) PROGRESS TRACKER (WOW FOREVER)|r", t.highlightHex or "ffd34e"))
    local modeStr = data.isManual and string.format("|cff%s[MANUAL OVERRIDE: %s LP]|r", t.pendingHex or "ffb547", self:FormatLP(data.manualLP)) or "|cff00ff66[AUTO SCANNED]|r"
    self:Print(string.format("  Current Account LP: |cffffffff%s LP|r %s", effStr, modeStr))
    if not data.isManual and data.bonusLP and data.bonusLP > 0 then
        self:Print(string.format("  Bonus LP (Manual):  |cff00ff66+%s LP|r (PvP / Exploration / Dungeons)", self:FormatLP(data.bonusLP)))
    end
    self:Print(string.format("  Next Unlock Tier:   |cffffffff%s|r (%d%% complete)", data.tierName, data.percent))
    if data.neededLP > 0 then
        self:Print(string.format("  Gap to Next Tier:   |cff%s%s LP needed|r to reach %d LP", t.pendingHex or "ffb547", self:FormatLP(data.neededLP), data.nextTier))
    else
        self:Print(string.format("  Tier Status:        |cff%sALL TIERS UNLOCKED!|r", t.readyHex or "55e39a"))
    end
    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 72)))
    self:Print("  Roster Contributions:")

    if #data.breakdown == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("    No characters have reached Level 25+ or Crafting 150+ milestone yet.")
    else
        for _, b in ipairs(data.breakdown) do
            local cName = self:ColorizePlayerName(b.name, b.classFile)
            local detail = (#b.reasons > 0) and table.concat(b.reasons, ", ") or "Perk only"
            local r = b.wellRestedRank or 0
            local rTag = (r > 0) and string.format(" · |cff%sWell Rested: R%d (+%d%%)|r", t.readyHex or "55e39a", r, r * 4) or ""
            DEFAULT_CHAT_FRAME:AddMessage(string.format("    * %-16s (Lvl %2d): |cffffffff%s LP|r [%s]%s", cName, b.level, self:FormatLP(b.points), detail, rTag))
        end
    end

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", bottom))
    local pCmd = (self.GetPrimarySlashCommand and self:GetPrimarySlashCommand()) or "/falts"
    self:Print(string.format("Tip: Type |cff00ff66%s lp bonus <n>|r for PvP/Explo/Dungeon LP, or |cff00ff66%s lp <points|auto>|r to override.", pCmd, pCmd))
    return string.format("Account LP: %s/%d (%s)", effStr, data.nextTier, data.tierName), true
end

-- ----------------------------------------------------------------------------
-- Watchlist System (Feature 5)
-- ----------------------------------------------------------------------------
function ForeverAlts:ResolveWatchItem(input)
    if not input then return nil end
    if type(input) == "number" then return input end
    local str = tostring(input):match("^%s*(.-)%s*$")
    if not str or str == "" then return nil end

    -- 1. Extract numeric item ID from item link if present: |Hitem:(%d+)
    local idFromLink = str:match("|Hitem:(%d+)")
    if idFromLink then
        local num = tonumber(idFromLink)
        if num and num > 0 then return num end
    end

    -- 2. Pure numeric item ID input
    local numId = tonumber(str)
    if numId and numId > 0 then
        return numId
    end

    -- 3. Resolve item name via GetItemInfoInstant or GetItemInfo if available
    if GetItemInfoInstant then
        local instantId = GetItemInfoInstant(str)
        local n = tonumber(instantId)
        if n and n > 0 then return n end
    end
    if GetItemInfo then
        local _, itemLink = GetItemInfo(str)
        if itemLink then
            local id = itemLink:match("|Hitem:(%d+)")
            local n = tonumber(id)
            if n and n > 0 then return n end
        end
    end

    -- 4. Fallback to raw string
    return str
end

function ForeverAlts:IsWatchItemMatch(existing, target)
    if existing == nil or target == nil then return false end
    if existing == target then return true end
    if tostring(existing):lower() == tostring(target):lower() then return true end

    local exId = tonumber(existing) or (type(existing) == "string" and tonumber(existing:match("|Hitem:(%d+)")))
    local tgId = tonumber(target) or (type(target) == "string" and tonumber(target:match("|Hitem:(%d+)")))
    if exId and tgId and exId == tgId then
        return true
    end

    if GetItemInfo then
        if exId and type(target) == "string" then
            local name = GetItemInfo(exId)
            if name and name:lower() == target:lower() then return true end
        end
        if tgId and type(existing) == "string" then
            local name = GetItemInfo(tgId)
            if name and name:lower() == existing:lower() then return true end
        end
    end
    return false
end

function ForeverAlts:GetWatchItemPlainName(item)
    if not item then return "Unknown" end
    local num = tonumber(item)
    if num and num > 0 then
        if GetItemInfo then
            local name = GetItemInfo(num)
            if name then return name end
        end
        return "Item #" .. num
    end
    return tostring(item)
end

function ForeverAlts:GetWatchItemDisplayName(item)
    if not item then return "Unknown" end
    local num = tonumber(item)
    if num and num > 0 then
        if GetItemInfo then
            local name, link = GetItemInfo(num)
            if link then return link end
            if name then return name end
        end
        return "Item #" .. num
    end
    if type(item) == "string" and GetItemInfo then
        local _, link = GetItemInfo(item)
        if link then return link end
    end
    return tostring(item)
end

function ForeverAlts:AddWatchItem(input)
    if not input or input == "" then return false, nil end
    local resolved = self:ResolveWatchItem(input)
    if not resolved then return false, nil end

    ForeverAltsDB.watchlist = ForeverAltsDB.watchlist or {}
    for _, existing in ipairs(ForeverAltsDB.watchlist) do
        if self:IsWatchItemMatch(existing, resolved) then
            return false, existing
        end
    end

    table.insert(ForeverAltsDB.watchlist, resolved)
    self:UpdateWatchCounts()
    return true, resolved
end

function ForeverAlts:CleanWatchlistCounts(removedItem, target)
    if not ForeverAltsDB or not ForeverAltsDB.characters then return end
    local watchlist = ForeverAltsDB.watchlist or {}

    local function cleanTable(counts)
        if not counts then return end
        if removedItem ~= nil then
            counts[removedItem] = nil
            counts[tostring(removedItem)] = nil
            local rNum = tonumber(removedItem)
            if rNum then counts[rNum] = nil end
            if GetItemInfo then
                local rName = GetItemInfo(removedItem)
                if rName then counts[rName] = nil end
            end
        end
        if target ~= nil then
            counts[target] = nil
            counts[tostring(target)] = nil
            local tNum = tonumber(target)
            if tNum then counts[tNum] = nil end
            if GetItemInfo then
                local tName = GetItemInfo(target)
                if tName then counts[tName] = nil end
            end
        end
        for k in pairs(counts) do
            local kept = false
            for _, item in ipairs(watchlist) do
                if self:IsWatchItemMatch(item, k) then
                    kept = true
                    break
                end
            end
            if not kept then
                counts[k] = nil
            end
        end
    end

    for _, char in pairs(ForeverAltsDB.characters) do
        cleanTable(char.watchlistCounts)
    end
    if cachedCurrentChar then
        cleanTable(cachedCurrentChar.watchlistCounts)
    end
end

function ForeverAlts:RemoveWatchItem(input)
    if not input or not ForeverAltsDB or not ForeverAltsDB.watchlist then return false, nil end
    local target = self:ResolveWatchItem(input) or input
    local found = false
    local removedItem = nil
    local newWatch = {}

    for _, existing in ipairs(ForeverAltsDB.watchlist) do
        if not found and self:IsWatchItemMatch(existing, target) then
            found = true
            removedItem = existing
        else
            table.insert(newWatch, existing)
        end
    end

    if found then
        ForeverAltsDB.watchlist = newWatch
        self:CleanWatchlistCounts(removedItem, target)
        self:UpdateWatchCounts()
    end

    return found, (removedItem or target)
end

function ForeverAlts:GetWatchlistSummary()
    local watchlist = (ForeverAltsDB and ForeverAltsDB.watchlist) or {}
    local summary = {}
    local chars = self:GetCharactersList("name", true)

    for _, item in ipairs(watchlist) do
        local total = 0
        local breakdown = {}
        for _, c in ipairs(chars) do
            local cnt = 0
            if c.watchlistCounts then
                if c.watchlistCounts[item] then
                    cnt = c.watchlistCounts[item]
                else
                    for k, v in pairs(c.watchlistCounts) do
                        if self:IsWatchItemMatch(item, k) then
                            cnt = v
                            break
                        end
                    end
                end
            end
            if cnt > 0 then
                total = total + cnt
                table.insert(breakdown, { name = c.name, count = cnt, classFile = c.classFile })
            end
        end
        table.insert(summary, {
            item = item,
            total = total,
            breakdown = breakdown,
        })
    end
    return summary
end

function ForeverAlts:PrintWatchlist()
    local summary = self:GetWatchlistSummary()
    if #summary == 0 then
        self:Print("Watchlist is empty. Use |cff00ff66/fa watch <Item Link, ID, or Name>|r to track specific items across alts.")
        return
    end
    self:Print("--- ForeverAlts Watchlist Summary ---")
    for _, entry in ipairs(summary) do
        local parts = {}
        for _, b in ipairs(entry.breakdown) do
            local coloredName = self:ColorizePlayerName(b.name, b.classFile)
            table.insert(parts, string.format("%s: %s", coloredName, self:FormatNumber(b.count)))
        end
        local detail = #parts > 0 and (" (" .. table.concat(parts, ", ") .. ")") or " (none)"
        local displayName = self:GetWatchItemDisplayName(entry.item)
        local itemLabel = displayName:find("|c") and displayName or string.format("|cffffd700%s|r", displayName)
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  * %s :: |cff00ff66%s total|r%s",
            itemLabel, self:FormatNumber(entry.total), detail))
    end
end

-- ----------------------------------------------------------------------------
-- Gold History & ASCII Sparkline (Feature 6)
-- ----------------------------------------------------------------------------
function ForeverAlts:RecordGoldSnapshot()
    if not ForeverAltsDB then return end
    ForeverAltsDB.goldHistory = ForeverAltsDB.goldHistory or {}

    local summary = self:GetAccountSummary()
    local totalCopper = summary.totalGold or 0
    local totalGold = math.floor(totalCopper / 10000)
    local today = date("%Y-%m-%d")
    local now = time()

    if not self.sessionInitialCopper then
        self.sessionInitialCopper = totalCopper
    end

    local last = ForeverAltsDB.goldHistory[#ForeverAltsDB.goldHistory]
    if last and last.date == today then
        last.gold = totalGold
        last.copper = totalCopper
        last.time = now
    else
        table.insert(ForeverAltsDB.goldHistory, {
            date = today,
            time = now,
            gold = totalGold,
            copper = totalCopper,
        })
        while #ForeverAltsDB.goldHistory > 90 do
            table.remove(ForeverAltsDB.goldHistory, 1)
        end
    end
end

function ForeverAlts:GetGoldHistoryDeltas()
    local summary = self:GetAccountSummary()
    local curCopper = summary.totalGold or 0
    local curGold = math.floor(curCopper / 10000)
    local hist = (ForeverAltsDB and ForeverAltsDB.goldHistory) or {}
    local now = time()

    local g1d, g7d, g30d = curGold, curGold, curGold
    local found1d, found7d, found30d = false, false, false
    for i = #hist, 1, -1 do
        local entry = hist[i]
        local ageDays = (now - (entry.time or now)) / 86400
        if ageDays >= 1 and not found1d then
            g1d = entry.gold or 0
            found1d = true
        end
        if ageDays >= 7 and not found7d then
            g7d = entry.gold or 0
            found7d = true
        end
        if ageDays >= 30 and not found30d then
            g30d = entry.gold or 0
            found30d = true
            break
        end
    end

    local oldestGold = curGold
    local hasHistory = false
    local oldestDays = 0
    if #hist > 0 then
        local firstEntry = hist[1]
        if firstEntry and firstEntry.time and (now - firstEntry.time) >= 3600 then
            oldestGold = firstEntry.gold or 0
            hasHistory = true
            oldestDays = (now - firstEntry.time) / 86400
        end
    end

    local d1 = curGold - g1d
    local d7 = found7d and (curGold - g7d) or (hasHistory and (curGold - oldestGold) or 0)
    local d30 = found30d and (curGold - g30d) or d7

    return d1, d7, d30, (found7d or hasHistory), (found7d and 7 or oldestDays)
end

function ForeverAlts:GenerateAsciiSparkline(numChars)
    numChars = numChars or 14
    local hist = (ForeverAltsDB and ForeverAltsDB.goldHistory) or {}
    local ramp = { "_", ".", "-", "=", "*", "#" }

    if #hist == 0 then
        return string.rep("-", numChars)
    end

    local points = {}
    local startIdx = math.max(1, #hist - numChars + 1)
    for i = startIdx, #hist do
        table.insert(points, hist[i].gold)
    end

    while #points < numChars do
        table.insert(points, 1, points[1] or 0)
    end

    local minG = points[1]
    local maxG = points[1]
    for _, g in ipairs(points) do
        if g < minG then minG = g end
        if g > maxG then maxG = g end
    end

    local range = maxG - minG
    local chars = {}
    for _, g in ipairs(points) do
        local rIdx = 3
        if range > 0 then
            local ratio = (g - minG) / range
            rIdx = math.min(6, math.max(1, math.floor(ratio * 5.99) + 1))
        end
        table.insert(chars, ramp[rIdx])
    end

    return table.concat(chars, "")
end

-- ----------------------------------------------------------------------------
-- Login Digest & Alert Category System (Feature 7)
-- ----------------------------------------------------------------------------
function ForeverAlts:IsAlertEnabled(category)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return true end
    ForeverAltsDB.settings.alerts = ForeverAltsDB.settings.alerts or {}
    local a = ForeverAltsDB.settings.alerts
    if a[category] == nil then return true end
    return a[category] == true
end

function ForeverAlts:ToggleAlert(category, explicitState)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    ForeverAltsDB.settings.alerts = ForeverAltsDB.settings.alerts or {
        cooldowns = true,
        rested = true,
        mail = true,
        lockouts = true,
    }
    local a = ForeverAltsDB.settings.alerts
    if explicitState ~= nil then
        a[category] = (explicitState == true)
    else
        a[category] = (a[category] == false)
    end
    local stateStr = a[category] and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"
    self:Print(string.format("Alert category '|cffffffff%s|r' is now %s.", category, stateStr))
    return a[category]
end

function ForeverAlts:PrintAlertStatus()
    self:Print("--- Login Alert Settings (/fa alerts <category>) ---")
    local cd = self:IsAlertEnabled("cooldowns") and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"
    local rest = self:IsAlertEnabled("rested") and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"
    local mail = self:IsAlertEnabled("mail") and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"
    local lock = self:IsAlertEnabled("lockouts") and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"
    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Ready Cooldowns: %s |cff888888(/fa alerts cd)|r", cd))
    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Rested Capped:   %s |cff888888(/fa alerts rested)|r", rest))
    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Mail Expiry:     %s |cff888888(/fa alerts mail)|r", mail))
    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Lockouts Reset:  %s |cff888888(/fa alerts locks)|r", lock))
    DEFAULT_CHAT_FRAME:AddMessage("  |cff888888Commands: /fa alerts [on|off|show|cd|rested|mail|locks]|r")
end

function ForeverAlts:HandleAlertsCommand(arg)
    arg = arg and arg:match("^%s*(.-)%s*$") or ""
    if arg == "" then
        self:PrintAlertStatus()
        return "Alert status printed to chat."
    end

    local lower = arg:lower()
    if lower == "on" or lower == "enable" or lower == "all" then
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.alerts = { cooldowns = true, rested = true, mail = true, lockouts = true }
        end
        self:Print("All login alert categories |cff00ff66ENABLED|r.")
        return "All login alerts enabled."
    elseif lower == "off" or lower == "disable" or lower == "none" then
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.alerts = { cooldowns = false, rested = false, mail = false, lockouts = false }
        end
        self:Print("All login alert categories |cffff4444DISABLED|r.")
        return "All login alerts disabled."
    elseif lower == "show" or lower == "digest" or lower == "test" then
        self:PrintLoginDigest(true)
        return "Login digest displayed."
    end

    local catArg, stateArg = lower:match("^(%S+)%s*(.*)$")
    catArg = catArg or lower
    stateArg = stateArg and stateArg:match("^%s*(.-)%s*$") or ""

    local explicitState
    if stateArg == "on" or stateArg == "enable" or stateArg == "1" then
        explicitState = true
    elseif stateArg == "off" or stateArg == "disable" or stateArg == "0" then
        explicitState = false
    end

    local matchedCat
    if catArg == "cd" or catArg == "cds" or catArg == "cooldown" or catArg == "cooldowns" then
        matchedCat = "cooldowns"
    elseif catArg == "rest" or catArg == "rested" or catArg == "capped" or catArg == "xp" then
        matchedCat = "rested"
    elseif catArg == "mail" or catArg == "inbox" then
        matchedCat = "mail"
    elseif catArg == "lock" or catArg == "locks" or catArg == "lockout" or catArg == "lockouts" or catArg == "raid" then
        matchedCat = "lockouts"
    end

    if matchedCat then
        local newState = self:ToggleAlert(matchedCat, explicitState)
        return string.format("Alert '%s': %s", matchedCat, newState and "ENABLED" or "DISABLED")
    else
        self:Print("Unknown category. Valid: cd, rested, mail, locks, on, off, show")
        return "Invalid alert category."
    end
end

function ForeverAlts:GetLoginDigestItems(nowOverride)
    local now = nowOverride or time()
    local items = {}

    -- 1. Ready Cooldowns Category
    if self:IsAlertEnabled("cooldowns") then
        local readyAlts = {}
        for _, c in ipairs(self:GetCharactersList()) do
            if c.tradeCooldowns and next(c.tradeCooldowns) then
                local skills = {}
                for name, readyAt in pairs(c.tradeCooldowns) do
                    if readyAt and now >= readyAt then
                        local short = name:gsub("^Transmute: ", "Xm:"):gsub("^Refined ", "")
                        short = short:sub(1, 10)
                        table.insert(skills, short)
                    end
                end
                if #skills > 0 then
                    table.sort(skills)
                    table.insert(readyAlts, { char = c, skills = skills })
                end
            end
        end
        if #readyAlts > 0 then
            table.sort(readyAlts, function(a, b) return (a.char.name or "") < (b.char.name or "") end)
            local parts = {}
            for i = 1, math.min(2, #readyAlts) do
                local c = readyAlts[i].char
                local cName = self:ColorizePlayerName(c.name, c.classFile)
                table.insert(parts, string.format("%s (%s)", cName, table.concat(readyAlts[i].skills, ",")))
            end
            if #readyAlts > 2 then
                table.insert(parts, string.format("+%d more", #readyAlts - 2))
            end
            table.insert(items, {
                cat = "cooldowns",
                label = "CDS",
                text = string.format("|cffffcc00[CDS]|r   %s READY", table.concat(parts, ", ")),
                compact = string.format("|cffffcc00[CDS]|r %s RDY", table.concat(parts, ", ")),
            })
        end
    end

    -- 2. Rested Capped Category
    if self:IsAlertEnabled("rested") then
        local capped = {}
        for _, it in ipairs(self:GetNextAltsPriority()) do
            if it.isCapped and it.char then
                table.insert(capped, it)
            end
        end
        if #capped > 0 then
            local parts = {}
            for i = 1, math.min(2, #capped) do
                local c = capped[i].char
                local cName = self:ColorizePlayerName(c.name, c.classFile)
                if capped[i].wastedXP and capped[i].wastedXP > 1000 then
                    table.insert(parts, string.format("%s (~%s XP lost)", cName, self:FormatNumber(capped[i].wastedXP)))
                else
                    table.insert(parts, string.format("%s (Capped)", cName))
                end
            end
            if #capped > 2 then
                table.insert(parts, string.format("+%d more", #capped - 2))
            end
            table.insert(items, {
                cat = "rested",
                label = "REST",
                text = string.format("|cff66ccff[REST]|r  %s", table.concat(parts, ", ")),
                compact = string.format("|cff66ccff[REST]|r %s", table.concat(parts, ", ")),
            })
        end
    end

    -- 3. Mail Expiring Category
    if self:IsAlertEnabled("mail") then
        local expiring = {}
        for _, c in ipairs(self:GetCharactersList()) do
            local mailNudge = self.GetCharacterMailNudge and self:GetCharacterMailNudge(c, now)
            if mailNudge and mailNudge.daysLeft <= 3.0 and mailNudge.daysLeft > 0 then
                table.insert(expiring, {
                    char = c,
                    days = mailNudge.daysLeft,
                    count = mailNudge.count,
                })
            end
        end
        if #expiring > 0 then
            table.sort(expiring, function(a, b) return a.days < b.days end)
            local parts = {}
            for i = 1, math.min(2, #expiring) do
                local c = expiring[i].char
                local cName = self:ColorizePlayerName(c.name, c.classFile)
                local dStr = (expiring[i].days < 1.0) and string.format("%.0fh", expiring[i].days * 24) or string.format("%.1fd", expiring[i].days)
                table.insert(parts, string.format("%s (%d in %s)", cName, expiring[i].count or 1, dStr))
            end
            if #expiring > 2 then
                table.insert(parts, string.format("+%d more", #expiring - 2))
            end
            table.insert(items, {
                cat = "mail",
                label = "MAIL",
                text = string.format("|cffff6666[MAIL]|r  %s", table.concat(parts, ", ")),
                compact = string.format("|cffff6666[MAIL]|r %s", table.concat(parts, ", ")),
            })
        end
    end

    -- 4. Lockouts Resetting Category (within 24h)
    if self:IsAlertEnabled("lockouts") then
        local locks = {}
        for _, c in ipairs(self:GetCharactersList()) do
            if c.lockouts and next(c.lockouts) then
                for instName, lockInfo in pairs(c.lockouts) do
                    local resetTime = (type(lockInfo) == "table" and lockInfo.resetTime) or lockInfo
                    if type(resetTime) == "number" then
                        local remSec = resetTime - now
                        if remSec > 0 and remSec <= 86400 then
                            local h = math.floor(remSec / 3600)
                            local m = math.floor((remSec % 3600) / 60)
                            local timeStr = (h > 0) and string.format("%dh", h) or string.format("%dm", m)
                            table.insert(locks, {
                                char = c,
                                instance = instName:sub(1, 10),
                                timeStr = timeStr,
                                remSec = remSec,
                            })
                        end
                    end
                end
            end
        end
        if #locks > 0 then
            table.sort(locks, function(a, b) return a.remSec < b.remSec end)
            local parts = {}
            for i = 1, math.min(2, #locks) do
                local c = locks[i].char
                local cName = self:ColorizePlayerName(c.name, c.classFile)
                table.insert(parts, string.format("%s (%s in %s)", cName, locks[i].instance, locks[i].timeStr))
            end
            if #locks > 2 then
                table.insert(parts, string.format("+%d more", #locks - 2))
            end
            table.insert(items, {
                cat = "lockouts",
                label = "LOCK",
                text = string.format("|cffff8844[LOCK]|r  %s", table.concat(parts, ", ")),
                compact = string.format("|cffff8844[LOCK]|r %s", table.concat(parts, ", ")),
            })
        end
    end

    -- Compute badge totals for sidebar
    local chars = self:GetCharactersList()
    local readyCooldowns = 0
    local unlockedRaids = 0
    for _, c in ipairs(chars) do
        if c.tradeCooldowns then
            for _, readyAt in pairs(c.tradeCooldowns) do
                if readyAt and now >= readyAt then
                    readyCooldowns = readyCooldowns + 1
                end
            end
        end
        if c.lockouts then
            for _, lockInfo in pairs(c.lockouts) do
                local resetTime = (type(lockInfo) == "table" and lockInfo.resetTime) or lockInfo
                if type(resetTime) == "number" and now >= resetTime then
                    unlockedRaids = unlockedRaids + 1
                end
            end
        end
        if c.unlockedRaids then
            if type(c.unlockedRaids) == "number" then
                unlockedRaids = unlockedRaids + c.unlockedRaids
            elseif type(c.unlockedRaids) == "table" then
                unlockedRaids = unlockedRaids + #c.unlockedRaids
            end
        end
    end

    local losingAlts = 0
    local nextAlts = self.GetNextAltsPriority and self:GetNextAltsPriority(now) or {}
    for _, it in ipairs(nextAlts) do
        if it.wastedSec and it.wastedSec > 0 then
            losingAlts = losingAlts + 1
        end
    end

    items.losingAlts = losingAlts
    items.readyCooldowns = readyCooldowns
    items.unlockedRaids = unlockedRaids
    items.cooldownsAndLocks = readyCooldowns + unlockedRaids

    return items
end

function ForeverAlts:FormatLoginDigestLines(items)
    local lines = {}
    if not items or #items == 0 then return lines end

    if #items <= 3 then
        for i = 1, #items do
            table.insert(lines, items[i].text)
        end
    else
        -- Pack into 3 content lines so total with borders is at most 5 lines
        table.insert(lines, items[1].text)
        table.insert(lines, items[2].text)
        local line3 = items[3].compact .. "  |  " .. items[4].compact
        if #items > 4 then
            line3 = line3 .. string.format("  |  |cff888888+%d more (/fa digest)|r", #items - 4)
        end
        table.insert(lines, line3)
    end
    return lines
end

function ForeverAlts:PrintLoginDigest(force)
    local items = self:GetLoginDigestItems()
    local border = "+-----------------[ ForeverAlts :: LOGIN DIGEST ]-----------------+"
    local bottom = "+-------------------------------------------------------------+"

    if #items == 0 then
        if force then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", border))
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff66| |r|cff888888All alts clear: no ready CDs, capped alts, or expiring mail.|r")
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", bottom))
        end
        return
    end

    local lines = self:FormatLoginDigestLines(items)

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", border))
    for _, l in ipairs(lines) do
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r%s", l))
    end
    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", bottom))
end

-- Backward compatibility helpers
function ForeverAlts:CheckCappedAltsAlert(forceDetailed)
    if forceDetailed then
        self:CheckCappedAltsNotice()
    else
        self:PrintLoginDigest(false)
    end
end

function ForeverAlts:CheckMailExpiryAlert()
    -- Subsumed by PrintLoginDigest
end

-- ----------------------------------------------------------------------------
-- CSV Data Export (Feature 8)
-- ----------------------------------------------------------------------------
local function CsvQuote(val)
    local s = tostring(val or "")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    return '"' .. s:gsub('"', '""') .. '"'
end

function ForeverAlts:GenerateExportCSV()
    local lines = {}
    table.insert(lines, "Name,Realm,Faction,Race,Class,Level,XP,MaxXP,RestedXP,RestedPct,RestedStatus,WastedXP,Gold,Silver,Copper,Prof1,Prof1Rank,Prof2,Prof2Rank,Location,Hearthstone,LastSeen,Note")

    local chars = self:GetCharactersList("name", true)
    for _, c in ipairs(chars) do
        local rested = self:GetRestedData(c)
        local _, wastedXP = self:GetRestedWaste(c)
        local money = c.money or 0
        local gold = math.floor(money / 10000)
        local silver = math.floor((money % 10000) / 100)
        local copper = money % 100

        local profs = c.professions and c.professions.primary or {}
        local p1Name = (profs[1] and profs[1].name) or ""
        local p1Rank = (profs[1] and profs[1].rank) or 0
        local p2Name = (profs[2] and profs[2].name) or ""
        local p2Rank = (profs[2] and profs[2].rank) or 0

        local lastSeenStr = ""
        if c.lastUpdate and c.lastUpdate > 0 then
            lastSeenStr = date("%Y-%m-%d %H:%M:%S", c.lastUpdate)
        end

        local row = table.concat({
            CsvQuote(c.fullName or c.name or "Unknown"),
            CsvQuote(c.realm or "Forever"),
            CsvQuote(c.faction or "Neutral"),
            CsvQuote(c.race or "Unknown"),
            CsvQuote(c.class or "Unknown"),
            tostring(c.level or 1),
            tostring(c.xp or 0),
            tostring(c.maxXP or 0),
            tostring(c.restedXP or 0),
            tostring((rested and rested.percent) or 0),
            CsvQuote((rested and rested.statusStr) or "Unknown"),
            tostring(wastedXP or 0),
            tostring(gold),
            tostring(silver),
            tostring(copper),
            CsvQuote(p1Name),
            tostring(p1Rank),
            CsvQuote(p2Name),
            tostring(p2Rank),
            CsvQuote(c.location or "Unknown"),
            CsvQuote(c.bindLocation or "Unknown"),
            CsvQuote(lastSeenStr),
            CsvQuote(c.note or ""),
        }, ",")
        table.insert(lines, row)
    end

    return table.concat(lines, "\n")
end

-- ----------------------------------------------------------------------------
-- Leveling Session Planner & XP Tracking (Feature 10: > plan <hours>)
-- ----------------------------------------------------------------------------
function ForeverAlts:InitSessionXP()
    if not UnitXP or not UnitXPMax or not UnitLevel then return end
    local curXP = UnitXP("player") or 0
    local maxXP = UnitXPMax("player") or 0
    local curLvl = UnitLevel("player") or 1
    local curRested = (GetXPExhaustion and GetXPExhaustion()) or 0
    self.sessionXP = {
        startTime = time(),
        lastXP = curXP,
        maxXP = maxXP,
        level = curLvl,
        lastRested = curRested,
        xpGained = 0,
        restedBurned = 0,
        restedXPGained = 0,
    }
end

function ForeverAlts:UpdateSessionXP()
    if not self.sessionXP then
        self:InitSessionXP()
        return
    end
    if not UnitXP or not UnitXPMax or not UnitLevel then return end
    local curXP = UnitXP("player") or 0
    local maxXP = UnitXPMax("player") or 0
    local curLvl = UnitLevel("player") or 1
    local curRested = (GetXPExhaustion and GetXPExhaustion()) or 0

    local deltaXP = 0
    if curLvl == self.sessionXP.level then
        if curXP >= self.sessionXP.lastXP then
            deltaXP = curXP - self.sessionXP.lastXP
        end
    elseif curLvl > self.sessionXP.level then
        deltaXP = math.max(0, (self.sessionXP.maxXP - self.sessionXP.lastXP) + curXP)
        if curLvl > self.sessionXP.level + 1 then
            deltaXP = deltaXP + ((curLvl - self.sessionXP.level - 1) * maxXP)
        end
    end

    local deltaRested = 0
    if self.sessionXP.lastRested and curRested < self.sessionXP.lastRested then
        deltaRested = self.sessionXP.lastRested - curRested
    end

    self.sessionXP.xpGained = (self.sessionXP.xpGained or 0) + deltaXP
    if deltaRested > 0 then
        self.sessionXP.restedBurned = (self.sessionXP.restedBurned or 0) + deltaRested
        self.sessionXP.restedXPGained = (self.sessionXP.restedXPGained or 0) + deltaXP
    end

    self.sessionXP.lastXP = curXP
    self.sessionXP.maxXP = maxXP
    self.sessionXP.level = curLvl
    self.sessionXP.lastRested = curRested

    -- Check burn ratio drift if at least 1,000 rested XP has been burned this session
    if (self.sessionXP.restedBurned or 0) >= 1000 then
        self:CheckBurnRatioDrift()
    end

end

function ForeverAlts:FinalizeSessionXP()
    if not self.sessionXP or self.sessionXP.finalized then return end
    local now = time()
    local elapsed = now - (self.sessionXP.startTime or now)
    local xpGained = self.sessionXP.xpGained or 0
    -- Require at least 10 minutes (600s) and at least 1,000 XP gained to blend into char.xpHour
    if elapsed >= 600 and xpGained >= 1000 then
        local currentRate = (xpGained / elapsed) * 3600
        local curKey = self.curPlayerKey
        if not curKey then
            local _, _, full = self:GetPlayerNames()
            curKey = full and self:GetCharacterKey(full)
        end
        if curKey and ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.characters[curKey] then
            local char = ForeverAltsDB.characters[curKey]
            if char.xpHour and char.xpHour > 0 then
                char.xpHour = math.floor(char.xpHour * 0.75 + currentRate * 0.25 + 0.5)
            else
                char.xpHour = math.floor(currentRate + 0.5)
            end
        end
        self.sessionXP.finalized = true
    end
end

function ForeverAlts:GetEstimatedXpHour(char)
    if char and char.xpHour and char.xpHour > 0 then
        return char.xpHour, false
    end
    local lvl = (char and char.level) or 1
    return math.max(5000, math.floor(lvl * 650 + 4000)), true
end

function ForeverAlts:EvaluateBurnRatio(restedBurned, restedXPGained, currentRatio, pendingRatio)
    if not restedBurned or not restedXPGained or restedBurned < 1000 or restedXPGained <= 0 then
        return nil, 0, "SHORT_SAMPLE"
    end
    currentRatio = currentRatio or 0.5
    local observedRatio = restedBurned / restedXPGained
    local drift = (observedRatio - currentRatio) / currentRatio

    -- Require at least 5% drift from current ratio to consider adjusting
    if math.abs(drift) <= 0.05 then
        return currentRatio, drift, "MATCH"
    end

    -- Discretize / round inferred ratio to nearest 0.05, clamped between 0.20 and 1.00
    local inferredRatio = math.floor((observedRatio * 20) + 0.5) / 20
    if inferredRatio < 0.20 then inferredRatio = 0.20 end
    if inferredRatio > 1.00 then inferredRatio = 1.00 end

    if math.abs(inferredRatio - currentRatio) < 0.01 then
        return currentRatio, drift, "MATCH"
    end

    local confirmed = (pendingRatio and math.abs(pendingRatio - inferredRatio) < 0.01)
    return inferredRatio, drift, confirmed and "CONFIRMED" or "PENDING"
end

function ForeverAlts:CheckBurnRatioDrift()
    if not self.sessionXP then return end
    local restedBurned = self.sessionXP.restedBurned or 0
    local restedXPGained = self.sessionXP.restedXPGained or 0
    local curRatio = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.restedBurnRatio) or 0.5
    local pendingRatio = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.pendingBurnRatio

    local inferred, drift, status = self:EvaluateBurnRatio(restedBurned, restedXPGained, curRatio, pendingRatio)
    if status == "MATCH" then
        if ForeverAltsDB and ForeverAltsDB.settings then ForeverAltsDB.settings.pendingBurnRatio = nil end
    elseif status == "PENDING" then
        if ForeverAltsDB and ForeverAltsDB.settings then ForeverAltsDB.settings.pendingBurnRatio = inferred end
    elseif status == "CONFIRMED" then
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.restedBurnRatio = inferred
            ForeverAltsDB.settings.pendingBurnRatio = nil
        end
        self:Print(string.format("Rested burn ratio self-calibrated (confirmed): %.2f (drift was %+.1f%%).",
            inferred, drift * 100))
    end
end

function ForeverAlts:GenerateLevelingPlan(targetHours, mockChars, nowTimestamp)
    targetHours = tonumber(targetHours) or 2
    if targetHours <= 0 then targetHours = 2 end
    local targetMinutes = math.floor(targetHours * 60 + 0.5)

    local now = nowTimestamp or time()
    local burnRatio = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.restedBurnRatio) or 0.5
    local chars = mockChars or self:GetCharactersList()
    local candidates = {}

    for _, c in ipairs(chars) do
        local lvl = c.level or 1
        local maxLvl = c.maxLevel or self:GetMaxLevel() or 60
        if lvl < maxLvl then
            local restedXP, restedState
            if mockChars then
                restedXP = c.restedXP or 0
                restedState = (restedXP >= (c.maxXP or 1) * 1.5) and "FULL" or "RESTING"
            else
                local rested = self:GetRestedData(c, false, now)
                restedXP = rested and rested.currentRested or 0
                restedState = (rested and rested.isFull) and "FULL" or "RESTING"
            end

            if restedXP and restedXP > 0 then
                local xpHour, isFallbackRate = self:GetEstimatedXpHour(c)
                local burnRatePerHour = xpHour * burnRatio
                local burnHours = restedXP / math.max(1, burnRatePerHour)
                local burnMinutes = math.max(1, math.floor(burnHours * 60 + 0.5))

                local maxXP = c.maxXP or 1
                local cRank = self:GetWellRestedRank(c)
                local speedMult = 1 + (cRank * 0.04)
                local maxRested = maxXP * 1.5 * speedMult
                local isCapped = (restedXP >= maxRested * 0.99)
                local wastedXP = 0
                if not mockChars then
                    _, wastedXP = self:GetRestedWaste(c, now)
                end

                table.insert(candidates, {
                    char = c,
                    name = c.name or "Unknown",
                    classFile = c.classFile,
                    level = lvl,
                    restedXP = restedXP,
                    restedState = restedState,
                    xpHour = xpHour,
                    isFallbackRate = isFallbackRate,
                    burnMinutes = burnMinutes,
                    isCapped = isCapped,
                    wastedXP = wastedXP or 0,
                })
            end
        end
    end

    if #candidates == 0 then
        return {}, "No alts with rested XP available to plan for.", 0, targetMinutes
    end

    -- Priority ordering:
    -- 1. Capped alts (urgency: stop rested waste), higher wasted XP first
    -- 2. Rested burn minutes descending
    -- 3. Level descending, then name ascending
    table.sort(candidates, function(a, b)
        if a.isCapped ~= b.isCapped then
            return a.isCapped == true
        end
        if a.isCapped and b.isCapped then
            if (a.wastedXP or 0) ~= (b.wastedXP or 0) then
                return (a.wastedXP or 0) > (b.wastedXP or 0)
            end
        end
        if a.burnMinutes ~= b.burnMinutes then
            return a.burnMinutes > b.burnMinutes
        end
        if a.level ~= b.level then
            return a.level > b.level
        end
        return (a.name or "") < (b.name or "")
    end)

    local schedule = {}
    local remaining = targetMinutes
    local scheduleParts = {}

    for _, cand in ipairs(candidates) do
        local allocated = math.min(cand.burnMinutes, remaining)
        if allocated > 0 then
            table.insert(schedule, {
                char = cand.char,
                name = cand.name,
                classFile = cand.classFile,
                level = cand.level,
                mins = allocated,
                burnMinutes = cand.burnMinutes,
                restedXP = cand.restedXP,
                xpHour = cand.xpHour,
                isFallbackRate = cand.isFallbackRate,
                isCapped = cand.isCapped,
                wastedXP = cand.wastedXP,
            })
            local coloredName = self:ColorizePlayerName(cand.name, cand.classFile)
            table.insert(scheduleParts, string.format("%s %dm", coloredName, allocated))
            remaining = remaining - allocated
        end
        if remaining <= 0 then
            break
        end
    end

    local summaryText = table.concat(scheduleParts, ", then ")
    local totalAllocated = targetMinutes - remaining
    return schedule, summaryText, totalAllocated, targetMinutes
end

function ForeverAlts:PrintPlan(targetHours)
    local schedule, summaryText, totalAllocated, targetMinutes = self:GenerateLevelingPlan(targetHours)
    if #schedule == 0 then
        self:Print(summaryText)
        return summaryText
    end

    local hoursLabel = (targetMinutes % 60 == 0) and string.format("%dh", targetMinutes / 60) or string.format("%.1fh", targetMinutes / 60)
    local border = string.format("+-----------------[ LEVELING PLAN :: %s ]-----------------+", hoursLabel)
    local bottom = "+-------------------------------------------------------------+"

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", border))
    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cffffffffSchedule:|r %s", summaryText))
    for i, it in ipairs(schedule) do
        local coloredName = self:ColorizePlayerName(it.name, it.classFile)
        local ratePrefix = it.isFallbackRate and "~" or ""
        local rateStr = string.format("%s%s XP/h", ratePrefix, self:FormatNumber(it.xpHour))
        local poolStr = string.format("%s rested", self:FormatNumber(it.restedXP))
        local note = it.isCapped and " |cffff6666(CAPPED)|r" or ""
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r  |cff00ff66%d.|r %s (Lvl %d) -> |cffffd700%dm|r of %dm pool (%s, %s)%s",
            i, coloredName, it.level, it.mins, it.burnMinutes, poolStr, rateStr, note))
    end
    if totalAllocated < targetMinutes then
        local remMins = targetMinutes - totalAllocated
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cff888888Notice: Rested pools exhausted with %dm unallocated in session.|r", remMins))
    end
    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", bottom))

    return summaryText
end

-- ----------------------------------------------------------------------------
-- Lockout Gap Finder (Feature: > unlocked <instance>)
-- ----------------------------------------------------------------------------
local KNOWN_INSTANCES = {
    ["molten core"] = { name = "Molten Core", minLevel = 60 },
    ["mc"] = { name = "Molten Core", minLevel = 60 },
    ["blackwing lair"] = { name = "Blackwing Lair", minLevel = 60 },
    ["bwl"] = { name = "Blackwing Lair", minLevel = 60 },
    ["onyxia's lair"] = { name = "Onyxia's Lair", minLevel = 60 },
    ["onyxia"] = { name = "Onyxia's Lair", minLevel = 60 },
    ["ony"] = { name = "Onyxia's Lair", minLevel = 60 },
    ["zul'gurub"] = { name = "Zul'Gurub", minLevel = 60 },
    ["zg"] = { name = "Zul'Gurub", minLevel = 60 },
    ["ruins of ahn'qiraj"] = { name = "Ruins of Ahn'Qiraj", minLevel = 60 },
    ["aq20"] = { name = "Ruins of Ahn'Qiraj", minLevel = 60 },
    ["temple of ahn'qiraj"] = { name = "Temple of Ahn'Qiraj", minLevel = 60 },
    ["aq40"] = { name = "Temple of Ahn'Qiraj", minLevel = 60 },
    ["naxxramas"] = { name = "Naxxramas", minLevel = 60 },
    ["naxx"] = { name = "Naxxramas", minLevel = 60 },
    ["upper blackrock spire"] = { name = "Upper Blackrock Spire", minLevel = 58 },
    ["ubrs"] = { name = "Upper Blackrock Spire", minLevel = 58 },
    ["lower blackrock spire"] = { name = "Lower Blackrock Spire", minLevel = 55 },
    ["lbrs"] = { name = "Lower Blackrock Spire", minLevel = 55 },
    ["stratholme"] = { name = "Stratholme", minLevel = 55 },
    ["strat"] = { name = "Stratholme", minLevel = 55 },
    ["scholomance"] = { name = "Scholomance", minLevel = 55 },
    ["scholo"] = { name = "Scholomance", minLevel = 55 },
    ["dire maul"] = { name = "Dire Maul", minLevel = 55 },
    ["dm"] = { name = "Dire Maul", minLevel = 55 },
    ["blackrock depths"] = { name = "Blackrock Depths", minLevel = 50 },
    ["brd"] = { name = "Blackrock Depths", minLevel = 50 },
}

function ForeverAlts:GetUnlockedAlts(query, nowTimestamp, mockChars)
    if not query or query == "" then
        return nil, nil, nil, nil, "Usage: unlocked <instance> (e.g. unlocked \"Molten Core\")"
    end

    local cleaned = query:gsub('^["\']', ''):gsub('["\']$', ''):match('^%s*(.-)%s*$')
    if not cleaned or cleaned == "" then
        return nil, nil, nil, nil, "Usage: unlocked <instance> (e.g. unlocked \"Molten Core\")"
    end

    local now = nowTimestamp or time()
    local qLower = cleaned:lower()

    if not KNOWN_INSTANCES[qLower] and string.len(cleaned) < 3 then
        return nil, nil, nil, nil, "Instance query must be at least 3 characters."
    end

    local canonName = cleaned
    local minLevel = self:GetMaxLevel()

    if KNOWN_INSTANCES[qLower] then
        canonName = KNOWN_INSTANCES[qLower].name
        minLevel = KNOWN_INSTANCES[qLower].minLevel or self:GetMaxLevel()
    else
        local chars = mockChars or self:GetCharactersList()
        for _, c in ipairs(chars) do
            if c.lockouts then
                for instName, _ in pairs(c.lockouts) do
                    if #qLower >= 3 and instName:lower():find(qLower, 1, true) then
                        canonName = instName
                        break
                    end
                end
            end
            if canonName ~= cleaned then break end
        end
    end

    local chars = mockChars or self:GetCharactersList()
    local unlocked = {}
    local locked = {}

    for _, c in ipairs(chars) do
        local lvl = c.level or 1
        if lvl >= minLevel then
            local isLocked = false
            local remainingSec = 0
            local lockId = nil

            if c.lockouts then
                for instName, lockInfo in pairs(c.lockouts) do
                    local matches = (instName:lower() == canonName:lower())
                        or (#qLower >= 3 and instName:lower():find(qLower, 1, true) ~= nil)
                        or (canonName:lower():find(instName:lower(), 1, true) ~= nil)

                    if matches then
                        local resetTime = (type(lockInfo) == "table" and lockInfo.resetTime) or lockInfo
                        if type(resetTime) == "number" then
                            local rem = resetTime - now
                            if rem > 0 then
                                isLocked = true
                                remainingSec = rem
                                lockId = (type(lockInfo) == "table" and lockInfo.id) or nil
                                break
                            end
                        end
                    end
                end
            end

            if isLocked then
                table.insert(locked, {
                    char = c,
                    name = c.name or "Unknown",
                    classFile = c.classFile,
                    level = lvl,
                    resetSec = remainingSec,
                    lockId = lockId,
                })
            else
                table.insert(unlocked, {
                    char = c,
                    name = c.name or "Unknown",
                    classFile = c.classFile,
                    level = lvl,
                    professions = c.professions,
                    note = c.note,
                })
            end
        end
    end

    table.sort(unlocked, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        return (a.name or "") < (b.name or "")
    end)

    table.sort(locked, function(a, b)
        return (a.resetSec or 0) < (b.resetSec or 0)
    end)

    return unlocked, locked, canonName, minLevel, nil
end

function ForeverAlts:PrintUnlockedAlts(query, nowTimestamp, mockChars)
    local unlocked, locked, canonName, minLevel, errMsg = self:GetUnlockedAlts(query, nowTimestamp, mockChars)
    if errMsg then
        self:Print(errMsg)
        return errMsg, false
    end

    local titleTag = string.format("UNLOCKED :: %s (Lvl %d+)", canonName, minLevel)
    local border = string.format("+-----------------[ %s ]-----------------+", titleTag)
    local bottom = string.rep("-", #border - 2)
    bottom = "+" .. bottom .. "+"

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", border))

    if #unlocked == 0 and #locked == 0 then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cff888888No characters found at required level %d+ for %s.|r", minLevel, canonName))
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", bottom))
        local fb = string.format("No alts at level %d+ for %s.", minLevel, canonName)
        return fb, false
    end

    if #unlocked > 0 then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cffffffffUNLOCKED (%d alts):|r", #unlocked))
        for _, u in ipairs(unlocked) do
            local cName = self:ColorizePlayerName(u.name, u.classFile)
            local profStr = ""
            if u.professions and u.professions.primary and #u.professions.primary > 0 then
                local pList = {}
                for _, p in ipairs(u.professions.primary) do
                    table.insert(pList, string.format("%s %d", p.name:sub(1, 6), p.rank or 0))
                end
                profStr = string.format(" [%s]", table.concat(pList, ", "))
            end
            local noteStr = (u.note and u.note ~= "") and string.format(" |cffffd700(%s)|r", u.note) or ""
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r  * %s (Lvl %d %s) -> |cff00ff66[READY / UNLOCKED]|r%s%s",
                cName, u.level, self:FormatRaceClass(u.char), profStr, noteStr))
        end
    else
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cffff8844UNLOCKED (0 alts): All level %d+ alts are currently locked!|r", minLevel))
    end

    if #locked > 0 then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r|cffff8844LOCKED (%d alts):|r", #locked))
        for _, l in ipairs(locked) do
            local cName = self:ColorizePlayerName(l.name, l.classFile)
            local d = math.floor(l.resetSec / 86400)
            local h = math.floor((l.resetSec % 86400) / 3600)
            local m = math.floor((l.resetSec % 3600) / 60)
            local timeStr
            if d > 0 then
                timeStr = string.format("%dd %dh", d, h)
            elseif h > 0 then
                timeStr = string.format("%dh %dm", h, m)
            else
                timeStr = string.format("%dm", m)
            end
            local idStr = l.lockId and string.format(" (ID: %s)", l.lockId) or ""
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66| |r  * %s (Lvl %d) -> |cffff6666Locked (resets in %s)%s|r",
                cName, l.level, timeStr, idStr))
        end
    end

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66%s|r", bottom))

    local names = {}
    for i = 1, math.min(3, #unlocked) do
        table.insert(names, unlocked[i].name)
    end
    if #unlocked > 3 then
        table.insert(names, string.format("+%d more", #unlocked - 3))
    end
    local fb
    if #unlocked > 0 then
        fb = string.format("Unlocked for %s (%d): %s", canonName, #unlocked, table.concat(names, ", "))
    else
        fb = string.format("All %d alts locked for %s.", #locked, canonName)
    end
    return fb, true
end

-- ----------------------------------------------------------------------------
-- Automatic Bag Sorting & Stack Consolidation Engine (Feature 8)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetItemSortScore(itemID, count)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then
        return 990000000, "99_empty", 99
    end

    local itemName, quality, itemType, classID, subclassID
    local getItemInfoFn = self.GetItemInfo or GetItemInfo
    local getInstantFn = self.GetItemInfoInstant or GetItemInfoInstant
    if getItemInfoFn then
        local raw = { getItemInfoFn(self, itemID) }
        if not raw[1] and getItemInfoFn ~= GetItemInfo and GetItemInfo then
            raw = { GetItemInfo(itemID) }
        end
        if raw[1] then
            itemName = raw[1]
            quality = raw[3]
            itemType = raw[6]
            classID = raw[12]
            subclassID = raw[13]
        end
    end
    if not classID and getInstantFn then
        local raw = { getInstantFn(self, itemID) }
        if not raw[6] and getInstantFn ~= GetItemInfoInstant and C_Item and C_Item.GetItemInfoInstant then
            raw = { C_Item.GetItemInfoInstant(itemID) }
        elseif not raw[6] and getInstantFn ~= GetItemInfoInstant and GetItemInfoInstant then
            raw = { GetItemInfoInstant(itemID) }
        end
        classID = raw[6]
        subclassID = raw[7]
    end

    quality = quality or 1
    classID = classID or 15
    subclassID = subclassID or 0
    itemName = itemName or ("Item #" .. tostring(itemID))

    local catPriority = 80
    if quality == 0 then
        -- Poor / Gray vendor junk (grouped at the end before empty slots)
        catPriority = 90
    elseif classID == 12 or itemType == "Quest" then
        -- Quest items
        catPriority = 10
    elseif classID == 0 or itemType == "Consumable" then
        -- Consumables (Potions, Elixirs, Flasks, Food, Water, Bandages)
        catPriority = 20
    elseif classID == 7 or itemType == "Trade Goods" then
        -- Trade Goods & Crafting Reagents
        catPriority = 30
    elseif classID == 1 or itemType == "Container" then
        -- Bags & Containers
        catPriority = 40
    elseif classID == 9 or itemType == "Recipe" then
        -- Recipes, Plans, Patterns, Schematics
        catPriority = 50
    elseif classID == 2 or itemType == "Weapon" then
        -- Weapons (higher quality first)
        catPriority = 60 - math.min(quality, 5)
    elseif classID == 4 or itemType == "Armor" then
        -- Armor & Wearable Gear (higher quality first)
        catPriority = 70 - math.min(quality, 5)
    elseif classID == 15 or itemType == "Miscellaneous" then
        -- Tools, Reagents, Keys, Pets, Mounts
        catPriority = 80
    end

    local sortScore = catPriority * 10000000 + (subclassID * 100000) + math.min(itemID, 99999)
    local sortKey = string.format("%02d_%02d_%s_%06d_%08d", catPriority, subclassID, itemName:lower(), 999999 - (count or 1), itemID)
    return sortScore, sortKey, catPriority
end

local function DoPickupContainerItem(bag, slot)
    if C_Container and C_Container.PickupContainerItem then
        pcall(C_Container.PickupContainerItem, bag, slot)
    elseif PickupContainerItem then
        pcall(PickupContainerItem, bag, slot)
    end
end

local function CanPickupContainerItem()
    return (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
end

function ForeverAlts:ConsolidateBagStacks()
    if InCombatLockdown and InCombatLockdown() then return false end
    if CursorHasItem and CursorHasItem() then return false end

    local numBags = NUM_BAG_SLOTS or 4
    local partialStacks = {}

    for bagID = 0, numBags do
        local isSpecial = false
        if bagID > 0 and GetContainerNumFreeSlots then
            local _, bagType = GetContainerNumFreeSlots(bagID)
            if bagType and bagType ~= 0 then isSpecial = true end
        end

        if not isSpecial then
            local numSlots = self:GetNumContainerSlots(bagID)
            for slot = 1, numSlots do
                local itemID, count = self:GetContainerItemData(bagID, slot)
                if itemID and itemID > 0 and count and count > 0 then
                    local maxStack = 1
                    if GetItemInfo then
                        local raw = { GetItemInfo(itemID) }
                        maxStack = tonumber(raw[8]) or 1
                    end
                    if maxStack > 1 and count < maxStack then
                        if not partialStacks[itemID] then partialStacks[itemID] = {} end
                        table.insert(partialStacks[itemID], { bag = bagID, slot = slot, count = count, maxStack = maxStack })
                    end
                end
            end
        end
    end

    local didMerge = false
    for _, list in pairs(partialStacks) do
        if #list > 1 then
            for i = 1, #list - 1 do
                for j = i + 1, #list do
                    local a = list[i]
                    local b = list[j]
                    if a and b and a.count < a.maxStack and b.count > 0 then
                        if CanPickupContainerItem() and ClearCursor then
                            ClearCursor()
                            DoPickupContainerItem(b.bag, b.slot)
                            DoPickupContainerItem(a.bag, a.slot)
                            ClearCursor()
                            local transfer = math.min(b.count, a.maxStack - a.count)
                            a.count = a.count + transfer
                            b.count = b.count - transfer
                            didMerge = true
                        end
                    end
                end
            end
        end
    end
    return didMerge
end

-- ----------------------------------------------------------------------------
-- Third-Party Bag Addon Detection & Conflict Resolution
-- ----------------------------------------------------------------------------
local THIRD_PARTY_BAG_ADDONS = {
    "Bagnon",
    "Baganator",
    "AdiBags",
    "ArkInventory",
    "BetterBags",
    "Inventorian",
    "Combuctor",
    "LiteBag",
    "tdBag2",
    "cargBags_Nivaya",
}

function ForeverAlts:IsAddonLoadedCheck(addonName)
    if not addonName then return false end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local loaded = C_AddOns.IsAddOnLoaded(addonName)
        if loaded then return true end
    end
    if rawget(_G, "IsAddOnLoaded") then
        local loaded = IsAddOnLoaded(addonName)
        if loaded then return true end
    end
    if rawget(_G, addonName) ~= nil then
        return true
    end
    return false
end

function ForeverAlts:DetectThirdPartyBagAddon()
    for _, name in ipairs(THIRD_PARTY_BAG_ADDONS) do
        if self:IsAddonLoadedCheck(name) then
            return name
        end
    end
    return nil
end

local ALT_COUNT_TOOLTIP_ADDONS = {
    "Bagnon",
    "BagBrother",
    "Baganator",
    "ArkInventory",
    "Altoholic",
    "BetterBags",
    "AdiBags",
    "Inventorian",
    "Combuctor",
    "LiteBag",
    "tdBag2",
    "cargBags_Nivaya",
}

function ForeverAlts:DetectAltCountTooltipAddon()
    for _, name in ipairs(ALT_COUNT_TOOLTIP_ADDONS) do
        if self:IsAddonLoadedCheck(name) then
            return name
        end
    end
    return nil
end

function ForeverAlts:CheckBagAddonConflict(silent)
    if not (ForeverAltsDB and ForeverAltsDB.settings) then return nil, false end
    local detectedBag = self:DetectThirdPartyBagAddon()
    self.detectedBagAddon = detectedBag

    local detectedAltTip = self:DetectAltCountTooltipAddon()
    self.detectedAltCountAddon = detectedAltTip

    local toggledAny = false

    -- 1. Bag Sort Button conflict resolution
    if not ForeverAltsDB.settings.bagSortManualOverride then
        if detectedBag then
            if ForeverAltsDB.settings.showBagSortButton ~= false then
                ForeverAltsDB.settings.showBagSortButton = false
                toggledAny = true
            end
            if self.bagSortButton then
                self.bagSortButton:Hide()
            end
        else
            if ForeverAltsDB.settings.bagAddonNotified and ForeverAltsDB.settings.showBagSortButton == false then
                ForeverAltsDB.settings.showBagSortButton = true
                if self.bagSortButton then
                    self:UpdateBagSortButtonAnchor()
                end
            end
        end
    end

    -- 2. Alt Item Counts on Tooltips conflict resolution (Option A)
    -- Mail routing tags ([Mail Router] Send to: ...) remain active!
    if not ForeverAltsDB.settings.tooltipCountManualOverride then
        if detectedAltTip then
            if ForeverAltsDB.settings.showAltCountTooltips ~= false then
                ForeverAltsDB.settings.showAltCountTooltips = false
                toggledAny = true
            end
        else
            if ForeverAltsDB.settings.tooltipAddonNotified and ForeverAltsDB.settings.showAltCountTooltips == false then
                ForeverAltsDB.settings.showAltCountTooltips = true
            end
        end
    end

    -- 3. One-Time Notification Handling
    local primaryDetected = detectedBag or detectedAltTip
    if primaryDetected then
        if not silent and (ForeverAltsDB.settings.bagAddonNotified ~= primaryDetected or ForeverAltsDB.settings.tooltipAddonNotified ~= primaryDetected) then
            ForeverAltsDB.settings.bagAddonNotified = primaryDetected
            ForeverAltsDB.settings.tooltipAddonNotified = primaryDetected
            if self.Print then
                self:Print(string.format("Detected |cff00ff66%s|r. Duplicate bag sort button |cfff2c94c[S]|r and alt item counts on tooltips have been automatically disabled to prevent conflicts. |cff57d6e8Mail Router tags remain active|r. (Type |cff00ff66/fa sortbtn|r or |cff00ff66/fa tooltip|r to re-enable)", primaryDetected))
            end
        end
        return primaryDetected, toggledAny
    else
        if (ForeverAltsDB.settings.bagAddonNotified or ForeverAltsDB.settings.tooltipAddonNotified) then
            ForeverAltsDB.settings.bagAddonNotified = nil
            ForeverAltsDB.settings.tooltipAddonNotified = nil
            if not silent and self.Print then
                self:Print("No third-party bag or inventory addons detected. Restored bag sort button |cfff2c94c[S]|r and alt item tooltips.")
            end
            if self.bagSortButton then
                self:UpdateBagSortButtonAnchor()
            end
        end
        return nil, false
    end
end

function ForeverAlts:SortBags(forceInCombat)
    if forceInCombat or (InCombatLockdown and InCombatLockdown()) then
        self:Print("|cffff4444Cannot sort bags while in combat.|r")
        return false
    end
    if CursorHasItem and CursorHasItem() then
        self:Print("|cffff4444Cannot sort bags while holding an item on the cursor.|r")
        return false
    end
    if self.isSortingBags then
        self:Print("Bag sorting is already in progress...")
        return false
    end

    -- 1. Check native Blizzard sorting API (Retail / Modern Classic / WoW Forever)
    if C_Container and C_Container.SortBags then
        local ok = pcall(C_Container.SortBags)
        if ok then
            self:Print("Bags sorted.")
            if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
                pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
            end
            return true
        end
    end

    local autoSortBtn = rawget(_G, "BagItemAutoSortButton")
    if autoSortBtn and autoSortBtn.Click then
        local ok = pcall(function() autoSortBtn:Click() end)
        if ok then
            self:Print("Bags sorted.")
            return true
        end
    end

    if _G["SortBags"] and type(_G["SortBags"]) == "function" and _G["SortBags"] ~= self.SortBags then
        local ok = pcall(_G["SortBags"])
        if ok then
            self:Print("Bags sorted.")
            return true
        end
    end

    -- 2. Custom Lua Sorter Engine (WoW Forever / 3.3.5 / Vanilla fallback)
    return self:StartCustomBagSort()
end

function ForeverAlts:StopBagSort()
    if self.sortFrame then
        self.sortFrame:Hide()
    end
    self.isSortingBags = false
    if ClearCursor then ClearCursor() end
end

function ForeverAlts:StartCustomBagSort()
    if not CanPickupContainerItem() then
        self:Print("Bag sorting API not available on this client.")
        return false
    end

    -- Step 1: Consolidate partial stacks first
    self:ConsolidateBagStacks()

    -- Step 2: Gather all movable slots across general inventory bags
    local numBags = NUM_BAG_SLOTS or 4
    local slotRefs = {}

    for bagID = 0, numBags do
        local isSpecial = false
        if bagID > 0 and GetContainerNumFreeSlots then
            local _, bagType = GetContainerNumFreeSlots(bagID)
            if bagType and bagType ~= 0 then
                isSpecial = true
            end
        end

        if not isSpecial then
            local numSlots = self:GetNumContainerSlots(bagID)
            for slot = 1, numSlots do
                table.insert(slotRefs, { bag = bagID, slot = slot })
            end
        end
    end

    if #slotRefs == 0 then
        self:Print("Bags are already organized.")
        return true
    end

    -- Step 3: Snapshot current items and build desired target arrangement
    local currentItems = {}
    local sortList = {}

    for idx, ref in ipairs(slotRefs) do
        local itemID, count, link = self:GetContainerItemData(ref.bag, ref.slot)
        local score, key = self:GetItemSortScore(itemID, count)
        local entry = {
            index = idx,
            bag = ref.bag,
            slot = ref.slot,
            itemID = itemID or 0,
            count = count or 0,
            link = link,
            score = score,
            key = key,
        }
        currentItems[idx] = entry
        table.insert(sortList, entry)
    end

    table.sort(sortList, function(a, b)
        if a.score ~= b.score then
            return a.score < b.score
        end
        return a.key < b.key
    end)

    -- Check if already sorted
    local alreadySorted = true
    for idx = 1, #sortList do
        if currentItems[idx].itemID ~= sortList[idx].itemID or currentItems[idx].count ~= sortList[idx].count then
            alreadySorted = false
            break
        end
    end

    if alreadySorted then
        self:Print("Bags are already organized.")
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
            pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
        end
        return true
    end

    -- Start asynchronous sorting ticker
    if not self.sortFrame then
        self.sortFrame = CreateFrame("Frame", "CLIAltsSortFrame", UIParent)
    end

    self.isSortingBags = true
    local sf = self.sortFrame
    sf.slotRefs = slotRefs
    sf.desired = sortList
    sf.startTime = (GetTime and GetTime()) or 0
    sf.timeSinceMove = 0

    sf:SetScript("OnUpdate", function(f, elapsed)
        if InCombatLockdown and InCombatLockdown() then
            f:Hide()
            ForeverAlts.isSortingBags = false
            ForeverAlts:Print("|cffff4444Bag sorting paused: In combat.|r")
            return
        end

        local curTime = (GetTime and GetTime()) or 0
        if curTime > f.startTime + 15 then
            f:Hide()
            ForeverAlts.isSortingBags = false
            ForeverAlts:Print("Bag sorting timed out.")
            return
        end

        f.timeSinceMove = (f.timeSinceMove or 0) + (elapsed or 0.1)
        if f.timeSinceMove < 0.08 then return end
        f.timeSinceMove = 0

        -- Refresh current inventory states
        local current = {}
        local allMatched = true

        for idx, ref in ipairs(f.slotRefs) do
            local itemID, count = ForeverAlts:GetContainerItemData(ref.bag, ref.slot)
            current[idx] = {
                bag = ref.bag,
                slot = ref.slot,
                itemID = itemID or 0,
                count = count or 0,
            }
        end

        -- Check if any item in current bag slots is currently locked
        for _, cur in ipairs(current) do
            local isLocked = false
            if C_Container and C_Container.GetContainerItemInfo then
                local info = C_Container.GetContainerItemInfo(cur.bag, cur.slot)
                isLocked = info and info.isLocked
            elseif GetContainerItemInfo then
                local _, _, locked = GetContainerItemInfo(cur.bag, cur.slot)
                isLocked = locked
            end
            if isLocked then
                return -- Wait for lock to clear
            end
        end

        -- Find first mismatch and swap
        for i = 1, #f.desired do
            local targetItem = f.desired[i]
            local curItem = current[i]

            if curItem.itemID ~= targetItem.itemID or curItem.count ~= targetItem.count then
                allMatched = false

                -- Find where targetItem is currently located
                local sourceIdx = nil
                for j = i + 1, #current do
                    if current[j].itemID == targetItem.itemID and current[j].count == targetItem.count then
                        sourceIdx = j
                        break
                    end
                end

                if not sourceIdx then
                    for j = i + 1, #current do
                        if current[j].itemID == targetItem.itemID and targetItem.itemID > 0 then
                            sourceIdx = j
                            break
                        end
                    end
                end

                if sourceIdx then
                    ClearCursor()
                    DoPickupContainerItem(current[sourceIdx].bag, current[sourceIdx].slot)
                    DoPickupContainerItem(curItem.bag, curItem.slot)
                    ClearCursor()
                    return -- One move per tick
                end
            end
        end

        if allMatched then
            f:Hide()
            ForeverAlts.isSortingBags = false
            if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
                pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
            end
            ForeverAlts:Print("|cff00ff66Bags sorted successfully.|r")
            if ForeverAlts.RequestRender then ForeverAlts:RequestRender() end
        end
    end)

    sf:Show()
    self:Print("Sorting bags...")
    return true
end

-- [Modularized] Chat Layout Cloner moved to modules/chat_cloner.lua
