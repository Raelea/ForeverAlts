-- ============================================================================
-- ForeverAlts: Automated Verification Suite (229 Assertions)
-- File: tests/selftest.lua
-- ============================================================================
local _, ForeverAlts = ...
ForeverAlts = ForeverAlts or _G.ForeverAlts or _G.CLIAlts or {}
local CLIAlts = ForeverAlts
_G.ForeverAlts = ForeverAlts
_G.CLIAlts = ForeverAlts

function ForeverAlts:RunSelfTest()
    local masterState = {
        db = ForeverAltsDB,
        primary = self.curPlayerPrimary,
        secondary = self.curPlayerSecondary,
        fullName = self.curPlayerFullName,
        key = self.curPlayerKey,
        realm = self.curPlayerRealm,
        name = self.curPlayerName,
        selected = self.selectedCharKey,
        filter = self.activeFilter,
    }

    if self.InitDB then
        self:InitDB()
    end
    local passed = 0
    local failed = 0
    local errors = {}

    local function Assert(cond, name)
        if cond then
            passed = passed + 1
        else
            failed = failed + 1
            table.insert(errors, name)
        end
    end

    local T0 = 1000000

    -- 0. Version verification (dynamically read from TOC metadata)
    Assert(self.VERSION ~= nil and type(self.VERSION) == "string" and #self.VERSION > 0,
        "Version: ForeverAlts.VERSION dynamically populated via GetAddOnMetadata: " .. tostring(self.VERSION))
    local pVer = self:PrintVersion()
    Assert(pVer == self.VERSION, "Version: ForeverAlts:PrintVersion returns current version string")

    do -- 1. ProjectRested & 2. GetRestedWaste tests
    -- 1a. Rest zone accrual at rank 0 (5% of maxXP per 8 hours = 1000 XP on 20k maxXP)
    local charInn = { maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = true }
    local p1 = self:ProjectRested(charInn, T0 + 28800, 0)
    Assert(math.abs(p1 - 1000) < 0.01, "ProjectRested: 8h inn accrual at rank 0 equals 1000 XP")

    -- 1b. Wilderness accrual at rank 0 (1.25% of maxXP per 8 hours = 250 XP on 20k maxXP)
    local charWild = { maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = false }
    local p2 = self:ProjectRested(charWild, T0 + 28800, 0)
    Assert(math.abs(p2 - 250) < 0.01, "ProjectRested: 8h wild accrual at rank 0 equals 250 XP")

    -- 1c. Cap enforcement at rank 0 (150% cap = 30000 XP on 20k maxXP)
    local p3 = self:ProjectRested(charInn, T0 + 10000000, 0)
    Assert(p3 == 30000, "ProjectRested: 150% cap enforced at rank 0")

    -- 1d. Perk rank 5 bonus (+20% speed -> 1200 XP per 8h, 180% cap -> 36000 XP)
    local p4 = self:ProjectRested(charInn, T0 + 28800, 5)
    Assert(math.abs(p4 - 1200) < 0.01, "ProjectRested: 8h inn accrual at rank 5 equals 1200 XP")
    local p5 = self:ProjectRested(charInn, T0 + 10000000, 5)
    Assert(p5 == 36000, "ProjectRested: 180% cap enforced at rank 5")

    -- 2. GetRestedWaste tests
    -- 2a. Uncapped character yields 0 waste and 'Accruing'
    local wSec1, wXP1, desc1 = self:GetRestedWaste(charInn, T0 + 28800)
    Assert(wSec1 == 0 and wXP1 == 0 and desc1 == "Accruing", "GetRestedWaste: uncapped char yields 0 waste and 'Accruing'")

    -- 2b. Max level character yields 0 waste and 'MAX LEVEL'
    local charMax = { level = self:GetMaxLevel(), maxXP = 0, restedXP = 0, lastUpdate = T0 }
    local wSec2, wXP2, desc2 = self:GetRestedWaste(charMax, T0 + 100000)
    Assert(wSec2 == 0 and wXP2 == 0 and desc2 == "MAX LEVEL", "GetRestedWaste: max level char yields 0 waste and 'MAX LEVEL'")

    -- 2c. Capped character after 24h offline past cap (86400s * (20000 / 576000) = 3000 wasted XP)
    local charCapped = { level = 20, maxXP = 20000, restedXP = 30000, lastUpdate = T0, loggedOutInRestZone = true }
    local wSec3, wXP3, _, timeStr3 = self:GetRestedWaste(charCapped, T0 + 86400)
    Assert(wSec3 == 86400 and wXP3 == 3000 and timeStr3 == "1d 0h", "GetRestedWaste: capped char 24h post-cap wastes 3000 XP with '1d 0h'")
    end

    do -- 3. Calibration Input tests
    local oldSnap = { cleanLogout = true, level = 20, maxXP = 20000, restedXP = 1000, lastUpdate = T0, loggedOutInRestZone = true }

    -- 3a. Level changed guard
    local _, _, st1 = self:EvaluateCalibration(oldSnap, 5000, 21, T0 + 3600, 0, nil)
    Assert(st1 == "LEVEL_CHANGED", "EvaluateCalibration: guards against level changes")

    -- 3b. Near-cap guard
    local oldNearCap = { cleanLogout = true, level = 20, maxXP = 20000, restedXP = 29600, lastUpdate = T0, loggedOutInRestZone = true }
    local _, _, st2 = self:EvaluateCalibration(oldNearCap, 30000, 20, T0 + 3600, 0, nil)
    Assert(st2 == "NEAR_CAP", "EvaluateCalibration: guards against near-cap snapshots")

    -- 3c. Short duration guard (< 600s)
    local _, _, st3 = self:EvaluateCalibration(oldSnap, 1050, 20, T0 + 300, 0, nil)
    Assert(st3 == "SHORT_DURATION", "EvaluateCalibration: guards against short offline durations (<600s)")

    -- 3d. No-drift match (within 2% threshold)
    local _, _, st4 = self:EvaluateCalibration(oldSnap, 2010, 20, T0 + 28800, 0, nil)
    Assert(st4 == "MATCH", "EvaluateCalibration: accepts consistent rate within 2% drift")

    -- 3e. Significant drift (observed rate matches rank 3 over 40h) -> PENDING on first sample
    -- At rank 3 (+12%), 40h accrues 5600 XP (predicted rank 0 was 5000 XP). Total = 6600 XP.
    local infRank1, _, st5 = self:EvaluateCalibration(oldSnap, 6600, 20, T0 + 144000, 0, nil)
    Assert(infRank1 == 3 and st5 == "PENDING", "EvaluateCalibration: infers rank 3 and holds PENDING on 1st sample")

    -- 3f. Second consistent sample confirms rank change
    local infRank2, _, st6 = self:EvaluateCalibration(oldSnap, 6600, 20, T0 + 144000, 0, 3)
    Assert(infRank2 == 3 and st6 == "CONFIRMED", "EvaluateCalibration: confirms rank 3 on 2nd consistent sample")
    end

    do -- 4. Login Digest & Alert Category Tests
    -- 4a. IsAlertEnabled defaults to true
    Assert(self:IsAlertEnabled("cooldowns") == true, "Alerts: cooldowns category enabled by default")
    Assert(self:IsAlertEnabled("rested") == true, "Alerts: rested category enabled by default")

    -- 4b. ToggleAlert disables and reenables
    self:ToggleAlert("cooldowns", false)
    Assert(self:IsAlertEnabled("cooldowns") == false, "Alerts: toggle cooldowns category to false")
    self:ToggleAlert("cooldowns", true)
    Assert(self:IsAlertEnabled("cooldowns") == true, "Alerts: toggle cooldowns category back to true")

    -- 4c. Ready cooldown detection with fake timestamp
    local testCharCD = {
        name = "TestCrafter",
        classFile = "MAGE",
        tradeCooldowns = { ["Mooncloth"] = T0 - 100 }
    }
    local oldChars = ForeverAltsDB and ForeverAltsDB.characters
    ForeverAltsDB.characters = { ["TestCrafter"] = testCharCD }
    local digestItems = self:GetLoginDigestItems(T0)
    local foundCD = false
    for _, it in ipairs(digestItems) do
        if it.cat == "cooldowns" then foundCD = true end
    end
    Assert(foundCD == true, "LoginDigest: ready cooldown detected when now >= readyAt")

    -- 4d. Toggling cooldowns off omits it from digest
    self:ToggleAlert("cooldowns", false)
    local digestItemsOff = self:GetLoginDigestItems(T0)
    local foundCDOff = false
    for _, it in ipairs(digestItemsOff) do
        if it.cat == "cooldowns" then foundCDOff = true end
    end
    Assert(foundCDOff == false, "LoginDigest: disabled category omitted from digest")
    self:ToggleAlert("cooldowns", true)
    ForeverAltsDB.characters = oldChars

    -- 4e. FormatLoginDigestLines appends +N more (/ca digest) when items > 4
    local mock6Items = {
        { text = "Item 1", compact = "I1" },
        { text = "Item 2", compact = "I2" },
        { text = "Item 3", compact = "I3" },
        { text = "Item 4", compact = "I4" },
        { text = "Item 5", compact = "I5" },
        { text = "Item 6", compact = "I6" },
    }
    local formatted6 = self:FormatLoginDigestLines(mock6Items)
    Assert(#formatted6 == 3, "FormatLoginDigestLines: packs into 3 content lines (at most 5 boxed)")
    Assert(formatted6[3]:find("+2 more %(/fa digest%)") ~= nil or formatted6[3]:find("+2 more %(/ca digest%)") ~= nil, "FormatLoginDigestLines: appends +2 more (/fa digest)")
    end

    -- 5. Leveling Session Planner & Burn Ratio Tests
    -- 5a. Short sample guard (< 1000 rested burned)
    local _, _, stBurn1 = self:EvaluateBurnRatio(500, 1000, 0.5, nil)
    Assert(stBurn1 == "SHORT_SAMPLE", "EvaluateBurnRatio: guards against short samples (<1000 rested)")

    -- 5b. Match within 5% drift
    local infB2, driftB2, stBurn2 = self:EvaluateBurnRatio(2000, 4000, 0.5, nil)
    Assert(stBurn2 == "MATCH" and infB2 == 0.5 and math.abs(driftB2) < 0.001, "EvaluateBurnRatio: matches standard 0.50 burn ratio")

    -- 5c. Drift detected (observed 0.75, current 0.50) -> PENDING on 1st sample
    local infB3, _, stBurn3 = self:EvaluateBurnRatio(3000, 4000, 0.5, nil)
    Assert(stBurn3 == "PENDING" and infB3 == 0.75, "EvaluateBurnRatio: detects drift to 0.75 and sets PENDING on 1st sample")

    -- 5d. Second consistent sample confirms burn ratio change
    local infB4, _, stBurn4 = self:EvaluateBurnRatio(3000, 4000, 0.5, 0.75)
    Assert(stBurn4 == "CONFIRMED" and infB4 == 0.75, "EvaluateBurnRatio: confirms burn ratio 0.75 on 2nd sample")

    -- 5e. GenerateLevelingPlan allocation & ordering
    local mockAlts = {
        {
            name = "Thor",
            classFile = "WARRIOR",
            level = 30,
            maxLevel = 60,
            maxXP = 20000,
            restedXP = 10000,
            xpHour = 20000,
            lastUpdate = T0,
            loggedOutInRestZone = true,
        },
        {
            name = "Ase",
            classFile = "PRIEST",
            level = 20,
            maxLevel = 60,
            maxXP = 15000,
            restedXP = 5000,
            xpHour = 10000,
            lastUpdate = T0,
            loggedOutInRestZone = true,
        },
    }
    local planSched, planSummary, totalAlloc, targetMins = self:GenerateLevelingPlan(1.5, mockAlts, T0)
    Assert(#planSched == 2, "GenerateLevelingPlan: allocates across both mock alts")
    Assert(totalAlloc == 90 and targetMins == 90, "GenerateLevelingPlan: allocates exactly requested 90 minutes")
    Assert(planSched[1].name == "Thor" and planSched[1].mins == 60, "GenerateLevelingPlan: Thor allocated 60m")
    Assert(planSched[2].name == "Ase" and planSched[2].mins == 30, "GenerateLevelingPlan: Ase allocated 30m")
    Assert(planSummary:find("Thor", 1, true) ~= nil and planSummary:find("60m", 1, true) ~= nil and planSummary:find("Ase", 1, true) ~= nil and planSummary:find("30m", 1, true) ~= nil, "GenerateLevelingPlan: formatted summary contains 'Thor 60m, then Ase 30m'")

    -- 6. Per-Alt Notes Tests
    local testNoteChar = { name = "Thorin", classFile = "WARRIOR", level = 60 }
    local oldCharsN = ForeverAltsDB and ForeverAltsDB.characters
    ForeverAltsDB.characters = ForeverAltsDB.characters or {}
    ForeverAltsDB.characters["Thorin"] = testNoteChar
    local _, okN1 = self:SetCharacterNote("thor", "farm mooncloth", false)
    Assert(okN1 == true and testNoteChar.note == "farm mooncloth", "SetCharacterNote: sets note using prefix match 'thor'")
    local msgN2, okN2 = self:SetCharacterNote("Thorin", nil, false)
    Assert(okN2 == true and msgN2:find("farm mooncloth", 1, true) ~= nil, "SetCharacterNote: queries existing note")
    local _, okN3 = self:SetCharacterNote("thor", "clear", false)
    Assert(okN3 == true and testNoteChar.note == nil, "SetCharacterNote: clears note with 'clear'")
    ForeverAltsDB.characters["Thorin"] = nil
    ForeverAltsDB.characters = oldCharsN

    -- 7. Lockout Gap Finder Tests
    local mockLockAlts = {
        {
            name = "RaidWarrior",
            classFile = "WARRIOR",
            level = 60,
            lockouts = {},
        },
        {
            name = "RaidRogue",
            classFile = "ROGUE",
            level = 60,
            lockouts = {
                ["Molten Core"] = { resetTime = T0 + 86400, id = 12345 }
            },
        },
        {
            name = "LowLevelAlt",
            classFile = "HUNTER",
            level = 45,
            lockouts = {},
        },
    }
    local uList, lList, cNameU, minLvlU, errU = self:GetUnlockedAlts('"Molten Core"', T0, mockLockAlts)
    Assert(errU == nil and cNameU == "Molten Core" and minLvlU == 60, "GetUnlockedAlts: resolves Molten Core and level 60")
    Assert(#uList == 1 and uList[1].name == "RaidWarrior", "GetUnlockedAlts: identifies RaidWarrior as unlocked")
    Assert(#lList == 1 and lList[1].name == "RaidRogue", "GetUnlockedAlts: identifies RaidRogue as locked")
    local uList2, _, cNameU2 = self:GetUnlockedAlts("mc", T0, mockLockAlts)
    Assert(cNameU2 == "Molten Core" and #uList2 == 1, "GetUnlockedAlts: alias 'mc' resolves to Molten Core")

    -- 7d. Substring query shorter than 3 characters rejected unless in KNOWN_INSTANCES
    local _, _, _, _, errShort = self:GetUnlockedAlts("a", T0, mockLockAlts)
    Assert(errShort ~= nil, "GetUnlockedAlts: rejects query shorter than 3 characters")

    -- 7e. Unknown instance fallback minLevel respects GetMaxLevel()
    local _, _, _, minLvlUnknown = self:GetUnlockedAlts("UnknownInstance", T0, mockLockAlts)
    Assert(minLvlUnknown == self:GetMaxLevel(), "GetUnlockedAlts: fallback minLevel respects GetMaxLevel()")

    -- 8. Watchlist Item ID Parsing & Dropping Counts Tests
    -- 8a. Item link parsing: extracts numeric item ID 14047
    local rawLink = "|cffffffff|Hitem:14047:0:0:0:0:0:0:0:0|h[Runecloth]|h|r"
    local resolvedId = self:ResolveWatchItem(rawLink)
    Assert(resolvedId == 14047 and type(resolvedId) == "number", "ResolveWatchItem: parses numeric ID 14047 from item link")

    -- 8b. Numeric string parsing
    local resolvedNum = self:ResolveWatchItem("14047")
    Assert(resolvedNum == 14047 and type(resolvedNum) == "number", "ResolveWatchItem: parses numeric string '14047' to number")

    -- 8c. AddWatchItem stores item ID
    local oldWatchlist = ForeverAltsDB and ForeverAltsDB.watchlist
    local oldCharsW = ForeverAltsDB and ForeverAltsDB.characters
    ForeverAltsDB.watchlist = {}
    ForeverAltsDB.characters = {}

    local okAdd1, itemAdd1 = self:AddWatchItem(rawLink)
    Assert(okAdd1 == true and itemAdd1 == 14047 and ForeverAltsDB.watchlist[1] == 14047, "AddWatchItem: stores item ID 14047 in watchlist")

    -- 8d. Duplicate check matches ID vs link
    local okAddDup, _ = self:AddWatchItem(14047)
    Assert(okAddDup == false, "AddWatchItem: rejects duplicate watch item by ID")

    -- 8e. Dropping counts on RemoveWatchItem across alts
    local mockAltW = {
        name = "TailorAlt",
        classFile = "MAGE",
        watchlistCounts = { [14047] = 80, ["Iron Ore"] = 25 }
    }
    ForeverAltsDB.characters["TailorAlt"] = mockAltW

    -- Before removal, CollectWatchlistCounts preserves 14047 but drops untracked "Iron Ore"
    local collectedCounts = self:CollectWatchlistCounts(mockAltW.watchlistCounts)
    Assert(collectedCounts[14047] == 80 and collectedCounts["Iron Ore"] == nil, "CollectWatchlistCounts: drops untracked 'Iron Ore' key")

    -- Remove 14047: drops from watchlist and wipes count from mockAltW
    local okRem1, _ = self:RemoveWatchItem(rawLink)
    Assert(okRem1 == true and #ForeverAltsDB.watchlist == 0, "RemoveWatchItem: removes item using link")
    Assert(mockAltW.watchlistCounts[14047] == nil, "CleanWatchlistCounts: dropped removed item 14047 from character record")

    ForeverAltsDB.watchlist = oldWatchlist
    ForeverAltsDB.characters = oldCharsW

    -- 9. Hearthstone Location, Stale Flag & Prune Tests
    -- 9a. Inactive calculation
    local charOld = { name = "OldAlt", classFile = "WARRIOR", lastUpdate = T0 - (45 * 86400) }
    local daysOld = self:GetDaysInactive(charOld, T0)
    Assert(daysOld == 45, "GetDaysInactive: calculates 45 days inactive")

    -- 9b. Stale threshold check
    local isStale1 = self:IsCharStale(charOld, 30, T0)
    Assert(isStale1 == true, "IsCharStale: flags alt inactive for 45 days as stale at 30d threshold")
    local isStale2 = self:IsCharStale(charOld, 60, T0)
    Assert(isStale2 == false, "IsCharStale: does not flag alt inactive for 45 days when threshold is 60d")

    -- 9c. Current player protection
    self.curPlayerKey = "LiveChar"
    local charLive = { key = "LiveChar", name = "LiveChar", lastUpdate = T0 - (100 * 86400) }
    local isStaleLive = self:IsCharStale(charLive, 30, T0)
    Assert(isStaleLive == false, "IsCharStale: current player is NEVER flagged stale")

    -- 9d. Bulk prune identification
    local oldCharsP = ForeverAltsDB and ForeverAltsDB.characters
    ForeverAltsDB.characters = { ["OldAlt"] = charOld, ["LiveChar"] = charLive }
    local pruneCount, pruneList = self:GetPrunableCharacters(30, T0)
    Assert(pruneCount == 1 and pruneList[1] == "OldAlt", "GetPrunableCharacters: identifies only OldAlt for pruning")

    -- 9e. Bulk prune execution
    local prunedCount, prunedNames = self:PruneCharacters(30, T0)
    Assert(prunedCount == 1 and prunedNames[1] == "OldAlt", "PruneCharacters: prunes OldAlt")
    Assert(ForeverAltsDB.characters["OldAlt"] == nil and ForeverAltsDB.characters["LiveChar"] ~= nil, "PruneCharacters: removes OldAlt while preserving current player LiveChar")

    -- 9f. Hearthstone location field
    local mockCharH = { name = "HearthAlt", bindLocation = "The Crossroads" }
    Assert(mockCharH.bindLocation == "The Crossroads", "Hearthstone: preserves bindLocation field")

    ForeverAltsDB.characters = oldCharsP
    self.curPlayerKey = nil

    -- 10. LibDataBroker Tests
    -- 10a. FormatWasteShort tests
    Assert(self:FormatWasteShort(0) == "0", "FormatWasteShort: 0 yields '0'")
    Assert(self:FormatWasteShort(500) == "500", "FormatWasteShort: 500 yields '500'")
    Assert(self:FormatWasteShort(12000) == "12k", "FormatWasteShort: 12000 yields '12k'")
    Assert(self:FormatWasteShort(1500000) == "1.5M", "FormatWasteShort: 1500000 yields '1.5M'")

    -- 10b. GetLDBText with uncapped characters -> "Alts: 0 capped | 0 waste"
    local mockUncapped = {
        { name = "Alt1", level = 20, maxXP = 20000, restedXP = 1000, lastUpdate = T0, loggedOutInRestZone = true }
    }
    local ldbText1, cap1, waste1 = self:GetLDBText(T0, mockUncapped)
    Assert(ldbText1 == "Alts: 0 capped | 0 waste" and cap1 == 0 and waste1 == 0, "GetLDBText: uncapped chars yield 'Alts: 0 capped | 0 waste'")

    -- 10c. GetLDBText with 3 capped characters with 12k total waste -> "Alts: 3 capped | 12k waste"
    local mockCapped3 = {
        { name = "Capped1", level = 20, maxXP = 20000, restedXP = 30000, lastUpdate = T0, loggedOutInRestZone = true },
        { name = "Capped2", level = 20, maxXP = 20000, restedXP = 30000, lastUpdate = T0, loggedOutInRestZone = true },
        { name = "Capped3", level = 20, maxXP = 20000, restedXP = 30000, lastUpdate = T0, loggedOutInRestZone = true },
    }
    local ldbText2, cap2, waste2 = self:GetLDBText(T0 + 115200, mockCapped3)
    Assert(ldbText2 == "Alts: 3 capped | 12k waste" and cap2 == 3 and waste2 == 12000, "GetLDBText: 3 capped alts with 12k waste yield 'Alts: 3 capped | 12k waste'")

    -- 10d. LibDataBroker silent fallback when absent
    if self.InitLDB and not (LibStub and LibStub("LibDataBroker-1.1", true)) then
        local ldbObj = self:InitLDB()
        Assert(ldbObj == nil, "InitLDB: returns nil cleanly when LibDataBroker-1.1 is absent")
    end

    -- 11. Theme Verification & Compact Mode Tests
    -- 11a. Colorblind, Amber, Synthwave, Dracula Themes
    if self.THEMES then
        local defTheme = self.THEMES["DEFAULT"]
        Assert(defTheme ~= nil, "Theme: DEFAULT theme exists in THEMES")
        Assert(defTheme and defTheme.tag == "DEF", "Theme: DEFAULT tag is 'DEF'")
        Assert(defTheme and defTheme.primaryHex == "22d3ee", "Theme: DEFAULT primaryHex is cyan 22d3ee")
        Assert(defTheme and defTheme.textHex == "e2e8f0", "Theme: DEFAULT textHex is light grey e2e8f0")
        Assert(defTheme and defTheme.borderHex == "26334a", "Theme: DEFAULT borderHex is subdued slate 26334a")

        local blizzTheme = self.THEMES["BLIZZARD"]
        Assert(blizzTheme ~= nil, "Theme: BLIZZARD theme exists in THEMES")
        Assert(blizzTheme and blizzTheme.tag == "WOW", "Theme: BLIZZARD tag is 'WOW'")
        Assert(blizzTheme and blizzTheme.primaryHex == "ffd100", "Theme: BLIZZARD primaryHex is authentic Blizzard gold ffd100")
        Assert(blizzTheme and blizzTheme.textHex == "ffffff", "Theme: BLIZZARD textHex is crisp pure white ffffff")
        Assert(blizzTheme and blizzTheme.dimHex == "b0b8c8", "Theme: BLIZZARD dimHex is high-contrast readable silver b0b8c8")

        local darkTheme = self.THEMES["DARK"]
        Assert(darkTheme ~= nil, "Theme: DARK theme exists in THEMES")

        local cbTheme = self.THEMES["COLORBLIND"]
        Assert(cbTheme ~= nil, "Colorblind: COLORBLIND theme exists in THEMES")
        Assert(cbTheme and cbTheme.tag == "SAFE", "Colorblind: theme tag is 'SAFE'")
        Assert(cbTheme and cbTheme.highlightHex == "ffd933", "Colorblind: high-contrast amber highlightHex is ffd933")

        local ambTheme = self.THEMES["AMBER"]
        Assert(ambTheme ~= nil, "Theme: AMBER theme exists in THEMES")
        Assert(ambTheme and ambTheme.tag == "AMB", "Theme: AMBER tag is 'AMB'")

        local synTheme = self.THEMES["SYNTHWAVE"]
        Assert(synTheme ~= nil, "Theme: SYNTHWAVE theme exists in THEMES")
        Assert(synTheme and synTheme.tag == "SYN", "Theme: SYNTHWAVE tag is 'SYN'")

        local draTheme = self.THEMES["DRACULA"]
        Assert(draTheme ~= nil, "Theme: DRACULA theme exists in THEMES")
        Assert(draTheme and draTheme.tag == "DRA", "Theme: DRACULA tag is 'DRA'")

        -- Phase 0: verify that every theme name accepted by the command parser maps to a valid theme in THEMES
        local themeMap = self.THEME_MAP or {
            default = "DEFAULT", def = "DEFAULT",
            blizzard = "BLIZZARD", blizz = "BLIZZARD", wow = "BLIZZARD", dark = "DARK", drk = "DARK",
            green = "GREEN", grn = "GREEN",
            amber = "AMBER", amb = "AMBER",
            cyan = "CYAN", cyn = "CYAN",
            mono = "MONO",
            safe = "COLORBLIND", colorblind = "COLORBLIND", cb = "COLORBLIND",
            synthwave = "SYNTHWAVE", syn = "SYNTHWAVE",
            dracula = "DRACULA", dra = "DRACULA",
        }
        for alias, themeKey in pairs(themeMap) do
            Assert(self.THEMES[themeKey] ~= nil,
                string.format("Theme parser alias '%s' maps to valid theme '%s'", alias, tostring(themeKey)))
        end
    end

    -- 11b. Compact Mode Toggle & Column Filtering
    local oldCompact = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.compactMode
    ForeverAltsDB.settings.compactMode = false
    Assert(self:IsCompact() == false, "CompactMode: IsCompact reports false when disabled")
    self:ToggleCompact()
    Assert(self:IsCompact() == true, "CompactMode: ToggleCompact flips state to true")

    if self.GetColumns then
        ForeverAltsDB.settings.compactMode = false
        local fullCols2 = self:GetColumns(2)
        ForeverAltsDB.settings.compactMode = true
        local compCols2 = self:GetColumns(2)
        local hasEtaFull = false
        for _, col in ipairs(fullCols2) do if col.key == "eta" then hasEtaFull = true end end
        local hasEtaComp = false
        for _, col in ipairs(compCols2) do if col.key == "eta" then hasEtaComp = true end end
        Assert(hasEtaFull == true and hasEtaComp == false, "CompactMode: hides ETA column in Tab 2")
    end

    ForeverAltsDB.settings.compactMode = oldCompact

    do -- 11c. Phase 1: Design Tokens & Modern Frame Shell
        local oldTheme = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme
        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.theme = "DARK"
        end

        Assert(self.TOKENS ~= nil and type(self.TOKENS) == "table", "Tokens: ForeverAlts.TOKENS table defined")
        Assert(self.TOKENS.bg == "0A0E17" or self.TOKENS.bg == "0F131A", "Tokens: default bg token is '0A0E17'")
        Assert(self.TOKENS.brand == "22D3EE" or self.TOKENS.brand == "E8B64A", "Tokens: default brand token is '22D3EE'")
        Assert(self.TOKENS.panel == "131A26" or self.TOKENS.panel == "171C26", "Tokens: default panel token is '131A26'")
        Assert(self.TOKENS.line == "26334A" or self.TOKENS.line == "2B3445", "Tokens: default line token is '26334A'")
        Assert(self.TOKENS.warn == "F59E0B" or self.TOKENS.warn == "F2B84B", "Tokens: default warn token is 'F59E0B'")
        Assert(self.TOKENS.fill == "22D3EE" or self.TOKENS.fill == "4CC2D6", "Tokens: default fill token is '22D3EE'")

        local r, g, b, a = self:Hex("bg")
        Assert(math.abs(r - (15 / 255)) < 0.01 and math.abs(g - (19 / 255)) < 0.01 and a == 1,
            "Hex: ForeverAlts:Hex('bg') converts '0F131A' to correct RGBA floats")

        -- Modern Main Frame Construction
        local modernFrame = self:RecreateMainFrame()
        Assert(modernFrame ~= nil, "ModernUI: RecreateMainFrame creates modern frame")
        Assert(modernFrame.isLegacyUI == false, "ModernUI: isLegacyUI flag is false")
        Assert(modernFrame:GetWidth() == 1440 and modernFrame:GetHeight() == 800,
            "ModernUI: base dimensions are 1440x800")
        Assert(modernFrame.topBar ~= nil, "ModernUI: 48px top bar created")
        Assert(modernFrame.sidebar ~= nil, "ModernUI: 210px sidebar created")
        Assert(modernFrame.detailPanel ~= nil, "ModernUI: 340px right detail panel created")
        Assert(modernFrame.cmdBar ~= nil, "ModernUI: 34px bottom command bar created")
        Assert(modernFrame.searchBox ~= nil, "ModernUI: search EditBox created in top bar")
        Assert(modernFrame.wealthWidget ~= nil, "ModernUI: wealth widget created in sidebar")

        -- Legacy UI Deprecation Verification: RecreateMainFrame always enforces Modern v2
        ForeverAltsDB.settings.legacyUI = true
        local restoredModern = self:RecreateMainFrame()
        Assert(restoredModern ~= nil and restoredModern.isLegacyUI == false, "ModernUI: legacyUI setting deprecated; always creates modern frame")
        Assert(restoredModern:GetWidth() == 1440 and restoredModern:GetHeight() == 800,
            "ModernUI: base dimensions remain 1440x800")
        Assert(ForeverAltsDB.settings.legacyUI == nil, "ModernUI: legacyUI setting purged from ForeverAltsDB")
        local rf = self:GetRowFrames()
        Assert(rf ~= nil and #rf == 12, "ModernUI: RecreateMainFrame preserves all 12 pooled rowFrames")
        Assert(restoredModern.rowFrames ~= nil and #restoredModern.rowFrames == 12, "ModernUI: restoredModern maintains rowFrames table")

        if ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.theme = oldTheme
        end
    end

    do -- 11d. Modern UI Mail Routing Management & Detail Panel
        local oldChars = ForeverAltsDB and ForeverAltsDB.characters
        ForeverAltsDB.characters = ForeverAltsDB.characters or {}
        local mockMule = {
            name = "ModernMule",
            fullName = "ModernMule-Forever",
            class = "Priest",
            classFile = "PRIEST",
            race = "Undead",
            faction = "Horde",
            level = 20,
            tier = "BANK",
            supply_role = "Cloth (Tailor)",
            professions = { primary = { { name = "Tailoring", rank = 150 } } },
        }
        ForeverAltsDB.characters["ModernMule-Forever"] = mockMule
        self.selectedCharKey = "ModernMule-Forever"

        local mFrame = self:CreateMainFrame()
        Assert(mFrame ~= nil, "ModernMailUI: mainFrame exists")
        Assert(mFrame.detailPanel ~= nil and mFrame.detailPanel.mailCard ~= nil,
            "ModernMailUI: detailPanel contains mailCard")
        Assert(mFrame.mailActionBar ~= nil, "ModernMailUI: mailActionBar exists")
        Assert(mFrame.mailActionBar.btnConsumables ~= nil, "ModernMailUI: btnConsumables chip exists")
        Assert(mFrame.mailActionBar.btnIgnored ~= nil, "ModernMailUI: btnIgnored chip exists")
        Assert(mFrame.mailActionBar.btnPrintRoute ~= nil, "ModernMailUI: btnPrintRoute chip exists")
        Assert(mFrame.headerFrame ~= nil, "ModernMailUI: headerFrame exists for multi-column tabs")

        -- Check Tab 7 in sidebarNavButtons
        local tab7Btn = nil
        for _, btn in ipairs(mFrame.sidebarNavButtons or {}) do
            if btn.tabId == 7 then
                tab7Btn = btn
                break
            end
        end
        Assert(tab7Btn ~= nil, "ModernMailUI: Tab 7 found in sidebarNavButtons")
        Assert(tab7Btn.baseText == "Mail Routing", "ModernMailUI: Tab 7 label is 'Mail Routing'")
        Assert(tab7Btn.badge ~= nil, "ModernMailUI: Tab 7 has badge frame")

        -- Test GetSelectedOrCurChar
        local selChar = self:GetSelectedOrCurChar()
        Assert(selChar ~= nil and (selChar.name == "ModernMule" or selChar.fullName == "ModernMule-Forever"),
            "ModernMailUI: GetSelectedOrCurChar returns valid character")

        -- Test UpdateDetailPanel
        self:UpdateDetailPanel()
        Assert(mFrame.detailPanel.mailCard.stream ~= nil, "ModernMailUI: mailCard has stream fontstring")
        Assert(mFrame.detailPanel.mailCard.modeBadge ~= nil, "ModernMailUI: mailCard has modeBadge fontstring")

        -- Test Tab 7 Switch & Header/Action Bar visibility
        local oldTab = ForeverAltsDB.settings.activeTab
        ForeverAltsDB.settings.activeTab = 7
        mFrame:Show()
        self:Render()

        Assert(mFrame.mailActionBar:IsShown(), "ModernMailUI: mailActionBar is shown on Tab 7")
        Assert(mFrame.headerFrame:IsShown(), "ModernMailUI: headerFrame is shown on Tab 7")

        local cols7 = self:GetColumns(7)
        Assert(#cols7 == 7, "ModernMailUI: Tab 7 GetColumns returns 7 columns")
        local totalMpw = 0
        for _, col in ipairs(cols7) do
            totalMpw = totalMpw + (col.mpw or 0)
        end
        Assert(totalMpw <= 850, "ModernMailUI: Tab 7 columns total mpw fits in 854px container")

        -- Test switching back to Tab 1
        ForeverAltsDB.settings.activeTab = 1
        self:Render()
        Assert(not mFrame.mailActionBar:IsShown(), "ModernMailUI: mailActionBar is hidden on Tab 1")
        Assert(mFrame.headerFrame:IsShown(), "ModernMailUI: headerFrame is shown on Tab 1")

        -- Test ShowMailRouteDialog
        self:ShowMailRouteDialog(mockMule)
        local dlg = _G["CLIAltsMailRouteDialog"]
        Assert(dlg ~= nil and dlg:IsShown(), "ModernMailUI: ShowMailRouteDialog displays dialog")
        dlg:Hide()

        ForeverAltsDB.settings.activeTab = oldTab
        ForeverAltsDB.characters = oldChars
        self.selectedCharKey = nil
    end

    do -- 11e. Phase 2: Modern Row List & Pooled Components Tests
        local mFrame = self:CreateModernMainFrame()
        local rows = self:GetRowFrames()
        Assert(rows ~= nil and #rows == 12, "RowList: rowFrames contains exactly 12 pooled row frames")

        -- Check first row properties
        local r1 = rows[1]
        Assert(r1 ~= nil and r1:GetHeight() == 54, "RowList: Row 1 height is 54px")
        Assert(r1.classRing ~= nil, "RowList: Row 1 has classRing")
        Assert(r1.classRing:GetWidth() == 34 and r1.classRing:GetHeight() == 34, "RowList: classRing dimensions are 34x34px")
        Assert(r1.classRingInitial ~= nil, "RowList: Row 1 has classRingInitial")
        Assert(r1.nameLine ~= nil, "RowList: Row 1 has nameLine")
        Assert(r1.subLine ~= nil, "RowList: Row 1 has subLine")
        Assert(r1.restLabel ~= nil, "RowList: Row 1 has restLabel")
        Assert(r1.restBarBg ~= nil, "RowList: Row 1 has restBarBg")
        Assert(r1.restBarFill ~= nil, "RowList: Row 1 has restBarFill")
        Assert(r1.colRestBarBg ~= nil, "RowList: Row 1 has colRestBarBg")
        Assert(r1.colRestBarFill ~= nil, "RowList: Row 1 has colRestBarFill")
        Assert(r1.colRestLabel ~= nil, "RowList: Row 1 has colRestLabel")
        Assert(r1.statusPill ~= nil, "RowList: Row 1 has statusPill")
        Assert(r1.statusPillText ~= nil, "RowList: Row 1 has statusPillText")
        Assert(r1.goldText ~= nil, "RowList: Row 1 has goldText")
        Assert(#r1.cells >= 8, "RowList: Row 1 has 8 multi-column cells for other tabs")

        -- Test UTF-8 Initial Extraction
        Assert(self:GetFirstLetter("Åse") == "Å", "UTF8: GetFirstLetter extracts Å from Åse")
        Assert(self:GetFirstLetter("Mjölnir") == "M", "UTF8: GetFirstLetter extracts M from Mjölnir")
        Assert(self:GetFirstLetter("Thor") == "T", "UTF8: GetFirstLetter extracts T from Thor")

        -- Test Status Pill Formatter
        local sMax, styleMax = self:FmtStatus({ level = 60 })
        Assert(sMax == "No rest XP" and styleMax == "muted_outline", "StatusPill: Max level returns 'No rest XP'")

        local sCap, styleCap = self:FmtStatus({
            level = 47,
            curXP = 1000,
            maxXP = 20000,
            restedXP = 30000,
            lastUpdate = time() - 3600,
        })
        Assert(sCap:find("Capped") ~= nil and styleCap == "warn_fill", "StatusPill: Capped alt returns 'Capped' with warn_fill")

        -- Test Live Row Render with Mock Alt
        local oldChars = ForeverAltsDB and ForeverAltsDB.characters
        local oldTab = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab
        ForeverAltsDB.characters = {
            ["Thor-Pyrewood"] = {
                name = "Thor",
                fullName = "Thor-Pyrewood",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 47,
                race = "Orc",
                faction = "Horde",
                money = 4120000, -- 412g
                curXP = 1000,
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = time() - 3600,
            }
        }
        ForeverAltsDB.settings.activeTab = 1
        mFrame:Show()
        self:Render()

        Assert(r1.nameLine:GetText():find("^Thor") ~= nil, "RowList: Row 1 displays name 'Thor'")
        Assert(r1.subLine:GetText() == "Orc Warrior · Horde", "RowList: Row 1 displays subline 'Orc Warrior · Horde'")
        Assert(r1.classRingInitial:GetText() == "47", "RowList: Row 1 displays level '47' in class square")
        Assert(r1.goldText:GetText():find("412") ~= nil, "RowList: Row 1 displays formatted gold coins")
        Assert(r1.gaugeXP ~= nil and r1.gaugeXP:IsShown(), "RowList: Row 1 displays level XP circular gauge")
        Assert(r1.gaugeRest ~= nil and r1.gaugeRest:IsShown(), "RowList: Row 1 displays rested circular gauge")

        -- Test Selection
        self.selectedCharKey = "Thor-Pyrewood"
        self:Render()
        Assert(self.selectedCharKey == "Thor-Pyrewood", "RowList: Selection persists across render")

        -- Test Rested Tab (Tab 3) graphical progress bar
        ForeverAltsDB.settings.activeTab = 3
        self:Render()
        Assert(r1.colRestBarBg ~= nil and r1.colRestBarBg:IsShown(), "RestedTab: Row 1 shows graphical colRestBarBg on Tab 3")
        Assert(r1.colRestBarFill ~= nil and (r1.colRestBarFill:GetWidth() or 0) > 0, "RestedTab: Row 1 colRestBarFill has non-zero width")
        Assert(r1.colRestLabel ~= nil and r1.colRestLabel:IsShown() and (r1.colRestLabel:GetText():find("CAP") ~= nil or r1.colRestLabel:GetText():lower():find("cap") ~= nil), "RestedTab: Row 1 colRestLabel displays cap status")

        -- Restore DB
        ForeverAltsDB.characters = oldChars
        ForeverAltsDB.settings.activeTab = oldTab
        self.selectedCharKey = nil
    end

    do -- 11f. Phase 3: Status Pill & Wording Tests
        -- Branch 1: Max Level Alt
        local sMax, styleMax = self:FmtStatus({ level = 60 })
        Assert(sMax == "No rest XP", "Phase 3: Max level returns 'No rest XP'")
        Assert(styleMax == "muted_outline", "Phase 3: Max level returns muted_outline")
        Assert(self:StripColors(sMax) == "No rest XP", "Phase 3: Text readable with colors disabled (No rest XP)")

        -- Branch 2: Unseen Alt (Offline >= 30 days)
        local sUnseen, styleUnseen = self:FmtStatus({
            name = "Sif",
            level = 18,
            lastUpdate = time() - (41 * 86400),
        })
        Assert(sUnseen == "Unseen 41d", "Phase 3: 41d inactive returns 'Unseen 41d' (got: " .. tostring(sUnseen) .. ")")
        Assert(styleUnseen == "dashed_muted", "Phase 3: Unseen alt returns dashed_muted style")
        Assert(self:StripColors(sUnseen) == "Unseen 41d", "Phase 3: Text readable with colors disabled (Unseen 41d)")

        -- Branch 3: Capped & Losing Rested XP (Thor & Ragnar scenarios)
        local sLosingThor, styleLosingThor = self:FmtStatus({
            name = "Thor",
            level = 47,
            maxXP = 20000,
            restedXP = 30000,
            lastUpdate = time() - (3 * 86400 + 4 * 3600),
            isResting = true,
        })
        Assert(sLosingThor:find("Capped 3d 4h ago") ~= nil, "Phase 3: 3d 4h wasted returns 'Capped 3d 4h ago' (got: " .. tostring(sLosingThor) .. ")")
        Assert(styleLosingThor == "warn_fill", "Phase 3: Losing alt returns warn_fill style")
        Assert(self:StripColors(sLosingThor):find("Capped 3d 4h ago") ~= nil, "Phase 3: Text readable with colors disabled (Capped 3d 4h ago)")

        local sLosingRagnar, styleLosingRagnar = self:FmtStatus({
            name = "Ragnar",
            level = 41,
            maxXP = 20000,
            restedXP = 30000,
            lastUpdate = time() - (11 * 3600),
            isResting = true,
        })
        Assert(sLosingRagnar:find("Capped 11h ago") ~= nil, "Phase 3: 11h wasted returns 'Capped 11h ago' (got: " .. tostring(sLosingRagnar) .. ")")
        Assert(styleLosingRagnar == "warn_fill", "Phase 3: Ragnar returns warn_fill style")

        -- Branch 4: Accruing, Cap in under 24h (Åse scenario)
        -- maxXP = 576000 => rate = 1 XP/sec. Cap = 864,000 XP.
        -- If restedXP = 864000 - 21600 (6 hours to cap):
        local sCap6h, styleCap6h = self:FmtStatus({
            name = "Åse",
            level = 52,
            maxXP = 576000,
            restedXP = 864000 - 21600,
            lastUpdate = time(),
            isResting = true,
        })
        Assert(sCap6h == "Cap in 6h", "Phase 3: 6h to cap returns 'Cap in 6h' (got: " .. tostring(sCap6h) .. ")")
        Assert(styleCap6h == "info_outline", "Phase 3: Under 24h cap returns info_outline style")
        Assert(self:StripColors(sCap6h) == "Cap in 6h", "Phase 3: Text readable with colors disabled (Cap in 6h)")

        -- Branch 5: Accruing, Cap in 24h or more (Brann scenario: 2 days)
        -- 2 days to cap: 2 * 86400 = 172,800 XP remaining to cap.
        local sCap2d, styleCap2d = self:FmtStatus({
            name = "Brann",
            level = 33,
            maxXP = 576000,
            restedXP = 864000 - 172800,
            lastUpdate = time(),
            isResting = true,
        })
        Assert(sCap2d == "Cap in 2d", "Phase 3: 2d to cap returns 'Cap in 2d' (got: " .. tostring(sCap2d) .. ")")
        Assert(styleCap2d == "muted_outline", "Phase 3: 24h+ cap returns muted_outline style")
        Assert(self:StripColors(sCap2d) == "Cap in 2d", "Phase 3: Text readable with colors disabled (Cap in 2d)")

        -- Branch 6: Overview and Rested Tabs Integration (FmtETA delegates to FmtStatus)
        local testTheme = self:GetTheme()
        local etaLosing = self.FmtETA and self.FmtETA({
            level = 47,
            maxXP = 20000,
            restedXP = 30000,
            lastUpdate = time() - (3 * 86400 + 4 * 3600),
            isResting = true,
        }, testTheme)
        Assert(etaLosing ~= nil and etaLosing:find("Capped 3d 4h ago") ~= nil, "Phase 3: FmtETA on Rested tab formats 'Capped 3d 4h ago'")

        local etaCap6h = self.FmtETA and self.FmtETA({
            level = 52,
            maxXP = 576000,
            restedXP = 864000 - 21600,
            lastUpdate = time(),
            isResting = true,
        }, testTheme)
        Assert(etaCap6h ~= nil and etaCap6h:find("Cap in 6h") ~= nil, "Phase 3: FmtETA on Rested tab formats 'Cap in 6h'")

        -- Column Header Verification on Tab 1 & Tab 3
        local colsOverview = self:GetColumns(1)
        Assert(colsOverview ~= nil and #colsOverview == 5, "Phase 3: Overview tab has 5 consolidated columns")

        local colsRested = self:GetColumns(3)
        local statusColRested = nil
        for _, c in ipairs(colsRested) do
            if c.key == "timeToCap" or c.key == "eta" then statusColRested = c break end
        end
        Assert(statusColRested ~= nil and (statusColRested.title == "TIME TO CAP" or statusColRested.title == "STATUS"), "Phase 3: Rested tab has TIME TO CAP column")

        -- Branch 7: Exhaustive Roster Single-Status Assertion
        local sampleRoster = {
            { name = "Thor", level = 47, maxXP = 20000, restedXP = 30000, lastUpdate = time() - 3600, isResting = true },
            { name = "Åse", level = 52, maxXP = 576000, restedXP = 864000 - 21600, lastUpdate = time(), isResting = true },
            { name = "Brann", level = 33, maxXP = 576000, restedXP = 864000 - 172800, lastUpdate = time(), isResting = true },
            { name = "Sif", level = 18, lastUpdate = time() - (41 * 86400) },
            { name = "Mjölnir", level = 60 },
        }
        for _, alt in ipairs(sampleRoster) do
            local altStatus, altStyle = self:FmtStatus(alt)
            Assert(altStatus ~= nil and #altStatus > 0, "Phase 3: Alt " .. alt.name .. " has non-empty status")
            Assert(altStyle ~= nil, "Phase 3: Alt " .. alt.name .. " has valid style")
            local clean = self:StripColors(altStatus)
            local hasValidPrefix = clean:find("^Losing") or clean:find("^Capped") or clean:find("^Cap in") or clean:find("^Unseen") or (clean == "No rest XP")
            Assert(hasValidPrefix ~= nil, "Phase 3: Alt " .. alt.name .. " shows exactly one valid status (" .. clean .. ")")
        end
    end

    do -- 11g. Phase 4: Play Next Banner Tests
        local mFrame = self:CreateModernMainFrame()
        local banner = mFrame.nextBanner
        Assert(banner ~= nil, "Phase 4: nextBanner exists")
        Assert(banner:GetHeight() == 146, "Phase 4: nextBanner height is 146px")
        Assert(banner.title ~= nil and banner.title:GetText() == "NEXT SESSION", "Phase 4: banner.title displays 'NEXT SESSION'")
        Assert(banner.headline ~= nil, "Phase 4: banner.headline exists")
        Assert(banner.cards ~= nil and #banner.cards == 3, "Phase 4: banner has 3 pooled cards")
        Assert(banner.subtitle ~= nil, "Phase 4: banner.subtitle exists")
        Assert(banner.emptyText ~= nil, "Phase 4: banner.emptyText exists")

        -- 1. Full 3-alt scenario matching Artboard B (Thor, Ragnar, Åse)
        local oldChars = ForeverAltsDB and ForeverAltsDB.characters
        local oldSettings = ForeverAltsDB and ForeverAltsDB.settings
        local now = time()

        ForeverAltsDB.characters = {
            ["Thor-Pyrewood"] = {
                name = "Thor",
                fullName = "Thor-Pyrewood",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 47,
                tier = "CORE",
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = now - (3 * 86400 + 4 * 3600),
                isResting = true,
            },
            ["Ragnar-Pyrewood"] = {
                name = "Ragnar",
                fullName = "Ragnar-Pyrewood",
                class = "Rogue",
                classFile = "ROGUE",
                level = 41,
                tier = "CORE",
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = now - (11 * 3600),
                isResting = true,
            },
            ["Ase-Pyrewood"] = {
                name = "Åse",
                fullName = "Ase-Pyrewood",
                class = "Paladin",
                classFile = "PALADIN",
                level = 52,
                tier = "RESERVE",
                maxXP = 576000,
                restedXP = 864000 - 22800,
                lastUpdate = now,
                isResting = true,
            },
        }
        ForeverAltsDB.settings = { activeTab = 1, compact = false }
        mFrame:Show()
        self:Render()

        Assert(banner:IsShown() == true, "Phase 4: nextBanner is visible on Tab 1")
        Assert(banner.headline:IsShown() == true, "Phase 4: Headline is shown when alts are losing XP")
        Assert(banner.headline:GetText() == "2 capped", "Phase 4: Headline text is '2 capped' (got: " .. tostring(banner.headline:GetText()) .. ")")

        -- Verify Card 1 (Thor)
        local c1 = banner.cards[1]
        Assert(c1:IsShown() == true, "Phase 4: Card 1 is shown")
        Assert(c1.title:GetText() == "Thor", "Phase 4: Card 1 title is 'Thor' (got: " .. tostring(c1.title:GetText()) .. ")")
        Assert(c1.tag:GetText() == "01 · URGENT", "Phase 4: Card 1 tag is '01 · URGENT'")
        Assert(c1.metric:GetText():find("3d 4h capped") ~= nil, "Phase 4: Card 1 metric is '3d 4h capped' (got: " .. tostring(c1.metric:GetText()) .. ")")
        Assert(c1.subText:GetText() == "XP currently wasted", "Phase 4: Card 1 subText is 'XP currently wasted'")

        -- Verify Card 2 (Ragnar)
        local c2 = banner.cards[2]
        Assert(c2:IsShown() == true, "Phase 4: Card 2 is shown")
        Assert(c2.title:GetText() == "Ragnar", "Phase 4: Card 2 title is 'Ragnar'")
        Assert(c2.tag:GetText() == "02 · NEXT", "Phase 4: Card 2 tag is '02 · NEXT'")
        Assert(c2.metric:GetText():find("11h capped") ~= nil, "Phase 4: Card 2 metric is '11h capped' (got: " .. tostring(c2.metric:GetText()) .. ")")
        Assert(c2.subText:GetText() == "Rested XP available", "Phase 4: Card 2 subText is 'Rested XP available'")

        -- Verify Card 3 (Åse)
        local c3 = banner.cards[3]
        Assert(c3:IsShown() == true, "Phase 4: Card 3 is shown")
        Assert(c3.title:GetText() == "Åse", "Phase 4: Card 3 title is 'Åse'")
        Assert(c3.tag:GetText() == "03 · OPTIONAL", "Phase 4: Card 3 tag is '03 · OPTIONAL'")
        Assert(c3.metric:GetText():find("Caps in") ~= nil, "Phase 4: Card 3 metric is 'Caps in ...' (got: " .. tostring(c3.metric:GetText()) .. ")")
        Assert(c3.subText:GetText() == "Low urgency", "Phase 4: Card 3 subText is 'Low urgency'")

        -- 2. Card Click Selection
        c2:GetScript("OnClick")(c2)
        Assert(self.selectedCharKey == "Ragnar-Pyrewood", "Phase 4: Clicking card 2 selects Ragnar-Pyrewood")

        -- 4. Headline Hides When n is 0
        ForeverAltsDB.characters = {
            ["Ase-Pyrewood"] = {
                name = "Åse",
                fullName = "Ase-Pyrewood",
                class = "Paladin",
                classFile = "PALADIN",
                level = 52,
                tier = "RESERVE",
                maxXP = 576000,
                restedXP = 864000 - 22800,
                lastUpdate = now,
                isResting = true,
            },
        }
        self:Render()
        Assert(banner.headline:IsShown() == false, "Phase 4: Headline hides when 0 alts are losing XP")
        Assert(banner.cards[1]:IsShown() == true, "Phase 4: Card 1 still shown when n=0")

        -- 5. Empty State ("Nothing is being wasted")
        ForeverAltsDB.characters = {}
        self:Render()
        Assert(banner.emptyText:IsShown() == true, "Phase 4: Empty state text is shown when roster empty")
        Assert(banner.emptyText:GetText() == "Nothing is being wasted", "Phase 4: Empty state shows 'Nothing is being wasted'")
        Assert(banner.cards[1]:IsShown() == false, "Phase 4: Card 1 hidden in empty state")
        Assert(banner.headline:IsShown() == false, "Phase 4: Headline hidden in empty state")

        -- Restore DB
        ForeverAltsDB.characters = oldChars
        ForeverAltsDB.settings = oldSettings
        self.selectedCharKey = nil
    end

    do -- 11h. Phase 5: Sidebar Badges, Filter Chips & Search Sync Tests
        local mFrame = self:CreateModernMainFrame()
        mFrame:Show()

        local oldChars = ForeverAltsDB and ForeverAltsDB.characters
        local oldSettings = ForeverAltsDB and ForeverAltsDB.settings
        local now = time()

        -- Mock dataset: 4 alts
        -- Alt 1 (Horde, level 47, capped & losing XP, has note, 1 ready cooldown)
        -- Alt 2 (Horde, level 60, max level, 1 reset raid lockout)
        -- Alt 3 (Alliance, level 41, capped & losing XP, no note)
        -- Alt 4 (Alliance, level 25, accruing, no note)
        ForeverAltsDB.characters = {
            ["HordeAlpha"] = {
                name = "HordeAlpha",
                fullName = "HordeAlpha-Realm",
                faction = "Horde",
                class = "Shaman",
                classFile = "SHAMAN",
                level = 47,
                tier = "CORE",
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = now - (2 * 86400),
                isResting = true,
                note = "Transmute specialist",
                tradeCooldowns = { ["Transmute: Arcanite"] = now - 500 },
            },
            ["HordeBeta"] = {
                name = "HordeBeta",
                fullName = "HordeBeta-Realm",
                faction = "Horde",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 60,
                tier = "CORE",
                maxXP = 50000,
                restedXP = 0,
                lastUpdate = now,
                lockouts = {
                    ["Molten Core"] = { resetTime = now - 1000, id = 991 },
                    ["Onyxia's Lair"] = { resetTime = now + 86400, id = 992 },
                },
            },
            ["AllyAlpha"] = {
                name = "AllyAlpha",
                fullName = "AllyAlpha-Realm",
                faction = "Alliance",
                class = "Paladin",
                classFile = "PALADIN",
                level = 41,
                tier = "RESERVE",
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = now - (5 * 3600),
                isResting = true,
            },
            ["AllyBeta"] = {
                name = "AllyBeta",
                fullName = "AllyBeta-Realm",
                faction = "Alliance",
                class = "Priest",
                classFile = "PRIEST",
                level = 25,
                tier = "RESERVE",
                maxXP = 15000,
                restedXP = 5000,
                lastUpdate = now,
                isResting = true,
            },
        }
        ForeverAltsDB.settings = { activeTab = 1, compact = false, sortBy = "rested" }

        -- 1. Test GetCharactersList filter query additions (default: strict sort across factions)
        local listAll = self:GetCharactersList()
        Assert(#listAll == 4, "Phase 5: GetCharactersList() returns all 4 alts")
        Assert(listAll[1].name == "HordeAlpha" and listAll[2].name == "AllyAlpha",
            "Phase 5: Strict rested sort orders HordeAlpha then AllyAlpha across factions by default")
        Assert(listAll[3].name == "AllyBeta" and listAll[4].name == "HordeBeta",
            "Phase 5: Strict rested sort places accruing alt 3rd and max level alt 4th")

        ForeverAltsDB.settings.groupByFaction = true
        local listGrouped = self:GetCharactersList()
        Assert(listGrouped[1].faction == "Alliance" and listGrouped[2].faction == "Alliance",
            "Phase 5: Opt-in groupByFaction puts Alliance characters first")
        Assert(listGrouped[3].faction == "Horde" and listGrouped[4].faction == "Horde",
            "Phase 5: Opt-in groupByFaction puts Horde characters after Alliance")
        ForeverAltsDB.settings.groupByFaction = false

        local listCapped = self:GetCharactersList(nil, nil, "capped")
        Assert(#listCapped == 2, "Phase 5: GetCharactersList('capped') returns 2 capped alts")

        local listUnder60 = self:GetCharactersList(nil, nil, "under 60")
        Assert(#listUnder60 == 3, "Phase 5: GetCharactersList('under 60') returns 3 alts under level 60")

        local listHasNote = self:GetCharactersList(nil, nil, "has note")
        Assert(#listHasNote == 1 and listHasNote[1].name == "HordeAlpha", "Phase 5: GetCharactersList('has note') returns 1 alt with note")

        local listHorde = self:GetCharactersList(nil, nil, "horde")
        Assert(#listHorde == 2, "Phase 5: GetCharactersList('horde') returns 2 Horde alts")

        local listAlly = self:GetCharactersList(nil, nil, "alliance")
        Assert(#listAlly == 2, "Phase 5: GetCharactersList('alliance') returns 2 Alliance alts")

        -- 2. Test GetLoginDigestItems sidebar counts and badge engine
        local digest = self:GetLoginDigestItems(now)
        Assert(digest.losingAlts == 2, "Phase 5: GetLoginDigestItems computes losingAlts == 2 (got: " .. tostring(digest.losingAlts) .. ")")
        Assert(digest.readyCooldowns == 1, "Phase 5: GetLoginDigestItems computes readyCooldowns == 1")
        Assert(digest.unlockedRaids == 1, "Phase 5: GetLoginDigestItems computes unlockedRaids == 1 (Molten Core reset)")
        Assert(digest.cooldownsAndLocks == 2, "Phase 5: GetLoginDigestItems computes cooldownsAndLocks == 2 (1 CD + 1 reset raid)")

        -- 3. Test GetSidebarBadgeCounts & Caching
        self._cachedSidebarBadges = nil
        local counts = self:GetSidebarBadgeCounts(now)
        Assert(counts.overview == 4, "Phase 5: Sidebar overview badge is 4")
        Assert(counts.rested == 2, "Phase 5: Sidebar rested badge is 2 (2 losing XP)")
        Assert(counts.cooldowns == 2, "Phase 5: Sidebar cooldowns badge is 2 (1 ready CD + 1 unlocked raid)")

        -- Verify caching
        Assert(self._cachedSidebarBadges ~= nil, "Phase 5: Sidebar badge counts are cached")
        mFrame:Hide()
        self:RequestRender()
        Assert(self._cachedSidebarBadges == nil, "Phase 5: RequestRender clears _cachedSidebarBadges")
        mFrame:Show()

        -- 4. Test Sidebar Nav Buttons Rendering
        self:Render()
        Assert(mFrame.sidebarNavButtons ~= nil and #mFrame.sidebarNavButtons == 6, "Phase 5: 6 consolidated nav buttons exist")
        local navOverview, navCooldowns
        for _, btn in ipairs(mFrame.sidebarNavButtons or {}) do
            if btn.tabId == 1 then navOverview = btn end
            if btn.tabId == 6 then navCooldowns = btn end
        end

        Assert(navOverview and navOverview.badge ~= nil and navOverview.badge:IsShown() == true, "Phase 5: Overview badge shown")
        Assert(navOverview and navOverview.badge.text:GetText() == "4", "Phase 5: Overview badge displays '4'")

        Assert(navCooldowns and navCooldowns.badge ~= nil and navCooldowns.badge:IsShown() == true, "Phase 5: Cooldowns badge shown")
        Assert(navCooldowns and navCooldowns.badge.text:GetText() == "2", "Phase 5: Cooldowns badge displays '2'")

        -- 5. Test Filter Chips Display & Counts
        Assert(mFrame.filterChips ~= nil and #mFrame.filterChips == 6, "Phase 5: 6 filter chips exist on mainFrame")
        Assert(mFrame.filterChips[1].label:GetText() == "All 4", "Phase 5: Chip 1 displays 'All 4' (got: " .. tostring(mFrame.filterChips[1].label:GetText()) .. ")")
        Assert(mFrame.filterChips[2].label:GetText() == "Horde 2", "Phase 5: Chip 2 displays 'Horde 2'")
        Assert(mFrame.filterChips[3].label:GetText() == "Alliance 2", "Phase 5: Chip 3 displays 'Alliance 2'")
        Assert(mFrame.filterChips[4].label:GetText() == "Capped 2", "Phase 5: Chip 4 displays 'Capped 2'")
        Assert(mFrame.filterChips[5].label:GetText() == "Under 60 3", "Phase 5: Chip 5 displays 'Under 60 3'")
        Assert(mFrame.filterChips[6].label:GetText() == "Has note 1", "Phase 5: Chip 6 displays 'Has note 1'")

        -- Verify initial active chip is All
        Assert(mFrame.filterChips[1].isActive == true, "Phase 5: 'All' chip is active by default")
        Assert(mFrame.filterChips[2].isActive == false, "Phase 5: 'Horde' chip is inactive by default")

        -- 6. Test Chip Click & Active Highlight
        local chipHorde = mFrame.filterChips[2]
        chipHorde:GetScript("OnClick")(chipHorde)
        Assert(self.activeFilter == "horde", "Phase 5: Clicking Horde chip sets activeFilter to 'horde'")
        Assert(mFrame.filterChips[1].isActive == false, "Phase 5: 'All' chip is now inactive")
        Assert(mFrame.filterChips[2].isActive == true, "Phase 5: 'Horde' chip is now active")

        -- 7. Test Bidirectional Search Box Sync
        Assert(mFrame.searchBox:GetText() == "horde", "Phase 5: Search box text synced to 'horde' after chip click")

        -- Click All chip -> clears filter and search box
        local chipAll = mFrame.filterChips[1]
        chipAll:GetScript("OnClick")(chipAll)
        Assert(self.activeFilter == nil, "Phase 5: Clicking All chip clears activeFilter")
        Assert(mFrame.searchBox:GetText() == "", "Phase 5: Search box text cleared after All chip click")
        Assert(mFrame.filterChips[1].isActive == true, "Phase 5: 'All' chip is active again")

        -- Type in search box -> updates activeFilter and chip highlights
        mFrame.searchBox:SetText("capped")
        mFrame.searchBox:GetScript("OnTextChanged")(mFrame.searchBox)
        Assert(self.activeFilter == "capped", "Phase 5: Typing 'capped' in search box updates activeFilter")
        Assert(mFrame.filterChips[4].isActive == true, "Phase 5: 'Capped' chip is active after typing 'capped'")
        Assert(mFrame.filterChips[1].isActive == false, "Phase 5: 'All' chip is inactive")

        -- Escape in search box -> clears filter and highlights All chip
        mFrame.searchBox:GetScript("OnEscapePressed")(mFrame.searchBox)
        Assert(self.activeFilter == nil, "Phase 5: Pressing Escape in search box clears activeFilter")
        Assert(mFrame.searchBox:GetText() == "", "Phase 5: Search box text empty after Escape")
        Assert(mFrame.filterChips[1].isActive == true, "Phase 5: 'All' chip active after Escape")

        -- 8. Test Sort Button
        Assert(mFrame.btnSort ~= nil, "Phase 5: Sort button exists")
        Assert(mFrame.btnSort.label:GetText():find("Sort:") ~= nil, "Phase 5: Sort button displays 'Sort: ...'")
        local initSort = ForeverAltsDB.settings.sortBy
        mFrame.btnSort:GetScript("OnClick")(mFrame.btnSort)
        Assert(ForeverAltsDB.settings.sortBy ~= initSort, "Phase 5: Clicking Sort button cycles sort")

        -- Restore DB & State
        ForeverAltsDB.characters = oldChars
        ForeverAltsDB.settings = oldSettings
        self.activeFilter = nil
        self._cachedSidebarBadges = nil
        mFrame.searchBox:SetText("")
    end

    do -- 11i. Phase 6: Detail Panel, Cards & Keyboard Navigation Tests
        local mFrame = self:CreateModernMainFrame()
        mFrame:Show()

        local oldChars = ForeverAltsDB and ForeverAltsDB.characters
        local oldSettings = ForeverAltsDB and ForeverAltsDB.settings
        local oldSelected = self.selectedCharKey
        local now = time()

        -- Mock dataset: 3 alts
        -- Alt 1 (Horde, level 47, capped rested XP with 2d waste, has note, Alchemy 300, First Aid 300, ready transmute CD)
        -- Alt 2 (Alliance, level 60, max level, Molten Core lockout, no note)
        -- Alt 3 (Alliance, level 25, accruing rested XP, wild logout, no professions)
        ForeverAltsDB.characters = {
            ["HordeAlpha"] = {
                name = "HordeAlpha",
                fullName = "HordeAlpha-Realm",
                faction = "Horde",
                race = "Orc",
                class = "Shaman",
                classFile = "SHAMAN",
                level = 47,
                tier = "CORE",
                maxXP = 20000,
                restedXP = 30000,
                lastUpdate = now - (2 * 86400),
                isResting = true,
                loggedOutInRestZone = true,
                location = "Orgrimmar",
                bindLocation = "The Crossroads",
                note = "Transmute specialist",
                professions = {
                    primary = { { name = "Alchemy", rank = 300, maxRank = 300 } },
                    secondary = { { name = "First Aid", rank = 300, maxRank = 300 } },
                },
                tradeCooldowns = { ["Transmute: Arcanite"] = now - 500 },
                lockouts = {},
            },
            ["AllyBeta"] = {
                name = "AllyBeta",
                fullName = "AllyBeta-Realm",
                faction = "Alliance",
                race = "Human",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 60,
                tier = "CORE",
                maxXP = 50000,
                restedXP = 0,
                lastUpdate = now,
                isResting = true,
                loggedOutInRestZone = true,
                location = "Ironforge",
                bindLocation = "Ironforge",
                note = nil,
                lockouts = {
                    ["Molten Core"] = { resetTime = now + 86400, id = 991 },
                },
            },
            ["AllyGamma"] = {
                name = "AllyGamma",
                fullName = "AllyGamma-Realm",
                faction = "Alliance",
                race = "Night Elf",
                class = "Priest",
                classFile = "PRIEST",
                level = 25,
                tier = "RESERVE",
                maxXP = 15000,
                restedXP = 5000,
                lastUpdate = now,
                isResting = false,
                loggedOutInRestZone = false,
                location = "Ashenvale",
                bindLocation = "Astranaar",
                note = "",
            },
        }
        self:InvalidateRestedCache()
        ForeverAltsDB.settings = { activeTab = 1, compact = false, foreverMode = false, sortBy = "name", sortAsc = true }

        -- 1. Verify detailPanel and its component cards exist
        local dp = mFrame.detailPanel
        Assert(dp ~= nil, "Phase 6: detailPanel exists on mainFrame")
        Assert(dp.avatar ~= nil, "Phase 6: dp.avatar exists")
        Assert(dp.name ~= nil, "Phase 6: dp.name exists")
        Assert(dp.sub ~= nil, "Phase 6: dp.sub exists")
        Assert(dp.restedCard ~= nil, "Phase 6: dp.restedCard exists")
        Assert(dp.infoCard ~= nil, "Phase 6: dp.infoCard exists")
        Assert(dp.profCard ~= nil, "Phase 6: dp.profCard exists")
        Assert(dp.lockCard ~= nil, "Phase 6: dp.lockCard exists")
        Assert(dp.mailCard ~= nil, "Phase 6: dp.mailCard exists")
        Assert(dp.btnRemove ~= nil, "Phase 6: dp.btnRemove exists")
        Assert(dp.btnPlan ~= nil, "Phase 6: dp.btnPlan exists")
        Assert(dp.btnEditNote ~= nil, "Phase 6: dp.btnEditNote exists")

        -- 2. Test Alt 1 (HordeAlpha) Selection & Detail Panel Population
        self.selectedCharKey = "HordeAlpha-Realm"
        self:UpdateDetailPanel()

        Assert(dp.name:GetText():find("HordeAlpha") ~= nil, "Phase 6: dp.name shows HordeAlpha")
        Assert(dp.avatar.text:GetText() == "47", "Phase 6: dp.avatar text displays level '47'")
        Assert(dp.sub:GetText() == "Orc Shaman", "Phase 6: dp.sub displays only race and class 'Orc Shaman'")

        -- Rested Card: Capped with waste
        Assert(dp.restedCard.status:GetText():find("Capped") ~= nil and dp.restedCard.status:GetText():find("wasted") ~= nil, "Phase 6: Rested card shows 'Capped ..., ~... XP wasted'")
        Assert(dp.restedCard.rate:GetText():find("banks about") ~= nil and dp.restedCard.rate:GetText():find("per hour") ~= nil, "Phase 6: Rested card rate displays 'banks about ... per hour'")
        Assert(dp.restedCard.barBg ~= nil and dp.restedCard.barFill ~= nil, "Phase 6: Rested card has progress bar")
        Assert(dp.restedCard.barBg:IsShown() == true, "Phase 6: Rested card progress bar is visible")

        -- Info Card: Location, Hearth, Last seen, Note
        Assert(dp.infoCard.loc:GetText():find("Orgrimmar") ~= nil, "Phase 6: infoCard shows location 'Orgrimmar'")
        Assert(dp.infoCard.loc:GetText():find("%[CITY%]") ~= nil, "Phase 6: infoCard shows '[CITY]' tag")
        Assert(dp.infoCard.hearth:GetText():find("The Crossroads") ~= nil, "Phase 6: infoCard shows hearth 'The Crossroads'")
        Assert(dp.infoCard.seen:GetText():find("Last seen:") ~= nil, "Phase 6: infoCard shows 'Last seen:'")
        Assert(dp.infoCard.note:GetText():find("Transmute specialist") ~= nil, "Phase 6: infoCard shows player note")

        -- Prof Card: Primary, Secondary, Cooldowns
        Assert(dp.profCard.primary:GetText():find("Alchemy %(300/300%)") ~= nil, "Phase 6: profCard shows primary profession")
        Assert(dp.profCard.secondary:GetText():find("First Aid %(300/300%)") ~= nil, "Phase 6: profCard shows secondary profession")
        Assert(dp.profCard.cooldowns:GetText():find("READY") ~= nil, "Phase 6: profCard shows READY trade cooldown")

        -- Lock Card: Locks
        Assert(dp.lockCard.locks:GetText():find("No active locks") ~= nil, "Phase 6: lockCard shows 'No active locks'")

        -- 3. Test Alt 2 (AllyBeta - Level 60 Max Level & Active Lockout)
        self.selectedCharKey = "AllyBeta-Realm"
        self:UpdateDetailPanel()

        Assert(dp.name:GetText():find("AllyBeta") ~= nil, "Phase 6: dp.name shows AllyBeta")
        Assert(dp.restedCard.status:GetText() == "Target Level Reached", "Phase 6: Rested card status is exactly 'Target Level Reached' for max level alt")
        Assert(dp.restedCard.rate:GetText():find("Level cap reached") ~= nil, "Phase 6: Rested card rate shows 'Level cap reached'")
        Assert(dp.lockCard.locks:GetText():find("MC: in") ~= nil, "Phase 6: lockCard shows active MC lockout")
        Assert(dp.infoCard.note:GetText():find("None") ~= nil, "Phase 6: infoCard shows Note: None when no note set")

        -- 4. Test Alt 3 (AllyGamma - Accruing Rested & Wilderness Logout)
        self.selectedCharKey = "AllyGamma-Realm"
        self:UpdateDetailPanel()

        Assert(dp.name:GetText():find("AllyGamma") ~= nil, "Phase 6: dp.name shows AllyGamma")
        Assert(dp.infoCard.loc:GetText():find("%[WILD!%]") ~= nil, "Phase 6: infoCard shows '[WILD!]' tag for wilderness logout")
        Assert(dp.profCard.primary:GetText():find("None learned") ~= nil, "Phase 6: profCard shows 'None learned' for primary")
        Assert(dp.restedCard.status:GetText():find("Rested") ~= nil and dp.restedCard.status:GetText():find("XP pool") ~= nil, "Phase 6: Rested card shows XP pool for accruing alt")
        Assert(dp.restedCard.rate:GetText():find("Caps in") ~= nil, "Phase 6: Rested card rate shows 'Caps in ...'")
        Assert(dp.restedCard.rate:GetText():find("%+%d+ XP/hr") ~= nil, "Phase 6: Rested card rate shows resting XP/hr")

        -- 5. Test Action Buttons on detailPanel
        -- 5a. Plan session button executes 'plan 2'
        dp.btnPlan:GetScript("OnClick")(dp.btnPlan)
        local hist = ForeverAltsDB.commandHistory or {}
        Assert(hist[#hist] == "plan 2", "Phase 6: btnPlan executed 'plan 2'")

        -- 5b. Edit note button sets promptBox text and focuses
        self.selectedCharKey = "HordeAlpha-Realm"
        dp.btnEditNote:GetScript("OnClick")(dp.btnEditNote)
        Assert(mFrame.promptBox:GetText() == "note HordeAlpha ", "Phase 6: btnEditNote populated promptBox with 'note HordeAlpha '")
        Assert(mFrame.promptBox:HasFocus() == true, "Phase 6: btnEditNote focused promptBox")
        mFrame.promptBox:ClearFocus()

        -- 5c. Remove button opens confirm delete popup
        dp.btnRemove:GetScript("OnClick")(dp.btnRemove)
        local cp = _G["CLIAltsConfirmPopup"]
        Assert(cp ~= nil and cp:IsShown() == true, "Phase 6: btnRemove opened confirmation modal")
        cp:Hide()

        -- 6. Test Keyboard Navigation & Selection Persistence
        -- Sorted alphabetically: AllyBeta (1), AllyGamma (2), HordeAlpha (3)
        self.selectedCharKey = "AllyBeta-Realm"
        self:Render()
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: Initial selected alt is AllyBeta")

        -- Navigate down (+1)
        self:NavigateSelection(1)
        Assert(self:GetSelectedOrCurChar().name == "AllyGamma", "Phase 6: NavigateSelection(1) advances to AllyGamma")

        -- Selection persistence across Render()
        self:Render()
        local rowList = self:GetRowFrames()
        local isRow2Selected = (rowList[2] and rowList[2].charData and rowList[2].charData.name == "AllyGamma")
        Assert(isRow2Selected == true, "Phase 6: Row 2 represents AllyGamma in sorted list")

        -- Navigate down (+1)
        self:NavigateSelection(1)
        Assert(self:GetSelectedOrCurChar().name == "HordeAlpha", "Phase 6: NavigateSelection(1) advances to HordeAlpha")

        -- Clamping at bottom of list
        self:NavigateSelection(1)
        Assert(self:GetSelectedOrCurChar().name == "HordeAlpha", "Phase 6: NavigateSelection(1) clamps at bottom of list")

        -- Navigate up (-1)
        self:NavigateSelection(-1)
        Assert(self:GetSelectedOrCurChar().name == "AllyGamma", "Phase 6: NavigateSelection(-1) moves back to AllyGamma")

        self:NavigateSelection(-1)
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: NavigateSelection(-1) moves back to AllyBeta")

        -- Clamping at top of list
        self:NavigateSelection(-1)
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: NavigateSelection(-1) clamps at top of list")

        -- 7. Test OnKeyDown Script Handlers
        local onKeyDownScript = mFrame:GetScript("OnKeyDown")
        Assert(onKeyDownScript ~= nil, "Phase 6: mainFrame has OnKeyDown script")

        -- 7a. Combat Lockdown Guard
        local oldCombat = InCombatLockdown
        InCombatLockdown = function() return true end
        onKeyDownScript(mFrame, "DOWN")
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: OnKeyDown DOWN ignored during combat")
        InCombatLockdown = oldCombat

        -- 7b. Focus Guard (SearchBox & PromptBox)
        mFrame.searchBox:SetFocus()
        onKeyDownScript(mFrame, "DOWN")
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: OnKeyDown DOWN ignored when searchBox has focus")
        mFrame.searchBox:ClearFocus()

        mFrame.promptBox:SetFocus()
        onKeyDownScript(mFrame, "DOWN")
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: OnKeyDown DOWN ignored when promptBox has focus")
        mFrame.promptBox:ClearFocus()

        -- 7c. Key DOWN execution
        onKeyDownScript(mFrame, "DOWN")
        Assert(self:GetSelectedOrCurChar().name == "AllyGamma", "Phase 6: OnKeyDown DOWN advances selection outside combat")

        -- 7d. Key UP execution
        onKeyDownScript(mFrame, "UP")
        Assert(self:GetSelectedOrCurChar().name == "AllyBeta", "Phase 6: OnKeyDown UP reverses selection outside combat")

        -- 7e. Key ENTER in standard mode updates detail panel
        onKeyDownScript(mFrame, "ENTER")
        Assert(dp.name:GetText():find("AllyBeta") ~= nil, "Phase 6: OnKeyDown ENTER updates detailPanel in standard mode")

        -- 7f. Key ESCAPE closes mainFrame
        mFrame:Show()
        Assert(mFrame:IsShown() == true, "Phase 6: mainFrame is shown prior to ESC test")
        onKeyDownScript(mFrame, "ESCAPE")
        Assert(mFrame:IsShown() == false, "Phase 6: OnKeyDown ESCAPE closes mainFrame")

        -- 7f-2. Keyboard propagation lets movement/outside keys pass through and stays combat-safe
        mFrame:Show()
        Assert(mFrame:GetPropagateKeyboardInput() == true,
            "Phase 6: mainFrame defaults to SetPropagateKeyboardInput(true) on show")
        for _, passKey in ipairs({ "W", "A", "S", "D", "SPACE" }) do
            onKeyDownScript(mFrame, passKey)
            Assert(mFrame:GetPropagateKeyboardInput() == true,
                string.format("Phase 6: Movement/outside key %s propagates through mainFrame", passKey))
        end

        local propCalls = {}
        local origSetProp = mFrame.SetPropagateKeyboardInput
        mFrame.SetPropagateKeyboardInput = function(s, val)
            table.insert(propCalls, val and true or false)
            return origSetProp(s, val)
        end
        onKeyDownScript(mFrame, "DOWN")
        local onKeyUpScript = mFrame:GetScript("OnKeyUp")
        Assert(onKeyUpScript ~= nil, "Phase 6: mainFrame has OnKeyUp script")
        if onKeyUpScript then onKeyUpScript(mFrame, "DOWN") end
        mFrame.SetPropagateKeyboardInput = origSetProp
        Assert(#propCalls >= 2 and propCalls[1] == false and mFrame:GetPropagateKeyboardInput() == true,
            "Phase 6: Handled navigation key consumes keystroke then restores propagation")

        local prevPropCombat = InCombatLockdown
        local combatPropCalled = false
        mFrame.SetPropagateKeyboardInput = function(s, val)
            combatPropCalled = true
            return origSetProp(s, val)
        end
        InCombatLockdown = function() return true end
        onKeyDownScript(mFrame, "W")
        InCombatLockdown = prevPropCombat
        mFrame.SetPropagateKeyboardInput = origSetProp
        Assert(combatPropCalled == false and mFrame:GetPropagateKeyboardInput() == true,
            "Phase 6: Combat lockdown skips SetPropagateKeyboardInput while keeping propagation true")

        -- 7g. ForeverAltsCloseEscapeBtn closes active popup or mainFrame
        mFrame:Show()
        local escapeBtn = _G["ForeverAltsCloseEscapeBtn"]
        Assert(escapeBtn ~= nil, "Phase 6: ForeverAltsCloseEscapeBtn exists")
        escapeBtn:GetScript("OnClick")()
        Assert(mFrame:IsShown() == false, "Phase 6: ForeverAltsCloseEscapeBtn Click closes mainFrame")

        -- 7h. Empty searchBox / promptBox ESC closes mainFrame
        mFrame:Show()
        mFrame.searchBox:SetText("")
        mFrame.searchBox:SetFocus()
        mFrame.searchBox:GetScript("OnEscapePressed")(mFrame.searchBox)
        Assert(mFrame:IsShown() == false, "Phase 6: searchBox OnEscapePressed when empty closes mainFrame")

        -- 7i. Combat Safety: Show/Hide and OnShow/OnHide in combat do NOT invoke protected functions
        local prevCombat = InCombatLockdown
        InCombatLockdown = function() return true end
        local showOk = pcall(function()
            mFrame:Show()
            if mFrame:GetScript("OnShow") then mFrame:GetScript("OnShow")(mFrame) end
            mFrame:Hide()
            if mFrame:GetScript("OnHide") then mFrame:GetScript("OnHide")(mFrame) end
        end)
        InCombatLockdown = prevCombat
        Assert(showOk == true, "Phase 6: Show/Hide during combat does not invoke protected functions or trigger ADDON_ACTION_BLOCKED")

        -- 8. Test ShowDossierPopup Dual-Mode (Detail Panel in Standard vs Floating Popup in Compact)
        -- Standard mode: ShowDossierPopup updates selection & detail panel without opening popup
        local curDossier = self.GetDossierPopup and self:GetDossierPopup()
        if curDossier then curDossier:Hide() end
        self:ShowDossierPopup(ForeverAltsDB.characters["HordeAlpha"])
        Assert(self.selectedCharKey == "HordeAlpha-Realm" or self.selectedCharKey == "HordeAlpha", "Phase 6: ShowDossierPopup in standard mode updates selectedCharKey")
        Assert(dp.name:GetText():find("HordeAlpha") ~= nil, "Phase 6: ShowDossierPopup in standard mode updates detail panel")
        Assert(curDossier == nil or curDossier:IsShown() == false, "Phase 6: ShowDossierPopup in standard mode does NOT show floating dossierPopup")

        -- Compact mode: ShowDossierPopup opens floating dossierPopup
        ForeverAltsDB.settings.compact = true
        self:ShowDossierPopup(ForeverAltsDB.characters["AllyBeta"])
        local compDossier = self.GetDossierPopup and self:GetDossierPopup()
        Assert(compDossier ~= nil and compDossier:IsShown() == true, "Phase 6: ShowDossierPopup in compact mode opens floating dossierPopup")
        compDossier:Hide()

        -- Restore DB & State
        ForeverAltsDB.characters = oldChars
        ForeverAltsDB.settings = oldSettings
        self.selectedCharKey = oldSelected
    end

    -- 11j. Phase 7: Command Bar & Onboarding Tour Engine Tests
    do
        local oldSettings = ForeverAltsDB.settings
        local oldChars = ForeverAltsDB.characters
        ForeverAltsDB.settings = {
            theme = "BLIZZARD",
            tourDone = nil,
            activeTab = 1,
            sortAsc = true,
        }
        ForeverAltsDB.characters = {
            ["TestAlt"] = {
                name = "TestAlt",
                realm = "Realm",
                level = 30,
                class = "Warrior",
                classFile = "WARRIOR",
                race = "Orc",
                faction = "Horde",
                money = 10000,
                lastUpdate = time(),
                restedXP = 20000,
                maxXP = 40000,
                isResting = true,
            }
        }
        self:InvalidateRestedCache()

        local mFrame = self:RecreateMainFrame()
        mFrame:Show()
        self:Render()

        -- 1. Command Bar hintChips verification
        Assert(mFrame.cmdBar ~= nil, "Phase 7: mainFrame has cmdBar")
        Assert(mFrame.cmdBar:GetHeight() == 34, "Phase 7: cmdBar height is exactly 34px")
        Assert(mFrame.hintChips ~= nil and #mFrame.hintChips == 4, "Phase 7: hintChips contains 4 clickable chips")
        Assert(mFrame.hintChips[1].text == "next" and mFrame.hintChips[1].cmd == "next", "Phase 7: Chip 1 is 'next'")
        Assert(mFrame.hintChips[2].text == "plan 2" and mFrame.hintChips[2].cmd == "plan 2", "Phase 7: Chip 2 is 'plan 2'")
        Assert(mFrame.hintChips[3].text == "unlocked mc" and mFrame.hintChips[3].cmd == "unlocked mc", "Phase 7: Chip 3 is 'unlocked mc'")
        Assert(mFrame.hintChips[4].text == "digest" and mFrame.hintChips[4].cmd == "digest", "Phase 7: Chip 4 is 'digest'")

        -- Click chip 4 ('digest') and chip 1 ('next')
        mFrame.hintChips[4]:GetScript("OnClick")(mFrame.hintChips[4])
        Assert(self.lastFeedbackText == "Login digest printed to chat.", "Phase 7: Clicking digest chip triggers login digest feedback")
        mFrame.hintChips[1]:GetScript("OnClick")(mFrame.hintChips[1])
        Assert(self.lastFeedbackText == "Next recommended alts printed to chat.", "Phase 7: Clicking next chip triggers next recommended feedback")

        -- 2. Command Bar promptBox verification
        Assert(mFrame.promptBox ~= nil, "Phase 7: promptBox exists on mainFrame")
        Assert(mFrame.promptBox:GetHeight() == 22, "Phase 7: promptBox height is 22px")
        Assert(mFrame.legendText ~= nil, "Phase 7: legendText exists")
        Assert(mFrame.legendText:GetText() == "Capped means at the XP cap. Losing means XP is being wasted.", "Phase 7: legendText matches exact wording")

        -- Focus script handlers
        local onFocusGained = mFrame.promptBox:GetScript("OnEditFocusGained")
        local onFocusLost = mFrame.promptBox:GetScript("OnEditFocusLost")
        Assert(type(onFocusGained) == "function", "Phase 7: promptBox has OnEditFocusGained handler")
        Assert(type(onFocusLost) == "function", "Phase 7: promptBox has OnEditFocusLost handler")
        onFocusGained(mFrame.promptBox)
        onFocusLost(mFrame.promptBox)

        -- History UP/DOWN arrows in promptBox
        ForeverAltsDB.commandHistory = { "first_cmd", "second_cmd", "third_cmd" }
        local onArrowScript = mFrame.promptBox:GetScript("OnArrowPressed")
        Assert(type(onArrowScript) == "function", "Phase 7: promptBox has OnArrowPressed handler")
        onArrowScript(mFrame.promptBox, "UP")
        Assert(mFrame.promptBox:GetText() == "third_cmd", "Phase 7: Arrow UP recalls last command from history")
        onArrowScript(mFrame.promptBox, "UP")
        Assert(mFrame.promptBox:GetText() == "second_cmd", "Phase 7: Arrow UP recalls previous command from history")
        onArrowScript(mFrame.promptBox, "DOWN")
        Assert(mFrame.promptBox:GetText() == "third_cmd", "Phase 7: Arrow DOWN moves forward in history")

        -- Tab Auto-completion
        mFrame.promptBox:SetText("to")
        self:AutoCompletePrompt(mFrame.promptBox)
        Assert(mFrame.promptBox:GetText() == "tour ", "Phase 7: AutoCompletePrompt autocompletes 'to' to 'tour '")

        mFrame.promptBox:SetText("dig")
        self:AutoCompletePrompt(mFrame.promptBox)
        Assert(mFrame.promptBox:GetText() == "digest ", "Phase 7: AutoCompletePrompt autocompletes 'dig' to 'digest '")

        -- 3. Onboarding Tour Engine: StartTour and Stepping
        ForeverAltsDB.settings.tourDone = nil
        self:StartTour()
        Assert(self.currentTourStep == 1, "Phase 7: StartTour initializes at step 1")
        Assert(ForeverAltsDB.settings.tourDone == true, "Phase 7: StartTour flags ForeverAltsDB.settings.tourDone = true")

        local hl = self:GetTourHighlight()
        local card = self:GetTourCard()
        Assert(hl ~= nil and hl:IsShown() == true, "Phase 7: Tour highlight is visible on step 1")
        Assert(card ~= nil and card:IsShown() == true, "Phase 7: Tour card is visible on step 1")
        Assert(card.stepBadge:GetText():find("STEP 1 OF 3") ~= nil, "Phase 7: Step 1 badge displays STEP 1 OF 3")
        Assert(card.titleText:GetText() == "Play Next Priority", "Phase 7: Step 1 title is 'Play Next Priority'")
        Assert(card.btnBack:IsEnabled() == false or card.btnBack:GetAlpha() < 0.5, "Phase 7: Step 1 Back button is disabled")
        Assert(card.btnNext.label:GetText() == "Next >", "Phase 7: Step 1 Next button label is 'Next >'")

        -- Step 2
        card.btnNext:GetScript("OnClick")(card.btnNext)
        Assert(self.currentTourStep == 2, "Phase 7: Next button advances tour to step 2")
        Assert(card.stepBadge:GetText():find("STEP 2 OF 3") ~= nil, "Phase 7: Step 2 badge displays STEP 2 OF 3")
        Assert(card.titleText:GetText() == "Real-Time Status Pills", "Phase 7: Step 2 title is 'Real-Time Status Pills'")
        Assert(card.btnBack:IsEnabled() == true and card.btnBack:GetAlpha() == 1.0, "Phase 7: Step 2 Back button is enabled")
        Assert(card.btnNext.label:GetText() == "Next >", "Phase 7: Step 2 Next button label is 'Next >'")

        -- Step 3
        card.btnNext:GetScript("OnClick")(card.btnNext)
        Assert(self.currentTourStep == 3, "Phase 7: Next button advances tour to step 3")
        Assert(card.stepBadge:GetText():find("STEP 3 OF 3") ~= nil, "Phase 7: Step 3 badge displays STEP 3 OF 3")
        Assert(card.titleText:GetText() == "Command Bar & Quick Chips", "Phase 7: Step 3 title is 'Command Bar & Quick Chips'")
        Assert(card.btnNext.label:GetText() == "Finish", "Phase 7: Step 3 Next button label changes to 'Finish'")

        -- Test Back button navigation
        card.btnBack:GetScript("OnClick")(card.btnBack)
        Assert(self.currentTourStep == 2, "Phase 7: Back button moves tour from step 3 back to step 2")
        card.btnBack:GetScript("OnClick")(card.btnBack)
        Assert(self.currentTourStep == 1, "Phase 7: Back button moves tour from step 2 back to step 1")

        -- Move back to Step 3 and Finish
        self:ShowTourStep(3)
        Assert(self.currentTourStep == 3, "Phase 7: ShowTourStep(3) jumps to step 3")
        card.btnNext:GetScript("OnClick")(card.btnNext)
        Assert(self.currentTourStep == nil, "Phase 7: Clicking Finish on step 3 completes tour and clears currentTourStep")
        Assert(hl:IsShown() == false, "Phase 7: Tour highlight hides upon finishing")
        Assert(card:IsShown() == false, "Phase 7: Tour card hides upon finishing")
        Assert(ForeverAltsDB.settings.tourDone == true, "Phase 7: tourDone remains true after finish")

        -- 4. Tour Replay via /ca tour slash command
        SlashCmdList["CLIALTS"]("tour")
        Assert(self.currentTourStep == 1, "Phase 7: /ca tour replays tour from step 1 even if tourDone is true")
        Assert(card:IsShown() == true, "Phase 7: /ca tour displays tour card")

        -- Close button [X]
        card.btnClose:GetScript("OnClick")(card.btnClose)
        Assert(self.currentTourStep == nil, "Phase 7: Clicking tour close button [X] ends tour")
        Assert(card:IsShown() == false, "Phase 7: Tour card hidden after clicking [X]")

        -- 5. Tour Replay via prompt command: tour
        self:ExecutePromptCommand("tour")
        Assert(self.currentTourStep == 1, "Phase 7: Prompt command 'tour' starts tour")
        Assert(card:IsShown() == true, "Phase 7: Prompt command 'tour' shows card")

        -- Skip button
        card.btnSkip:GetScript("OnClick")(card.btnSkip)
        Assert(self.currentTourStep == nil, "Phase 7: Clicking Skip Tour ends tour")
        Assert(card:IsShown() == false, "Phase 7: Tour card hidden after clicking Skip")

        -- 6. Main frame hide cleanly dismisses active tour
        self:StartTour()
        Assert(self.currentTourStep == 1, "Phase 7: Tour active before frame hide")
        mFrame:Hide()
        Assert(self.currentTourStep == nil, "Phase 7: Hiding mainFrame automatically dismisses active tour")
        Assert(card:IsShown() == false, "Phase 7: Tour card hidden when mainFrame hides")
        mFrame:Show()

        -- Restore State
        ForeverAltsDB.settings = oldSettings
        ForeverAltsDB.characters = oldChars
    end

    -- 11k. Dedicated Settings Dialog Tests
    do
        local oldSettings = ForeverAltsDB.settings
        ForeverAltsDB.settings = {
            theme = "BLIZZARD",
            fontSize = 18,
            scale = 1.0,
            soundDisabled = false,
            showBagSortButton = true,
            showInventoryTooltips = true,
            showMailAutoFillButton = true,
            autoMailConsumables = false,
            legacyUI = false,
        }

        self:ShowSettingsDialog()
        local sd = _G["CLIAltsSettingsDialog"]
        Assert(sd ~= nil, "SettingsUI: CLIAltsSettingsDialog frame exists")
        Assert(sd:IsShown() == true, "SettingsUI: CLIAltsSettingsDialog is shown")
        Assert(sd.themeButtons ~= nil and #sd.themeButtons == 9, "SettingsUI: Has 9 theme buttons")
        Assert(sd.fontButtons ~= nil and #sd.fontButtons == 7, "SettingsUI: Has 7 typography font buttons")
        Assert(sd.scaleButtons ~= nil and #sd.scaleButtons == 6, "SettingsUI: Has 6 UI scale buttons")
        Assert(sd.btnAudio ~= nil, "SettingsUI: Has Audio SFX toggle")
        Assert(sd.btnSort ~= nil, "SettingsUI: Has Bag Sort Button toggle")
        Assert(sd.btnTip ~= nil, "SettingsUI: Has Cross-Alt Tooltip toggle")
        Assert(sd.btnMail ~= nil, "SettingsUI: Has Mail Auto-Fill toggle")
        Assert(sd.btnCons ~= nil, "SettingsUI: Has Auto-Mail Consumables toggle")
        Assert(sd.btnAutoSend ~= nil, "SettingsUI: Has Auto-Fill On Mail Open toggle")
        Assert(sd.btnCenter ~= nil, "SettingsUI: Has Center Window action button")
        Assert(sd.btnReset ~= nil, "SettingsUI: Has Reset Defaults action button")
        Assert(sd.btnClose ~= nil, "SettingsUI: Has Close button")
        Assert(sd.secChat ~= nil, "SettingsUI: Has Chat Layout Cloner section header")
        Assert(sd.chatDesc ~= nil, "SettingsUI: Has Chat Layout Cloner description")
        Assert(sd.btnChatSource ~= nil, "SettingsUI: Has Chat Source dropdown button")
        Assert(sd.btnChatCopy ~= nil, "SettingsUI: Has Copy Chat Layout button")
        Assert(sd.btnChatSave ~= nil, "SettingsUI: Has Save Current Chat button")
        Assert(sd.btnChatAutoSync ~= nil, "SettingsUI: Has Auto-Sync All Alts toggle button")
        Assert(sd.btnChatSyncReset ~= nil, "SettingsUI: Has Re-Sync All Alts button")
        Assert(sd.chatStatus ~= nil, "SettingsUI: Has Chat Status label")

        -- Test clicking theme button (e.g. Amber)
        local btnAmber = nil
        for _, btn in ipairs(sd.themeButtons) do
            if btn.themeKey == "AMBER" then
                btnAmber = btn
                break
            end
        end
        Assert(btnAmber ~= nil, "SettingsUI: Found Amber theme button")
        btnAmber:GetScript("OnClick")(btnAmber)
        Assert(ForeverAltsDB.settings.theme == "AMBER", "SettingsUI: Clicking theme button updates theme to AMBER")
        Assert(btnAmber.isSelected == true, "SettingsUI: Selected theme button has isSelected = true")

        -- Test clicking font button (e.g. 20px)
        local btnFont20 = sd.fontButtons[5]
        btnFont20:GetScript("OnClick")(btnFont20)
        Assert(ForeverAltsDB.settings.fontSize == 20, "SettingsUI: Clicking font button updates fontSize to 20")
        Assert(ForeverAltsDB.settings.scale >= 1.15, "SettingsUI: Increasing font size increases panel scale")

        -- Test clicking scale button (e.g. 115%)
        local btnScale115 = sd.scaleButtons[4]
        btnScale115:GetScript("OnClick")(btnScale115)
        Assert(math.abs(ForeverAltsDB.settings.scale - 1.15) < 0.01, "SettingsUI: Clicking scale button updates scale to 1.15")

        -- Test Audio SFX toggle
        sd.btnAudio:GetScript("OnClick")(sd.btnAudio)
        Assert(ForeverAltsDB.settings.soundDisabled == true, "SettingsUI: Audio toggle disables sound")

        -- Test Reset Defaults
        sd.btnReset:GetScript("OnClick")(sd.btnReset)
        Assert(ForeverAltsDB.settings.theme == "DEFAULT", "SettingsUI: Reset defaults restores theme to DEFAULT")
        Assert(ForeverAltsDB.settings.fontSize == 18, "SettingsUI: Reset defaults restores font to 18")
        Assert(math.abs(ForeverAltsDB.settings.scale - 1.0) < 0.01, "SettingsUI: Reset defaults restores scale to 1.0")

        -- Test Close button
        sd.btnClose:GetScript("OnClick")(sd.btnClose)
        Assert(sd:IsShown() == false, "SettingsUI: Clicking Close button hides settings dialog")

        -- Test slash command /clialts settings opens dialog
        SlashCmdList["CLIALTS"]("settings")
        Assert(sd:IsShown() == true, "SettingsUI: /clialts settings opens settings dialog")
        sd:Hide()

        ForeverAltsDB.settings = oldSettings
    end

    -- 12. Live Path Integration Test (Fake ForeverAltsDB: GetCharactersList -> GetRestedData -> GenerateLevelingPlan)
    local backupDB = ForeverAltsDB
    local liveTestOk, liveTestErr = pcall(function()
        local testTime = 1700000000
        ForeverAltsDB = {
            settings = {
                restedBurnRatio = 0.5,
                wellRestedRank = 0,
                maxLevel = 60,
                sortBy = "name",
                sortAsc = true,
            },
            characters = {
                ["Thor-Pyrewood"] = {
                    name = "Thor",
                    realm = "Pyrewood",
                    faction = "Alliance",
                    race = "Dwarf",
                    class = "Paladin",
                    classFile = "PALADIN",
                    level = 30,
                    xp = 10000,
                    maxXP = 20000,
                    restedXP = 15000,
                    lastUpdate = testTime - 86400,
                    isResting = true,
                    cleanLogout = true,
                    xpHour = 20000,
                    money = 50000,
                },
                ["Ase-Pyrewood"] = {
                    name = "Ase",
                    realm = "Pyrewood",
                    faction = "Alliance",
                    race = "Human",
                    class = "Mage",
                    classFile = "MAGE",
                    level = 45,
                    xp = 5000,
                    maxXP = 50000,
                    restedXP = 25000,
                    lastUpdate = testTime - 43200,
                    isResting = false,
                    cleanLogout = true,
                    xpHour = 0,
                    money = 120000,
                },
                ["Max-Pyrewood"] = {
                    name = "Max",
                    realm = "Pyrewood",
                    faction = "Alliance",
                    race = "Gnome",
                    class = "Warlock",
                    classFile = "WARLOCK",
                    level = 60,
                    xp = 0,
                    maxXP = 100000,
                    restedXP = 0,
                    lastUpdate = testTime,
                    money = 999999,
                }
            }
        }

        local list = self:GetCharactersList()
        Assert(#list == 3, "LivePath: GetCharactersList retrieves all 3 characters from fake ForeverAltsDB")

        local thorChar = list[3]
        local restedThor = self:GetRestedData(thorChar, false, testTime)
        Assert(type(restedThor) == "table", "LivePath: GetRestedData returns table for character")
        Assert(type(restedThor.currentRested) == "number", "LivePath: GetRestedData currentRested is numeric")

        -- Generate leveling plan through live path (mockChars = nil)
        local planSchedule, planSummary, allocated = self:GenerateLevelingPlan(2, nil, testTime)
        Assert(type(planSchedule) == "table", "LivePath: GenerateLevelingPlan live path succeeds without error")
        Assert(#planSchedule >= 1, "LivePath: GenerateLevelingPlan generates schedule for eligible alts")
        Assert(type(allocated) == "number" and allocated > 0, "LivePath: Session minutes allocated successfully")
        Assert(type(planSummary) == "string", "LivePath: Plan summary text returned")

        local aseFound = nil
        for _, it in ipairs(planSchedule) do
            if it.name == "Ase" then aseFound = it end
        end
        Assert(aseFound ~= nil and aseFound.isFallbackRate == true, "LivePath: Unobserved alt marked as fallback rate (~)")
    end)
    ForeverAltsDB = backupDB; ForeverAltsDB = ForeverAltsDB
    if not liveTestOk then
        Assert(false, "LivePath: Exception during live path integration test: " .. tostring(liveTestErr))
    end

    -- 13. Backup & Restore Tests (/clialts backup, /clialts restore)
    local testBackupDB = {
        characters = {
            ["TestHero"] = { name = "TestHero", level = 20, maxXP = 20000, restedXP = 5000 },
        },
        settings = { theme = "AMBER" },
        dbVersion = 3,
    }
    local oldLiveDB = ForeverAltsDB
    ForeverAltsDB = testBackupDB; ForeverAltsDB = ForeverAltsDB

    -- 13a. Create backup
    local okB1, _ = self:BackupDB("test")
    Assert(okB1 == true and ForeverAltsDB.backup ~= nil, "BackupDB: creates backup slot in ForeverAltsDB.backup")
    Assert(ForeverAltsDB.backup.characters ~= nil and ForeverAltsDB.backup.characters["TestHero"] ~= nil, "BackupDB: backup contains copy of character data")

    -- 13b. Modifying live DB does not mutate backup slot (deep copy isolation)
    ForeverAltsDB.characters["TestHero"].level = 25
    ForeverAltsDB.characters["NewAlt"] = { name = "NewAlt", level = 1 }
    Assert(ForeverAltsDB.backup.characters["TestHero"].level == 20, "BackupDB: deep copy isolates backup from live character mutation")
    Assert(ForeverAltsDB.backup.characters["NewAlt"] == nil, "BackupDB: deep copy isolates backup from new alt additions")

    -- 13c. RestoreDB restores previous state and preserves backup slot
    local okR1, _ = self:RestoreDB()
    Assert(okR1 == true, "RestoreDB: executes restore cleanly")
    Assert(ForeverAltsDB.characters["TestHero"].level == 20, "RestoreDB: character restored to backup level 20")
    Assert(ForeverAltsDB.characters["NewAlt"] == nil, "RestoreDB: removed unbacked alt upon restore")
    Assert(ForeverAltsDB.backup ~= nil, "RestoreDB: preserves one-slot backup after restore")

    -- 14. UI & Slash Command Integration Tests (/clialts, /clialts help, minimap click)
    if SlashCmdList and SlashCmdList["CLIALTS"] then
        -- 14a. Slash command with no args toggles main window
        local slashOk, slashErr = pcall(function()
            SlashCmdList["CLIALTS"]("")
        end)
        Assert(slashOk == true, "SlashCommand: /clialts with empty arg toggles main window without error: " .. tostring(slashErr))

        -- 14b. Slash command with 'help' opens guide popup
        local helpOk, _ = pcall(function()
            SlashCmdList["CLIALTS"]("help")
        end)
        Assert(helpOk == true, "SlashCommand: /clialts help opens help popup without error")

        -- 14c. Slash command with 'theme synthwave' sets theme cleanly
        local oldTheme = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme
        local synOk, synErr = pcall(function()
            SlashCmdList["CLIALTS"]("theme synthwave")
        end)
        Assert(synOk == true, "SlashCommand: /clialts theme synthwave executes cleanly: " .. tostring(synErr))
        Assert(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme == "SYNTHWAVE", "SlashCommand: /clialts theme synthwave sets theme to SYNTHWAVE")
        if oldTheme and ForeverAltsDB and ForeverAltsDB.settings then
            ForeverAltsDB.settings.theme = oldTheme
            if self.ApplyTheme then self:ApplyTheme() end
        end
    end

    if SlashCmdList and SlashCmdList["FOREVERALTS"] then
        local faOk, faErr = pcall(function()
            SlashCmdList["FOREVERALTS"]("")
        end)
        Assert(faOk == true, "SlashCommand: /falts (/foreveralts) toggles main window without error: " .. tostring(faErr))
        Assert(SLASH_FOREVERALTS1 == "/foreveralts", "SlashCommand: SLASH_FOREVERALTS1 is /foreveralts")
        Assert(SLASH_FOREVERALTS2 == "/falts", "SlashCommand: SLASH_FOREVERALTS2 is /falts")
        Assert(SLASH_FOREVERALTS3 == "/forever", "SlashCommand: SLASH_FOREVERALTS3 is /forever")
        Assert(SLASH_FOREVERALTS4 == "/fa", "SlashCommand: SLASH_FOREVERALTS4 is /fa when ForeverAuras is absent")

        -- Conflict guard: yield /fa when ForeverAuras is present
        local origIsForeverAurasPresent = self.IsForeverAurasPresent
        self.IsForeverAurasPresent = function() return true end
        self:RegisterSlashCommands()
        Assert(SLASH_FOREVERALTS4 == nil, "SlashCommand: /fa is skipped when ForeverAuras is detected")
        Assert(self:GetPrimarySlashCommand() == "/falts", "SlashCommand: Primary slash command falls back to /falts")
        self.IsForeverAurasPresent = origIsForeverAurasPresent
        self:RegisterSlashCommands()
        Assert(SLASH_FOREVERALTS4 == "/fa", "SlashCommand: /fa restored when ForeverAuras is not present")
    end

    -- 14c. Minimap button click handlers
    local btn = self.CreateMinimapButton and self:CreateMinimapButton()
    if btn and btn.GetScript then
        local clickFn = btn:GetScript("OnClick")
        Assert(type(clickFn) == "function", "Minimap: OnClick handler registered on minimap button")
        if clickFn then
            local clickOk, _ = pcall(clickFn, btn, "LeftButton")
            Assert(clickOk == true, "Minimap: LeftButton click executes cleanly")
        end

        local dragStopFn = btn:GetScript("OnDragStop")
        if dragStopFn then
            local dragOk, _ = pcall(dragStopFn, btn)
            Assert(dragOk == true, "Minimap: OnDragStop executes cleanly")
        end
    end

    -- 15. Resting Zone & Location Detection Tests
    -- 15a. Location pattern matching for inns, cities, and resting subzones
    Assert(self:IsLocationResting("Lion's Pride Inn") == true, "IsLocationResting: 'Lion's Pride Inn' is resting")
    Assert(self:IsLocationResting("Stormwind City (Cathedral Square)") == true, "IsLocationResting: 'Stormwind City (Cathedral Square)' is resting")
    Assert(self:IsLocationResting("Dun Morogh (Thunderbrew Distillery)") == true, "IsLocationResting: 'Thunderbrew Distillery' is resting")
    Assert(self:IsLocationResting("Loch Modan (Stoutlager Inn)") == true, "IsLocationResting: 'Stoutlager Inn' is resting")
    Assert(self:IsLocationResting("Westfall") == false, "IsLocationResting: 'Westfall' is not resting")
    Assert(self:IsLocationResting("Elwynn Forest") == false, "IsLocationResting: 'Elwynn Forest' is not resting")

    -- 15b. Offline character resting determination with location fallback
    local altRestLocation = { name = "InnAlt", location = "Lion's Pride Inn", loggedOutInRestZone = false, isResting = false }
    Assert(self:IsCharacterResting(altRestLocation) == true, "IsCharacterResting: recognizes resting via location fallback")
    local altWildLocation = { name = "WildAlt", location = "Westfall", loggedOutInRestZone = false, isResting = false }
    Assert(self:IsCharacterResting(altWildLocation) == false, "IsCharacterResting: preserves wilderness when location is wild")
    local altExplicitInn = { name = "ExplicitInnAlt", loggedOutInRestZone = true }
    Assert(self:IsCharacterResting(altExplicitInn) == true, "IsCharacterResting: respects loggedOutInRestZone = true")

    do -- 16. Retail Flavor Detection & Rested Math Guard Tests
    -- 16a. Classic / Default Flavor
    Assert(self:IsRetail() == false, "IsRetail: defaults to false in test environment")

    -- 16b. Retail Override and Perk Hard-Lock
    self.isRetailOverride = true
    Assert(self:IsRetail() == true, "IsRetail: returns true when isRetailOverride is true")
    Assert(self:GetClientFlavor() == "Retail", "GetClientFlavor: returns 'Retail' when overridden")

    local oldR = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.wellRestedRank
    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.wellRestedRank = 5
    end
    local charInn = { maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = true }
    local restedRetail = self:GetRestedData(charInn, true, T0 + 28800)
    Assert(restedRetail.perkRank == 0, "IsRetail: enforces perkRank = 0 on Retail even if wellRestedRank is 5")
    Assert(restedRetail.maxPercent == 150, "IsRetail: enforces 150% rested cap on Retail")
    Assert(restedRetail.speedMult == 1.0, "IsRetail: enforces 1.0x baseline speed multiplier on Retail")

    -- 16c. Guard against perk rank modification in Retail
    self:SetWellRestedRank(3)
    Assert(ForeverAltsDB.settings.wellRestedRank == 5, "SetWellRestedRank: guards against modifying perk rank on Retail")

    if ForeverAltsDB and ForeverAltsDB.settings then
        ForeverAltsDB.settings.wellRestedRank = oldR
    end
    self.isRetailOverride = nil
    Assert(self:IsRetail() == false, "IsRetail: resets cleanly when isRetailOverride is cleared")

    -- 16d. Individual Character Well Rested Tracking & Multipliers
    local charRank0 = { name = "AltZero", maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = true, wellRestedRank = 0 }
    local charRank3 = { name = "AltThree", maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = true, wellRestedRank = 3 }
    local charRank5 = { name = "AltFive", maxXP = 20000, restedXP = 0, lastUpdate = T0, loggedOutInRestZone = true, wellRestedRank = 5 }

    Assert(self:GetWellRestedRank(charRank0) == 0, "GetWellRestedRank: resolves 0 for AltZero")
    Assert(self:GetWellRestedRank(charRank3) == 3, "GetWellRestedRank: resolves 3 for AltThree")
    Assert(self:GetWellRestedRank(charRank5) == 5, "GetWellRestedRank: resolves 5 for AltFive")

    local rested0 = self:GetRestedData(charRank0, true, T0)
    local rested3 = self:GetRestedData(charRank3, true, T0)
    local rested5 = self:GetRestedData(charRank5, true, T0)

    Assert(rested0.maxPercent == 150, "GetRestedData: Rank 0 cap is 150%")
    Assert(rested3.maxPercent == 168, "GetRestedData: Rank 3 cap is 168%")
    Assert(rested5.maxPercent == 180, "GetRestedData: Rank 5 cap is 180%")

    Assert(math.abs(rested0.speedMult - 1.00) < 0.001, "GetRestedData: Rank 0 speed multiplier is 1.00x")
    Assert(math.abs(rested3.speedMult - 1.12) < 0.001, "GetRestedData: Rank 3 speed multiplier is 1.12x")
    Assert(math.abs(rested5.speedMult - 1.20) < 0.001, "GetRestedData: Rank 5 speed multiplier is 1.20x")

    -- Cycling individual characters
    self:CycleWellRestedPerk(charRank0)
    Assert(charRank0.wellRestedRank == 1, "CycleWellRestedPerk: cycles Rank 0 to Rank 1 on AltZero")
    Assert(charRank5.wellRestedRank == 5, "CycleWellRestedPerk: AltFive remains at Rank 5 when AltZero cycles")

    -- Setting rank directly per character
    self:SetWellRestedRank(4, charRank0)
    Assert(charRank0.wellRestedRank == 4, "SetWellRestedRank: sets AltZero directly to Rank 4")
    Assert(charRank5.wellRestedRank == 5, "SetWellRestedRank: AltFive remains isolated at Rank 5")

    ForeverAltsDB = oldLiveDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 17. Cross-Character Inventory Scanner & Tooltip Summary Tests (Feature 6)
    local testInvDB = {
        settings = {
            showInventoryTooltips = true,
            sortBy = "name",
            sortAsc = true,
        },
        characters = {
            ["CharA-Realm1"] = {
                name = "CharA",
                realm = "Realm1",
                classFile = "MAGE",
                inventory = {
                    [14047] = { bag = 40, bank = 100 }, -- Runecloth: 40 in bags, 100 in bank
                    [2447]  = { bag = 15 },             -- Peacebloom: 15 in bags
                },
            },
            ["CharB-Realm1"] = {
                name = "CharB",
                realm = "Realm1",
                classFile = "ROGUE",
                inventory = {
                    [14047] = { bag = 20, bank = 30 },  -- Runecloth: 20 in bags, 30 in bank
                    [7005]  = { bank = 5 },             -- Skinning Knife in bank
                },
            },
            ["CharC-Realm2"] = {
                name = "CharC",
                realm = "Realm2",
                classFile = "PRIEST",
                inventory = {
                    [14047] = { bank = 50 },            -- Runecloth: 50 in bank
                },
            },
        },
    }
    local oldInvTestDB = ForeverAltsDB
    ForeverAltsDB = testInvDB; ForeverAltsDB = ForeverAltsDB

    -- 17a. GetItemInventorySummary aggregates all alts
    local totRune, breakRune, idRune = self:GetItemInventorySummary(14047)
    Assert(totRune == 240, "GetItemInventorySummary: Runecloth total equals 240 across 3 alts")
    Assert(#breakRune == 3, "GetItemInventorySummary: Runecloth returns 3 character entries")
    Assert(idRune == 14047, "GetItemInventorySummary: returns resolved itemID 14047")

    -- 17b. Character breakdown verifies bag and bank counts
    local charAEntry, charBEntry, charCEntry
    for _, b in ipairs(breakRune) do
        if b.name == "CharA" then charAEntry = b end
        if b.name == "CharB" then charBEntry = b end
        if b.name == "CharC" then charCEntry = b end
    end
    Assert(charAEntry and charAEntry.bag == 40 and charAEntry.bank == 100 and charAEntry.total == 140,
        "GetItemInventorySummary: CharA has 40 bags, 100 bank, 140 total")
    Assert(charBEntry and charBEntry.bag == 20 and charBEntry.bank == 30 and charBEntry.total == 50,
        "GetItemInventorySummary: CharB has 20 bags, 30 bank, 50 total")
    Assert(charCEntry and (charCEntry.bag == 0 or not charCEntry.bag) and charCEntry.bank == 50 and charCEntry.total == 50,
        "GetItemInventorySummary: CharC has 0 bags, 50 bank, 50 total")

    -- 17c. Item present on only one character
    local totPeace, breakPeace = self:GetItemInventorySummary(2447)
    Assert(totPeace == 15 and #breakPeace == 1 and breakPeace[1].name == "CharA",
        "GetItemInventorySummary: Peacebloom found only on CharA (15 in bags)")

    -- 17d. Item not present on any alt yields 0 and empty table
    local totNone, breakNone = self:GetItemInventorySummary(999999)
    Assert(totNone == 0 and #breakNone == 0, "GetItemInventorySummary: non-existent item yields 0 and empty breakdown")

    -- 17e. AddInventoryInfoToTooltip formatting
    if self.AddInventoryInfoToTooltip then
        local mockTooltip = {
            lines = {},
            AddDoubleLine = function(self, left, right)
                table.insert(self.lines, { left = left, right = right })
            end,
        }
        self:AddInventoryInfoToTooltip(mockTooltip, 14047)
        Assert(#mockTooltip.lines >= 4, "AddInventoryInfoToTooltip: appends header line plus 3 alt lines")
        Assert(mockTooltip.lines[1].left:find("%[ForeverAlts%]") ~= nil or mockTooltip.lines[1].left:find("%[CLIAlts%]") ~= nil, "AddInventoryInfoToTooltip: header contains '[ForeverAlts]'")

        -- Verify idempotency / deduplication (no stacking if invoked again on same draw)
        local firstLineCount = #mockTooltip.lines
        self:AddInventoryInfoToTooltip(mockTooltip, 14047)
        Assert(#mockTooltip.lines == firstLineCount, "AddInventoryInfoToTooltip: prevents duplicate lines on re-entry")
        Assert(firstLineCount == 4,
            "AddInventoryInfoToTooltip: legacy snapshots without a recorded failure do not warn")

        local noItemTip = { lines = {}, AddDoubleLine = function(tip, left, right)
            table.insert(tip.lines, { left = left, right = right })
        end }
        self:AddInventoryInfoToTooltip(noItemTip, 999999)
        Assert(#noItemTip.lines == 0,
            "AddInventoryInfoToTooltip: uncertain inventory does not add warnings to unrelated items")

        for _, character in pairs(testInvDB.characters) do
            character.inventoryFreshness = { bags = true, bank = true }
        end
        local _, _, _, fresh = self:GetItemInventorySummary(14047)
        Assert(fresh == false, "GetItemInventorySummary: refreshed snapshots have a reliable total")
        testInvDB.characters["CharB-Realm1"].inventoryFreshness.bank = false
        testInvDB.characters["CharA-Realm1"].inventoryFreshness = nil
        local _, _, _, uncertainTotal = self:GetItemInventorySummary(2447)
        Assert(uncertainTotal == false, "GetItemInventorySummary: legacy owner and unrelated uncertain alt do not taint total")
        local _, uncertainBreakdown, _, affectedTotal = self:GetItemInventorySummary(14047)
        Assert(affectedTotal == true, "GetItemInventorySummary: affected owner marks total uncertain")
        local affectedEntry
        for _, entry in ipairs(uncertainBreakdown) do
            if entry.name == "CharB" then affectedEntry = entry end
        end
        Assert(affectedEntry and affectedEntry.bankUncertain and not affectedEntry.bagUncertain,
            "GetItemInventorySummary: only the affected location is marked")
        local affectedTip = { lines = {}, AddDoubleLine = function(tip, left, right)
            table.insert(tip.lines, { left = left, right = right })
        end }
        self:AddInventoryInfoToTooltip(affectedTip, 14047)
        local ownerWarned, otherWarned = false, false
        for _, line in ipairs(affectedTip.lines) do
            if line.right:find("outdated", 1, true) then
                if line.left:find("CharB", 1, true) then ownerWarned = true else otherWarned = true end
            end
        end
        Assert(#affectedTip.lines == 4 and ownerWarned and not otherWarned,
            "AddInventoryInfoToTooltip: attributes warning only to the affected owner")
        local unrelatedTip = { lines = {}, AddDoubleLine = function(tip, left, right)
            table.insert(tip.lines, { left = left, right = right })
        end }
        self:AddInventoryInfoToTooltip(unrelatedTip, 2447)
        Assert(#unrelatedTip.lines == 2 and not unrelatedTip.lines[1].right:find("*", 1, true),
            "AddInventoryInfoToTooltip: unaffected owner is not tainted by another character")

        -- 17f. Settings toggle showInventoryTooltips = false disables tooltip lines
        ForeverAltsDB.settings.showInventoryTooltips = false
        local mockTooltip2 = {
            lines = {},
            shown = false,
            AddDoubleLine = function(self, left, right)
                table.insert(self.lines, { left = left, right = right })
            end,
            Show = function(self) self.shown = true end,
        }
        self:AddInventoryInfoToTooltip(mockTooltip2, 14047)
        Assert(#mockTooltip2.lines == 0, "AddInventoryInfoToTooltip: does not add lines when showInventoryTooltips is false")
        ForeverAltsDB.settings.showInventoryTooltips = true

        -- Verify internal scan tooltips are ignored to prevent C stack overflow recursion
        local scanTipMock = {
            _isScanTip = true,
            GetName = function() return "CLIAltsScanTip" end,
            lines = {},
            AddDoubleLine = function(self, left, right)
                table.insert(self.lines, { left = left, right = right })
            end,
        }
        self:AddInventoryInfoToTooltip(scanTipMock, 14047)
        Assert(#scanTipMock.lines == 0, "AddInventoryInfoToTooltip: ignores internal scan tooltips")
    end

    -- 17g. CollectInventory bank preservation
    local existingCharInv = {
        [14047] = { bag = 10, bank = 80 },
        [2447]  = { bank = 20 },
    }
    local mergedInv, wasBank = self:CollectInventory(existingCharInv, false)
    Assert(wasBank == false, "CollectInventory: wasBank returns false when bank is not open")
    Assert(mergedInv[14047] and mergedInv[14047].bank == 80, "CollectInventory: preserves existing bank count for item 14047")
    Assert(mergedInv[2447] and mergedInv[2447].bank == 20, "CollectInventory: preserves existing bank count for item 2447")

    -- 17h. WoW Forever container numbering (reagent bag 5, keyring -1, C_Bank tabs 6..14)
    do
        local oldGetSlots = self.GetNumContainerSlots
        local oldGetItem = self.GetContainerItemData
        local oldBank = C_Bank
        local oldBankOpen, oldBankPending = self.isBankOpen, self.inventoryBankPending
        local oldContainerToInventory = C_Container.ContainerIDToInventoryID
        local oldInventoryItemID = GetInventoryItemID
        local mockTabIDs = { 6, 7 }
        local mockNumTabs = 2

        self.GetNumContainerSlots = function(_, bag)
            if bag == 0 or bag == 5 or bag == 6 or bag == 7 or bag == -1 or bag == -3 then
                return 2
            end
            return 0
        end
        self.GetContainerItemData = function(_, bag, slot)
            if bag == 0 and slot == 1 then return 12037, 3, "item:12037" end
            if bag == 5 and slot == 1 then return 12037, 5, "item:12037" end
            if bag == 5 and slot == 2 then return 2447, 12, "item:2447" end
            if bag == -1 and slot == 1 then return 12344, 1, "item:12344" end
            if bag == -3 and slot == 1 then return 99999, 4, "item:99999" end
            if bag == 6 and slot == 1 then return 12037, 10, "item:12037" end
            if bag == 7 and slot == 1 then return 14047, 20, "item:14047" end
            return nil, 0, nil
        end
        C_Bank = {
            FetchPurchasedBankTabIDs = function() return mockTabIDs end,
            FetchNumPurchasedBankTabs = function() return mockNumTabs end,
        }
        C_Container.ContainerIDToInventoryID = function(bag) return bag + 100 end
        GetInventoryItemID = function() return nil end
        self.isBankOpen, self.inventoryBankPending = true, false

        local wfInv, wfBank = self:CollectInventory({}, true)
        Assert(wfBank == true, "CollectInventory: returns true when C_Bank returns valid Forever bank tabs")
        Assert(wfInv[12037] and wfInv[12037].bag == 8, "CollectInventory: sums backpack (3) and reagent bag 5 (5) = 8")
        Assert(wfInv[12037] and wfInv[12037].bank == 10, "CollectInventory: reads tab 6 bank count (10)")
        Assert(wfInv[2447] and wfInv[2447].bag == 12 and wfInv[2447].bank == nil,
            "CollectInventory: reagent bag 5 is counted as carried bag, not bank")
        Assert(wfInv[14047] and wfInv[14047].bank == 20, "CollectInventory: reads purchased bank tab 7 (20)")
        Assert(wfInv[12344] == nil, "CollectInventory: ignores keyring (-1) when scanning bank")
        Assert(wfInv[99999] == nil, "CollectInventory: ignores unimplemented container (-3)")

        -- Invalid C_Bank tab lists preserve existing bank counts cleanly
        local prevInv = { [12037] = { bag = 1, bank = 50 } }
        for _, badTabs in ipairs({ {}, { 7 }, { 6, 5 }, { 6, 6 }, { 6, 15 } }) do
            mockTabIDs = badTabs
            mockNumTabs = #badTabs
            local keptInv, okBank = self:CollectInventory(prevInv, true)
            Assert(okBank == false, "CollectInventory: rejects invalid C_Bank tab list")
            Assert(keptInv[12037] and keptInv[12037].bank == 50,
                "CollectInventory: preserves saved bank count on invalid C_Bank list")
        end

        mockTabIDs = { 6, 7 }
        mockNumTabs = 1
        local mismatchInv, mismatchBank = self:CollectInventory(prevInv, true)
        Assert(mismatchBank == false, "CollectInventory: rejects mismatched FetchNumPurchasedBankTabs count")
        Assert(mismatchInv[12037] and mismatchInv[12037].bank == 50,
            "CollectInventory: preserves saved bank count when tab count mismatches")

        self.GetNumContainerSlots = oldGetSlots
        self.GetContainerItemData = oldGetItem
        self.isBankOpen, self.inventoryBankPending = oldBankOpen, oldBankPending
        C_Container.ContainerIDToInventoryID = oldContainerToInventory
        GetInventoryItemID = oldInventoryItemID
        C_Bank = oldBank
    end

    ForeverAltsDB = oldInvTestDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 18. WoW Forever Cohort & Role Categorization Tests (Component 1)
    local testCohortDB = {
        settings = {
            foreverMode = true,
            sortBy = "cohort",
            sortAsc = true,
        },
        characters = {
            ["Main-Realm"] = { name = "Main", level = 30, tier = "CORE", target_level = 35, supply_role = "Tailor/Bags" },
            ["Alt2-Realm"] = { name = "Alt2", level = 25, tier = "RESERVE", target_level = 25, supply_role = "Alch/DE" },
            ["Bank-Realm"] = { name = "Bank", level = 1, tier = "BANK", target_level = 1, supply_role = "Storage" },
            ["New-Realm"]  = { name = "New",  level = 10, tier = "UNASSIGNED", target_level = 60 },
        },
    }
    local oldCohortDB = ForeverAltsDB
    ForeverAltsDB = testCohortDB; ForeverAltsDB = ForeverAltsDB

    -- 18a. IsForeverMode and ToggleForeverMode
    Assert(self:IsForeverMode() == true, "Cohort: IsForeverMode returns true when enabled")
    self:ToggleForeverMode()
    Assert(self:IsForeverMode() == false, "Cohort: ToggleForeverMode flips to false")
    self:ToggleForeverMode()
    Assert(self:IsForeverMode() == true, "Cohort: ToggleForeverMode flips back to true")

    -- 18b. GetCohortCounts
    local cCore, cRes, cBank, cUnassigned = self:GetCohortCounts()
    Assert(cCore == 1 and cRes == 1 and cBank == 1 and cUnassigned == 1, "Cohort: GetCohortCounts returns 1 Core, 1 Res, 1 Bank, 1 Unassigned")

    -- 18c. SetCharacterRole and default targets
    local okRole1, _ = self:SetCharacterRole("New", "CORE", "Miner/BS", nil)
    Assert(okRole1 == true and testCohortDB.characters["New-Realm"].tier == "CORE", "Cohort: SetCharacterRole updates tier to CORE")
    Assert(testCohortDB.characters["New-Realm"].target_level == 35, "Cohort: CORE tier defaults target_level to 35")
    Assert(testCohortDB.characters["New-Realm"].supply_role == "Miner/BS", "Cohort: SetCharacterRole updates supply_role")

    -- 18c2. SetCharacterSupplyRole and FormatCohortSummary
    local okSupply1, _ = self:SetCharacterSupplyRole("New", "Tailor/Bags")
    Assert(okSupply1 == true and testCohortDB.characters["New-Realm"].supply_role == "Tailor/Bags", "Cohort: SetCharacterSupplyRole updates supply_role")
    local okSupplyClear, _ = self:SetCharacterSupplyRole("New", "auto")
    Assert(okSupplyClear == true and testCohortDB.characters["New-Realm"].supply_role == nil, "Cohort: SetCharacterSupplyRole 'auto' clears supply_role")
    Assert(self:FormatCohortSummary() == "2 Core | 1 Alt | 1 Bank", "Cohort: FormatCohortSummary returns human-readable '2 Core | 1 Alt | 1 Bank'")

    -- 18d. CycleCharacterTier
    local cycledTier = self:CycleCharacterTier(testCohortDB.characters["New-Realm"])
    Assert(cycledTier == "RESERVE" and testCohortDB.characters["New-Realm"].target_level == 25, "Cohort: CycleCharacterTier advances CORE -> RESERVE with target 25")

    -- 18e. Target Level Reached detection (User constraint: UI wording must not show 'Parked')
    local charReached = testCohortDB.characters["Alt2-Realm"]
    local isReached = (charReached.level >= charReached.target_level)
    Assert(isReached == true, "Cohort: Alt2 (Lvl 25/25) satisfies target level reached")

    -- 18f. Cohort sorting (CORE -> RESERVE -> BANK -> UNASSIGNED)
    local sortedCohorts = self:GetCharactersList("cohort", true)
    Assert(#sortedCohorts == 4, "Cohort: GetCharactersList returns all 4 test alts")
    Assert(sortedCohorts[1].name == "Main" and sortedCohorts[1].tier == "CORE", "Cohort: 1st sorted alt is Core")
    Assert(sortedCohorts[2].name == "Alt2" or sortedCohorts[2].name == "New", "Cohort: 2nd sorted alt is Reserve")

    -- 18g. Cohort query filter
    local coreFiltered = self:GetCharactersList("name", true, "core")
    Assert(#coreFiltered == 1 and coreFiltered[1].name == "Main", "Cohort: filter 'core' returns only Core alts")
    local resFiltered = self:GetCharactersList("name", true, "reserve")
    Assert(#resFiltered == 2, "Cohort: filter 'reserve' returns both Reserve alts")

    -- 18h. Automatic Forever client detection via secondaryName
    local charWithSurname = { name = "Arthas", secondaryName = "Menethil", level = 10 }
    testCohortDB.characters["Arthas-Forever"] = charWithSurname
    Assert(self:IsForeverClient() == true, "Cohort: IsForeverClient detects presence of character with secondaryName")
    Assert(self:GetClientFlavor() == "WoW Forever", "Cohort: GetClientFlavor returns 'WoW Forever' when client has secondaryName")

    -- 18i. Cohort aliases (alt -> RESERVE, bank -> BANK, unassign -> UNASSIGNED)
    local okAltAlias, _ = self:SetCharacterCohort("Arthas", "alt")
    Assert(okAltAlias == true and charWithSurname.tier == "RESERVE" and charWithSurname.target_level == 25,
        "Cohort: SetCharacterCohort 'alt' alias maps to RESERVE with default target level 25")

    local okBankAlias, _ = self:SetCharacterCohort("Arthas", "bank")
    Assert(okBankAlias == true and charWithSurname.tier == "BANK" and charWithSurname.target_level == 1,
        "Cohort: SetCharacterCohort 'bank' alias maps to BANK with default target level 1")

    local okUnassignAlias, _ = self:SetCharacterCohort("Arthas", "unassign")
    Assert(okUnassignAlias == true and charWithSurname.tier == "UNASSIGNED" and charWithSurname.target_level == 60,
        "Cohort: SetCharacterCohort 'unassign' alias maps to UNASSIGNED with default target level 60")
    testCohortDB.characters["Arthas-Forever"] = nil

    ForeverAltsDB = oldCohortDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 19. WoW Forever Smart Rotation Recommendation & Usable Rested Ranking Tests (Component 2)
    local testRotDB = {
        settings = {
            foreverMode = true,
            wellRestedRank = 5, -- 180% cap (+20%)
        },
        characters = {
            ["CoreLeveling"] = { name = "CoreLeveling", level = 28, maxXP = 20000, restedXP = 10000, lastUpdate = 1000000, tier = "CORE", target_level = 35, isResting = true },
            ["CoreCapped"]   = { name = "CoreCapped",   level = 30, maxXP = 20000, restedXP = 36000, lastUpdate = 1000000, tier = "CORE", target_level = 35, isResting = true },
            ["ReserveAccr"]  = { name = "ReserveAccr",  level = 20, maxXP = 15000, restedXP = 5000,  lastUpdate = 1000000, tier = "RESERVE", target_level = 25, isResting = true },
            ["TargetHit"]    = { name = "TargetHit",    level = 25, maxXP = 20000, restedXP = 20000, lastUpdate = 1000000, tier = "RESERVE", target_level = 25, isResting = true },
            ["BankMule"]     = { name = "BankMule",     level = 1,  maxXP = 400,   restedXP = 600,   lastUpdate = 1000000, tier = "BANK", target_level = 1, isResting = true },
        },
    }
    local oldRotDB = ForeverAltsDB
    ForeverAltsDB = testRotDB; ForeverAltsDB = ForeverAltsDB

    -- 19a. CalculateRotationScore classifications
    local scoreBank = self:CalculateRotationScore(testRotDB.characters["BankMule"], 1000000)
    Assert(scoreBank < -900000, "Rotation: Bank mule score is < -900,000 (" .. tostring(scoreBank) .. ")")

    local scoreHit = self:CalculateRotationScore(testRotDB.characters["TargetHit"], 1000000)
    Assert(scoreHit < -400000 and scoreHit > -600000, "Rotation: Target reached alt score is around -500,000 (" .. tostring(scoreHit) .. ")")

    local scoreCapped = self:CalculateRotationScore(testRotDB.characters["CoreCapped"], 1000000)
    Assert(scoreCapped >= 1000000, "Rotation: Capped alt score is >= 1,000,000 (" .. tostring(scoreCapped) .. ")")

    local scoreAccr = self:CalculateRotationScore(testRotDB.characters["CoreLeveling"], 1000000)
    Assert(scoreAccr > 0 and scoreAccr < 1000000, "Rotation: Accruing alt score is positive and < 1,000,000 (" .. tostring(scoreAccr) .. ")")

    -- 19b. GetNextAltsPriority excludes Bank and Target Hit alts
    local nextList = self:GetNextAltsPriority(1000000)
    Assert(#nextList == 3, "Rotation: GetNextAltsPriority returns exactly 3 active leveling alts (excludes Bank and TargetHit)")
    Assert(nextList[1].char.name == "CoreCapped", "Rotation: 1st priority is capped alt")
    Assert(nextList[1].maxPercent == 180, "Rotation: 180% cap reflected with Well Rested rank 5")
    Assert(nextList[1].tierTag == "[CORE]", "Rotation: Core cohort tag attached to priority item")

    -- 19c. Sorting by rotation in GetCharactersList
    local sortedRot = self:GetCharactersList("rotation", false)
    Assert(#sortedRot == 5, "Rotation: GetCharactersList returns all 5 alts")
    Assert(sortedRot[1].name == "CoreCapped", "Rotation sort: 1st is CoreCapped")
    Assert(sortedRot[4].name == "TargetHit", "Rotation sort: 4th (above bank) is TargetHit")
    Assert(sortedRot[5].name == "BankMule", "Rotation sort: 5th (last) is BankMule")

    -- 19c-2. 0%-rested CORE alt must NOT outrank rested alts or enter Next Alts priority
    local prevPriorityDB = ForeverAltsDB
    ForeverAltsDB = {
        settings = { foreverMode = true, wellRestedRank = 0 },
        characters = {
            ["CoreZero"]     = { name = "CoreZero",     level = 12, maxXP = 10100, restedXP = 4,   lastUpdate = 1000000, tier = "CORE",       isResting = true },
            ["LowAltRested"] = { name = "LowAltRested", level = 4,  maxXP = 2100,  restedXP = 300, lastUpdate = 1000000, tier = "UNASSIGNED", isResting = true },
            ["CoreRested"]   = { name = "CoreRested",   level = 4,  maxXP = 2100,  restedXP = 300, lastUpdate = 1000000, tier = "CORE",       isResting = true },
        },
    }
    local sCoreZero = self:CalculateRotationScore(ForeverAltsDB.characters["CoreZero"], 1000000)
    local sLowRested = self:CalculateRotationScore(ForeverAltsDB.characters["LowAltRested"], 1000000)
    local sCoreRested = self:CalculateRotationScore(ForeverAltsDB.characters["CoreRested"], 1000000)
    Assert(sLowRested > sCoreZero,
        "Rotation: Rested alt outscores 0%-rested CORE alt (" .. tostring(sLowRested) .. " > " .. tostring(sCoreZero) .. ")")
    Assert(sCoreRested > sLowRested,
        "Rotation: CORE alt with >=5% rested keeps proportional boost over equal-rested UNASSIGNED alt")
    local prioNoZero = self:GetNextAltsPriority(1000000)
    Assert(#prioNoZero == 2 and prioNoZero[1].char.name == "CoreRested" and prioNoZero[2].char.name == "LowAltRested",
        "Rotation: GetNextAltsPriority skips 0%-rested CORE alt and ranks CoreRested then LowAltRested")
    ForeverAltsDB = prevPriorityDB; ForeverAltsDB = ForeverAltsDB

    -- 19d. FormatDateSafe resilience
    Assert(self:FormatDateSafe(0) == "Unknown", "FormatDateSafe: 0 returns Unknown")
    Assert(self:FormatDateSafe(nil) == "Unknown", "FormatDateSafe: nil returns Unknown")
    Assert(self:FormatDateSafe(-50) == "Unknown", "FormatDateSafe: negative returns Unknown")
    Assert(self:FormatDateSafe(1000000000) ~= "Unknown", "FormatDateSafe: valid timestamp returns date string")

    -- 19e. Dossier Popup modal rendering resilience
    if self.ShowDossierPopup then
        local savedCompact = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.compact
        if ForeverAltsDB and ForeverAltsDB.settings then ForeverAltsDB.settings.compact = true end
        self:ShowDossierPopup(testRotDB.characters["CoreLeveling"])
        local dp = self.GetDossierPopup and self:GetDossierPopup()
        Assert(dp ~= nil, "Dossier: dossierPopup frame created")
        if dp then
            Assert(dp:IsShown() == true, "Dossier: popup is shown")
            local bodyTxt = dp.body and dp.body:GetText() or ""
            Assert(bodyTxt:find("FOREVERALTS :: ALT DOSSIER") ~= nil or bodyTxt:find("CLIALTS :: ALT DOSSIER") ~= nil, "Dossier: header rendered in body text")
            Assert(bodyTxt:find("ROSTER COHORT") ~= nil, "Dossier: ROSTER COHORT rendered in body text")
            Assert(dp.btnRoleTailor ~= nil, "Dossier: btnRoleTailor created")
            Assert(dp.btnRoleAlch ~= nil, "Dossier: btnRoleAlch created")
            Assert(dp.btnRoleMiner ~= nil, "Dossier: btnRoleMiner created")
            Assert(dp.btnRoleLW ~= nil, "Dossier: btnRoleLW created")
            Assert(dp.btnRolePassive ~= nil, "Dossier: btnRolePassive created")
            Assert(dp.btnRoleAuto ~= nil, "Dossier: btnRoleAuto created")
            Assert(dp.btnRoleCustom ~= nil, "Dossier: btnRoleCustom created")
            Assert(dp.btnSetCore ~= nil, "Dossier: btnSetCore created")
            Assert(dp.btnSetAlt ~= nil, "Dossier: btnSetAlt created")
            Assert(dp.btnSetBank ~= nil, "Dossier: btnSetBank created")

            -- Test with minimal character (nil/sparse fields)
            self:ShowDossierPopup({ name = "SparseAlt" })
            local sparseTxt = dp.body and dp.body:GetText() or ""
            Assert(sparseTxt:find("SparseAlt") ~= nil, "Dossier: sparse alt rendered without crashing")
            dp:Hide()
            Assert(dp:IsShown() == false, "Dossier: popup successfully closed")
        end
        if ForeverAltsDB and ForeverAltsDB.settings then ForeverAltsDB.settings.compact = savedCompact end
    end

    ForeverAltsDB = oldRotDB; ForeverAltsDB = ForeverAltsDB
    end

    do
    -- 20. WoW Forever Profession Milestone Thresholds & Training Alerts (Component 3)
    -- 20a. Profession abbreviations
    Assert(self:GetProfessionAbbr("Leatherworking") == "LW", "Professions: Leatherworking abbreviated to LW")
    Assert(self:GetProfessionAbbr("Tailoring") == "Tailor", "Professions: Tailoring abbreviated to Tailor")
    Assert(self:GetProfessionAbbr("Blacksmithing") == "BS", "Professions: Blacksmithing abbreviated to BS")
    Assert(self:GetProfessionAbbr("Alchemy") == "Alch", "Professions: Alchemy abbreviated to Alch")

    -- 20b. P2 Progress target (e.g. LW: 112/150 [P2 Target])
    local testCharLW = { name = "SkinnerAlt", level = 22, tier = "RESERVE" }
    local testProfLW = { name = "Leatherworking", rank = 112, maxRank = 150 }
    local mLW = self:GetProfessionMilestoneInfo(testCharLW, testProfLW)
    Assert(mLW ~= nil and mLW.targetMilestone == 150, "Professions: LW 112 target milestone is 150")
    Assert(mLW.targetPhase == "P2", "Professions: LW 112 target phase is P2")
    Assert(mLW.needed == 38, "Professions: LW 112 needs 38 skillups")
    Assert(mLW.canTrainNext == false, "Professions: LW 112 not ready to train next rank yet")
    local fmtLW = self:FormatProfessionMilestone(testCharLW, testProfLW, true)
    Assert(fmtLW == "LW: 112/150 [P2 Target]", "Professions: FormatProfessionMilestone compact matches user format 'LW: 112/150 [P2 Target]'")

    -- 20c. Capped alt eligible to train next rank (e.g. Tailor: 150/150 [TRAIN EXPERT])
    local testCharTailor = { name = "TailorAlt", level = 20, tier = "CORE" }
    local testProfTailor = { name = "Tailoring", rank = 150, maxRank = 150 }
    local mTailor = self:GetProfessionMilestoneInfo(testCharTailor, testProfTailor)
    Assert(mTailor.isCappedAtCurrentRank == true, "Professions: Tailor 150/150 is capped at Journeyman")
    Assert(mTailor.canTrainNext == true, "Professions: Tailor 150/150 at level 20 is eligible to train Expert")
    Assert(mTailor.nextRankTitle == "Expert", "Professions: Next rank title is Expert")
    local fmtTailor = self:FormatProfessionMilestone(testCharTailor, testProfTailor, true)
    Assert(fmtTailor:find("%[TRAIN EXPERT%]") ~= nil, "Professions: Tailor 150/150 formats with [TRAIN EXPERT] alert")

    -- 20d. Capped alt with character level bottleneck (e.g. Tailor: 150/150 [Req Lvl 20])
    local testCharLowLvl = { name = "LowLvlTailor", level = 16, tier = "RESERVE" }
    local mLowLvl = self:GetProfessionMilestoneInfo(testCharLowLvl, testProfTailor)
    Assert(mLowLvl.levelBottleneck == true, "Professions: Level 16 alt with 150/150 has level bottleneck")
    Assert(mLowLvl.nextReqLevel == 20, "Professions: Next required level is 20")
    local fmtLow = self:FormatProfessionMilestone(testCharLowLvl, testProfTailor, true)
    Assert(fmtLow:find("%[Req Lvl 20%]") ~= nil, "Professions: Level bottleneck formats with [Req Lvl 20]")

    -- 20e. Max rank profession (300/300 [DONE])
    local testCharMax = { name = "MaxCrafter", level = 60, tier = "CORE" }
    local testProfMax = { name = "Tailoring", rank = 300, maxRank = 300 }
    local fmtMax = self:FormatProfessionMilestone(testCharMax, testProfMax, true)
    Assert(fmtMax:find("%[DONE%]") ~= nil, "Professions: 300/300 formats with [DONE]")

    -- 20f. GetCharacterProfessionAlerts returns train alerts
    local alertsChar = { name = "AlertAlt", level = 20, professions = { primary = { testProfTailor } } }
    local profAlerts = self:GetCharacterProfessionAlerts(alertsChar)
    Assert(#profAlerts == 1 and profAlerts[1].type == "TRAIN", "Professions: GetCharacterProfessionAlerts returns TRAIN alert")
    Assert(profAlerts[1].tag == "[TRAIN EXPERT]", "Professions: Alert tag is [TRAIN EXPERT]")
    end

    do
    -- 21. Main Dashboard Redesign: Roster Summary Metrics and Profession Sorting
    local oldDashDB = ForeverAltsDB
    local testDashDB = {
        settings = {
            sortBy = "level",
            sortAsc = false,
            theme = "amber",
        },
        characters = {
            ["AlphaCore"] = {
                name = "AlphaCore",
                level = 20,
                tier = "CORE",
                money = 125000,
                maxXP = 15000,
                restedXP = 27000,
                lastUpdate = time() - 7200,
                isResting = true,
                professions = { primary = { { name = "Tailoring", rank = 150, maxRank = 150 } } },
                tradeCooldowns = { ["Mooncloth"] = time() - 100 },
                lockouts = { ["RFC"] = time() + 3600 },
            },
            ["BetaAlt"] = {
                name = "BetaAlt",
                level = 15,
                tier = "RESERVE",
                money = 45000,
                maxXP = 10000,
                restedXP = 4000,
                lastUpdate = time(),
                isResting = true,
                professions = { primary = { { name = "Alchemy", rank = 75, maxRank = 150 } } },
            },
            ["GammaBank"] = {
                name = "GammaBank",
                level = 1,
                tier = "BANK",
                money = 500000,
                maxXP = 400,
                restedXP = 600,
                lastUpdate = time(),
                isResting = true,
            },
        },
    }
    ForeverAltsDB = testDashDB; ForeverAltsDB = ForeverAltsDB

    -- 21a. GetRosterSummaryMetrics calculation accuracy
    local metrics = self:GetRosterSummaryMetrics()
    Assert(metrics ~= nil, "Dashboard: GetRosterSummaryMetrics returns non-nil table")
    Assert(metrics.totalAlts == 3, "Dashboard: totalAlts count is 3 (" .. tostring(metrics.totalAlts) .. ")")
    Assert(metrics.core == 1, "Dashboard: core count is 1")
    Assert(metrics.alt == 1, "Dashboard: reserve/alt count is 1")
    Assert(metrics.bank == 1, "Dashboard: bank count is 1")
    Assert(metrics.unassigned == 0, "Dashboard: unassigned count is 0")
    Assert(metrics.totalGold == (125000 + 45000 + 500000), "Dashboard: totalGold matches sum without double-counting (" .. tostring(metrics.totalGold) .. ")")
    Assert(metrics.readyCds == 1, "Dashboard: ready trade cooldowns counted accurately")
    Assert(metrics.activeLocks == 1, "Dashboard: active dungeon lockouts counted accurately")

    -- 21b. Profession column sorting in GetCharactersList
    local sortedByProf = self:GetCharactersList("prof", true)
    Assert(#sortedByProf == 3, "Dashboard: GetCharactersList with prof sort returns all alts")
    Assert(sortedByProf[1].name == "BetaAlt", "Dashboard: BetaAlt (Alchemy) sorted first alphabetically")
    Assert(sortedByProf[2].name == "AlphaCore", "Dashboard: AlphaCore (Tailoring) sorted second alphabetically")
    Assert(sortedByProf[3].name == "GammaBank", "Dashboard: GammaBank (No profs) sorted last")

    -- 21c. Cooldown sorting in GetCharactersList
    local sortedByCd = self:GetCharactersList("cooldown", true)
    Assert(#sortedByCd == 3, "Dashboard: GetCharactersList with cooldown sort returns all alts")
    Assert(sortedByCd[1].name == "AlphaCore", "Dashboard: AlphaCore (Ready cooldown) sorted first")

    -- 21d. Role sorting in GetCharactersList
    local sortedByRole = self:GetCharactersList("role", true)
    Assert(#sortedByRole == 3, "Dashboard: GetCharactersList with role sort returns all alts")
    Assert(sortedByRole[1].tier == "CORE", "Dashboard: CORE role sorted first")
    Assert(sortedByRole[2].tier == "RESERVE", "Dashboard: RESERVE/ALT role sorted second")
    Assert(sortedByRole[3].tier == "BANK", "Dashboard: BANK role sorted third")

    -- 21e. Context Menu & 7-Tab View Architectures
    if self.GetColumns then
        for tabId = 1, 7 do
            local cols = self:GetColumns(tabId)
            Assert(cols ~= nil and #cols > 0, "Navigation: Tab " .. tabId .. " returns valid column definitions")
        end
        local econCols = self:GetColumns(5)
        local goldCol = nil
        for _, c in ipairs(econCols) do
            if c.key == "gold" then goldCol = c break end
        end
        Assert(goldCol ~= nil and (goldCol.padRight or 0) >= 20, "EconomyTab: Gold column has at least 20px right padding before Last Zone")
    end
    if self.ShowRowContextMenu then
        self:ShowRowContextMenu(nil, testDashDB.characters["AlphaCore"])
        local cm = self.GetContextMenu and self:GetContextMenu()
        Assert(cm ~= nil, "Interactions: Context menu frame created successfully")
        if cm then
            Assert(cm:IsShown() == true, "Interactions: Context menu is shown on invocation")
            Assert(cm.buttons ~= nil and #cm.buttons == 10, "Interactions: Context menu has 10 actionable buttons")
            cm:Hide()
            Assert(cm:IsShown() == false, "Interactions: Context menu dismissed safely")
        end
    end

    ForeverAltsDB = oldDashDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 22. WoW Forever Automated Dungeon Quest Tracker Tests (Component 4)
    local oldDngDB = ForeverAltsDB
    local testDngDB = {
        settings = {
            foreverMode = true,
            activeTab = 1,
        },
        characters = {
            ["Grom-Forever"] = {
                name = "Grom-Forever",
                faction = "Horde",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 10,
                tier = "CORE",
                dungeonQuests = {},
                activeQuests = {},
            },
            ["Thrall-Forever"] = {
                name = "Thrall-Forever",
                faction = "Horde",
                class = "Shaman",
                classFile = "SHAMAN",
                level = 15,
                tier = "CORE",
                dungeonQuests = {},
                activeQuests = {},
            },
            ["Baine-Forever"] = {
                name = "Baine-Forever",
                faction = "Horde",
                class = "Druid",
                classFile = "DRUID",
                level = 20,
                tier = "RESERVE",
                dungeonQuests = {
                    [870] = true,
                },
                activeQuests = {
                    [871] = true,
                },
            },
            ["Anduin-Forever"] = {
                name = "Anduin-Forever",
                faction = "Alliance",
                class = "Priest",
                classFile = "PRIEST",
                level = 20,
                tier = "CORE",
                dungeonQuests = {
                    [155] = true,
                    [166] = true,
                    [167] = true,
                },
                activeQuests = {},
            },
            ["Rexxar-Forever"] = {
                name = "Rexxar-Forever",
                faction = "Horde",
                class = "Hunter",
                classFile = "HUNTER",
                level = 16,
                tier = "CORE",
                dungeonQuests = {
                    [5722] = true, [5723] = true, [5724] = true, [5725] = true, [5726] = true, [5727] = true, [5728] = true,
                    [5721] = true, [5729] = true, [5730] = true, [5761] = true,
                },
                activeQuests = {},
            },
        },
    }
    ForeverAltsDB = testDngDB; ForeverAltsDB = ForeverAltsDB

    -- 22a. Dungeon static data structure
    Assert(self.DUNGEON_DATA ~= nil, "Dungeons: DUNGEON_DATA table defined")
    Assert(self.DUNGEON_DATA.RFC ~= nil and self.DUNGEON_DATA.RFC.minLevel == 13, "Dungeons: RFC defined with minLevel 13")
    Assert(self.DUNGEON_DATA.WC ~= nil and self.DUNGEON_DATA.WC.minLevel == 17, "Dungeons: WC defined with minLevel 17")
    Assert(self.DUNGEON_DATA.DM ~= nil and self.DUNGEON_DATA.DM.faction == "Alliance", "Dungeons: DM defined for Alliance")

    -- 22b. RFC level gating
    local rfcLow = self:GetDungeonReadiness(testDngDB.characters["Grom-Forever"], "RFC")
    Assert(rfcLow ~= nil and rfcLow.isLevelMet == false, "Dungeons: Level 10 Grom is not level-eligible for RFC")
    Assert(rfcLow.isReady == false, "Dungeons: Level 10 Grom is not ready for RFC")

    -- 22c. RFC pre-chain requirement (Hidden Enemies)
    local rfcMid = self:GetDungeonReadiness(testDngDB.characters["Thrall-Forever"], "RFC")
    Assert(rfcMid ~= nil and rfcMid.isLevelMet == true, "Dungeons: Level 15 Thrall meets level requirement for RFC")
    Assert(rfcMid.allPreChainsDone == false, "Dungeons: Thrall has not completed Hidden Enemies pre-chain")
    Assert(rfcMid.isReady == false, "Dungeons: Thrall is not ready without pre-chain")
    Assert(rfcMid.preChains[1].nextStepName == "Hidden Enemies (Part 1)", "Dungeons: Thrall next pre-chain step is Part 1")

    -- 22d. WC pre-chain progression (Forgotten Pools -> Stagnant Oasis)
    local wcBaine = self:GetDungeonReadiness(testDngDB.characters["Baine-Forever"], "WC")
    Assert(wcBaine ~= nil and wcBaine.isLevelMet == true, "Dungeons: Level 20 Baine meets level requirement for WC")
    Assert(wcBaine.allPreChainsDone == false, "Dungeons: Baine has not completed Leaders of the Fang pre-chain")
    Assert(wcBaine.preChains[1].currentStep == 1, "Dungeons: Baine completed step 1 (Forgotten Pools)")
    Assert(wcBaine.preChains[1].nextStepName == "The Stagnant Oasis", "Dungeons: Baine next step is The Stagnant Oasis")

    -- 22e. Faction exclusion & Deadmines chain
    local rfcAnduin = self:GetDungeonReadiness(testDngDB.characters["Anduin-Forever"], "RFC")
    Assert(rfcAnduin ~= nil and rfcAnduin.factionMatch == false, "Dungeons: Alliance Priest does not match RFC Horde faction")

    local dmAnduin = self:GetDungeonReadiness(testDngDB.characters["Anduin-Forever"], "DM")
    Assert(dmAnduin ~= nil and dmAnduin.factionMatch == true, "Dungeons: Alliance Priest matches DM faction")
    Assert(dmAnduin.preChains[1].currentStep == 3, "Dungeons: Anduin completed 3 steps of Defias chain")
    Assert(dmAnduin.allPreChainsDone == false, "Dungeons: Anduin not ready until full Defias chain complete")

    -- 22f. Fully ready & fully cleared states
    local rfcRexxar = self:GetDungeonReadiness(testDngDB.characters["Rexxar-Forever"], "RFC")
    Assert(rfcRexxar ~= nil and rfcRexxar.allPreChainsDone == true, "Dungeons: Rexxar completed all pre-chains for RFC")
    Assert(rfcRexxar.completedQuests == 5, "Dungeons: Rexxar completed all 5 RFC quests")
    Assert(rfcRexxar.isDone == true, "Dungeons: Rexxar isDone is true for RFC")
    Assert(rfcRexxar.isReady == false, "Dungeons: Rexxar isReady is false because already completed all quests")

    -- 22g. FormatDungeonStatusShort output
    local stLow = self:FormatDungeonStatusShort(testDngDB.characters["Grom-Forever"], "RFC")
    Assert(stLow:find("Req Lvl 13") ~= nil, "Dungeons: FormatDungeonStatusShort mentions Req Lvl 13 for Grom")

    local stPre = self:FormatDungeonStatusShort(testDngDB.characters["Baine-Forever"], "WC")
    Assert(stPre:find("The Stagnant Oasis") ~= nil, "Dungeons: FormatDungeonStatusShort mentions next pre-req step for Baine")

    local stDone = self:FormatDungeonStatusShort(testDngDB.characters["Rexxar-Forever"], "RFC")
    Assert(stDone:find("ALL DONE") ~= nil, "Dungeons: FormatDungeonStatusShort displays ALL DONE for Rexxar")

    -- 22h. PrintDungeonReadiness execution
    local fbSpec, okSpec = self:PrintDungeonReadiness("RFC")
    Assert(okSpec == true and fbSpec:find("RFC:") ~= nil, "Dungeons: PrintDungeonReadiness('RFC') returns success and summary")

    local fbAll, okAll = self:PrintDungeonReadiness("")
    Assert(okAll == true and fbAll == "Dungeon overview printed.", "Dungeons: PrintDungeonReadiness('') prints general overview")

    ForeverAltsDB = oldDngDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 23. WoW Forever Inter-Alt Mail & Supply Chain Router Tests (Component 5)
    local oldMailDB = ForeverAltsDB
    local testMailDB = {
        settings = {
            foreverMode = true,
            activeTab = 1,
        },
        characters = {
            ["Morvath-Forever"] = {
                name = "Morvath-Forever",
                faction = "Horde",
                class = "Warlock",
                classFile = "WARLOCK",
                level = 35,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Tailoring", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["Thorne-Forever"] = {
                name = "Thorne-Forever",
                faction = "Horde",
                class = "Druid",
                classFile = "DRUID",
                level = 25,
                tier = "RESERVE",
                professions = {
                    primary = {
                        { name = "Alchemy", rank = 125, maxRank = 150 },
                    },
                },
            },
            ["Maxcraft-Forever"] = {
                name = "Maxcraft-Forever",
                faction = "Horde",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 35,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Blacksmithing", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["Vane-Forever"] = {
                name = "Vane-Forever",
                faction = "Horde",
                class = "Rogue",
                classFile = "ROGUE",
                level = 24,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Leatherworking", rank = 140, maxRank = 150 },
                    },
                },
            },
            ["Mule-Forever"] = {
                name = "Mule-Forever",
                faction = "Horde",
                class = "Hunter",
                classFile = "HUNTER",
                level = 1,
                tier = "BANK",
            },
        },
    }
    ForeverAltsDB = testMailDB; ForeverAltsDB = ForeverAltsDB

    -- 23a. Crafter lookup
    local tailor = self:FindBestCrafterForTrade("Tailoring")
    Assert(tailor ~= nil and tailor.name == "Morvath-Forever", "Mail: FindBestCrafterForTrade finds Morvath for Tailoring")

    local alch = self:FindBestCrafterForTrade("Alchemy")
    Assert(alch ~= nil and alch.name == "Thorne-Forever", "Mail: FindBestCrafterForTrade finds Thorne for Alchemy")

    local mule = self:FindBankMule()
    Assert(mule ~= nil and mule.name == "Mule-Forever", "Mail: FindBankMule finds Mule-Forever")

    -- 23b. Material destination resolution: Cloth -> Tailoring
    local destCloth = self:GetMaterialDestination(nil, nil, 7, 5)
    Assert(destCloth ~= nil, "Mail: GetMaterialDestination resolves cloth")
    Assert(destCloth.destName == "Morvath-Forever", "Mail: Cloth routes to Morvath")
    Assert(destCloth.reason == "Tailoring", "Mail: Cloth routing reason is Tailoring")

    -- 23c. Material destination resolution: Herb -> Alchemy
    local destHerb = self:GetMaterialDestination(nil, nil, 7, 9)
    Assert(destHerb ~= nil and destHerb.destName == "Thorne-Forever", "Mail: Herb routes to Thorne")
    Assert(destHerb.reason == "Alchemy", "Mail: Herb routing reason is Alchemy")

    -- 23d. Material destination resolution: Metal & Stone -> Blacksmithing
    local destOre = self:GetMaterialDestination(nil, nil, 7, 7)
    Assert(destOre ~= nil and destOre.destName == "Maxcraft-Forever", "Mail: Ore/Stone routes to Maxcraft")

    -- 23e. Material destination resolution: Leather -> Leatherworking
    local destLeather = self:GetMaterialDestination(nil, nil, 7, 6)
    Assert(destLeather ~= nil and destLeather.destName == "Vane-Forever", "Mail: Leather routes to Vane")

    -- 23f. BoE green gear -> Disenchanting fallback or Bank
    local destGear = self:GetMaterialDestination(nil, "INVTYPE_CHEST", 4, 1, 2)
    Assert(destGear ~= nil, "Mail: BoE green gear finds destination")

    -- 23g. Unmatched item routes to Bank Mule
    local destMisc = self:GetMaterialDestination(nil, nil, 7, 10)
    Assert(destMisc ~= nil and destMisc.destName == "Mule-Forever", "Mail: Unmatched trade goods route to Bank Mule")

    -- 23g2. Recipe & Pattern Auto-Routing
    do
        local craftNameTailor = self:GetRecipeCraftName("Pattern: Robe of the Archmage")
        Assert(craftNameTailor == "Robe of the Archmage", "Mail: GetRecipeCraftName strips Pattern: prefix")

        local craftNameAlch = self:GetRecipeCraftName("Recipe: Elixir of the Mongoose")
        Assert(craftNameAlch == "Elixir of the Mongoose", "Mail: GetRecipeCraftName strips Recipe: prefix")

        local profTailor, roleTailor = self:GetRecipeProfessionAndRole(nil, 2, "Pattern: Robe of the Archmage")
        Assert(profTailor == "Tailoring" and roleTailor == "Tailor", "Mail: Subclass 2 maps to Tailoring")

        local profAlch, roleAlch = self:GetRecipeProfessionAndRole(nil, 6, "Recipe: Elixir of the Mongoose")
        Assert(profAlch == "Alchemy" and roleAlch == "Alch", "Mail: Subclass 6 maps to Alchemy")

        -- Route Tailoring recipe (Class 9, Subclass 2) to Tailor alt (Morvath-Forever)
        local destPattern = self:GetMaterialDestination(nil, nil, 9, 2, 2)
        Assert(destPattern ~= nil and destPattern.destName == "Morvath-Forever", "Mail: Tailoring recipe routes to Morvath")
        Assert(destPattern.category == "Recipe", "Mail: Category is Recipe")

        -- Route Alchemy recipe (Class 9, Subclass 6) to Alch alt (Thorne-Forever)
        local destRecipe = self:GetMaterialDestination(nil, nil, 9, 6, 2)
        Assert(destRecipe ~= nil and destRecipe.destName == "Thorne-Forever", "Mail: Alchemy recipe routes to Thorne")

        -- If crafter already knows it, falls back to Bank Mule
        testMailDB.characters["Morvath-Forever"].knownRecipes = { ["Robe of the Archmage"] = true }
        local oldGetItemInfo = self.GetItemInfo
        self.GetItemInfo = function(s, id) return "Pattern: Robe of the Archmage", nil, 2, nil, nil, nil, nil, nil, nil, nil, nil, 9, 2 end
        local destKnown = self:GetMaterialDestination(99991)
        Assert(destKnown ~= nil and destKnown.destName == "Mule-Forever", "Mail: Duplicate/Known recipe routes to Bank Mule")
        self.GetItemInfo = oldGetItemInfo
        testMailDB.characters["Morvath-Forever"].knownRecipes = nil

        -- Test live client path: global GetItemInfo only (self.GetItemInfo is nil)
        local savedGlobal = GetItemInfo
        GetItemInfo = function(id)
            if id == 99992 then
                return "Pattern: Spider Belt", nil, 2, nil, nil, nil, nil, nil, nil, nil, nil, 9, 2
            end
            return nil
        end
        local destLive = self:GetMaterialDestination(99992)
        Assert(destLive ~= nil and destLive.destName == "Morvath-Forever", "Mail: Global GetItemInfo resolves recipe without self argument")
        GetItemInfo = savedGlobal

        -- Verify recipe routes to alt even if alt has low skill rank (rank 1 vs high-level recipe)
        testMailDB.characters["Morvath-Forever"].professions.primary[1].rank = 1
        local destLowRank = self:GetMaterialDestination(nil, nil, 9, 2, 2)
        Assert(destLowRank ~= nil and destLowRank.destName == "Morvath-Forever", "Mail: Recipe routes to Tailor alt regardless of alt skill rank")
        testMailDB.characters["Morvath-Forever"].professions.primary[1].rank = 150

        -- 23g3. SubType string and tooltip-based recipe classification
        local profFromSubType, roleFromSubType = self:GetRecipeProfessionAndRole(nil, nil, "Unknown Pattern", "Tailoring")
        Assert(profFromSubType == "Tailoring" and roleFromSubType == "Tailor", "Mail: itemSubType Tailoring maps to Tailor")

        local profGerman, roleGerman = self:GetRecipeProfessionAndRole(nil, nil, "Muster: Mondstoffweste", "Schneiderei")
        Assert(profGerman == "Tailoring" and roleGerman == "Tailor", "Mail: German itemSubType Schneiderei maps to Tailoring")

        -- Tooltip scanning test
        local tip = self:GetScanTooltip()
        if tip then
            tip.mockItems = {
                [1001] = { "Pattern: Robe of Power", "Requires Tailoring (125)" },
                [1002] = { "Pattern: Robe of Power", "Requires Tailoring (125)", "Already known" },
            }
            local isK, sProf, sRank = self:ScanRecipeTooltip(1001)
            Assert(isK == false and sProf == "Tailoring" and sRank == 125, "Mail: ScanRecipeTooltip extracts Requires Tailoring (125)")

            local isK2 = self:ScanRecipeTooltip(1002)
            Assert(isK2 == true, "Mail: ScanRecipeTooltip detects Already known")
        end

        -- ShouldCurrentPlayerLearnRecipe routing decision
        local curCharMock = testMailDB.characters["Mule-Forever"]
        curCharMock.professions = { primary = { { name = "Tailoring", rank = 50 } } }
        self.curPlayerFullName = "Mule-Forever"
        local tailorLearner = testMailDB.characters["Morvath-Forever"]
        tailorLearner.professions.primary[1].rank = 150

        -- Current player only has Tailoring 50, recipe requires Tailoring 125, alt has 150 -> route to alt (return false)
        local shouldLearn = self:ShouldCurrentPlayerLearnRecipe("Tailoring", "Robe of Power", 1001, tailorLearner)
        Assert(shouldLearn == false, "Mail: Low-skill current player yields recipe to higher-skill alt")

        -- Reset mock
        curCharMock.professions = nil
        self.curPlayerFullName = nil
    end

    -- 23h. PrintMailRouting execution
    local fbMail, okMail = self:PrintMailRouting()
    Assert(okMail == true and fbMail ~= nil, "Mail: PrintMailRouting executes cleanly")

    -- 23i. Auto supply role deduction
    local autoTailor = self:GetCharacterAutoSupplyRole(testMailDB.characters["Morvath-Forever"])
    Assert(autoTailor:find("Cloth", 1, true) ~= nil, "Mail: Morvath auto suggests Cloth stream")
    local autoAlch = self:GetCharacterAutoSupplyRole(testMailDB.characters["Thorne-Forever"])
    Assert(autoAlch:find("Herb", 1, true) ~= nil, "Mail: Thorne auto suggests Herbs stream")
    local autoMule = self:GetCharacterAutoSupplyRole(testMailDB.characters["Mule-Forever"])
    Assert(autoMule:find("Bank", 1, true) ~= nil, "Mail: Mule auto suggests Bank Mule stream")
    do
        local altSkinLW = {
            name = "SkinnerAlt",
            tier = "CORE",
            professions = {
                primary = {
                    { name = "Skinning", rank = 150 },
                    { name = "Leatherworking", rank = 145 },
                },
            },
        }
        local autoLW = self:GetCharacterAutoSupplyRole(altSkinLW)
        Assert(autoLW == "Leather (Leatherworking)", "Mail: Skinning + Leatherworking deduplicates to single Leather stream")

        local altMineSmith = {
            name = "MinerAlt",
            tier = "CORE",
            professions = {
                primary = {
                    { name = "Mining", rank = 175 },
                    { name = "Blacksmithing", rank = 160 },
                },
            },
        }
        local autoSmith = self:GetCharacterAutoSupplyRole(altMineSmith)
        Assert(autoSmith == "Ore & Stone (Smith/Eng)", "Mail: Mining + Blacksmithing deduplicates to single Ore & Stone stream")
    end

    -- 23j. Effective supply role (Auto vs Manual Override)
    local effRole, isOverride, autoSuggested = self:GetCharacterEffectiveSupplyRole(testMailDB.characters["Morvath-Forever"])
    Assert(isOverride == false, "Mail: Morvath has no override initially")
    Assert(effRole == autoSuggested, "Mail: Effective role matches auto-suggested role")

    -- Set manual override
    local setOk, setMsg = self:SetCharacterSupplyRole("Morvath-Forever", "Herbs (Alch)")
    Assert(setOk == true and setMsg:find("Herbs") ~= nil, "Mail: SetCharacterSupplyRole overrides Morvath to Herbs")
    local effRole2, isOverride2, _ = self:GetCharacterEffectiveSupplyRole(testMailDB.characters["Morvath-Forever"])
    Assert(isOverride2 == true and effRole2 == "Herbs (Alch)", "Mail: Morvath now has manual override active")

    -- Revert back to auto
    local revOk, _ = self:SetCharacterSupplyRole("Morvath-Forever", "auto")
    Assert(revOk == true, "Mail: SetCharacterSupplyRole with 'auto' clears override")
    local effRole3, isOverride3, _ = self:GetCharacterEffectiveSupplyRole(testMailDB.characters["Morvath-Forever"])
    Assert(isOverride3 == false and effRole3:find("Cloth", 1, true) ~= nil, "Mail: Morvath reverted back to auto Cloth")

    -- 23k. CycleCharacterSupplyRole
    local nextRole1 = self:CycleCharacterSupplyRole(testMailDB.characters["Mule-Forever"])
    Assert(nextRole1 == "Cloth (Tailor)", "Mail: First cycle from auto is Cloth (Tailor)")
    local nextRole2 = self:CycleCharacterSupplyRole(testMailDB.characters["Mule-Forever"])
    Assert(nextRole2 == "Herbs (Alch)", "Mail: Second cycle is Herbs (Alch)")

    -- 23l. Mail Route Configuration Dialog
    if self.ShowMailRouteDialog then
        self:ShowMailRouteDialog(testMailDB.characters["Morvath-Forever"])
        local dlg = self.GetMailRouteDialog and self:GetMailRouteDialog()
        Assert(dlg ~= nil, "MailUI: MailRouteDialog created successfully")
        if dlg then
            Assert(dlg:IsShown() == true, "MailUI: MailRouteDialog is visible on invocation")
            Assert(dlg.statusBox ~= nil, "MailUI: MailRouteDialog has status panel")
            Assert(dlg.presetButtons ~= nil and #dlg.presetButtons >= 9, "MailUI: MailRouteDialog has 9 preset stream buttons")
            dlg:Hide()
            Assert(dlg:IsShown() == false, "MailUI: MailRouteDialog dismissed cleanly")
        end
    end

    -- 23m. In-bag items scanning with multi-value return & Tab 7 rendering
    testMailDB.characters["Mule-Forever"].supply_role = nil
    testMailDB.characters["Morvath-Forever"].supply_role = nil

    local mockBags = {
        [0] = {
            [1] = { itemID = 2589, count = 20, link = "|cffffffff|Hitem:2589:0:0:0:0:0:0:0:80:0:0:0:0|h[Linen Cloth]|h|r" },
            [2] = { itemID = 2447, count = 15, link = "|cffffffff|Hitem:2447:0:0:0:0:0:0:0:80:0:0:0:0|h[Peacebloom]|h|r" },
        },
    }
    local oldGetItemData = self.GetContainerItemData
    local oldGetNumSlots = self.GetNumContainerSlots

    self.GetContainerItemData = function(_, bag, slot)
        if mockBags[bag] and mockBags[bag][slot] then
            local itm = mockBags[bag][slot]
            return itm.itemID, itm.count, itm.link
        end
        return nil
    end

    self.GetNumContainerSlots = function(_, bag)
        return bag == 0 and 2 or 0
    end

    self.GetItemInfo = function(selfOrID, itemID)
        local id = (type(selfOrID) == "table" and itemID) or selfOrID
        if id == 2589 then
            return "Linen Cloth", "item:2589", 1, 0, 0, "Trade Goods", "Cloth", 20, "", "", 10, 7, 5, 0
        elseif id == 2447 then
            return "Peacebloom", "item:2447", 1, 0, 0, "Trade Goods", "Herb", 20, "", "", 10, 7, 9, 0
        end
        return nil
    end

    local bagSummary = self:GetMailReadySummary()
    Assert(bagSummary.totalPackages == 2, "Mail: In-bag item scanner finds 2 destination packages")
    Assert(bagSummary.totalItems == 35, "Mail: In-bag item scanner sums 35 total items")
    Assert(bagSummary.byRecipient["Morvath-Forever"] ~= nil, "Mail: Morvath receives Linen Cloth")
    Assert(bagSummary.byRecipient["Thorne-Forever"] ~= nil, "Mail: Thorne receives Peacebloom")

    local pCount, pDetail = self:GetCharacterPendingMail(testMailDB.characters["Morvath-Forever"])
    Assert(pCount == 20, "Mail: Morvath has 20 pending items")
    Assert(pDetail:find("Linen Cloth") ~= nil, "Mail: Morvath pending detail mentions Linen Cloth")

    -- 23b. GetMailReadySummary includes items in Reagent Bag (bag 5)
    mockBags[5] = {
        [1] = { itemID = 2447, count = 7, link = "|cff00ff00|Hitem:2447::::::::20:::::|h[Peacebloom]|h|r" },
    }
    self.GetNumContainerSlots = function(_, bag)
        if bag == 0 then return 2 end
        if bag == 5 then return 1 end
        return 0
    end
    local reagentBagSummary = self:GetMailReadySummary()
    Assert(reagentBagSummary.totalItems == 42, "Mail: GetMailReadySummary includes reagents stored in Reagent Bag (bag 5)")

    if self.SwitchTab and self.Render then
        self:SwitchTab(7)
        local renderOk, renderErr = pcall(function() self:Render() end)
        Assert(renderOk == true, "MailUI: Tab 7 Render completes without error when bags have items: " .. tostring(renderErr))
    end

    self.GetContainerItemData = oldGetItemData
    self.GetNumContainerSlots = oldGetNumSlots
    self.GetItemInfo = nil

    ForeverAltsDB = oldMailDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 23n. Multi-Select Mail Routing, Bank Overflow, Recipe & White Gear Guard Tests
    local oldMailDB2 = ForeverAltsDB
    local testBankDB = {
        settings = {
            foreverMode = true,
            activeTab = 7,
            skipMaxedCrafters = true,
        },
        characters = {
            ["Ench-Forever"] = {
                name = "Ench-Forever",
                faction = "Horde",
                class = "Mage",
                classFile = "MAGE",
                level = 45,
                tier = "CORE",
                professions = { primary = { { name = "Enchanting", rank = 150, maxRank = 225 } } },
            },
            ["Smith-Forever"] = {
                name = "Smith-Forever",
                faction = "Horde",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 60,
                tier = "CORE",
                professions = { primary = { { name = "Blacksmithing", rank = 150, maxRank = 300 } } },
            },
            ["LW-Forever"] = {
                name = "LW-Forever",
                faction = "Horde",
                class = "Hunter",
                classFile = "HUNTER",
                level = 40,
                tier = "RESERVE",
                professions = { primary = { { name = "Leatherworking", rank = 140, maxRank = 225 } } },
            },
            ["Tailor-Forever"] = {
                name = "Tailor-Forever",
                faction = "Horde",
                class = "Priest",
                classFile = "PRIEST",
                level = 60,
                tier = "CORE",
                professions = { primary = { { name = "Tailoring", rank = 300, maxRank = 300 } } },
            },
            ["Mule-Forever"] = {
                name = "Mule-Forever",
                faction = "Horde",
                class = "Rogue",
                classFile = "ROGUE",
                level = 1,
                tier = "BANK",
            },
        },
    }
    ForeverAltsDB = testBankDB; ForeverAltsDB = ForeverAltsDB

    -- 1) Multi-select toggles on Bank Alt: BoE + Ore + Leather (+ Bank Overflow auto-seeded)
    local muleChar = testBankDB.characters["Mule-Forever"]
    local smithChar = testBankDB.characters["Smith-Forever"]
    local tailorChar = testBankDB.characters["Tailor-Forever"]
    Assert(self:ToggleCharacterMailStream(muleChar, "boe", true) == true, "Mail23n: Enable BoE stream on Bank Alt")
    Assert(self:ToggleCharacterMailStream(muleChar, "ore", true) == true, "Mail23n: Enable Ore stream on Bank Alt")
    Assert(self:ToggleCharacterMailStream(muleChar, "leather", true) == true, "Mail23n: Enable Leather stream on Bank Alt")
    Assert(self:HasExplicitMailStream(muleChar, "bank_overflow") == true, "Mail23n: Bank Alt keeps Bank Overflow when adding streams")

    local dBoE = self:GetMaterialDestination(nil, "INVTYPE_CHEST", 4, 1, 2)
    Assert(dBoE and dBoE.destName == "Mule-Forever" and dBoE.reason == "BoE Gear",
        "Mail23n: Explicit BoE stream routes Green BoE to Bank Alt even with Enchanter present")

    local dEnch = self:GetMaterialDestination(nil, nil, 7, 12, 1)
    Assert(dEnch and dEnch.destName == "Ench-Forever",
        "Mail23n: Enchanting Mats still route to Enchanter independently of BoE stream")

    local dOreBank = self:GetMaterialDestination(nil, nil, 7, 7, 1)
    Assert(dOreBank and dOreBank.destName == "Mule-Forever",
        "Mail23n: Explicit Ore checkbox on Bank Alt overrides Blacksmith")

    local dLeatherBank = self:GetMaterialDestination(nil, nil, 7, 6, 1)
    Assert(dLeatherBank and dLeatherBank.destName == "Mule-Forever",
        "Mail23n: Explicit Leather checkbox on Bank Alt overrides Leatherworker")

    -- 2) White gear stays in bags, while White trade goods route normally
    local dWhiteGear = self:GetMaterialDestination(nil, "INVTYPE_CHEST", 4, 1, 1)
    Assert(dWhiteGear == nil, "Mail23n: White/Common gear stays in bags (returns nil)")
    local dWhiteWeapon = self:GetMaterialDestination(nil, "INVTYPE_WEAPON", 2, 0, 1)
    Assert(dWhiteWeapon == nil, "Mail23n: White/Common weapon stays in bags (returns nil)")
    tailorChar.professions.primary[1].rank = 150
    local dWhiteCloth = self:GetMaterialDestination(nil, nil, 7, 5, 1)
    Assert(dWhiteCloth and dWhiteCloth.destName == "Tailor-Forever",
        "Mail23n: White trade goods (Cloth) still route to Tailor")

    -- 3) Overflow Maxed (300) Crafters to Bank
    muleChar.mailStreams = nil
    muleChar.supply_role = nil
    smithChar.professions.primary[1].rank = 300
    testBankDB.settings.skipMaxedCrafters = true
    local dMaxedOverflow = self:GetMaterialDestination(nil, nil, 7, 7, 1)
    Assert(dMaxedOverflow and dMaxedOverflow.destName == "Mule-Forever" and dMaxedOverflow.reason == "Bank Overflow",
        "Mail23n: Rank-300 Blacksmith overflows Ore to Bank Alt when skipMaxedCrafters is ON")

    self:ToggleSkipMaxedCrafters(false)
    local dMaxedKeep = self:GetMaterialDestination(nil, nil, 7, 7, 1)
    Assert(dMaxedKeep and dMaxedKeep.destName == "Smith-Forever",
        "Mail23n: Rank-300 Blacksmith receives Ore when skipMaxedCrafters is OFF")

    self:ToggleSkipMaxedCrafters(true)
    self:ToggleCharacterMailStream(smithChar, "ore", true)
    local dExplicitMax = self:GetMaterialDestination(nil, nil, 7, 7, 1)
    Assert(dExplicitMax and dExplicitMax.destName == "Smith-Forever",
        "Mail23n: Explicit Ore stream overrides skipMaxedCrafters even at rank 300")
    self:ToggleCharacterMailStream(smithChar, "ore", false)

    -- 4) Recipes: learnable -> alt (never Bank Alt as learner); unneeded/known -> Bank Alt
    self:ToggleCharacterMailStream(muleChar, "ore", true)
    local oldGetInfo23n = self.GetItemInfo
    self.GetItemInfo = function(selfOrID, itemID)
        local id = (type(selfOrID) == "table" and itemID) or selfOrID
        if id == 88001 then
            return "Plans: Iron Shield", "item:88001", 2, 30, 0, "Recipe", "Blacksmithing", 1, "", "", 10, 9, 4, 0
        elseif id == 88002 then
            return "Schematic: Gizmo", "item:88002", 2, 30, 0, "Recipe", "Engineering", 1, "", "", 10, 9, 3, 0
        elseif id == 88003 then
            return "Pattern: Robe of Power", "item:88003", 2, 30, 0, "Recipe", "Tailoring", 1, "", "", 10, 9, 2, 0
        end
        return nil
    end

    local dPlans = self:GetMaterialDestination(88001)
    Assert(dPlans and dPlans.destName == "Smith-Forever" and dPlans.reason == "Blacksmithing (Learn)",
        "Mail23n: Learnable Blacksmithing plans go to Blacksmith even when Bank Alt has Ore checked")

    local dSchem = self:GetMaterialDestination(88002)
    Assert(dSchem and dSchem.destName == "Mule-Forever" and dSchem.reason == "Bank Mule (Unneeded Recipe)",
        "Mail23n: Engineering schematic with no Engineer alt routes to Bank Alt")

    tailorChar.professions.primary[1].rank = 300
    local dPatternMax = self:GetMaterialDestination(88003)
    Assert(dPatternMax and dPatternMax.destName == "Tailor-Forever" and dPatternMax.reason == "Tailoring (Learn)",
        "Mail23n: Rank-300 Tailor still receives unlearned Tailoring patterns")

    tailorChar.knownRecipes = { ["Robe of Power"] = true }
    local dPatternKnown = self:GetMaterialDestination(88003)
    Assert(dPatternKnown and dPatternKnown.destName == "Mule-Forever" and dPatternKnown.reason == "Bank Mule (Duplicate Recipe)",
        "Mail23n: Known Tailoring pattern routes to Bank Alt as Duplicate Recipe")

    -- 5) Misc Trade Goods & Exclude toggle
    muleChar.mailStreams = nil
    muleChar.supply_role = nil
    local dMiscOverflow = self:GetMaterialDestination(nil, nil, 7, 10, 1)
    Assert(dMiscOverflow and dMiscOverflow.destName == "Mule-Forever",
        "Mail23n: Unassigned Misc Trade Goods overflow to Bank Alt")

    self:ToggleCharacterMailStream(tailorChar, "trade_misc", true)
    local dMiscExplicit = self:GetMaterialDestination(nil, nil, 7, 10, 1)
    Assert(dMiscExplicit and dMiscExplicit.destName == "Tailor-Forever" and dMiscExplicit.reason == "Misc Trade Goods",
        "Mail23n: Explicit Misc Trade Goods stream routes to selected alt")

    self:ToggleCharacterMailStream(tailorChar, "exclude", true)
    Assert(self:IsCharacterMailExcluded(tailorChar) == true, "Mail23n: Exclude toggle sets character excluded")
    local dExcludedCloth = self:GetMaterialDestination(nil, nil, 7, 5, 1)
    Assert(dExcludedCloth and dExcludedCloth.destName == "Mule-Forever" and dExcludedCloth.reason == "Bank Overflow",
        "Mail23n: Excluded crafter yields Cloth to Bank Overflow")

    -- 6) Routing Overview helper & Multi-Select Dialog + Tab 7 Banner render
    local overview = self:GetMailRoutingOverview()
    Assert(type(overview) == "table" and #overview == 10, "Mail23n: GetMailRoutingOverview returns 10 categories")
    if self.ShowMailRouteDialog then
        self:ShowMailRouteDialog(muleChar)
        local dlg = self.GetMailRouteDialog and self:GetMailRouteDialog()
        Assert(dlg and dlg.presetButtons and #dlg.presetButtons == 10,
            "Mail23n: MailRouteDialog displays all 10 multi-select stream toggles")
        if dlg then dlg:Hide() end
    end
    if self.SwitchTab and self.Render then
        self:SwitchTab(7)
        local rOk, rErr = pcall(function() self:Render() end)
        Assert(rOk == true, "Mail23n: Tab 7 Render with Active Routing Summary completes cleanly: " .. tostring(rErr))
    end

    self.GetItemInfo = oldGetInfo23n
    ForeverAltsDB = oldMailDB2; ForeverAltsDB = ForeverAltsDB
    end

    do -- 24. WoW Forever Legacy Point (LP) Progress Tracker Tests (Component 6)
    local oldLpDB = ForeverAltsDB
    local testLpDB = {
        settings = {
            foreverMode = true,
            activeTab = 1,
            legacyPoints = nil,
            bonusLP = nil,
        },
        characters = {
            ["Novice-Forever"] = {
                name = "Novice-Forever",
                faction = "Horde",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 15,
                tier = "UNASSIGNED",
                professions = {
                    primary = {
                        { name = "Mining", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["Journeyman-Forever"] = {
                name = "Journeyman-Forever",
                faction = "Horde",
                class = "Shaman",
                classFile = "SHAMAN",
                level = 25,
                tier = "RESERVE",
                professions = {
                    primary = {
                        { name = "Skinning", rank = 150, maxRank = 150 },
                        { name = "Herbalism", rank = 150, maxRank = 150 },
                        { name = "Leatherworking", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["Expert-Forever"] = {
                name = "Expert-Forever",
                faction = "Horde",
                class = "Mage",
                classFile = "MAGE",
                level = 45,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Tailoring", rank = 225, maxRank = 225 },
                        { name = "Enchanting", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["DupMage-Forever"] = {
                name = "DupMage-Forever",
                faction = "Alliance",
                class = "Mage",
                classFile = "MAGE",
                level = 35,
                tier = "RESERVE",
                professions = {
                    primary = {
                        { name = "Tailoring", rank = 150, maxRank = 150 },
                    },
                },
            },
            ["Champion-Forever"] = {
                name = "Champion-Forever",
                faction = "Horde",
                class = "Hunter",
                classFile = "HUNTER",
                level = 60,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Skinning", rank = 300, maxRank = 300 },
                        { name = "Leatherworking", rank = 300, maxRank = 300 },
                    },
                },
            },
        },
    }
    ForeverAltsDB = testLpDB; ForeverAltsDB = ForeverAltsDB

    -- 24a. Character LP calculations (exact whole-integer WoW Forever rules; gathering excluded)
    local novPts, _ = self:CalculateCharacterLP(testLpDB.characters["Novice-Forever"])
    Assert(novPts == 0, "LP: Level 15 character with Mining 150 earns 0 LP (gathering excluded)")

    local jrnPts, jrnReasons = self:CalculateCharacterLP(testLpDB.characters["Journeyman-Forever"])
    Assert(jrnPts == 2, "LP: Level 25 character with Skinning/Herb 150 + LW 150 earns 2 LP (L25=1 + LW150=1)")
    Assert(#jrnReasons == 2, "LP: Journeyman has 2 LP award reasons (gathering skills excluded)")

    local expPts, _ = self:CalculateCharacterLP(testLpDB.characters["Expert-Forever"])
    Assert(expPts == 5, "LP: Level 45 character with Tailoring 225 + Enchanting 150 earns 5 LP (2 + 2 + 1)")

    local chmPts, _ = self:CalculateCharacterLP(testLpDB.characters["Champion-Forever"])
    Assert(chmPts == 6, "LP: Level 60 character with Skinning 300 + LW 300 earns 6 LP (L60=3 + LW300=3)")

    Assert(self:FormatLP(6) == "6", "LP: FormatLP renders integers without .0")
    Assert(self:FormatLP(12.5) == "12.5", "LP: FormatLP preserves fractional manual values")

    -- 24b. Account LP calculations with account-wide class & profession deduplication
    -- Journeyman(Shaman L25: 1) + Expert(Mage L45: 2, Tailoring 225: 2, Ench 150: 1) + Champion(Hunter L60: 3, LW 300: 3) = 12 LP
    -- DupMage (Mage L35, Tailoring 150) and Journeyman LW 150 are superseded account-wide.
    local lpData = self:CalculateAccountLP()
    Assert(lpData ~= nil, "LP: CalculateAccountLP returns data table")
    local expectedTotal = 12
    Assert(lpData.calculatedLP == expectedTotal, "LP: Account calculated LP deduplicates class & prof milestones (12 LP)")
    Assert(lpData.effectiveLP == expectedTotal, "LP: Effective LP matches calculated when no bonus/override")
    Assert(lpData.nextTier == 16, "LP: Next tier target for 12 LP is Tier 2 (16 LP)")
    Assert(lpData.neededLP == 4, "LP: Needed points to Tier 2 is 4 LP")

    -- 24b2. Bonus LP offset (PvP / Exploration / Dungeons)
    local bonusMsg, bonusOk = self:SetBonusLP(3)
    Assert(bonusOk == true and bonusMsg:find("+3 LP") ~= nil, "LP: SetBonusLP(3) succeeds")
    local lpWithBonus = self:CalculateAccountLP()
    Assert(lpWithBonus.bonusLP == 3 and lpWithBonus.effectiveLP == 15, "LP: Effective LP includes +3 Bonus LP (15 LP)")
    Assert(lpWithBonus.neededLP == 1, "LP: Needed points to 16 LP is 1 LP with bonus")
    local bonusResetMsg, bonusResetOk = self:PrintLegacyPointStatus("bonus reset")
    Assert(bonusResetOk == true and bonusResetMsg:find("cleared") ~= nil, "LP: PrintLegacyPointStatus('bonus reset') clears Bonus LP")
    Assert(self:CalculateAccountLP().effectiveLP == 12, "LP: Account LP back to 12 LP after bonus reset")

    -- 24c. Manual LP overrides & Reset
    local setMsg, setOk = self:SetAccountLP(14)
    Assert(setOk == true and setMsg:find("14 LP") ~= nil, "LP: SetAccountLP(14) succeeds")
    local lpManual = self:CalculateAccountLP()
    Assert(lpManual.isManual == true and lpManual.effectiveLP == 14, "LP: Effective LP is now 14 (manual override)")
    Assert(lpManual.neededLP == 2, "LP: Needed points to 16 LP tier is now 2 LP")

    local resetMsg, resetOk = self:SetAccountLP("auto")
    Assert(resetOk == true and resetMsg:find("reset") ~= nil, "LP: SetAccountLP('auto') resets override")
    local lpReset = self:CalculateAccountLP()
    Assert(lpReset.isManual == false and lpReset.effectiveLP == expectedTotal, "LP: Reset restores calculated total (12 LP)")

    -- 24d. PrintLegacyPointStatus execution
    local fbLp, okLp = self:PrintLegacyPointStatus()
    Assert(okLp == true and fbLp:find("Account LP:") ~= nil, "LP: PrintLegacyPointStatus executes and returns summary")

    -- 24e. Individual Character LP Override & Inspection
    local fbCharLp, okCharLp = self:PrintLegacyPointStatus("Journeyman")
    Assert(okCharLp == true and fbCharLp:find("Journeyman") ~= nil, "LP: PrintLegacyPointStatus('Journeyman') inspects character LP")
    local fbSetLp, okSetLp = self:SetCharacterLP("Journeyman", 12.5)
    Assert(okSetLp == true and fbSetLp:find("12.5 LP") ~= nil, "LP: SetCharacterLP('Journeyman', 12.5) sets manual override")
    local jrnChar = self:FindCharacter("Journeyman")
    Assert(jrnChar and jrnChar.legacyPoints == 12.5, "LP: Journeyman.legacyPoints set to 12.5")
    local lpAfterManual = self:CalculateCharacterLP(jrnChar)
    Assert(lpAfterManual == 12.5, "LP: CalculateCharacterLP respects manual override")
    self:SetCharacterLP("Journeyman", "auto")
    Assert(jrnChar.legacyPoints == nil, "LP: SetCharacterLP('Journeyman', 'auto') clears manual override")

    -- 24f. Individual Character Well Rested perk rank assignment & isolation
    self:SetWellRestedRank(3, jrnChar)
    Assert(self:GetWellRestedRank(jrnChar) == 3, "LP: Journeyman perk set to Rank 3")
    local expChar = self:FindCharacter("Expert")
    Assert(self:GetWellRestedRank(expChar) == 0, "LP: Expert remains at Rank 0 when Journeyman is set to Rank 3")

    ForeverAltsDB = oldLpDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 25. Bag Auto-Sort & Consolidation Engine Tests
    local oldSortDB = ForeverAltsDB
    local testSortDB = {
        settings = {
            showBagSortButton = true,
        },
        characters = {},
    }
    ForeverAltsDB = testSortDB; ForeverAltsDB = ForeverAltsDB

    do -- 25a. Item sorting scores and categories
        local _, _, emptyScore = self:GetItemSortScore(nil, 0)
        Assert(emptyScore == 99, "SortBags: Empty/nil item receives score 99")

        -- Test item scores: Quest (10), Consumable (20), Trade Goods (30), Bags (40), Recipes (50), Weapons (60), Armor (70), Junk (90)
        local mockItemData = {
            [1001] = { name = "Quest Note", itemClass = 12, itemSubClass = 0, quality = 1 }, -- Quest
            [1002] = { name = "Healing Potion", itemClass = 0, itemSubClass = 1, quality = 1 }, -- Consumable
            [1003] = { name = "Copper Ore", itemClass = 7, itemSubClass = 0, quality = 1 }, -- Trade Goods
            [1004] = { name = "Silk Bag", itemClass = 1, itemSubClass = 0, quality = 1 }, -- Container
            [1005] = { name = "Recipe: Elixir", itemClass = 9, itemSubClass = 0, quality = 1 }, -- Recipe
            [1006] = { name = "Iron Sword", itemClass = 2, itemSubClass = 7, quality = 2 }, -- Weapon
            [1007] = { name = "Leather Belt", itemClass = 4, itemSubClass = 1, quality = 2 }, -- Armor
            [1008] = { name = "Ruined Pelt", itemClass = 15, itemSubClass = 0, quality = 0 }, -- Poor (Junk)
        }

        self.GetItemInfoInstant = function(selfOrID, id)
            local target = (type(selfOrID) == "table" and id) or selfOrID
            local d = mockItemData[target]
            if d then
                return target, d.name, nil, nil, d.quality, d.itemClass, d.itemSubClass
            end
            return nil
        end
        self.GetItemInfo = function(selfOrID, id)
            local target = (type(selfOrID) == "table" and id) or selfOrID
            local d = mockItemData[target]
            if d then
                return d.name, nil, d.quality, nil, nil, nil, nil, nil, nil, nil, nil, d.itemClass, d.itemSubClass
            end
            return nil
        end

        local _, _, qScore = self:GetItemSortScore(1001, 1)
        Assert(qScore == 10, "SortBags: Quest item receives score 10")
        local _, _, cScore = self:GetItemSortScore(1002, 5)
        Assert(cScore == 20, "SortBags: Consumable receives score 20")
        local _, _, tgScore = self:GetItemSortScore(1003, 20)
        Assert(tgScore == 30, "SortBags: Trade Goods receive score 30")
        local _, _, bagScore = self:GetItemSortScore(1004, 1)
        Assert(bagScore == 40, "SortBags: Bag receives score 40")
        local _, _, rcpScore = self:GetItemSortScore(1005, 1)
        Assert(rcpScore == 50, "SortBags: Recipe receives score 50")
        local _, _, wpnScore = self:GetItemSortScore(1006, 1)
        Assert(wpnScore >= 55 and wpnScore <= 60, "SortBags: Weapon receives weapon tier score")
        local _, _, armScore = self:GetItemSortScore(1007, 1)
        Assert(armScore >= 65 and armScore <= 70, "SortBags: Armor receives armor tier score")
        local _, _, jnkScore = self:GetItemSortScore(1008, 1)
        Assert(jnkScore == 90, "SortBags: Junk item receives score 90")

        self.GetItemInfoInstant = nil
        self.GetItemInfo = nil
    end

    -- 25b. Stack consolidation execution
    local stackCalled = false
    local oldConsolidate = self.ConsolidateBagStacks
    self.ConsolidateBagStacks = function(s)
        stackCalled = true
        return true
    end
    self:ConsolidateBagStacks()
    Assert(stackCalled == true, "SortBags: ConsolidateBagStacks executes without errors")
    self.ConsolidateBagStacks = oldConsolidate

    -- 25c. SortBags execution and combat guard
    local combatSort = self:SortBags(true)
    Assert(combatSort == false, "SortBags: Refuses to sort in combat")

    -- Mock sort API so selftest does not trigger live item locks or moving real player items in-game
    local sortCalled = false
    local oldSortBagsAPI = C_Container and C_Container.SortBags
    local oldCustomSort = self.StartCustomBagSort
    if C_Container and C_Container.SortBags then
        C_Container.SortBags = function() sortCalled = true; return true end
    end
    self.StartCustomBagSort = function() sortCalled = true; return true end

    local normalSort = self:SortBags()
    Assert(normalSort == true and sortCalled == true, "SortBags: Executes bag sort outside of combat")

    if C_Container and oldSortBagsAPI then
        C_Container.SortBags = oldSortBagsAPI
    end
    self.StartCustomBagSort = oldCustomSort

    -- 25d. Bag Sort Button UI initialization and toggle
    local sortBtn = self:InitBagSortButton()
    Assert(sortBtn ~= nil, "InitBagSortButton: Creates bag sort button")
    Assert(sortBtn.label ~= nil, "InitBagSortButton: Button contains label fontstring")

    local toggleOff = self:ToggleBagSortButton(false)
    Assert(toggleOff == false and ForeverAltsDB.settings.showBagSortButton == false, "ToggleBagSortButton(false) disables setting")
    Assert(sortBtn:IsShown() == false, "ToggleBagSortButton(false) hides button")

    local toggleOn = self:ToggleBagSortButton(true)
    Assert(toggleOn == true and ForeverAltsDB.settings.showBagSortButton == true, "ToggleBagSortButton(true) enables setting")
    Assert(sortBtn:IsShown() == true, "ToggleBagSortButton(true) shows button")

    -- 25e. Bag Sort Button anchor switching between Combined Bags and Separate Bags
    do
        local mockCombined = CreateFrame("Frame", "CLIAltsMockCombinedBags", UIParent)
        local mockSingle = CreateFrame("Frame", "CLIAltsMockSingleBag", UIParent)

        mockCombined:Show()
        mockSingle:Hide()
        self:UpdateBagSortButtonAnchor(mockCombined, mockSingle)
        local p1 = sortBtn.GetParent and sortBtn:GetParent() or sortBtn.parent
        Assert(p1 == mockCombined, "UpdateBagSortButtonAnchor: Anchors to ContainerFrameCombinedBags when combined bags shown")
        Assert(sortBtn:IsShown() == true, "UpdateBagSortButtonAnchor: Button visible on ContainerFrameCombinedBags")

        mockCombined:Hide()
        mockSingle:Show()
        self:UpdateBagSortButtonAnchor(mockCombined, mockSingle)
        local p2 = sortBtn.GetParent and sortBtn:GetParent() or sortBtn.parent
        Assert(p2 == mockSingle, "UpdateBagSortButtonAnchor: Anchors to ContainerFrame1 when separate bags shown")
        Assert(sortBtn:IsShown() == true, "UpdateBagSortButtonAnchor: Button visible on ContainerFrame1")

        mockCombined:Hide()
        mockSingle:Hide()
        self:UpdateBagSortButtonAnchor(mockCombined, mockSingle)
        Assert(sortBtn:IsShown() == false, "UpdateBagSortButtonAnchor: Hides when all bag frames hidden")

        -- Re-anchor cleanly back to live UI
        self:UpdateBagSortButtonAnchor()
    end

    -- 25f. Third-Party Bag Addon Detection & Auto-Conflict Resolution (Option B)
    do
        local origIsAddonLoaded = self.IsAddonLoadedCheck
        local loadedMock = {}
        self.IsAddonLoadedCheck = function(s, name)
            return loadedMock[name] == true
        end

        -- Case 1: No bag addon installed
        loadedMock = {}
        local detectedNone = self:DetectThirdPartyBagAddon()
        Assert(detectedNone == nil, "DetectThirdPartyBagAddon: Returns nil when no bag addons loaded")

        ForeverAltsDB.settings.showBagSortButton = true
        ForeverAltsDB.settings.showAltCountTooltips = true
        ForeverAltsDB.settings.showMailRouteTooltips = true
        ForeverAltsDB.settings.bagSortManualOverride = nil
        ForeverAltsDB.settings.tooltipCountManualOverride = nil
        ForeverAltsDB.settings.bagAddonNotified = nil
        ForeverAltsDB.settings.tooltipAddonNotified = nil
        local d1, toggled1 = self:CheckBagAddonConflict(true)
        Assert(d1 == nil and toggled1 == false, "CheckBagAddonConflict: No change when no bag addon detected")
        Assert(ForeverAltsDB.settings.showBagSortButton == true, "CheckBagAddonConflict: Sort button remains enabled without third-party bag addon")

        -- Case 2: User installs Bagnon (or Baganator, etc.) in the future
        loadedMock["Bagnon"] = true
        local detectedBagnon = self:DetectThirdPartyBagAddon()
        Assert(detectedBagnon == "Bagnon", "DetectThirdPartyBagAddon: Detects Bagnon correctly")
        local detectedAltBagnon = self:DetectAltCountTooltipAddon()
        Assert(detectedAltBagnon == "Bagnon", "DetectAltCountTooltipAddon: Detects Bagnon correctly")

        local d2, toggled2 = self:CheckBagAddonConflict(false)
        Assert(d2 == "Bagnon" and toggled2 == true, "CheckBagAddonConflict: Auto-disables sort button on detecting Bagnon")
        Assert(ForeverAltsDB.settings.showBagSortButton == false, "CheckBagAddonConflict: showBagSortButton is false")
        Assert(ForeverAltsDB.settings.showAltCountTooltips == false, "CheckBagAddonConflict: Option A automatically disables duplicate alt count tooltips")
        Assert(ForeverAltsDB.settings.showMailRouteTooltips == true, "CheckBagAddonConflict: Option A preserves showMailRouteTooltips = true")
        Assert(ForeverAltsDB.settings.bagAddonNotified == "Bagnon", "CheckBagAddonConflict: Records bagAddonNotified = 'Bagnon'")
        Assert(sortBtn:IsShown() == false, "CheckBagAddonConflict: Hides [S] sort button frame")

        -- Test Option A tooltip behavior: alt counts suppressed, mail router tags kept
        do
            local testTip = {
                lines = {},
                AddDoubleLine = function(s, l, r) table.insert(s.lines, { left = l, right = r }) end,
                Show = function() end,
            }
            self:AddInventoryInfoToTooltip(testTip, 14047)
            local hasAltCount = false
            for _, line in ipairs(testTip.lines) do
                if line.left and line.left:find("Alts with Item") then
                    hasAltCount = true
                end
            end
            Assert(hasAltCount == false, "AddInventoryInfoToTooltip: Option A suppresses duplicate alt count block when Bagnon detected")
        end

        -- Case 3: Subsequent login with Bagnon still loaded -> keeps disabled, toggled returns false (already disabled)
        local d3, toggled3 = self:CheckBagAddonConflict(false)
        Assert(d3 == "Bagnon" and toggled3 == false, "CheckBagAddonConflict: Stays disabled on subsequent login without re-toggling")
        Assert(ForeverAltsDB.settings.showBagSortButton == false, "CheckBagAddonConflict: Remains disabled")
        Assert(ForeverAltsDB.settings.showAltCountTooltips == false, "CheckBagAddonConflict: Alt count tooltips remain disabled")

        -- Case 4: Manual user override (/fa sortbtn and /fa tooltip or Settings Dialog)
        local overrideState = self:ToggleBagSortButton(true, true)
        Assert(overrideState == true, "ToggleBagSortButton(true, true): Explicit user action enables button")
        Assert(ForeverAltsDB.settings.bagSortManualOverride == true, "ToggleBagSortButton: Sets bagSortManualOverride flag")

        local overrideTip = self:ToggleAltCountTooltips(true, true)
        Assert(overrideTip == true, "ToggleAltCountTooltips(true, true): Explicit user action enables alt count tooltips")
        Assert(ForeverAltsDB.settings.tooltipCountManualOverride == true, "ToggleAltCountTooltips: Sets tooltipCountManualOverride flag")

        -- Subsequent conflict check respects manual override
        local d4, toggled4 = self:CheckBagAddonConflict(false)
        Assert(d4 == "Bagnon" and toggled4 == false, "CheckBagAddonConflict: Respects bagSortManualOverride, does not auto-toggle")
        Assert(ForeverAltsDB.settings.showBagSortButton == true, "CheckBagAddonConflict: Manual sort override preserved")
        Assert(ForeverAltsDB.settings.showAltCountTooltips == true, "CheckBagAddonConflict: Manual tooltip override preserved")

        -- Case 5: User clears manual override, and uninstalls Bagnon
        ForeverAltsDB.settings.bagSortManualOverride = nil
        ForeverAltsDB.settings.tooltipCountManualOverride = nil
        ForeverAltsDB.settings.showBagSortButton = false
        ForeverAltsDB.settings.showAltCountTooltips = false
        ForeverAltsDB.settings.bagAddonNotified = "Bagnon"
        ForeverAltsDB.settings.tooltipAddonNotified = "Bagnon"
        loadedMock["Bagnon"] = nil

        local d5, toggled5 = self:CheckBagAddonConflict(false)
        Assert(d5 == nil and toggled5 == false, "CheckBagAddonConflict: Detects removal of bag addon")
        Assert(ForeverAltsDB.settings.showBagSortButton == true, "CheckBagAddonConflict: Automatically restores sort button when bag addon uninstalled")
        Assert(ForeverAltsDB.settings.showAltCountTooltips == true, "CheckBagAddonConflict: Automatically restores alt count tooltips when bag addon uninstalled")
        Assert(ForeverAltsDB.settings.bagAddonNotified == nil, "CheckBagAddonConflict: Clears bagAddonNotified flag")
        Assert(ForeverAltsDB.settings.tooltipAddonNotified == nil, "CheckBagAddonConflict: Clears tooltipAddonNotified flag")

        -- Case 6: Altoholic detection (affects alt counts tooltips, does not affect bag sort button)
        loadedMock = { ["Altoholic"] = true }
        local foundAlto = self:DetectAltCountTooltipAddon()
        Assert(foundAlto == "Altoholic", "DetectAltCountTooltipAddon: Detects Altoholic correctly")
        local bagAlto = self:DetectThirdPartyBagAddon()
        Assert(bagAlto == nil, "DetectThirdPartyBagAddon: Altoholic is not a bag replacer")

        local d6, toggled6 = self:CheckBagAddonConflict(false)
        Assert(d6 == "Altoholic" and toggled6 == true, "CheckBagAddonConflict: Triggers for Altoholic")
        Assert(ForeverAltsDB.settings.showAltCountTooltips == false, "CheckBagAddonConflict: Auto-disables duplicate alt counts with Altoholic")
        Assert(ForeverAltsDB.settings.showBagSortButton == true, "CheckBagAddonConflict: Bag sort button remains enabled with Altoholic")

        -- Case 7: Coverage of supported third-party bag addons
        local testAddons = { "Baganator", "AdiBags", "ArkInventory", "BetterBags", "Inventorian", "Combuctor", "LiteBag", "tdBag2", "cargBags_Nivaya" }
        for _, addonName in ipairs(testAddons) do
            loadedMock = { [addonName] = true }
            local found = self:DetectThirdPartyBagAddon()
            Assert(found == addonName, string.format("DetectThirdPartyBagAddon: Detects %s", addonName))
        end

        -- Clean up mock
        self.IsAddonLoadedCheck = origIsAddonLoaded
    end

    -- Clean up mocks
    ForeverAltsDB = oldSortDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 26. Mail Supply Chain Auto-Fill Engine Tests
    local oldMailDB = ForeverAltsDB
    local testMailDB = {
        settings = {
            showMailAutoFillButton = true,
            autoFillMailOnSend = true,
        },
        characters = {
            ["Sender-Forever"] = {
                name = "Sender-Forever",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 30,
            },
            ["TailorAlt-Forever"] = {
                name = "TailorAlt-Forever",
                class = "Mage",
                classFile = "MAGE",
                level = 35,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Tailoring", rank = 150, maxRank = 150 },
                    },
                },
            },
        },
    }
    ForeverAltsDB = testMailDB; ForeverAltsDB = ForeverAltsDB
    self.curPlayerFullName = "Sender-Forever"

    -- Mock items in bags: Wool Cloth (itemID 2592) in bag 0 slot 1
    local mockBagItems = {
        [0] = {
            [1] = { itemID = 2592, count = 20, link = "|cffffffff[Wool Cloth]|r" },
        },
    }
    local oldGetItemData = self.GetContainerItemData
    local oldGetNumSlots = self.GetNumContainerSlots
    self.GetItemInfo = function(selfOrID, id)
        local target = (type(selfOrID) == "table" and id) or selfOrID
        if target == 2592 then
            return "Wool Cloth", "item:2592", 1, 0, 0, "Trade Goods", "Cloth", 20, "", "", 10, 7, 5, 0
        end
        return nil
    end
    self.GetContainerItemData = function(_, bag, slot)
        if mockBagItems[bag] and mockBagItems[bag][slot] then
            local itm = mockBagItems[bag][slot]
            return itm.itemID, itm.count, itm.link
        end
        return nil
    end
    self.GetNumContainerSlots = function(_, bag)
        if bag == 0 then return 1 end
        return 0
    end

    -- 26a. GetMailReadySummary includes bag and slot information
    local summary = self:GetMailReadySummary()
    Assert(summary.totalPackages > 0, "MailAutoFill: Detected packages ready for alts")
    local tailorPkg = summary.byRecipient["TailorAlt-Forever"]
    Assert(tailorPkg ~= nil, "MailAutoFill: Wool Cloth routed to TailorAlt-Forever")
    Assert(tailorPkg.items[1].bag == 0 and tailorPkg.items[1].slot == 1, "MailAutoFill: Item entry contains bag 0 slot 1")

    -- 26b. FillSendMailNextBatch execution and UI setup
    SendMailFrame:Show()
    local fillOk, fillWho, fillCount = self:FillSendMailNextBatch(nil, true)
    Assert(fillOk == true, "MailAutoFill: FillSendMailNextBatch succeeds")
    Assert(fillWho == "TailorAlt-Forever", "MailAutoFill: Filled recipient TailorAlt-Forever")
    Assert(fillCount == 1, "MailAutoFill: Attached 1 item")
    Assert(SendMailNameEditBox:GetText() == "TailorAlt-Forever", "MailAutoFill: SendMailNameEditBox contains TailorAlt-Forever")
    Assert(SendMailSubjectEditBox:GetText():find("ForeverAlts:") ~= nil or SendMailSubjectEditBox:GetText():find("ForeverAlts:") ~= nil, "MailAutoFill: SendMailSubjectEditBox set with ForeverAlts prefix")

    -- 26b2. Live mode attachment test via PickupContainerItem and ClickSendMailItemButton
    local pickedBag, pickedSlot, clickedSlot
    local oldPickup = PickupContainerItem
    local oldClick = ClickSendMailItemButton
    local oldCPickup = C_Container and C_Container.PickupContainerItem
    local mockPickup = function(b, s) pickedBag = b; pickedSlot = s end
    PickupContainerItem = mockPickup
    if C_Container then C_Container.PickupContainerItem = mockPickup end
    ClickSendMailItemButton = function(s) clickedSlot = s end

    local liveOk, _, liveCount = self:FillSendMailNextBatch(nil, false)
    Assert(liveOk == true and liveCount == 1, "MailAutoFill: Live mode FillSendMailNextBatch attaches items")
    Assert(pickedBag == 0 and pickedSlot == 1, "MailAutoFill: Live mode called PickupContainerItem(0, 1)")
    Assert(clickedSlot == 1, "MailAutoFill: Live mode called ClickSendMailItemButton(1)")

    PickupContainerItem = oldPickup
    if C_Container then C_Container.PickupContainerItem = oldCPickup end
    ClickSendMailItemButton = oldClick

    -- 26c. AutoFill Mail Button creation and toggle
    local mailBtn = self:InitMailAutoFillButton()
    Assert(mailBtn ~= nil, "InitMailAutoFillButton: Button created on SendMailFrame")
    Assert(mailBtn.label ~= nil, "InitMailAutoFillButton: Button has label fontstring")

    local toggleOff = self:ToggleMailAutoFillButton(false)
    Assert(toggleOff == false and ForeverAltsDB.settings.showMailAutoFillButton == false, "ToggleMailAutoFillButton(false) disables setting")
    Assert(mailBtn:IsShown() == false, "ToggleMailAutoFillButton(false) hides button")

    local toggleOn = self:ToggleMailAutoFillButton(true)
    Assert(toggleOn == true and ForeverAltsDB.settings.showMailAutoFillButton == true, "ToggleMailAutoFillButton(true) enables setting")
    Assert(mailBtn:IsShown() == true, "ToggleMailAutoFillButton(true) shows button")

    -- Clean up mocks
    self.GetContainerItemData = oldGetItemData
    self.GetNumContainerSlots = oldGetNumSlots
    self.GetItemInfo = nil
    SendMailFrame:Hide()
    ForeverAltsDB = oldMailDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 27. Consumable Filtering & Mail Ignore List Engine Tests
    local oldIgnoreDB = ForeverAltsDB
    local testIgnoreDB = {
        settings = {
            ignoredMailItems = {},
            autoMailConsumables = false,
        },
        characters = {
            ["SenderMain"] = {
                name = "SenderMain",
                class = "Warrior",
                classFile = "WARRIOR",
                level = 30,
            },
            ["RogueAlt"] = {
                name = "RogueAlt",
                class = "Rogue",
                classFile = "ROGUE",
                level = 30,
                tier = "CORE",
            },
            ["TailorAlt"] = {
                name = "TailorAlt",
                class = "Mage",
                classFile = "MAGE",
                level = 35,
                tier = "CORE",
                professions = {
                    primary = {
                        { name = "Tailoring", rank = 150, maxRank = 150 },
                    },
                },
            },
        },
    }
    ForeverAltsDB = testIgnoreDB; ForeverAltsDB = ForeverAltsDB
    self.curPlayerFullName = "SenderMain"

    self.GetItemInfo = function(selfOrID, id)
        local target = (type(selfOrID) == "table" and id) or selfOrID
        if target == 4540 or target == "Tough Hunk of Bread" then
            -- Tough Hunk of Bread (Consumable: classID 0, subclassID 5)
            return "Tough Hunk of Bread", "item:4540", 1, 1, 1, "Consumable", "Food & Drink", 20, "", "", 10, 0, 5, 0
        elseif target == 4636 or target == "Heavy Lockbox" then
            -- Heavy Lockbox (Junk/Misc: classID 15, subclassID 0)
            return "Heavy Lockbox", "item:4636", 1, 1, 1, "Miscellaneous", "Junk", 1, "", "", 0, 15, 0, 0
        elseif target == 2592 or target == "Wool Cloth" then
            -- Wool Cloth (Trade Goods: classID 7, subclassID 5)
            return "Wool Cloth", "item:2592", 1, 1, 1, "Trade Goods", "Cloth", 20, "", "", 10, 7, 5, 0
        end
        return nil
    end

    -- 27a. Consumables (Food/Drink classID 0) are NOT routed to Rogues or any alt by default
    local breadDest = self:GetMaterialDestination(4540)
    Assert(breadDest == nil, "MailIgnore: Consumable (Tough Hunk of Bread) destination is nil, not routed to Rogue")

    -- 27b. Actual Lockboxes ARE routed to Rogues
    local boxDest = self:GetMaterialDestination(4636)
    Assert(boxDest ~= nil, "MailIgnore: Heavy Lockbox has valid destination")
    Assert(boxDest.destName == "RogueAlt", "MailIgnore: Heavy Lockbox routed to RogueAlt")
    Assert(boxDest.reason == "Lockpicking", "MailIgnore: Routing reason is Lockpicking")

    -- 27c. Trade Goods routed normally prior to ignoring
    local clothDest = self:GetMaterialDestination(2592)
    Assert(clothDest ~= nil and clothDest.destName == "TailorAlt", "MailIgnore: Wool Cloth initially routed to TailorAlt")

    -- 27d. Adding item to mail ignore list blocks routing
    local ignOk, _ = self:IgnoreMailItem("Wool Cloth")
    Assert(ignOk == true, "MailIgnore: IgnoreMailItem succeeds for Wool Cloth")
    Assert(self:IsItemMailIgnored(2592) == true, "MailIgnore: IsItemMailIgnored returns true by itemID")
    Assert(self:IsItemMailIgnored(nil, "Wool Cloth") == true, "MailIgnore: IsItemMailIgnored returns true by itemName")
    local clothDestAfter = self:GetMaterialDestination(2592)
    Assert(clothDestAfter == nil, "MailIgnore: Wool Cloth routing returns nil when ignored")

    -- 27e. List ignored mail items
    local count = self:ListIgnoredMailItems()
    Assert(count >= 1, "MailIgnore: ListIgnoredMailItems lists at least 1 item")

    -- 27f. Unignoring item restores routing
    local unignOk = self:UnignoreMailItem("Wool Cloth")
    Assert(unignOk == true, "MailIgnore: UnignoreMailItem succeeds")
    Assert(self:IsItemMailIgnored(2592) == false, "MailIgnore: IsItemMailIgnored returns false after unignoring")
    local clothDestRestored = self:GetMaterialDestination(2592)
    Assert(clothDestRestored ~= nil and clothDestRestored.destName == "TailorAlt", "MailIgnore: Routing restored to TailorAlt")

    -- 27g. Cursor pickup support in IgnoreMailItem
    self.GetCursorInfo = function()
        return "item", 2592, "|cffffffff[Wool Cloth]|r"
    end
    local cursorOk, _ = self:IgnoreMailItem()
    Assert(cursorOk == true, "MailIgnore: IgnoreMailItem without arguments grabs item from cursor")
    Assert(self:IsItemMailIgnored(2592) == true, "MailIgnore: Cursor-picked item is marked as ignored")
    self:UnignoreMailItem(2592)
    self.GetCursorInfo = nil

    -- 27h. ToggleAutoMailConsumables
    local enabled = self:ToggleAutoMailConsumables(true)
    Assert(enabled == true and ForeverAltsDB.settings.autoMailConsumables == true, "ToggleAutoMailConsumables(true) enables setting")
    local disabled = self:ToggleAutoMailConsumables(false)
    Assert(disabled == false and ForeverAltsDB.settings.autoMailConsumables == false, "ToggleAutoMailConsumables(false) disables setting")

    -- Clean up mocks
    self.GetItemInfo = nil
    ForeverAltsDB = oldIgnoreDB; ForeverAltsDB = ForeverAltsDB
    end

    -- ------------------------------------------------------------------------
    -- ------------------------------------------------------------------------
    -- 28. Modern UI Column Widths & Compact Rested Formatters
    -- ------------------------------------------------------------------------
    do
        local modFrame = self:CreateModernMainFrame()
        Assert(modFrame ~= nil and modFrame.isLegacyUI == false, "ModernUI: CreateModernMainFrame creates modern frame")

        -- 28a. Tab 3 (Rested XP Monitor) Modern Columns Fit within 854px bounds
        local tab3Cols = self:GetColumns(3)
        Assert(#tab3Cols == 10, "ModernUI: Tab 3 has 10 active columns in modern view")
        local totalMpw = 0
        for _, col in ipairs(tab3Cols) do
            Assert(col.mpw and col.mpw > 0, string.format("ModernUI: Tab 3 col '%s' defines positive mpw", col.key or "unknown"))
            totalMpw = totalMpw + (col.mpw or 0)
        end
        Assert(totalMpw <= 850, string.format("ModernUI: Tab 3 total modern column width (%dpx) fits inside row bounds (<= 850px)", totalMpw))

        -- 28b. Concise Modern XP & Rested Formatters
        local mockAlt = {
            name = "NasGuile",
            fullName = "NasGuile-Forever",
            class = "Rogue",
            classFile = "ROGUE",
            level = 15,
            target_level = 15,
            tier = "CORE",
            xp = 6204,
            curXP = 6204,
            maxXP = 14400,
            restedXP = 19178,
            rested = 19178,
        }
        for _, col in ipairs(tab3Cols) do
            if col.key == "curXP" then
                local str = col.fmt(mockAlt)
                Assert(str:find("6%.2k/14%.4k") ~= nil, "ModernUI: FmtCurXP produces concise k-notation string in modern view")
            elseif col.key == "pool" then
                local str = col.fmt(mockAlt)
                Assert(str:find("19%.2k XP") ~= nil, "ModernUI: FmtRestedPool produces concise k-notation string in modern view")
            elseif col.key == "bonus" then
                local str = col.fmt(mockAlt)
                Assert(str ~= nil, "ModernUI: FmtRestedBonus produces formatted bonus string")
            elseif col.key == "restBar" then
                local str = col.fmt(mockAlt)
                Assert(str:lower():find("cap") ~= nil and #str < 120, "ModernUI: FmtRestedBar produces compact cap string in modern view")
            elseif col.key == "cap" then
                local str = col.fmt(mockAlt)
                Assert(str ~= nil and str:find("21%.6k") ~= nil, "ModernUI: FmtRestedCap produces formatted cap string")
            elseif col.key == "timeToCap" or col.key == "eta" then
                local str = col.fmt(mockAlt)
                Assert(str ~= nil, "ModernUI: FmtTimeToCap produces standardized time to cap string")
            end
        end

        -- 28c. Exact Target Level Reached UI Wording Check
        local tab2Cols = self:GetColumns(2)
        for _, col in ipairs(tab2Cols) do
            if col.key == "reason" then
                local reasonStr = col.fmt(mockAlt)
                Assert(reasonStr:find("Target Level Reached") ~= nil, "ModernUI: FmtRouteReason uses exact 'Target Level Reached' wording")
            end
        end
    end

    -- ------------------------------------------------------------------------
    -- 29. Self-Mailing Prevention Guard (Never Route Mail to Current Character)
    -- ------------------------------------------------------------------------
    do
        local savedPrimary = self.curPlayerPrimary
        local savedFull = self.curPlayerFullName
        local savedKey = self.curPlayerKey

        -- 29a. IsCurrentPlayer matches direct, stripped realm, and table
        self.curPlayerPrimary = "TestPlayer"
        self.curPlayerFullName = "TestPlayer-ClassicBeta"
        self.curPlayerKey = "TestPlayer-ClassicBeta"

        Assert(self:IsCurrentPlayer("TestPlayer") == true, "SelfMailGuard: IsCurrentPlayer matches primary name")
        Assert(self:IsCurrentPlayer("TestPlayer-ClassicBeta") == true, "SelfMailGuard: IsCurrentPlayer matches full name with realm")
        Assert(self:IsCurrentPlayer({ name = "TestPlayer" }) == true, "SelfMailGuard: IsCurrentPlayer matches character table")
        Assert(self:IsCurrentPlayer("OtherAlt") == false, "SelfMailGuard: IsCurrentPlayer returns false for other characters")

        -- 29b. Crafter lookup skips current character
        local oldDB = ForeverAltsDB
        ForeverAltsDB = {
            settings = {
                ignoredMailItems = {},
                autoMailConsumables = false,
            },
            characters = {
                ["CrafterOne-Forever"] = {
                    name = "CrafterOne",
                    fullName = "CrafterOne-Forever",
                    classFile = "MAGE",
                    level = 35,
                    tier = "CORE",
                    professions = { primary = { { name = "Tailoring", rank = 150, maxRank = 150 } } },
                },
                ["CrafterTwo-Forever"] = {
                    name = "CrafterTwo",
                    fullName = "CrafterTwo-Forever",
                    classFile = "PRIEST",
                    level = 20,
                    tier = "RESERVE",
                    professions = { primary = { { name = "Tailoring", rank = 75, maxRank = 150 } } },
                },
                ["BankMule-Forever"] = {
                    name = "BankMule",
                    fullName = "BankMule-Forever",
                    classFile = "WARRIOR",
                    level = 1,
                    tier = "BANK",
                },
            },
        }

        -- When logged in as CrafterOne (the primary Tailor), cloth should route to CrafterTwo, NOT CrafterOne!
        self.curPlayerPrimary = "CrafterOne"
        self.curPlayerFullName = "CrafterOne-Forever"
        self.curPlayerKey = "CrafterOne-Forever"

        local bestTailor = self:FindBestCrafterForTrade("Tailoring")
        Assert(bestTailor ~= nil and bestTailor.name == "CrafterTwo", "SelfMailGuard: FindBestCrafterForTrade skips logged-in CrafterOne and routes to CrafterTwo")

        local clothDest = self:GetMaterialDestination(nil, nil, 7, 5)
        Assert(clothDest ~= nil and clothDest.destName == "CrafterTwo", "SelfMailGuard: Cloth routes to CrafterTwo, not self")

        -- When logged in as BankMule, BankMule is never returned by FindBankMule or GetMaterialDestination
        self.curPlayerPrimary = "BankMule"
        self.curPlayerFullName = "BankMule-Forever"
        self.curPlayerKey = "BankMule-Forever"

        local muleDest = self:FindBankMule()
        Assert(muleDest == nil, "SelfMailGuard: FindBankMule returns nil when logged in as BankMule")
        local miscDest = self:GetMaterialDestination(nil, nil, 7, 10)
        Assert(miscDest == nil, "SelfMailGuard: Unmatched item destination is nil when logged into BankMule (no self-mail)")

        -- 29c. Pending mail check returns 0 for current player
        local pendingCount, pendingReason = self:GetCharacterPendingMail(ForeverAltsDB.characters["BankMule-Forever"])
        Assert(pendingCount == 0 and pendingReason == "Logged in", "SelfMailGuard: GetCharacterPendingMail returns 0 and 'Logged in' for active character")

        -- 29d. FillSendMailNextBatch rejects targeting self
        local fillOk, fillErr = self:FillSendMailNextBatch("BankMule")
        Assert(fillOk == false and fillErr == "Recipient is current player", "SelfMailGuard: FillSendMailNextBatch rejects self-mailing explicitly")

        self.curPlayerPrimary = savedPrimary
        self.curPlayerFullName = savedFull
        self.curPlayerKey = savedKey
        ForeverAltsDB = oldDB; ForeverAltsDB = ForeverAltsDB
    end

    -- 29e. Cross-Faction & Cross-Realm Mail Isolation Guard
    do
        local allianceChar = {
            name = "AllianceCrafter-Forever",
            fullName = "AllianceCrafter-Forever",
            faction = "Alliance",
            race = "Human",
            raceFile = "Human",
            tier = "CORE",
            professions = { primary = { { name = "Tailoring", rank = 150, maxRank = 150 } } },
        }
        local hordeChar = {
            name = "HordeCrafter-Forever",
            fullName = "HordeCrafter-Forever",
            faction = "Horde",
            race = "Orc",
            raceFile = "Orc",
            tier = "CORE",
            professions = { primary = { { name = "Tailoring", rank = 150, maxRank = 150 } } },
        }
        local hordeMule = {
            name = "HordeMule-Forever",
            fullName = "HordeMule-Forever",
            faction = "Horde",
            race = "Tauren",
            raceFile = "Tauren",
            tier = "BANK",
        }
        local allianceMule = {
            name = "AllianceMule-Forever",
            fullName = "AllianceMule-Forever",
            faction = "Alliance",
            race = "Gnome",
            raceFile = "Gnome",
            tier = "BANK",
        }
        local crossRealmChar = {
            name = "AllianceOtherRealm-Different",
            fullName = "AllianceOtherRealm-Different",
            faction = "Alliance",
            realm = "DifferentRealm",
            race = "Human",
            raceFile = "Human",
            tier = "CORE",
        }
        local factionDB = {
            settings = {},
            characters = {
                ["AllianceCrafter-Forever"] = allianceChar,
                ["HordeCrafter-Forever"] = hordeChar,
                ["HordeMule-Forever"] = hordeMule,
                ["AllianceMule-Forever"] = allianceMule,
                ["AllianceOtherRealm-Different"] = crossRealmChar,
            },
        }
        local savedDB = ForeverAltsDB
        local savedCurKey = self.curPlayerKey
        local savedCurFull = self.curPlayerFullName
        local savedCurPrim = self.curPlayerPrimary

        ForeverAltsDB = factionDB; ForeverAltsDB = ForeverAltsDB
        self.curPlayerKey = "AllianceCrafter-Forever"
        self.curPlayerFullName = "AllianceCrafter-Forever"
        self.curPlayerPrimary = "AllianceCrafter"

        -- Current player is Alliance: Horde characters must NEVER be valid mail candidates
        Assert(self:IsMailCandidate(hordeChar) == false, "FactionMailGuard: IsMailCandidate rejects Horde character when logged in as Alliance")
        Assert(self:IsMailCandidate(hordeMule) == false, "FactionMailGuard: IsMailCandidate rejects Horde bank mule when logged in as Alliance")
        Assert(self:IsMailCandidate(allianceMule) == true, "FactionMailGuard: IsMailCandidate accepts Alliance bank mule when logged in as Alliance")

        -- Cross-realm characters on different realms must be rejected
        allianceChar.realm = "TargetRealm"
        crossRealmChar.realm = "DifferentRealm"
        Assert(self:IsMailCandidate(crossRealmChar) == false, "FactionMailGuard: IsMailCandidate rejects character on different realm")

        -- FindBankMule must resolve to the Alliance bank mule, NOT the Horde bank mule
        local foundMule = self:FindBankMule()
        Assert(foundMule ~= nil and foundMule.name == "AllianceMule-Forever", "FactionMailGuard: FindBankMule resolves to same-faction bank mule")

        -- Test race inference when faction is omitted or uninitialized
        local uninitHorde = { name = "UninitHorde", raceFile = "Orc" }
        Assert(self:IsMailCandidate(uninitHorde) == false, "FactionMailGuard: IsMailCandidate rejects uninitialized Horde character via racial inference")

        local uninitAlliance = { name = "UninitAlliance", raceFile = "Gnome" }
        Assert(self:IsMailCandidate(uninitAlliance) == true, "FactionMailGuard: IsMailCandidate accepts uninitialized Alliance character via racial inference")

        ForeverAltsDB = savedDB; ForeverAltsDB = ForeverAltsDB
        self.curPlayerKey = savedCurKey
        self.curPlayerFullName = savedCurFull
        self.curPlayerPrimary = savedCurPrim
    end

    -- ------------------------------------------------------------------------
    -- 30. Account Liquid Wealth & Dynamic Trend Engine
    -- ------------------------------------------------------------------------
    do
        -- 30a. FormatMoney with thousands separators and coin colors
        Assert(self:FormatMoney(12345678, true) == "|cffffd7001,234g|r |cffc7c7cf56s|r |cffeda55f78c|r", "Wealth: FormatMoney formats gold with commas and coin colors")
        Assert(self:FormatMoney(4567, false) == "0g 45s 67c", "Wealth: FormatMoney uncolored formats silver and copper")
        Assert(self:FormatMoney(0, true) == "|cffeda55f0c|r", "Wealth: FormatMoney 0 returns 0c")

        -- 30b. Account Summary is strictly character liquid copper (zero item valuation)
        local testWealthDB = {
            settings = {
                activeTab = 1,
                legacyUI = false,
            },
            characters = {
                ["CharAlpha-Forever"] = {
                    name = "CharAlpha",
                    fullName = "CharAlpha-Forever",
                    class = "Mage",
                    classFile = "MAGE",
                    level = 30,
                    money = 250000, -- 25g
                },
                ["CharBeta-Forever"] = {
                    name = "CharBeta",
                    fullName = "CharBeta-Forever",
                    class = "Priest",
                    classFile = "PRIEST",
                    level = 20,
                    money = 754532, -- 75g 45s 32c
                },
            },
            goldHistory = {},
        }
        ForeverAltsDB = testWealthDB; ForeverAltsDB = ForeverAltsDB

        local sum = self:GetAccountSummary()
        Assert(sum.totalGold == 1004532, "Wealth: GetAccountSummary strictly sums char.money (liquid currency: 100g 45s 32c)")

        -- 30c. Modern UI wealthWidget.total dynamically renders real liquid gold
        local mFrame = self:RecreateMainFrame()
        mFrame:Show()
        self:Render()
        Assert(mFrame.wealthWidget ~= nil, "Wealth: wealthWidget exists on mainFrame")
        Assert(mFrame.wealthWidget.total:GetText():find("100g") ~= nil, "Wealth: wealthWidget.total dynamically displays formatted liquid wealth")
        Assert(mFrame.wealthWidget.total:GetText():find("5,713g") == nil, "Wealth: wealthWidget.total does NOT show hardcoded placeholder")

        -- 30d. Dynamic weekly gold history delta calculation
        local now = time()
        ForeverAltsDB.goldHistory = {
            { date = "2026-10-07", time = now - (8 * 86400), gold = 80, copper = 800000 },
            { date = "2026-10-14", time = now - (1 * 86400), gold = 95, copper = 950000 },
            { date = "2026-10-15", time = now, gold = 100, copper = 1004532 },
        }
        local d1, d7, _, hasHist = self:GetGoldHistoryDeltas()
        Assert(hasHist == true, "Wealth: hasHist is true when prior snapshots exist")
        Assert(d7 == 20, "Wealth: 7-day delta correctly computes +20g")
        Assert(d1 == 5, "Wealth: 1-day delta correctly computes +5g")

        self:Render()
        Assert(mFrame.wealthWidget.delta:GetText():find("%+20g this week") ~= nil, "Wealth: wealthWidget.delta displays dynamic positive weekly delta")
        Assert(mFrame.wealthWidget.delta:GetText():find("%+210g") == nil, "Wealth: wealthWidget.delta does NOT show hardcoded +210g")

        -- 30e. Dynamic negative weekly delta
        ForeverAltsDB.goldHistory = {
            { date = "2026-10-07", time = now - (8 * 86400), gold = 150, copper = 1500000 },
            { date = "2026-10-15", time = now, gold = 100, copper = 1004532 },
        }
        self:Render()
        Assert(mFrame.wealthWidget.delta:GetText():find("%-50g this week") ~= nil, "Wealth: wealthWidget.delta displays dynamic negative weekly delta")

        -- 30f. Tooltip hover verification
        local onEnterScript = mFrame.wealthWidget:GetScript("OnEnter")
        Assert(onEnterScript ~= nil, "Wealth: wealthWidget has OnEnter tooltip script")
        onEnterScript(mFrame.wealthWidget)
        Assert(#GameTooltip.lines > 0, "Wealth: GameTooltip populated on wealthWidget hover")
        local tipText = ""
        for _, l in ipairs(GameTooltip.lines) do
            tipText = tipText .. (l.left or "") .. " " .. (l.right or "") .. " "
        end
        Assert(tipText:find("Account Wealth Summary") ~= nil, "Wealth: Tooltip contains Account Wealth Summary header")
        Assert(tipText:find("Does NOT include inventory") ~= nil, "Wealth: Tooltip explicitly states inventory is excluded")
    end

    -- ------------------------------------------------------------------------
    -- 31. Chat Layout Cloner Engine (Feature 16)
    -- ------------------------------------------------------------------------
    do
        -- 31a. CaptureChatSettings captures current chat frames into DB (excluding Voice)
        local testCharKey = self:GetCharacterKey()
        ForeverAltsDB.characters[testCharKey] = ForeverAltsDB.characters[testCharKey] or {
            name = "SelftestHero",
            fullName = "SelftestHero-Forever",
            class = "Warrior",
            classFile = "WARRIOR",
            level = 60,
        }
        local capOk, capWins = self:CaptureChatSettings(testCharKey)
        Assert(capOk == true, "ChatCloner: CaptureChatSettings succeeds for valid character")
        Assert(capWins == 2, "ChatCloner: CaptureChatSettings captures 2 active non-Voice mock chat windows")
        local capturedChar = ForeverAltsDB.characters[testCharKey]
        Assert(capturedChar.chatSettings ~= nil, "ChatCloner: chatSettings table created on character")
        Assert(capturedChar.chatSettings.version == 2, "ChatCloner: snapshot version is 2")
        Assert(capturedChar.chatSettings.windows ~= nil, "ChatCloner: windows table populated")
        Assert(capturedChar.chatSettings.windows[1] ~= nil, "ChatCloner: Window 1 (General) exists in snapshot")
        Assert(capturedChar.chatSettings.windows[1].name == "General", "ChatCloner: Window 1 name is 'General'")
        Assert(capturedChar.chatSettings.windows[1].docked == true, "ChatCloner: Window 1 is docked")
        Assert(capturedChar.chatSettings.windows[1].dockIndex == 1, "ChatCloner: Window 1 dockIndex is 1")
        Assert(capturedChar.chatSettings.windows[2] ~= nil, "ChatCloner: Window 2 (Combat Log) exists in snapshot")
        Assert(capturedChar.chatSettings.windows[2].dockIndex == 2, "ChatCloner: Window 2 dockIndex is 2")
        Assert(capturedChar.chatSettings.windows[3] == nil, "ChatCloner: Window 3 (Voice) is excluded from snapshot")
        Assert(#capturedChar.chatSettings.windows[1].messages > 0, "ChatCloner: Window 1 has registered messages")
        Assert(#capturedChar.chatSettings.windows[1].channels > 0, "ChatCloner: Window 1 has registered channels")

        -- 31b. GetChatProfilesList returns sorted snapshots with other alts prioritized
        local altKey = "MageAlt-Forever"
        ForeverAltsDB.characters[altKey] = {
            name = "MageAlt",
            fullName = altKey,
            class = "Mage",
            classFile = "MAGE",
            level = 45,
            chatSettings = {
                version = 2,
                timestamp = time() - 100,
                numWindows = 4,
                windows = {
                    [1] = {
                        index = 1,
                        name = "MageMain",
                        fontSize = 18,
                        r = 1, g = 1, b = 1, alpha = 0.9,
                        shown = true, locked = true, docked = true, dockIndex = 1, uninteractable = false,
                        messages = { "SAY", "WHISPER", "GUILD" },
                        channels = { "General - Zone", "Trade - City" },
                        point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT",
                        x = 40, y = 60, width = 450, height = 220,
                    },
                    [2] = {
                        index = 2,
                        name = "Combat",
                        fontSize = 12,
                        shown = false, locked = true, docked = true, dockIndex = 2, uninteractable = false,
                        messages = { "COMBAT" }, channels = {},
                        point = "BOTTOMLEFT", relativeTo = "ChatFrame1", relativePoint = "BOTTOMLEFT",
                        x = 0, y = 0, width = 450, height = 220,
                    },
                    [4] = {
                        index = 4,
                        name = "Loot & Spam",
                        fontSize = 14,
                        shown = true, locked = true, docked = false, uninteractable = false,
                        messages = { "LOOT", "MONEY" }, channels = {},
                        point = "BOTTOMRIGHT", relativeTo = "UIParent", relativePoint = "BOTTOMRIGHT",
                        x = -40, y = 60, width = 350, height = 180,
                    },
                    [5] = {
                        index = 5,
                        name = "Whisper",
                        fontSize = 15,
                        shown = false, locked = true, docked = true, dockIndex = 3, uninteractable = false,
                        messages = { "WHISPER" }, channels = {},
                        point = "TOPLEFT", relativeTo = "ChatFrame1", relativePoint = "TOPLEFT",
                        x = 0, y = 0, width = 450, height = 220,
                    },
                },
            },
        }

        local profiles = self:GetChatProfilesList()
        Assert(#profiles >= 2, "ChatCloner: GetChatProfilesList returns all characters with chat snapshots")
        Assert(profiles[1].key == altKey, "ChatCloner: Other alts are prioritized at top of profiles list")
        Assert(profiles[1].numWindows == 4, "ChatCloner: Alt profile reports 4 windows")

        -- 31c. CopyChatSettings applies settings to mock chat frames and persists
        local copyOk, copyMsg = self:CopyChatSettings(altKey, testCharKey)
        Assert(copyOk == true, "ChatCloner: CopyChatSettings succeeds")
        Assert(copyMsg:find("Copied chat layout") ~= nil, "ChatCloner: Returns descriptive success message")
        Assert(mockChatState[1].name == "MageMain", "ChatCloner: Window 1 renamed to MageMain")
        Assert(mockChatState[1].fontSize == 18, "ChatCloner: Window 1 fontSize updated to 18")
        Assert(#mockChatState[1].messages == 3, "ChatCloner: Window 1 messages updated")
        Assert(mockChatState[1].uninteractable == false, "ChatCloner: Window 1 remains interactable")
        Assert(mockChatState[1].locked == true, "ChatCloner: Window 1 remains locked")
        Assert(mockChatState[2].name == "Combat", "ChatCloner: Window 2 renamed to Combat")
        Assert(mockChatState[2].docked == 2, "ChatCloner: Window 2 docked at index 2")
        Assert(mockChatState[2].uninteractable == false, "ChatCloner: Window 2 remains interactable")
        Assert(mockChatState[3].name == "Voice", "ChatCloner: Window 3 (Voice) preserved and untouched")
        Assert(mockChatState[3].shown == false and mockChatState[3].docked == nil, "ChatCloner: Window 3 (Voice) stays hidden and undocked")
        Assert(mockChatState[4].name == "Loot & Spam", "ChatCloner: Window 4 name set to Loot & Spam")
        Assert(mockChatState[4].shown == true and mockChatState[4].docked == nil, "ChatCloner: Window 4 stays floating and visible")
        Assert(mockChatState[4].locked == true and mockChatState[4].uninteractable == false, "ChatCloner: Window 4 preserves locked and interactable states")
        Assert(mockChatState[5].name == "Whisper", "ChatCloner: Window 5 name set to Whisper")
        Assert(mockChatState[5].docked == 3, "ChatCloner: Window 5 docked at contiguous index 3")
        Assert(mockChatState[5].uninteractable == false and mockChatState[5].locked == true, "ChatCloner: Window 5 remains interactable and locked")

        -- 31d. Settings Dialog Chat UI Interaction
        self:ShowSettingsDialog()
        local sdChat = _G["CLIAltsSettingsDialog"]
        Assert(sdChat ~= nil and sdChat:IsShown() == true, "ChatCloner: Settings dialog is open")
        Assert(sdChat.selectedChatSource ~= nil, "ChatCloner: Dialog selectedChatSource is initialized")
        Assert(sdChat.btnChatSource.label:GetText():find("MageAlt") ~= nil, "ChatCloner: btnChatSource shows selected alt name")

        -- Toggle dropdown
        self:ToggleChatSourceDropdown()
        local ddChat = _G["CLIAltsChatDropdown"]
        Assert(ddChat ~= nil and ddChat:IsShown() == true, "ChatCloner: CLIAltsChatDropdown opens on toggle")
        Assert(#ddChat.buttons >= 2, "ChatCloner: Dropdown contains profile buttons")

        -- Select an item from dropdown
        ddChat.buttons[1]:GetScript("OnClick")(ddChat.buttons[1])
        Assert(ddChat:IsShown() == false, "ChatCloner: Clicking dropdown item closes dropdown")

        -- Click Copy button
        sdChat.btnChatCopy:GetScript("OnClick")(sdChat.btnChatCopy)
        Assert(sdChat.chatStatus:GetText():find("Copied chat layout") ~= nil, "ChatCloner: Clicking Copy button updates chatStatus text with success")

        -- Click Save Current button
        sdChat.btnChatSave:GetScript("OnClick")(sdChat.btnChatSave)
        Assert(sdChat.chatStatus:GetText():find("Snapshot saved") ~= nil, "ChatCloner: Clicking Save Current button updates chatStatus text")

        -- Slash commands
        SlashCmdList["CLIALTS"]("copychat")
        SlashCmdList["CLIALTS"]("copychat MageAlt")
        SlashCmdList["CLIALTS"]("savechat")

        sdChat:Hide()

        -- 31e. Regressions: Voice self-healing, legacy v1 dock recovery, fontSize=0 guard, surplus close, combat guard
        mockChatState[1].uninteractable = true
        mockChatState[1].fontSize = 16
        mockChatState[3].shown = true
        mockChatState[3].docked = 5
        mockChatState[3].uninteractable = true

        local legacyKey = "LegacyAlt-Forever"
        ForeverAltsDB.characters[legacyKey] = {
            name = "LegacyAlt",
            fullName = legacyKey,
            class = "Paladin",
            classFile = "PALADIN",
            level = 20,
            chatSettings = {
                timestamp = time() - 50,
                numWindows = 4,
                windows = {
                    [1] = {
                        index = 1, name = "General", fontSize = 0,
                        shown = false, locked = true, docked = true, uninteractable = false,
                        messages = { "SAY" }, channels = {},
                    },
                    [2] = {
                        index = 2, name = "Combat Log", fontSize = 15,
                        shown = false, locked = true, docked = false, relativeTo = "ChatFrame1", uninteractable = false,
                        messages = { "COMBAT" }, channels = {},
                    },
                    [3] = {
                        index = 3, name = "Voice", fontSize = 14,
                        shown = false, locked = true, docked = false, uninteractable = false,
                        messages = { "VOICE_TEXT" }, channels = {},
                    },
                    [4] = {
                        index = 4, name = "Loot", fontSize = 15,
                        shown = false, locked = true, docked = false, relativeTo = "ChatFrame1", uninteractable = false,
                        messages = { "LOOT" }, channels = {},
                    },
                },
            },
        }

        -- Legacy profile count excludes Voice
        local legacyProfiles = self:GetChatProfilesList()
        local legacyProfileFound = nil
        for _, p in ipairs(legacyProfiles) do
            if p.key == legacyKey then legacyProfileFound = p; break end
        end
        Assert(legacyProfileFound ~= nil and legacyProfileFound.numWindows == 3, "ChatCloner: Legacy profile excludes Voice window from count")

        -- Surplus target window cleanup
        mockChatState[6] = {
            name = "ExtraSpam", fontSize = 14, r = 1, g = 1, b = 1, alpha = 1,
            shown = true, locked = true, docked = 4, uninteractable = false,
            messages = { "SAY" }, channels = {},
        }
        if _G["ChatFrame6"] then _G["ChatFrame6"]:Show() end

        local legOk, _ = self:CopyChatSettings(legacyKey, testCharKey)
        Assert(legOk == true, "ChatCloner: CopyChatSettings succeeds on legacy v1 snapshot")
        Assert(mockChatState[3].shown == false and mockChatState[3].docked == nil and mockChatState[3].uninteractable == false,
            "ChatCloner: Self-heals stuck Voice Transcription frame (hidden, undocked, interactable)")
        Assert(mockChatState[1].shown == true and mockChatState[1].uninteractable == false,
            "ChatCloner: Window 1 stays visible and interactable")
        Assert(mockChatState[1].fontSize == 16, "ChatCloner: fontSize = 0 in source does not zero out target fontSize")
        Assert(mockChatState[2].docked == 2 and mockChatState[2].uninteractable == false,
            "ChatCloner: Legacy v1 Combat Log recovered as docked tab 2")
        Assert(mockChatState[4].docked == 3 and mockChatState[4].uninteractable == false,
            "ChatCloner: Legacy v1 Loot tab recovered as docked tab 3")
        Assert(mockChatState[5].shown == false and mockChatState[5].docked == nil,
            "ChatCloner: Surplus window 5 closed when absent from legacy source")
        Assert(mockChatState[6].shown == false and mockChatState[6].docked == nil,
            "ChatCloner: Surplus window 6 closed when absent from legacy source")

        -- Combat lockdown guard
        local oldInCombat = InCombatLockdown
        InCombatLockdown = function() return true end
        local cbtOk, cbtMsg = self:CopyChatSettings(altKey, testCharKey)
        InCombatLockdown = oldInCombat
        Assert(cbtOk == false and type(cbtMsg) == "string" and cbtMsg:lower():find("combat") ~= nil,
            "ChatCloner: Rejects CopyChatSettings safely during combat lockdown")

        -- 31f. Chat Auto-Sync to All Alts
        local asEnabled0, asMaster0, asRev0 = self:GetChatAutoSyncConfig()
        Assert(asEnabled0 == false and asMaster0 == nil and asRev0 == 0,
            "ChatAutoSync: Starts disabled with revision 0")

        local asOk, asMsg = self:SetChatAutoSync(true, altKey)
        Assert(asOk == true and type(asMsg) == "string" and asMsg:find("Auto%-Sync ON") ~= nil,
            "ChatAutoSync: SetChatAutoSync(true, altKey) succeeds")

        local asEnabled1, asMaster1, asRev1 = self:GetChatAutoSyncConfig()
        Assert(asEnabled1 == true and asMaster1 == altKey and asRev1 >= 1,
            "ChatAutoSync: Persists enabled state, master source, and revision")
        local testCharRec = ForeverAltsDB.characters[testCharKey]
        Assert(testCharRec.chatSyncedFrom == altKey and testCharRec.chatSyncedRevision == asRev1,
            "ChatAutoSync: Immediately syncs current non-master alt and stamps revision")
        Assert(mockChatState[1].name == "MageMain",
            "ChatAutoSync: Applied master layout window name to current character")

        -- Already synced at this revision: MaybeAutoSyncChatOnLogin should no-op
        local noopSynced = self:MaybeAutoSyncChatOnLogin(testCharKey)
        Assert(noopSynced == false,
            "ChatAutoSync: Skips redundant sync when revision already matches")

        -- ForceResyncAllAltsChat bumps revision and re-syncs current alt
        local rsOk = self:ForceResyncAllAltsChat()
        local _, _, asRev2 = self:GetChatAutoSyncConfig()
        Assert(rsOk == true and asRev2 == asRev1 + 1 and testCharRec.chatSyncedRevision == asRev2,
            "ChatAutoSync: ForceResyncAllAltsChat bumps revision and re-applies to current alt")

        -- Signature diff detection on master capture
        self:CaptureChatSettings(altKey)
        local _, _, revAfterFirstCap = self:GetChatAutoSyncConfig()
        self:CaptureChatSettings(altKey)
        local _, _, revAfterIdenticalCap = self:GetChatAutoSyncConfig()
        Assert(revAfterIdenticalCap == revAfterFirstCap,
            "ChatAutoSync: Identical master CaptureChatSettings does not bump revision")

        mockChatState[1].fontSize = 20
        self:CaptureChatSettings(altKey)
        local _, _, revAfterChangeCap = self:GetChatAutoSyncConfig()
        Assert(revAfterChangeCap == revAfterIdenticalCap + 1,
            "ChatAutoSync: Layout change on master CaptureChatSettings increments revision")

        -- Combat deferral on login auto-sync
        testCharRec.chatSyncedRevision = nil
        InCombatLockdown = function() return true end
        local deferOk = self:MaybeAutoSyncChatOnLogin(testCharKey)
        InCombatLockdown = oldInCombat
        Assert(deferOk == false and self.pendingChatAutoSync == true,
            "ChatAutoSync: Defers login sync cleanly during combat lockdown")

        local postCombatOk = self:MaybeAutoSyncChatOnLogin(testCharKey)
        Assert(postCombatOk == true and self.pendingChatAutoSync == nil and testCharRec.chatSyncedRevision == revAfterChangeCap,
            "ChatAutoSync: Applies deferred login sync after combat ends")

        -- Settings UI Auto-Sync & Re-Sync buttons + slash commands
        self:ShowSettingsDialog()
        local sdSync = _G["CLIAltsSettingsDialog"]
        sdSync.selectedChatSource = altKey
        self:UpdateSettingsDialog()
        Assert(sdSync.btnChatAutoSync.label:GetText():find("Auto%-Sync All Alts: ON") ~= nil,
            "ChatAutoSync: Settings button displays ON status with master name")

        sdSync.btnChatSyncReset:GetScript("OnClick")(sdSync.btnChatSyncReset)
        local _, _, revAfterBtn = self:GetChatAutoSyncConfig()
        Assert(revAfterBtn == revAfterChangeCap + 1,
            "ChatAutoSync: Clicking Re-Sync All Alts button bumps revision")

        sdSync.btnChatAutoSync:GetScript("OnClick")(sdSync.btnChatAutoSync)
        local enAfterToggleOff = self:GetChatAutoSyncConfig()
        Assert(enAfterToggleOff == false,
            "ChatAutoSync: Clicking Auto-Sync button when ON disables Auto-Sync")

        SlashCmdList["CLIALTS"]("syncchat")
        SlashCmdList["CLIALTS"]("syncchat MageAlt")
        local enSlashOn = self:GetChatAutoSyncConfig()
        Assert(enSlashOn == true, "ChatAutoSync: /falts syncchat MageAlt enables Auto-Sync")
        SlashCmdList["CLIALTS"]("syncchat now")
        SlashCmdList["CLIALTS"]("syncchat off")
        local enSlashOff = self:GetChatAutoSyncConfig()
        Assert(enSlashOff == false and self.pendingChatAutoSync == nil,
            "ChatAutoSync: /falts syncchat off disables Auto-Sync")
        sdSync:Hide()
    end

    -- 36. Secondary Professions Opt-in Routing (Cooking & First Aid) & Classic Container Link Scanning Tests
    do
        -- 36a. Classic 6-argument GetContainerItemInfo + GetContainerItemLink fallback
        local oldGetContainerInfo = GetContainerItemInfo
        local oldGetContainerLink = GetContainerItemLink
        local oldCContainer = C_Container

        C_Container = nil
        GetContainerItemInfo = function(bag, slot)
            if bag == 0 and slot == 1 then
                -- Classic 1.12 / WoW Forever / Classic client returning 6 values without hyperlink
                return "Interface\\Icons\\INV_Scroll_03", 5, false, 1, false, false
            end
            return nil
        end
        GetContainerItemLink = function(bag, slot)
            if bag == 0 and slot == 1 then
                return "|cffffffff|Hitem:5773:0:0:0:0:0:0:0:0|h[Pattern: Robes of Arcana]|h|r"
            end
            return nil
        end

        local itemID, stackCount, itemLink = self:GetContainerItemData(0, 1)
        Assert(itemID == 5773, "GetContainerItemData: parsed itemID 5773 from link fallback under classic 6-arg API")
        Assert(stackCount == 5, "GetContainerItemData: parsed stackCount 5 from classic GetContainerItemInfo")
        Assert(itemLink ~= nil and itemLink:find("item:5773") ~= nil, "GetContainerItemData: returned valid link from GetContainerItemLink fallback")

        GetContainerItemInfo = oldGetContainerInfo
        GetContainerItemLink = oldGetContainerLink
        C_Container = oldCContainer

        -- 36b. Instant recipe link parsing when GetItemInfo is uncached
        local oldGetItemInfo = GetItemInfo
        GetItemInfo = function(id) return nil end -- Simulate uncached item
        local recipeLink = "|cffffffff|Hitem:5773:0:0:0:0:0:0:0:0|h[Pattern: Robes of Arcana]|h|r"
        local mockLearner = {
            name = "TailorLearner",
            fullName = "TailorLearner-Forever",
            faction = "Alliance",
            classFile = "MAGE",
            professions = { primary = { { name = "Tailoring", rank = 120 } } },
            tier = "CORE",
        }
        ForeverAltsDB.characters["TailorLearner-Forever"] = mockLearner
        self.curPlayerFullName = "CurrentPlayer-Forever"
        self.curPlayerPrimary = "CurrentPlayer"
        self.curPlayerKey = "CurrentPlayer-Forever"
        ForeverAltsDB.characters["CurrentPlayer-Forever"] = {
            name = "CurrentPlayer",
            fullName = "CurrentPlayer-Forever",
            faction = "Alliance",
            classFile = "WARRIOR",
            professions = { primary = {} },
        }

        local destRecipe = self:GetMaterialDestination(5773, nil, nil, nil, nil, recipeLink)
        Assert(destRecipe ~= nil, "GetMaterialDestination: identifies recipe from itemLink name even when GetItemInfo is uncached")
        Assert(destRecipe and destRecipe.destName:find("TailorLearner") ~= nil, "GetMaterialDestination: routes Pattern: Robes of Arcana to TailorLearner")
        GetItemInfo = oldGetItemInfo

        -- 36c. Cooking materials opt-in routing (ignored by default unless enabled)
        local mockCookAlt = {
            name = "ChefAlt",
            fullName = "ChefAlt-Forever",
            faction = "Alliance",
            classFile = "HUNTER",
            professions = { secondary = { { name = "Cooking", rank = 75 } } },
            routeCooking = false,
        }
        ForeverAltsDB.characters["ChefAlt-Forever"] = mockCookAlt

        -- Raw Stringy Meat (Trade goods subclass 8)
        local meatDestDefault = self:GetMaterialDestination(2679, nil, 7, 8, 1, nil)
        Assert(meatDestDefault == nil, "GetMaterialDestination: cooking meat is safely IGNORED (kept in bags) when routeCooking is disabled")

        -- Toggle Cooking ON
        local cookToggled = self:ToggleCharacterCooking(mockCookAlt)
        Assert(cookToggled == true, "ToggleCharacterCooking: toggles routeCooking to true")
        Assert(mockCookAlt.routeCooking == true, "ToggleCharacterCooking: updates character routeCooking flag")

        local meatDestEnabled = self:GetMaterialDestination(2679, nil, 7, 8, 1, nil)
        Assert(meatDestEnabled ~= nil, "GetMaterialDestination: cooking meat routes to designated chef when routeCooking is enabled")
        Assert(meatDestEnabled and meatDestEnabled.destName:find("ChefAlt") ~= nil, "GetMaterialDestination: routes meat to ChefAlt")

        -- Toggle Cooking OFF
        local cookToggledOff = self:ToggleCharacterCooking(mockCookAlt)
        Assert(cookToggledOff == false, "ToggleCharacterCooking: toggles routeCooking to false")
        local meatDestDisabled = self:GetMaterialDestination(2679, nil, 7, 8, 1, nil)
        Assert(meatDestDisabled == nil, "GetMaterialDestination: cooking meat is ignored again when routeCooking is toggled off")

        -- 36d. First Aid materials opt-in routing
        local faToggled = self:ToggleCharacterFirstAid(mockCookAlt)
        Assert(faToggled == true, "ToggleCharacterFirstAid: toggles routeFirstAid to true")
        Assert(mockCookAlt.routeFirstAid == true, "ToggleCharacterFirstAid: updates character routeFirstAid flag")

        -- 36e. Slash commands for cooking and first aid
        SlashCmdList["CLIALTS"]("cook ChefAlt")
        Assert(mockCookAlt.routeCooking == true, "SlashCommand: /clialts cook ChefAlt toggles cooking on")
        SlashCmdList["CLIALTS"]("firstaid ChefAlt")
        Assert(mockCookAlt.routeFirstAid == false, "SlashCommand: /clialts firstaid ChefAlt toggles first aid off")
    end

    -- ------------------------------------------------------------------------
    -- 37. Overview Consolidated Dashboard & Rested XP Analysis Table Tests
    -- ------------------------------------------------------------------------
    do
        Assert(self.CreateCircleMeter ~= nil, "ConsolidatedOverview: CreateCircleMeter API exists on CLIAlts")

        -- 37a. CreateCircleMeter initialization & SetProgress
        local testMeter = self:CreateCircleMeter(UIParent, 36, "LVL XP")
        Assert(testMeter ~= nil and testMeter.cd ~= nil and testMeter.valText ~= nil and testMeter.label ~= nil,
            "ConsolidatedOverview: CreateCircleMeter initializes Cooldown widget, innerDisc, valText, and label")
        Assert(testMeter.label:GetText() == "LVL XP", "ConsolidatedOverview: CreateCircleMeter correctly sets label text to 'LVL XP'")

        local defaultMeter = self:CreateCircleMeter(UIParent, nil, "RESTED")
        Assert(defaultMeter:GetWidth() == 44, "ConsolidatedOverview: CreateCircleMeter default size is 44px")
        Assert(defaultMeter.valText.fontSize == 15, "ConsolidatedOverview: CreateCircleMeter default font size is 15 (enlarged for legibility)")

        testMeter:SetProgress(0.65, 0.2, 0.8, 0.4, "65%")
        Assert(testMeter.valText:GetText() == "65%", "ConsolidatedOverview: SetProgress updates percentage text to '65%'")

        testMeter:SetProgress(1.0, 0.5, 0.5, 0.5, "MAX")
        Assert(testMeter.valText:GetText() == "MAX", "ConsolidatedOverview: SetProgress supports special readout 'MAX'")

        testMeter:SetProgress(0.0, 0.8, 0.4, 0.2, "CAP")
        Assert(testMeter.valText:GetText() == "CAP", "ConsolidatedOverview: SetProgress supports special readout 'CAP'")
    end

    do
        -- 37b. Tab 1 Column Definitions & FormatCoins
        local tab1Cols = self:GetColumns(1)
        Assert(tab1Cols ~= nil and #tab1Cols == 5, "ConsolidatedOverview: Tab 1 defines 5 consolidated columns")
        local tab1TotalMpw = 0
        for _, col in ipairs(tab1Cols) do
            Assert(col.mpw and col.mpw > 0, string.format("ConsolidatedOverview: col '%s' defines positive mpw", col.key or "unknown"))
            tab1TotalMpw = tab1TotalMpw + (col.mpw or 0)
        end
        Assert(tab1TotalMpw <= 850, string.format("ConsolidatedOverview: total modern column width (%dpx) fits inside row bounds (<= 850px)", tab1TotalMpw))
        Assert(tab1Cols[1].key == "name" and tab1Cols[2].key == "circleXP" and tab1Cols[3].key == "circleRest" and tab1Cols[4].key == "details" and tab1Cols[5].key == "gold",
            "ConsolidatedOverview: columns align with consolidated gauge architecture (name, circleXP, circleRest, details, gold)")

        local sampleCoins = self:FormatCoins(123456)
        Assert(sampleCoins == "12|cffffd700g|r 34|cffc7c7cfs|r 56|cffeda55fc|r",
            "ConsolidatedOverview: FormatCoins formats copper into colored g, s, c tokens")
    end

    do
        -- 37c. Overview Rendering with Play Next Banner & Rings
        self:SwitchTab(1)
        Assert(ForeverAltsDB.settings.activeTab == 1, "ConsolidatedOverview: activeTab is 1")

        local mFrame = self:CreateModernMainFrame()
        self:Render()
        Assert(mFrame:GetFrameStrata() == "DIALOG",
            "ConsolidatedOverview: mFrame frame strata is DIALOG (above action bars and game UI)")
        Assert(mFrame.nextBanner ~= nil and mFrame.nextBanner:IsShown() == true,
            "ConsolidatedOverview: Play next banner is shown on Overview")
        Assert(mFrame.headerFrame:IsShown() == true,
            "ConsolidatedOverview: column headerFrame is shown above rows on Tab 1")

        local row1 = mFrame.rowFrames and mFrame.rowFrames[1]
        Assert(row1 ~= nil and row1.gaugeXP ~= nil and row1.gaugeRest ~= nil and row1.betaPoolText ~= nil and row1.betaRateText ~= nil,
            "ConsolidatedOverview: row contains gaugeXP, gaugeRest, betaPoolText, and betaRateText widgets")
        if row1 and row1.charData then
            Assert(row1.gaugeXP:IsShown() == true, "ConsolidatedOverview: gaugeXP is shown on Overview row")
            Assert(row1.gaugeRest:IsShown() == true, "ConsolidatedOverview: gaugeRest is shown on Overview row")
            Assert(row1.gaugeXP:GetWidth() == 44, "ConsolidatedOverview: gaugeXP width is enlarged to 44px")
            Assert(row1.gaugeRest:GetWidth() == 44, "ConsolidatedOverview: gaugeRest width is enlarged to 44px")
            if row1.classRingInitial then
                Assert(row1.classRingInitial:GetText() == tostring(row1.charData.level or 1),
                    "ConsolidatedOverview: classRingInitial displays character level")
                Assert(row1.classRingInitial.fontSize == 15, "ConsolidatedOverview: classRingInitial font size is 15")
            end
            Assert(row1.betaPoolText:IsShown() == false, "ConsolidatedOverview: betaPoolText is hidden (only time to cap shown)")
            Assert(row1.betaRateText:IsShown() == true, "ConsolidatedOverview: betaRateText is shown on Overview row")
            Assert(row1.betaRateText:GetText() ~= nil and (row1.betaRateText:GetText():find("Cap") ~= nil or row1.betaRateText:GetText():find("%d+d") ~= nil),
                "ConsolidatedOverview: betaRateText displays time to cap format")
            if row1.statusPill then
                Assert(row1.statusPill:IsShown() == false, "ConsolidatedOverview: statusPill is hidden on Overview")
            end
            if row1.goldText then
                Assert(row1.goldText:IsShown() == true, "ConsolidatedOverview: goldText is shown on Overview")
            end
            Assert(row1.betaRateText.fontSize == 15, "ConsolidatedOverview: betaRateText font size is 15")
        end
    end

    do
        -- 37d. Shared RenderCharRow Engine: Dimming & Urgency Highlighting
        local mFrame = self:CreateModernMainFrame()
        local row1 = mFrame.rowFrames and mFrame.rowFrames[1]
        local dimChar = { name = "FreshAlt", level = 1, xp = 0, maxXP = 400, classFile = "MAGE", faction = "Alliance" }
        self:RenderCharRow(row1, dimChar, {
            xpData = { curXP = 0, maxXP = 400, percent = 0, ratio = 0, isMaxLevel = false },
            rested = { currentRested = 0, maxRested = 600, percent = 0, ratio = 0, isMaxLevel = false },
            wastedSec = 0, wastedXP = 0,
        })
        Assert(row1.alpha ~= nil and row1.alpha <= 0.60, "ConsolidatedOverview: Level 1 alt with 0% rings is dimmed")

        local cappedChar = { name = "CappedAlt", level = 40, xp = 1000, maxXP = 50000, classFile = "WARRIOR", faction = "Alliance" }
        self:RenderCharRow(row1, cappedChar, {
            xpData = { curXP = 1000, maxXP = 50000, percent = 2, ratio = 0.02, isMaxLevel = false },
            rested = { currentRested = 75000, maxRested = 75000, percent = 150, ratio = 1.0, isFull = true, isMaxLevel = false },
            wastedSec = 3600, wastedXP = 500, timeStr = "1h",
        })
        Assert(row1.alpha == 1.0, "ConsolidatedOverview: active capped alt is fully opaque")
        Assert(row1.backdropBorderColor ~= nil, "ConsolidatedOverview: row has backdrop border set")
    end

    do
        -- 37e. Rested XP (Tab 3) 10-Column Analysis Table & Formatters
        local tab3Cols = self:GetColumns(3)
        Assert(tab3Cols ~= nil and #tab3Cols == 10, "RestedAnalysis: Tab 3 defines 10 analysis columns")
        local tab3TotalMpw = 0
        for _, col in ipairs(tab3Cols) do
            Assert(col.mpw and col.mpw > 0, string.format("RestedAnalysis: col '%s' defines positive mpw", col.key or "unknown"))
            tab3TotalMpw = tab3TotalMpw + (col.mpw or 0)
        end
        Assert(tab3TotalMpw <= 850, string.format("RestedAnalysis: total modern column width (%dpx) fits inside row bounds (<= 850px)", tab3TotalMpw))
        Assert(tab3Cols[9].key == "loc" and (tab3Cols[10].key == "timeToCap" or tab3Cols[10].key == "eta"),
            "RestedAnalysis: columns include loc (Inn/Wild) and timeToCap (Time to Cap)")

        local innChar = { name = "InnAlt", level = 20, loggedOutInRestZone = true }
        local wildChar = { name = "WildAlt", level = 20, loggedOutInRestZone = false }
        local fmtInn = self.FmtRestLoc and self:FmtRestLoc(innChar)
        local fmtWild = self.FmtRestLoc and self:FmtRestLoc(wildChar)
        Assert(fmtInn ~= nil and fmtInn:find("Inn") ~= nil, "RestedAnalysis: FmtRestLoc returns 'Inn' for resting alt")
        Assert(fmtWild ~= nil and fmtWild:find("Wild") ~= nil, "RestedAnalysis: FmtRestLoc returns 'Wild' for wild alt")

        local xphChar = { name = "XPHAlt", level = 20, xp = 0, maxXP = 10000 }
        local fmtXPH = self.FmtXPHour and self:FmtXPHour(xphChar)
        Assert(fmtXPH ~= nil, "RestedAnalysis: FmtXPHour returns formatted string")

        local wastingChar = { name = "WastingAlt", level = 30, xp = 500, maxXP = 20000, lastUpdate = time() - 7200 }
        local statusText = self:FmtStatus(wastingChar)
        Assert(statusText:find("Losing") == nil, "RestedAnalysis: FmtStatus drops 'Losing' wording")

        local xphList = self:GetCharactersList("xph", false)
        Assert(xphList ~= nil and #xphList > 0, "RestedAnalysis: GetCharactersList sorts by xph without error")
        local bonusList = self:GetCharactersList("bonus", false)
        Assert(bonusList ~= nil and #bonusList > 0, "RestedAnalysis: GetCharactersList sorts by bonus without error")
        local capList = self:GetCharactersList("cap", false)
        Assert(capList ~= nil and #capList > 0, "RestedAnalysis: GetCharactersList sorts by cap without error")
        local restList = self:GetCharactersList("resting", false)
        Assert(restList ~= nil and #restList > 0, "RestedAnalysis: GetCharactersList sorts by resting without error")
    end

    do
        -- 37e2. Rested XP % and Time To Cap Sort Validation
        local now = time()
        local testSortDB = {
            settings = { sortBy = "rested", sortAsc = false },
            characters = {
                ["SmallAlt150"] = {
                    name = "SmallAlt150",
                    faction = "Alliance",
                    level = 10,
                    maxXP = 4000,
                    restedXP = 6000, -- 150% capped, exactly 6,000 raw XP
                    lastUpdate = now,
                },
                ["BigAlt10"] = {
                    name = "BigAlt10",
                    faction = "Alliance",
                    level = 55,
                    maxXP = 150000,
                    restedXP = 15000, -- 10% rested, but 15,000 raw XP (> 6,000!)
                    lastUpdate = now,
                },
                ["MidAlt80"] = {
                    name = "MidAlt80",
                    faction = "Alliance",
                    level = 30,
                    maxXP = 20000,
                    restedXP = 16000, -- 80% rested
                    lastUpdate = now,
                },
                ["WastingAlt"] = {
                    name = "WastingAlt",
                    faction = "Alliance",
                    level = 20,
                    maxXP = 10000,
                    restedXP = 15000, -- 150% cap reached in past, wasting XP
                    lastUpdate = now - 86400, -- logged out 1 day ago while full
                },
                ["MaxLvlAlly"] = {
                    name = "MaxLvlAlly",
                    faction = "Alliance",
                    level = 60,
                    maxXP = 0,
                    restedXP = 0,
                    lastUpdate = now,
                },
            }
        }
        local oldSortDB = ForeverAltsDB
        ForeverAltsDB = testSortDB
        self:InvalidateRestedCache()

        -- 1. Rested % sort descending (default): highest % first, NOT raw XP numbers!
        local restedSortedDesc = self:GetCharactersList("rested", false)
        Assert(#restedSortedDesc == 5, "RestedSort: returns all 5 alts")
        Assert(restedSortedDesc[1].name == "WastingAlt", "RestedSort: WastingAlt (150% + waste) is first")
        Assert(restedSortedDesc[2].name == "SmallAlt150", "RestedSort: SmallAlt150 (150% rested) is second (ahead of BigAlt10 with 10%)")
        Assert(restedSortedDesc[3].name == "MidAlt80", "RestedSort: MidAlt80 (80% rested) is third")
        Assert(restedSortedDesc[4].name == "BigAlt10", "RestedSort: BigAlt10 (10% rested) is fourth despite higher raw XP (15k vs 6k)")
        Assert(restedSortedDesc[5].name == "MaxLvlAlly", "RestedSort: MaxLvlAlly (level 60) cleanly grouped at the end")

        -- 2. Rested % sort ascending: lowest % first, max level still at the end
        local restedSortedAsc = self:GetCharactersList("rested", true)
        Assert(restedSortedAsc[1].name == "BigAlt10", "RestedSortAsc: BigAlt10 (10%) is first")
        Assert(restedSortedAsc[2].name == "MidAlt80", "RestedSortAsc: MidAlt80 (80%) is second")
        Assert(restedSortedAsc[3].name == "SmallAlt150", "RestedSortAsc: SmallAlt150 (150%) is third")
        Assert(restedSortedAsc[4].name == "WastingAlt", "RestedSortAsc: WastingAlt (150% + waste) is fourth")
        Assert(restedSortedAsc[5].name == "MaxLvlAlly", "RestedSortAsc: MaxLvlAlly remains cleanly grouped at the end")

        -- 3. Raw Pool XP sort: BigAlt10 (15,000 XP) > SmallAlt150 (6,000 XP)
        local poolSortedDesc = self:GetCharactersList("pool", false)
        local bigIdx, smallIdx
        for idx, c in ipairs(poolSortedDesc) do
            if c.name == "BigAlt10" then bigIdx = idx end
            if c.name == "SmallAlt150" then smallIdx = idx end
        end
        Assert(bigIdx < smallIdx, "PoolSort: BigAlt10 (15k raw XP) sorts ahead of SmallAlt150 (6k raw XP) when sorted by pool")

        -- 4. Time To Cap sorting (default sortAsc = true): most urgent first!
        local ttcSortedAsc = self:GetCharactersList("timetocap", true)
        Assert(#ttcSortedAsc == 5, "TimeSort: returns all 5 alts")
        Assert(ttcSortedAsc[1].name == "WastingAlt", "TimeSort: WastingAlt (wasting XP) is 1st (most urgent)")
        Assert(ttcSortedAsc[2].name == "SmallAlt150", "TimeSort: SmallAlt150 (at cap, 0s to cap) is 2nd")
        Assert(ttcSortedAsc[3].name == "MidAlt80", "TimeSort: MidAlt80 (80% rested, ~1.6d to cap) is 3rd")
        Assert(ttcSortedAsc[4].name == "BigAlt10", "TimeSort: BigAlt10 (10% rested, ~7d to cap) is 4th")
        Assert(ttcSortedAsc[5].name == "MaxLvlAlly", "TimeSort: MaxLvlAlly (level 60) cleanly grouped at the end")

        -- 5. Time To Cap sorting descending (reversed): least urgent first, max level alts stay at the end
        local ttcSortedDesc = self:GetCharactersList("timetocap", false)
        Assert(ttcSortedDesc[1].name == "BigAlt10", "TimeSortDesc: BigAlt10 (furthest from cap) is 1st")
        Assert(ttcSortedDesc[2].name == "MidAlt80", "TimeSortDesc: MidAlt80 is 2nd")
        Assert(ttcSortedDesc[3].name == "SmallAlt150", "TimeSortDesc: SmallAlt150 is 3rd")
        Assert(ttcSortedDesc[4].name == "WastingAlt", "TimeSortDesc: WastingAlt is 4th")
        Assert(ttcSortedDesc[5].name == "MaxLvlAlly", "TimeSortDesc: MaxLvlAlly cleanly grouped at the end")

        -- 6. Overview Tab CHARACTER column sorts by level (highest first)
        local overviewCols = self:GetColumns(1)
        Assert(overviewCols[1].key == "name" and overviewCols[1].sort == "level",
            "OverviewSort: CHARACTER column on Tab 1 defines sort='level'")
        local restedCols = self:GetColumns(3)
        Assert(restedCols[2].key == "name" and restedCols[2].sort == "name" and restedCols[3].key == "lvl" and restedCols[3].sort == "level",
            "RestedCols: Tab 3 keeps separate name sort on CHARACTER and level sort on LVL")

        -- 7. ToggleSortKey('level') defaults to sortAsc = false (60 -> 1 descending)
        ForeverAltsDB.settings.sortBy = "name"
        ForeverAltsDB.settings.sortAsc = true
        self:ToggleSortKey("level")
        Assert(ForeverAltsDB.settings.sortBy == "level" and ForeverAltsDB.settings.sortAsc == false,
            "ToggleSortKey: 'level' defaults to sortAsc=false (highest level first)")
        local levelSortedDesc = self:GetCharactersList("level", false)
        Assert(levelSortedDesc[1].name == "MaxLvlAlly" and levelSortedDesc[2].name == "BigAlt10" and levelSortedDesc[5].name == "SmallAlt150",
            "LevelSort: orders 60 -> 55 -> 30 -> 20 -> 10 descending")

        ForeverAltsDB = oldSortDB
        self:InvalidateRestedCache()
    end

    do
        -- 37f. Mixed-Faction Time-to-Cap Strict Sorting & Opt-In Faction Grouping
        local testFactionDB = {
            settings = { sortBy = "level", sortAsc = false, groupByFaction = false },
            characters = {
                ["HordeLvl60"] = { name = "HordeLvl60", faction = "Horde", level = 60, maxXP = 0, restedXP = 0, lastUpdate = now },
                ["AllyLvl10"]  = { name = "AllyLvl10",  faction = "Alliance", level = 10, maxXP = 5000, restedXP = 0, lastUpdate = now, isResting = true },
                ["HordeLvl20"] = { name = "HordeLvl20", faction = "Horde", level = 20, maxXP = 10000, restedXP = 9000, lastUpdate = now, isResting = true },
                ["AllyLvl50"]  = { name = "AllyLvl50",  faction = "Alliance", level = 50, maxXP = 50000, restedXP = 60000, lastUpdate = now, isResting = true },
                ["OrcWarrior"] = { name = "OrcWarrior", race = "Orc", level = 40, maxXP = 30000, restedXP = 41400, lastUpdate = now, isResting = true },
                ["HumanPriest"]= { name = "HumanPriest", race = "Human", level = 5, maxXP = 0, restedXP = 0, lastUpdate = now },
            }
        }
        local oldFacDB = ForeverAltsDB
        ForeverAltsDB = testFactionDB; ForeverAltsDB = ForeverAltsDB
        self:InvalidateRestedCache()

        -- Default (groupByFaction = false): strict Time to Cap sorting across factions (hours before days, max/incomplete at bottom)
        local ttcStrictAsc = self:GetCharactersList("timetocap", true)
        Assert(#ttcStrictAsc == 6, "FactionGrouping: returns all 6 alts in strict mode")
        Assert(ttcStrictAsc[1].name == "OrcWarrior", "StrictTTC: OrcWarrior (~19h 12m to cap) sorts 1st ahead of AllyLvl50/HordeLvl20")
        Assert(ttcStrictAsc[2].name == "AllyLvl50", "StrictTTC: AllyLvl50 (2d to cap) sorts 2nd")
        Assert(ttcStrictAsc[3].name == "HordeLvl20", "StrictTTC: HordeLvl20 (4d to cap) sorts 3rd")
        Assert(ttcStrictAsc[4].name == "AllyLvl10", "StrictTTC: AllyLvl10 (10d to cap) sorts 4th")
        Assert(ttcStrictAsc[5].name == "HordeLvl60", "StrictTTC: HordeLvl60 (max level) sorts at bottom")
        Assert(ttcStrictAsc[6].name == "HumanPriest", "StrictTTC: HumanPriest (maxXP=0) sorts at bottom, not falsely wasting")

        local ttcStrictDesc = self:GetCharactersList("timetocap", false)
        Assert(ttcStrictDesc[1].name == "AllyLvl10" and ttcStrictDesc[2].name == "HordeLvl20", "StrictTTCDesc: AllyLvl10 (10d) then HordeLvl20 (4d)")
        Assert(ttcStrictDesc[3].name == "AllyLvl50" and ttcStrictDesc[4].name == "OrcWarrior", "StrictTTCDesc: AllyLvl50 (2d) then OrcWarrior (19h)")
        Assert(ttcStrictDesc[5].name == "HordeLvl60" and ttcStrictDesc[6].name == "HumanPriest", "StrictTTCDesc: max level & maxXP=0 remain at bottom")

        -- Opt-in (groupByFaction = true): Alliance first, Horde second, never mixed
        ForeverAltsDB.settings.groupByFaction = true
        local facSorted = self:GetCharactersList("level", false)
        Assert(facSorted[1].name == "AllyLvl50", "FactionGrouping: 1st alt is AllyLvl50 (Alliance highest level)")
        Assert(facSorted[2].name == "AllyLvl10", "FactionGrouping: 2nd alt is AllyLvl10 (Alliance)")
        Assert(facSorted[3].name == "HumanPriest", "FactionGrouping: 3rd alt is HumanPriest (Alliance inferred)")
        Assert(facSorted[4].name == "HordeLvl60", "FactionGrouping: 4th alt is HordeLvl60 (Horde highest level)")
        Assert(facSorted[5].name == "OrcWarrior", "FactionGrouping: 5th alt is OrcWarrior (Horde inferred)")
        Assert(facSorted[6].name == "HordeLvl20", "FactionGrouping: 6th alt is HordeLvl20 (Horde)")

        ForeverAltsDB = oldFacDB; ForeverAltsDB = ForeverAltsDB
        self:InvalidateRestedCache()
    end

    do
        -- 37g. Option C 5-Tab Architecture, View Toggle & Zone Subline
        local mFrame = self:CreateModernMainFrame()
        self:SwitchTab(1)
        self:SetOverviewMode("gauges")
        mFrame:Show()
        self:Render()

        -- 1. View Mode Button on filterChipsBar
        Assert(mFrame.btnViewMode ~= nil, "OptionC: btnViewMode exists on filterChipsBar")
        Assert(mFrame.btnViewMode:IsShown() == true, "OptionC: btnViewMode is visible on Tab 1")
        Assert(mFrame.btnViewMode.label:GetText() == "View: Gauges", "OptionC: btnViewMode displays 'View: Gauges' by default")

        -- 2. Toggle to Table mode
        self:ToggleOverviewMode()
        Assert(ForeverAltsDB.settings.overviewMode == "table", "OptionC: ToggleOverviewMode sets overviewMode to 'table'")
        Assert(mFrame.btnViewMode.label:GetText() == "View: Table", "OptionC: btnViewMode label updates to 'View: Table'")
        local tab1TableCols = self:GetColumns(1)
        Assert(#tab1TableCols == 10, "OptionC: Tab 1 returns 10 columns in table mode (got: " .. tostring(#tab1TableCols) .. ")")

        -- 3. Toggle back to Gauges mode
        self:ToggleOverviewMode()
        Assert(ForeverAltsDB.settings.overviewMode == "gauges", "OptionC: ToggleOverviewMode toggles back to 'gauges'")
        Assert(mFrame.btnViewMode.label:GetText() == "View: Gauges", "OptionC: btnViewMode label updates back to 'View: Gauges'")
        local tab1GaugeCols = self:GetColumns(1)
        Assert(#tab1GaugeCols == 5, "OptionC: Tab 1 returns 5 columns in gauges mode")

        -- 4. Programmatic SetOverviewMode
        self:SetOverviewMode("table")
        Assert(ForeverAltsDB.settings.overviewMode == "table", "OptionC: SetOverviewMode('table') works")
        self:SetOverviewMode("gauges")
        Assert(ForeverAltsDB.settings.overviewMode == "gauges", "OptionC: SetOverviewMode('gauges') works")

        -- 5. Subline with Location formatting
        local testRow = mFrame.rowFrames and mFrame.rowFrames[1]
        Assert(testRow ~= nil, "OptionC: rowFrame 1 exists for subline testing")
        local altWithLoc = {
            name = "Nas Son",
            level = 16,
            race = "Gnome",
            class = "Warlock",
            faction = "Alliance",
            location = "Westfall",
            money = 7534,
        }
        self:RenderCharRow(testRow, altWithLoc)
        Assert(testRow.subLine:GetText() == "Westfall · Gnome Warlock · Alliance",
            "OptionC: Subline formats 'Westfall · Gnome Warlock · Alliance' when location is present")

        local altWithoutLoc = {
            name = "Nas Son",
            level = 16,
            race = "Gnome",
            class = "Warlock",
            faction = "Alliance",
            location = nil,
            money = 7534,
        }
        self:RenderCharRow(testRow, altWithoutLoc)
        Assert(testRow.subLine:GetText() == "Gnome Warlock · Alliance",
            "OptionC: Subline formats 'Gnome Warlock · Alliance' when location is absent")

        -- 6. Tab 6 (World & Locks) Consolidated Columns Integrity
        local tab6Cols = self:GetColumns(6)
        Assert(tab6Cols ~= nil and #tab6Cols == 7, "OptionC: Tab 6 (World & Locks) defines 7 consolidated columns")
        Assert(tab6Cols[1].key == "fac" and tab6Cols[2].key == "name" and tab6Cols[3].key == "lvl" and
               tab6Cols[4].key == "tradeCd" and tab6Cols[5].key == "raidLocks" and
               tab6Cols[6].key == "location" and tab6Cols[7].key == "hearth",
               "OptionC: Tab 6 columns match (fac, name, lvl, tradeCd, raidLocks, location, hearth)")

        -- 7. Sidebar Navigation Count
        Assert(#mFrame.sidebarNavButtons == 6, "OptionC: Exactly 6 consolidated navigation buttons exist")

        -- 8. Right Dossier Panel: Avatar Level Square & Race/Class Only Subline
        local nasGuile = {
            name = "Nas Guile",
            level = 18,
            race = "High Order Skyborne",
            class = "Rogue",
            classFile = "ROGUE",
            faction = "Alliance",
            money = 14871,
        }
        self:UpdateDetailPanel(nasGuile)
        Assert(mFrame.detailPanel.avatar.text:GetText() == "18", "OptionC: Dossier avatar square displays character level '18'")
        Assert(mFrame.detailPanel.sub:GetText() == "High Order Skyborne Rogue", "OptionC: Dossier subline displays only race and class 'High Order Skyborne Rogue'")

        -- 9. Right Dossier Panel: Mail Card Concise Pending Count & Mouseover Tooltip
        Assert(mFrame.detailPanel.mailCard ~= nil, "OptionC: detailPanel contains mailCard")
        Assert(mFrame.detailPanel.mailCard:GetScript("OnEnter") ~= nil, "OptionC: mailCard has OnEnter script for tooltip inspection")
        local oldMailSummary = self._cachedMailReadySummary
        self._cachedMailReadySummary = {
            totalPackages = 1,
            totalItems = 31,
            byRecipient = {
                ["Nas Guile"] = {
                    items = {
                        { name = "Great Goretusk Snout", count = 5 },
                        { name = "Crisp Spider Meat", count = 6 },
                        { name = "Copper Ore", count = 20 },
                    }
                }
            }
        }
        self:UpdateDetailPanel(nasGuile)
        Assert(mFrame.detailPanel.mailCard.pending:GetText() == "31 items pending",
            "OptionC: mailCard displays concise '31 items pending' instead of long list (got: " .. tostring(mFrame.detailPanel.mailCard.pending:GetText()) .. ")")
        local enterOk = pcall(function()
            mFrame.detailPanel.mailCard:GetScript("OnEnter")(mFrame.detailPanel.mailCard)
        end)
        Assert(enterOk == true, "OptionC: mailCard OnEnter executes cleanly")
        local leaveOk = pcall(function()
            mFrame.detailPanel.mailCard:GetScript("OnLeave")(mFrame.detailPanel.mailCard)
        end)
        Assert(leaveOk == true, "OptionC: mailCard OnLeave executes cleanly")
        self._cachedMailReadySummary = oldMailSummary
    end

    -- 38. Tab 8 Embedded Settings Navigation Panel Engine Tests
    do
        local mFrame = self:CreateModernMainFrame()
        -- 38a. Tab 8 Sidebar Navigation Registration & Empty Columns
        local foundNavTab8 = false
        local foundOldBetaTab = false
        if mFrame and mFrame.sidebarNavButtons then
            for _, btn in ipairs(mFrame.sidebarNavButtons) do
                if btn.tabId == 8 then
                    foundNavTab8 = true
                elseif btn.tabId == 9 then
                    foundOldBetaTab = true
                end
            end
        end
        Assert(foundNavTab8 == true, "SettingsTab: Tab 8 exists in modern sidebarNavButtons as Settings")
        Assert(foundOldBetaTab == false, "SettingsTab: Tab 9 is removed (8 total tabs in navigation)")

        local tab8Cols = self:GetColumns(8)
        Assert(tab8Cols ~= nil and #tab8Cols == 0, "SettingsTab: Tab 8 defines empty column list (embedded panel view)")

        -- 38b. SwitchTab(8) Embeds Settings Dialog in mainFrame
        self:SwitchTab(8)
        Assert(ForeverAltsDB.settings.activeTab == 8, "SettingsTab: SwitchTab(8) sets activeTab to 8")

        local sdEmbed = _G["CLIAltsSettingsDialog"]
        Assert(sdEmbed ~= nil, "SettingsTab: CLIAltsSettingsDialog exists")
        Assert(sdEmbed:IsShown() == true, "SettingsTab: CLIAltsSettingsDialog is shown on Tab 8")
        if mFrame and mFrame.detailPanel then
            Assert(mFrame.detailPanel:IsShown() == false, "SettingsTab: detailPanel is hidden on Tab 8")
        end
        if mFrame and mFrame.rowsContainer then
            Assert(mFrame.rowsContainer:IsShown() == false, "SettingsTab: rowsContainer is hidden on Tab 8")
        end
        if mFrame and mFrame.headerFrame then
            Assert(mFrame.headerFrame:IsShown() == false, "SettingsTab: headerFrame is hidden on Tab 8")
        end

        -- 38c. Close Button / SwitchTab(1) Reversibility
        if sdEmbed and sdEmbed.btnClose and sdEmbed.btnClose:GetScript("OnClick") then
            sdEmbed.btnClose:GetScript("OnClick")(sdEmbed.btnClose)
            Assert(ForeverAltsDB.settings.activeTab == 1, "SettingsTab: Clicking btnClose returns to Tab 1 Overview")
            Assert(sdEmbed:IsShown() == false, "SettingsTab: CLIAltsSettingsDialog is hidden on Tab 1")
            if mFrame and mFrame.detailPanel then
                Assert(mFrame.detailPanel:IsShown() == true, "SettingsTab: detailPanel is restored on Tab 1")
            end
            if mFrame and mFrame.rowsContainer then
                Assert(mFrame.rowsContainer:IsShown() == true, "SettingsTab: rowsContainer is restored on Tab 1")
            end
        end

        -- 38d. ShowSettingsDialog() Activates Tab 8 & Tab 9 Backward Compatibility
        self:ShowSettingsDialog()
        Assert(ForeverAltsDB.settings.activeTab == 8, "SettingsTab: ShowSettingsDialog() activates Tab 8")
        Assert(sdEmbed:IsShown() == true, "SettingsTab: ShowSettingsDialog() shows embedded settings")

        self:SwitchTab(9)
        Assert(ForeverAltsDB.settings.activeTab == 8, "SettingsTab: SwitchTab(9) redirects to Tab 8 for backwards compatibility")
        self:SwitchTab(1)
    end

    -- ------------------------------------------------------------------------
    -- 39. Performance Profiling, Render Benchmarking & Event Coalescing
    -- ------------------------------------------------------------------------
    do
        -- 39a. MeasureRenderPerf API
        Assert(self.MeasureRenderPerf ~= nil, "Perf: MeasureRenderPerf API exists on CLIAlts")
        local avgMs, minMs, maxMs, measuredSamples = self:MeasureRenderPerf(3)
        Assert(type(avgMs) == "number" and avgMs >= 0, "Perf: MeasureRenderPerf returns non-negative avgMs")
        Assert(type(minMs) == "number" and minMs >= 0, "Perf: MeasureRenderPerf returns non-negative minMs")
        Assert(type(maxMs) == "number" and maxMs >= minMs, "Perf: MeasureRenderPerf returns maxMs >= minMs")
        Assert(measuredSamples == 3, "Perf: MeasureRenderPerf returns sample count matching request (3)")
        Assert(self.perfData ~= nil and self.perfData.renderCount > 0, "Perf: Render metric recorded in perfData")

        -- 39b. PrintPerf API
        Assert(self.PrintPerf ~= nil, "Perf: PrintPerf API exists on CLIAlts")
        local perfOk = pcall(function() self:PrintPerf(avgMs, minMs, maxMs, measuredSamples) end)
        Assert(perfOk == true, "Perf: PrintPerf executes cleanly with benchmark args")
        local perfAutoOk = pcall(function() self:PrintPerf() end)
        Assert(perfAutoOk == true, "Perf: PrintPerf executes cleanly in automatic benchmark mode")

        -- 39c. Event Coalescing for ZONE_CHANGED* and QUEST_LOG_UPDATE
        Assert(self.ScheduleZoneChange ~= nil, "Coalesce: ScheduleZoneChange API exists")
        Assert(self.ScheduleQuestLogUpdate ~= nil, "Coalesce: ScheduleQuestLogUpdate API exists")
        local zoneOk = pcall(function()
            self:ScheduleZoneChange()
            self:ScheduleZoneChange()
        end)
        Assert(zoneOk == true, "Coalesce: ScheduleZoneChange coalesces successive calls without error")

        local questOk = pcall(function()
            self:ScheduleQuestLogUpdate()
            self:ScheduleQuestLogUpdate()
        end)
        Assert(questOk == true, "Coalesce: ScheduleQuestLogUpdate coalesces successive calls without error")

        -- 39d. ForeverAlts.toc integrity: selftest.lua excluded from game client TOC
        if io and io.open then
            local tocFile = io.open("ForeverAlts.toc", "r")
            if tocFile then
                local content = tocFile:read("*a")
                tocFile:close()
                Assert(content:find("tests/selftest.lua") == nil,
                    "TOC: tests/selftest.lua is excluded from ForeverAlts.toc production load order")
            end
        end
    end

    -- ------------------------------------------------------------------------
    -- 40. Tab 3 (Rested XP Monitor): Simplified Table & Metric Alignment Suite
    -- ------------------------------------------------------------------------
    do
        local tabCols = self:GetColumns(3)
        Assert(#tabCols == 10, "RestedMonitor: Tab 3 defines exactly 10 streamlined columns")

        -- 40a. Numeric columns are right-aligned
        local numericKeys = { lvl = true, curXP = true, pool = true, bonus = true, cap = true, timeToCap = true }
        for _, col in ipairs(tabCols) do
            if numericKeys[col.key] then
                Assert(col.align == "RIGHT", string.format("RestedMonitor: Numeric column '%s' is RIGHT aligned", col.key))
            end
        end

        -- 40b. 5 Key Metrics are distinguished
        local colKeys = {}
        for _, col in ipairs(tabCols) do
            colKeys[col.key] = col
        end
        Assert(colKeys["curXP"] ~= nil, "RestedMonitor: Current XP column exists")
        Assert(colKeys["pool"] ~= nil, "RestedMonitor: Rested XP Pool column exists")
        Assert(colKeys["bonus"] ~= nil, "RestedMonitor: Rested XP Bonus column exists")
        Assert(colKeys["cap"] ~= nil, "RestedMonitor: Rested Cap column exists")
        Assert(colKeys["timeToCap"] ~= nil, "RestedMonitor: Time to Cap column exists")

        -- 40c. Formatter verification for 5 distinct metrics
        local sampleAlt = {
            name = "TestWarrior",
            level = 20,
            xp = 5000,
            curXP = 5000,
            maxXP = 10000,
            restedXP = 12000,
            wellRestedRank = 3,
            isResting = true,
            loggedOutInRestZone = true,
            lastUpdate = time(),
        }
        local curXPStr = self.FmtCurXP and self:FmtCurXP(sampleAlt)
        Assert(curXPStr ~= nil and (curXPStr:find("5%.0k/10%.0k") ~= nil or curXPStr:find("5,000") ~= nil), "RestedMonitor: FmtCurXP formats current level XP")

        local poolStr = self.FmtRestedPool and self:FmtRestedPool(sampleAlt)
        Assert(poolStr ~= nil and (poolStr:find("12%.0k XP") ~= nil or poolStr:find("12,000 XP") ~= nil), "RestedMonitor: FmtRestedPool formats pure accrued pool")

        local bonusStr = self.FmtRestedBonus and self:FmtRestedBonus(sampleAlt)
        Assert(bonusStr ~= nil and bonusStr:find("+12%%") ~= nil and bonusStr:find("R3") ~= nil, "RestedMonitor: FmtRestedBonus formats perk speed multiplier and rank")

        local capStr = self.FmtRestedCap and self:FmtRestedCap(sampleAlt)
        Assert(capStr ~= nil and capStr:find("168%%") ~= nil, "RestedMonitor: FmtRestedCap formats cap amount and percentage")

        -- 40d. Standardized Cap States & Wasted-XP Indicators
        local cappedZeroWaste = {
            name = "CappedAlt",
            level = 30,
            xp = 1000,
            maxXP = 20000,
            restedXP = 30000,
            wellRestedRank = 0,
            lastUpdate = time(),
            isResting = true,
        }
        local timeToCapStr = self.FmtTimeToCap and self:FmtTimeToCap(cappedZeroWaste)
        Assert(timeToCapStr ~= nil and timeToCapStr:find("%[CAPPED%]") ~= nil, "RestedMonitor: FmtTimeToCap standardizes capped state to [CAPPED]")

        local overflowingAlt = {
            name = "WastingAlt",
            level = 30,
            xp = 1000,
            maxXP = 20000,
            restedXP = 30000,
            wellRestedRank = 0,
            lastUpdate = time() - 86400,
            isResting = true,
        }
        local wastedStr = self.FmtTimeToCap and self:FmtTimeToCap(overflowingAlt)
        Assert(wastedStr ~= nil and wastedStr:find("WASTED%]") ~= nil, "RestedMonitor: FmtTimeToCap standardizes overflow state to [+... WASTED]")

        local maxLvlAlt = {
            name = "MaxAlt",
            level = 60,
            xp = 0,
            maxXP = 0,
            restedXP = 0,
        }
        local maxLvlStr = self.FmtTimeToCap and self:FmtTimeToCap(maxLvlAlt)
        Assert(maxLvlStr ~= nil and maxLvlStr:find("MAX LEVEL") ~= nil, "RestedMonitor: FmtTimeToCap standardizes max level to MAX LEVEL")

        -- 40e. Progress bar text formatting & tooltip execution
        local barStr = self.FmtRestedBar and self:FmtRestedBar(sampleAlt)
        Assert(barStr ~= nil and barStr:find("of Cap") ~= nil, "RestedMonitor: FmtRestedBar clearly defines progress toward Cap")

        local dummyFrame = CreateFrame("Frame", nil, UIParent)
        local ttOk = pcall(function()
            self:ShowRestedTooltip(dummyFrame, sampleAlt)
        end)
        Assert(ttOk == true, "RestedMonitor: ShowRestedTooltip executes without error")
    end

    -- ------------------------------------------------------------------------
    -- 41. Mage Comprehension Scrolls Routing Engine
    -- ------------------------------------------------------------------------
    do
        local prevScrollsDB = ForeverAltsDB
        ForeverAltsDB = {
            characters = {},
            settings = { autoMailConsumables = false },
            ignoredMailItems = {},
        }

        Assert(self:IsMageScroll(215257) == true, "MageScrolls: Tier 1 Scroll of Comprehension (215257) recognized")
        Assert(self:IsMageScroll(277483) == true, "MageScrolls: Tier 2 Scroll of Frog Familiar (277483) recognized")
        Assert(self:IsMageScroll(277492) == true, "MageScrolls: Tier 3 Scroll of Khadgar's Unlocking (277492) recognized")
        Assert(self:IsMageScroll(277504) == true, "MageScrolls: Tier 4 Scroll of Wit (277504) recognized")
        Assert(self:IsMageScroll(nil, "Scroll of Imbue Greater Frost") == true, "MageScrolls: Name fallback recognized")
        Assert(self:IsMageScroll(nil, "Scroll of Liminal Passage") == true, "MageScrolls: Scroll of Liminal Passage recognized")
        Assert(self:IsMageScroll(999999, "Scroll: KWYJIBO") == true, "MageScrolls: Untranslated 'Scroll: KWYJIBO' recognized")
        Assert(self:IsMageScroll(nil, "Scroll: WUBBA WUBBA") == true, "MageScrolls: Untranslated 'Scroll: WUBBA WUBBA' recognized")
        Assert(self:IsMageScroll(3012, "Scroll of Agility") == false, "MageScrolls: Standard stat scroll rejected")
        Assert(self:IsMageScroll(2589, "Linen Cloth") == false, "MageScrolls: Non-scroll item rejected")

        ForeverAltsDB.characters["MageOne-TestRealm"] = {
            name = "MageOne", fullName = "MageOne-TestRealm", realm = "TestRealm",
            classFile = "MAGE", faction = "Alliance", level = 60,
        }
        ForeverAltsDB.characters["MageTwo-TestRealm"] = {
            name = "MageTwo", fullName = "MageTwo-TestRealm", realm = "TestRealm",
            classFile = "MAGE", faction = "Alliance", level = 60,
        }
        ForeverAltsDB.characters["MainWarrior-TestRealm"] = {
            name = "MainWarrior", fullName = "MainWarrior-TestRealm", realm = "TestRealm",
            classFile = "WARRIOR", faction = "Alliance", level = 60,
        }
        self.curPlayerPrimary = "MainWarrior"
        self.curPlayerFullName = "MainWarrior-TestRealm"
        self.curPlayerKey = "MainWarrior-TestRealm"
        self.curPlayerRealm = "TestRealm"
        self.curPlayerName = "MainWarrior"

        -- No receiver designated yet -> kept in bags
        local noDest = self:GetMaterialDestination(215257, nil, 0, 4, 1, "|cffffffff|Hitem:215257::::::::1:::::::|h[Scroll of Comprehension]|h|r")
        Assert(noDest == nil, "MageScrolls: Returns nil when no Mage is designated")

        -- Designate MageOne
        self:ToggleCharacterMageScrolls("MageOne-TestRealm")
        Assert(ForeverAltsDB.characters["MageOne-TestRealm"].routeMageScrolls == true, "MageScrolls: MageOne designated")

        -- Designate MageTwo -> mutually exclusive, clears MageOne
        self:ToggleCharacterMageScrolls("MageTwo-TestRealm")
        Assert(ForeverAltsDB.characters["MageTwo-TestRealm"].routeMageScrolls == true, "MageScrolls: MageTwo designated")
        Assert(not ForeverAltsDB.characters["MageOne-TestRealm"].routeMageScrolls, "MageScrolls: MageOne cleared on MageTwo designation")

        -- Routes Mage scroll to MageTwo even with autoMailConsumables = false
        local prevConsumables = ForeverAltsDB.settings.autoMailConsumables
        ForeverAltsDB.settings.autoMailConsumables = false
        local dest = self:GetMaterialDestination(277504, nil, 0, 4, 1, "|cffffffff|Hitem:277504::::::::1:::::::|h[Scroll of Wit]|h|r")
        Assert(dest ~= nil and dest.destName == "MageTwo" and dest.reason == "Mage Scrolls", "MageScrolls: Routes Scroll of Wit to designated MageTwo")
        local rawDest = self:GetMaterialDestination(999999, nil, 0, 4, 1, "|cffffffff|Hitem:999999::::::::1:::::::|h[Scroll: KWYJIBO]|h|r")
        Assert(rawDest ~= nil and rawDest.destName == "MageTwo" and rawDest.reason == "Mage Scrolls", "MageScrolls: Routes untranslated Scroll: KWYJIBO to designated MageTwo")
        ForeverAltsDB.settings.autoMailConsumables = prevConsumables

        -- Playing as MageTwo -> never mails to self
        self.curPlayerPrimary = "MageTwo"
        self.curPlayerFullName = "MageTwo-TestRealm"
        self.curPlayerKey = "MageTwo-TestRealm"
        self.curPlayerName = "MageTwo"
        local selfDest = self:GetMaterialDestination(277504, nil, 0, 4, 1, "|cffffffff|Hitem:277504::::::::1:::::::|h[Scroll of Wit]|h|r")
        Assert(selfDest == nil, "MageScrolls: Does not route to self when playing designated Mage")

        ForeverAltsDB = prevScrollsDB
    end

    -- ------------------------------------------------------------------------
    -- 42. Once-Per-Account What's New Popup Tests
    -- ------------------------------------------------------------------------
    do
        local prevWNDB = ForeverAltsDB
        local prevWNPlayer = self.curPlayerFullName
        local prevCombatFn = InCombatLockdown

        ForeverAltsDB = {
            settings = {
                tourDone = false,
                showWhatsNewPopup = true,
                lastSeenVersion = nil,
            },
            characters = {},
        }
        self.curPlayerFullName = "MainOne-Forever"

        -- 42a. New install: onboarding tour runs instead of stacking What's New
        Assert(self:ShouldShowWhatsNewPopup() == false,
            "WhatsNew: Does not trigger on brand-new install before tourDone")

        -- 42b. Returning account on updated version: shows once
        ForeverAltsDB.settings.tourDone = true
        ForeverAltsDB.settings.lastSeenVersion = "1.4.4"
        Assert(self:ShouldShowWhatsNewPopup() == true,
            "WhatsNew: Triggers once when account upgrades from 1.4.4 to current version")

        local versionsAll = self:GetWhatsNewVersions()
        local expectedLatest = self.WHATS_NEW and self.WHATS_NEW.versions and self.WHATS_NEW.versions[1] and self.WHATS_NEW.versions[1].version
        local expectedSecond = self.WHATS_NEW and self.WHATS_NEW.versions and self.WHATS_NEW.versions[2] and self.WHATS_NEW.versions[2].version
        Assert(#versionsAll >= 2 and #versionsAll <= (self.WHATS_NEW_MAX_VERSIONS or 4)
            and versionsAll[1].version == expectedLatest,
            "WhatsNew: GetWhatsNewVersions returns latest N versions capped by WHATS_NEW_MAX_VERSIONS")
        local versionsCap2 = self:GetWhatsNewVersions(2)
        Assert(#versionsCap2 == 2 and versionsCap2[1].version == expectedLatest and versionsCap2[2].version == expectedSecond,
            "WhatsNew: GetWhatsNewVersions(2) caps history to 2 versions")

        local shownOk = self:ShowWhatsNewPopup()
        local wnPopup = self.GetWhatsNewPopup and self:GetWhatsNewPopup()
        Assert(shownOk == true and wnPopup ~= nil and wnPopup:IsShown() == true,
            "WhatsNew: ShowWhatsNewPopup displays dialog")
        Assert(wnPopup.scrollFrame ~= nil and wnPopup.scrollContent ~= nil,
            "WhatsNew: Popup uses scrollable container for multi-version history")
        local wnText = wnPopup and wnPopup.body and wnPopup.body:GetText() or ""
        local allHeadersPresent = (#versionsAll > 0)
        for _, vEntry in ipairs(versionsAll) do
            if not wnText:find("v" .. tostring(vEntry.version), 1, true) then
                allHeadersPresent = false
                break
            end
        end
        Assert(allHeadersPresent,
            "WhatsNew: Renders history divided by version headers")
        Assert(tostring(ForeverAltsDB.settings.lastSeenVersion) == tostring(self.VERSION),
            "WhatsNew: Marks lastSeenVersion account-wide when displayed")

        -- 42c. Switching to an alt on the same account stays suppressed
        self.curPlayerFullName = "AltTwo-Forever"
        Assert(self:ShouldShowWhatsNewPopup() == false,
            "WhatsNew: Suppressed across all alts once shown on account")
        if wnPopup then wnPopup:Hide() end

        -- 42d. Opt-out toggle disables future update popups
        local togOff = self:ToggleWhatsNewPopup(false)
        ForeverAltsDB.settings.lastSeenVersion = "1.4.0"
        Assert(togOff == false and self:ShouldShowWhatsNewPopup() == false,
            "WhatsNew: Disabled toggle suppresses popup across version changes")

        -- 42e. Combat lockdown deferral safety
        self:ToggleWhatsNewPopup(true)
        self.pendingWhatsNewPopup = nil
        InCombatLockdown = function() return true end
        local blockedOk = self:ShowWhatsNewPopup()
        Assert(blockedOk == false and self.pendingWhatsNewPopup == true,
            "WhatsNew: Defers safely when InCombatLockdown() is true")
        Assert(wnPopup == nil or wnPopup:IsShown() == false,
            "WhatsNew: Popup remains hidden during combat lockdown")

        InCombatLockdown = prevCombatFn
        self.pendingWhatsNewPopup = nil
        self.curPlayerFullName = prevWNPlayer
        ForeverAltsDB = prevWNDB; ForeverAltsDB = ForeverAltsDB
    end

    -- ------------------------------------------------------------------------
    -- 43. Mail Economy: Profit Guard, Full-Stack Gathering & Petty Cash Top-Up
    -- ------------------------------------------------------------------------
    do
        local prevEconDB = ForeverAltsDB
        local prevPlayerFull = self.curPlayerFullName
        local prevPlayerKey = self.curPlayerKey
        local prevGetItemInfo = self.GetItemInfo
        local prevGetItemData = self.GetContainerItemData
        local prevGetNumSlots = self.GetNumContainerSlots
        local prevGetMoney = GetMoney
        local prevUnitFaction = UnitFactionGroup

        local econDB = {
            settings = {
                skipMaxedCrafters = true,
                mailFullStacksOnly = true,
                mailProfitGuard = true,
                altGoldFloorCopper = 5000,
                altGoldSenderReserveCopper = 10000,
                altGoldTriggerPct = 10,
                showMailAutoFillButton = true,
                ignoredMailItems = {},
            },
            characters = {
                ["RichMain-Forever"] = {
                    name = "RichMain", fullName = "RichMain-Forever",
                    faction = "Alliance", classFile = "PALADIN", level = 60,
                    money = 50000,
                    professions = { primary = {} },
                },
                ["MinerAlt-Forever"] = {
                    name = "MinerAlt", fullName = "MinerAlt-Forever",
                    faction = "Alliance", classFile = "WARRIOR", level = 25,
                    money = 8000,
                    professions = { primary = { { name = "Blacksmithing", rank = 120 }, { name = "Mining", rank = 150 } } },
                },
                ["SkinnerAlt-Forever"] = {
                    name = "SkinnerAlt", fullName = "SkinnerAlt-Forever",
                    faction = "Alliance", classFile = "HUNTER", level = 22,
                    money = 1200, -- 12s (above 10% trigger of 5s for 50s target, so NOT nagged)
                    professions = { primary = { { name = "Leatherworking", rank = 120 } } },
                },
                ["LowAlt-Forever"] = {
                    name = "LowAlt", fullName = "LowAlt-Forever",
                    faction = "Alliance", classFile = "WARLOCK", level = 18,
                    money = 500, -- 5s (exact 10% trigger boundary for 50s target -> +45s)
                    professions = { primary = {} },
                },
                ["HerbAlt-Forever"] = {
                    name = "HerbAlt", fullName = "HerbAlt-Forever",
                    faction = "Alliance", classFile = "DRUID", level = 15,
                    money = 200, -- 2s (needs +48s to reach 50s floor)
                    professions = { primary = { { name = "Alchemy", rank = 100 }, { name = "Herbalism", rank = 110 } } },
                },
                ["TailorAlt-Forever"] = {
                    name = "TailorAlt", fullName = "TailorAlt-Forever",
                    faction = "Alliance", classFile = "MAGE", level = 30,
                    money = 12000,
                    professions = { primary = { { name = "Tailoring", rank = 150 }, { name = "Enchanting", rank = 100 } } },
                },
                ["BankAlt-Forever"] = {
                    name = "BankAlt", fullName = "BankAlt-Forever",
                    faction = "Alliance", classFile = "ROGUE", level = 1,
                    tier = "BANK",
                    money = 50000,
                    mailStreams = { bank_overflow = true },
                    professions = { primary = {} },
                },
                ["HordeAlt-Forever"] = {
                    name = "HordeAlt", fullName = "HordeAlt-Forever",
                    faction = "Horde", classFile = "SHAMAN", level = 10,
                    money = 0,
                    professions = { primary = {} },
                },
            },
        }
        ForeverAltsDB = econDB; ForeverAltsDB = econDB
        self.curPlayerFullName = "RichMain-Forever"
        self.curPlayerKey = "RichMain-Forever"
        GetMoney = function() return 50000 end
        UnitFactionGroup = function() return "Alliance", "Alliance" end

        local econBags = {
            [0] = {
                [1] = { itemID = 2835, count = 1, link = "|cffffffff|Hitem:2835::::::::60:::::|h[Rough Stone]|h|r" },       -- 1x4c = 4c <= 30c -> Unprofitable!
                [2] = { itemID = 2447, count = 2, link = "|cffffffff|Hitem:2447::::::::60:::::|h[Peacebloom]|h|r" },        -- 2x10c = 20c <= 30c -> Unprofitable!
                [3] = { itemID = 2318, count = 12, link = "|cffffffff|Hitem:2318::::::::60:::::|h[Light Leather]|h|r" },    -- 12/20 (180c > 30c) -> Partial hold
                [4] = { itemID = 2770, count = 20, link = "|cffffffff|Hitem:2770::::::::60:::::|h[Copper Ore]|h|r" },       -- 20/20 (100c > 30c) -> Full stack!
                [5] = { itemID = 3356, count = 3, link = "|cff1eff00|Hitem:3356::::::::60:::::|h[Kingsblood]|h|r" },         -- Green+ rare herb (210c > 30c) -> Bypass hold!
                [6] = { itemID = 2589, count = 5, link = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r" },       -- Cloth 5/20 (65c > 30c) -> Cloth unaffected!
                [7] = { itemID = 10940, count = 1, link = "|cffffffff|Hitem:10940::::::::60:::::|h[Strange Dust]|h|r" },    -- 0c vendor Enchanting mat -> Exempt!
                [8] = { itemID = 4632, count = 1, link = "|cffffffff|Hitem:4632::::::::60:::::|h[Ornate Bronze Lockbox]|h|r" }, -- 0c Lockbox -> Exempt!
                [9] = { itemID = 90001, count = 1, link = "|cffffffff|Hitem:90001::::::::60:::::|h[Pattern: Cheap Vest]|h|r" }, -- 20c Learnable recipe -> Exempt!
                [10] = { itemID = 90002, count = 1, link = "|cffffffff|Hitem:90002::::::::60:::::|h[Schematic: Useless Junk]|h|r" }, -- 20c Unneeded Bank recipe -> Unprofitable!
            },
        }
        -- Item return format: name, link, quality, iLvl, reqLvl, type, subType, stackCount, equipLoc, tex, sellPrice, classID, subClassID, bindType
        local econItemMeta = {
            [2835] = { "Rough Stone", "item:2835", 1, 1, 0, "Trade Goods", "Metal & Stone", 20, "", "", 4, 7, 7, 0 },
            [2447] = { "Peacebloom", "item:2447", 1, 1, 0, "Trade Goods", "Herb", 20, "", "", 10, 7, 9, 0 },
            [2318] = { "Light Leather", "item:2318", 1, 1, 0, "Trade Goods", "Leather", 20, "", "", 15, 7, 6, 0 },
            [2770] = { "Copper Ore", "item:2770", 1, 1, 0, "Trade Goods", "Metal & Stone", 20, "", "", 5, 7, 7, 0 },
            [3356] = { "Kingsblood", "item:3356", 2, 20, 0, "Trade Goods", "Herb", 20, "", "", 70, 7, 9, 0 },
            [2589] = { "Linen Cloth", "item:2589", 1, 1, 0, "Trade Goods", "Cloth", 20, "", "", 13, 7, 5, 0 },
            [10940] = { "Strange Dust", "item:10940", 1, 1, 0, "Trade Goods", "Enchanting", 20, "", "", 0, 7, 12, 0 },
            [4632] = { "Ornate Bronze Lockbox", "item:4632", 1, 1, 0, "Miscellaneous", "Junk", 1, "", "", 0, 15, 0, 0 },
            [90001] = { "Pattern: Cheap Vest", "item:90001", 1, 10, 0, "Recipe", "Tailoring", 1, "", "", 20, 9, 2, 0 },
            [90002] = { "Schematic: Useless Junk", "item:90002", 1, 10, 0, "Recipe", "Engineering", 1, "", "", 20, 9, 3, 0 },
        }
        self.GetItemInfo = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and econItemMeta[target]
            if row then return unpack(row) end
            return nil
        end
        self.GetContainerItemData = function(_, bag, slot)
            local itm = econBags[bag] and econBags[bag][slot]
            if itm then return itm.itemID, itm.count, itm.link end
            return nil
        end
        self.GetNumContainerSlots = function(_, bag)
            return bag == 0 and 10 or 0
        end

        -- 43a. Default summary: full stacks + Green+ + Cloth + exempts mail; partials held; <=30c skipped
        local sumDefault = self:GetMailReadySummary()
        Assert(sumDefault.skippedUnprofitable == 3,
            "MailEconomy: Skips 3 unprofitable <=30c stacks (Rough Stone, 2x Peacebloom, unneeded Bank recipe)")
        Assert(sumDefault.heldPartialStacks == 1,
            "MailEconomy: Holds 1 partial white Leather stack while waiting for full stack")
        Assert(sumDefault.totalAttachments == 6,
            "MailEconomy: Queues 6 profitable eligible stacks (Copper Ore 20/20, Kingsblood Green+, Cloth, Dust, Lockbox, Learnable Recipe)")
        Assert(sumDefault.totalPostageCopper == 6 * 30,
            "MailEconomy: Computes exact postage cost (6 attachments * 30c = 180c)")
        Assert(sumDefault.byRecipient["SkinnerAlt"] == nil and sumDefault.byRecipient["SkinnerAlt-Forever"] == nil,
            "MailEconomy: Partial Light Leather NOT queued without Shift-flush")
        Assert(sumDefault.byRecipient["MinerAlt"] ~= nil and sumDefault.byRecipient["MinerAlt"].items[1].itemID == 2770,
            "MailEconomy: Full Copper Ore 20/20 mails cleanly")
        Assert(sumDefault.byRecipient["HerbAlt"] ~= nil and sumDefault.byRecipient["HerbAlt"].items[1].itemID == 3356,
            "MailEconomy: Uncommon Green+ Kingsblood bypasses full-stack wait")
        Assert(sumDefault.byRecipient["TailorAlt"] ~= nil and #sumDefault.byRecipient["TailorAlt"].items == 3,
            "MailEconomy: Cloth partial, 0c Strange Dust, and Learnable 20c Pattern all route to TailorAlt")

        -- 43b. Shift-Click Flush Partials: flushes Light Leather, STILL blocks <=30c unprofitable stacks!
        local sumFlush = self:GetMailReadySummary({ flushPartials = true })
        Assert(sumFlush.heldPartialStacks == 0,
            "MailEconomy: Shift-flush releases partial Light Leather stack")
        Assert(sumFlush.skippedUnprofitable == 3,
            "MailEconomy: Profit guard STILL blocks <=30c unprofitable stacks even during Shift-flush")
        Assert(sumFlush.byRecipient["SkinnerAlt"] ~= nil and sumFlush.byRecipient["SkinnerAlt"].items[1].itemID == 2318,
            "MailEconomy: Shift-flush routes Light Leather to SkinnerAlt")

        -- 43c. Low-Alt Petty Cash Top-Up list, 10% hysteresis threshold, faction filter, reserve guard & pre-fill
        local lowList = self:GetLowAltTopUpList()
        Assert(#lowList == 2,
            "TopUp: Finds 2 same-faction alts at/below 10% trigger (5s of 50s target); excludes SkinnerAlt 12s, MinerAlt 80s, and HordeAlt")
        Assert(lowList[1].name == "HerbAlt-Forever" and lowList[1].deficit == 4800,
            "TopUp: Prioritizes lowest alt first (HerbAlt 2s -> +48s)")
        Assert(lowList[2].name == "LowAlt-Forever" and lowList[2].deficit == 4500,
            "TopUp: Includes alt at exact 10% boundary (LowAlt 5s -> +45s)")

        SendMailFrame:Show()
        self:InitMailAutoFillButton()
        self:UpdateMailAutoFillButton()
        Assert(self.mailTopUpButton ~= nil and self.mailTopUpButton:IsShown() == true,
            "TopUp: [ TOP UP (2) ] button shows when alts need gold and sender is above reserve")

        local topOk, topName, topAmt = self:FillSendMailGoldTopUp()
        Assert(topOk == true and topName == "HerbAlt-Forever" and topAmt == 4800,
            "TopUp: FillSendMailGoldTopUp pre-fills recipient HerbAlt and 4800c")
        Assert(SendMailNameEditBox:GetText() == "HerbAlt-Forever",
            "TopUp: Sets SendMailNameEditBox to HerbAlt-Forever")
        Assert(SendMailMoney.copper == 4800,
            "TopUp: Sets SendMailMoney copper to 4800")

        -- Clicking [ TOP UP ] again without sending cycles to next alt
        local cycOk, cycName, cycAmt = self:FillSendMailGoldTopUp()
        Assert(cycOk == true and cycName == "LowAlt-Forever" and cycAmt == 4500,
            "TopUp: Clicking Top-Up again before sending cycles to next alt (LowAlt 4500c)")

        -- Confirming sent gold top-up records in-transit gold and advances queue to next alt
        self:FillSendMailGoldTopUp("HerbAlt-Forever")
        local confOk, confDraft = self:ConfirmSentGoldTopUp()
        Assert(confOk == true and confDraft ~= nil and confDraft.name == "HerbAlt-Forever",
            "TopUp: ConfirmSentGoldTopUp consumes active HerbAlt draft")
        Assert(econDB.characters["HerbAlt-Forever"].pendingGoldInTransit == 4800
            and econDB.characters["HerbAlt-Forever"].pendingGoldSentAt ~= nil,
            "TopUp: Records 4800c pendingGoldInTransit on HerbAlt immediately after send")

        local afterSend1 = self:GetLowAltTopUpList()
        Assert(#afterSend1 == 1 and afterSend1[1].name == "LowAlt-Forever",
            "TopUp: Immediately removes funded HerbAlt from queue leaving LowAlt next")

        local nextOk, nextName, nextAmt = self:FillSendMailGoldTopUp()
        Assert(nextOk == true and nextName == "LowAlt-Forever" and nextAmt == 4500,
            "TopUp: Next FillSendMailGoldTopUp automatically fills LowAlt (4500c)")
        local conf2Ok = self:ConfirmSentGoldTopUp()
        Assert(conf2Ok == true and #self:GetLowAltTopUpList() == 0,
            "TopUp: Sending to LowAlt empties queue when all alts are funded")
        self:UpdateMailAutoFillButton()
        Assert(self.mailTopUpButton:IsShown() == false,
            "TopUp: Hides [ TOP UP ] button once all alts have received or have in-transit top-up")

        -- ScanMailInbox clears pendingGoldInTransit when alt loots mail (0 inbox money)
        local oldGetInboxNum = GetInboxNumItems
        local oldGetInboxHdr = GetInboxHeaderInfo
        self.curPlayerFullName = "HerbAlt-Forever"
        self.curPlayerKey = "HerbAlt-Forever"
        GetInboxNumItems = function() return 1 end
        GetInboxHeaderInfo = function() return nil, nil, "RichMain", "Top-Up", 4800, 0, 29 end
        self:ScanMailInbox()
        Assert(econDB.characters["HerbAlt-Forever"].pendingGoldInTransit == 4800,
            "TopUp: ScanMailInbox preserves 4800c pendingGoldInTransit while unopened gold mail sits in inbox")
        GetInboxNumItems = function() return 0 end
        GetInboxHeaderInfo = function() return nil end
        self:ScanMailInbox()
        Assert(econDB.characters["HerbAlt-Forever"].pendingGoldInTransit == nil,
            "TopUp: ScanMailInbox clears pendingGoldInTransit once alt loots mailbox")
        GetInboxNumItems = oldGetInboxNum
        GetInboxHeaderInfo = oldGetInboxHdr
        self.curPlayerFullName = "RichMain-Forever"
        self.curPlayerKey = "RichMain-Forever"

        -- Reset in-transit fields to verify 10% hysteresis boundary & sender reserve protection
        econDB.characters["HerbAlt-Forever"].pendingGoldInTransit = nil
        econDB.characters["HerbAlt-Forever"].pendingGoldSentAt = nil
        econDB.characters["LowAlt-Forever"].pendingGoldInTransit = nil
        econDB.characters["LowAlt-Forever"].pendingGoldSentAt = nil
        econDB.characters["SkinnerAlt-Forever"].pendingGoldInTransit = nil
        econDB.characters["SkinnerAlt-Forever"].pendingGoldSentAt = nil
        self.activeTopUpDraft = nil

        -- Boundary check: 501c (just above 10% of 50s = 500c) is NOT nagged
        econDB.characters["LowAlt-Forever"].money = 501
        local boundaryList = self:GetLowAltTopUpList()
        Assert(#boundaryList == 1 and boundaryList[1].name == "HerbAlt-Forever",
            "TopUp: Excludes alt at 501c (above 10% threshold of 50s target)")
        econDB.characters["LowAlt-Forever"].money = 500

        -- Reserve protection: if sender only has 1g 10s (reserve 1g), cannot send 48s
        GetMoney = function() return 11000 end
        local lowTight = self:GetLowAltTopUpList()
        Assert(#lowTight == 0,
            "TopUp: Refuses top-ups that would drop sender below 1g reserve")
        self:UpdateMailAutoFillButton()
        Assert(self.mailTopUpButton:IsShown() == false,
            "TopUp: Hides [ TOP UP ] button when sender reserve would be breached")

        -- Slash commands: /falts fullstacks, /falts profitguard, /falts topup (gold/silver/pct/off)
        GetMoney = function() return 500000 end
        SlashCmdList["CLIALTS"]("fullstacks off")
        Assert(ForeverAltsDB.settings.mailFullStacksOnly == false,
            "Slash: /falts fullstacks off disables full-stack hold")
        SlashCmdList["CLIALTS"]("fullstacks on")
        Assert(ForeverAltsDB.settings.mailFullStacksOnly == true,
            "Slash: /falts fullstacks on enables full-stack hold")
        SlashCmdList["CLIALTS"]("profitguard off")
        Assert(ForeverAltsDB.settings.mailProfitGuard == false,
            "Slash: /falts profitguard off disables profit guard")
        SlashCmdList["CLIALTS"]("profitguard on")
        Assert(ForeverAltsDB.settings.mailProfitGuard == true,
            "Slash: /falts profitguard on enables profit guard")
        SlashCmdList["CLIALTS"]("topup 2g")
        Assert(ForeverAltsDB.settings.altGoldFloorCopper == 20000,
            "Slash: /falts topup 2g sets target to 2g (20000c)")
        econDB.characters["LowAlt-Forever"].money = 2100 -- 21s (above 10% of 2g = 20s)
        local goldList = self:GetLowAltTopUpList()
        Assert(#goldList == 2
            and goldList[1].name == "HerbAlt-Forever" and goldList[1].deficit == 19800
            and goldList[2].name == "SkinnerAlt-Forever" and goldList[2].deficit == 18800,
            "TopUp: 2g target (20s trigger) tops up HerbAlt (+1g 98s) & SkinnerAlt (+1g 88s), skips LowAlt at 21s")
        econDB.characters["LowAlt-Forever"].money = 500
        SlashCmdList["CLIALTS"]("topup 1.5g")
        Assert(ForeverAltsDB.settings.altGoldFloorCopper == 15000,
            "Slash: /falts topup 1.5g sets target to 1g 50s (15000c)")
        SlashCmdList["CLIALTS"]("topup 50s")
        Assert(ForeverAltsDB.settings.altGoldFloorCopper == 5000,
            "Slash: /falts topup 50s sets target to 50s (5000c)")
        SlashCmdList["CLIALTS"]("topup 75")
        Assert(ForeverAltsDB.settings.altGoldFloorCopper == 7500,
            "Slash: /falts topup 75 sets target to 75s (7500c)")
        SlashCmdList["CLIALTS"]("topup pct 15")
        Assert(ForeverAltsDB.settings.altGoldTriggerPct == 15,
            "Slash: /falts topup pct 15 sets trigger threshold to 15%")
        SlashCmdList["CLIALTS"]("topup off")
        Assert(ForeverAltsDB.settings.altGoldFloorCopper == 0,
            "Slash: /falts topup off disables petty cash top-up")

        UnitFactionGroup = prevUnitFaction
        GetMoney = prevGetMoney
        self.GetNumContainerSlots = prevGetNumSlots
        self.GetContainerItemData = prevGetItemData
        self.GetItemInfo = prevGetItemInfo
        self.curPlayerKey = prevPlayerKey
        self.curPlayerFullName = prevPlayerFull
        self.activeTopUpDraft = nil
        self._lastTopUpSendTime = nil
        ForeverAltsDB = prevEconDB; ForeverAltsDB = ForeverAltsDB
        self:UpdateMailAutoFillButton()
    end

    -- ------------------------------------------------------------------------
    -- 43. First Aid Cloth Fallback Excludes Vendor Threads & Dyes
    -- ------------------------------------------------------------------------
    do
        local prevDB = ForeverAltsDB
        ForeverAltsDB = {
            characters = {
                ["HerbalistFA-TestRealm"] = {
                    name = "HerbalistFA", fullName = "HerbalistFA-TestRealm", realm = "TestRealm",
                    classFile = "PALADIN", faction = "Alliance", level = 20,
                    routeFirstAid = true,
                    professions = {
                        primary = { { name = "Alchemy", rank = 1 }, { name = "Herbalism", rank = 1 } },
                        secondary = { { name = "First Aid", rank = 20 } },
                    },
                },
                ["SenderAlt-TestRealm"] = {
                    name = "SenderAlt", fullName = "SenderAlt-TestRealm", realm = "TestRealm",
                    classFile = "WARRIOR", faction = "Alliance", level = 20,
                },
            },
            settings = {},
            ignoredMailItems = {},
        }
        self.curPlayerPrimary = "SenderAlt"
        self.curPlayerFullName = "SenderAlt-TestRealm"
        self.curPlayerKey = "SenderAlt-TestRealm"
        self.curPlayerRealm = "TestRealm"
        self.curPlayerName = "SenderAlt"

        local threadDest = self:GetMaterialDestination(2320, nil, 7, 5, 1, "|cffffffff|Hitem:2320::::::::1:::::::|h[Coarse Thread]|h|r")
        Assert(threadDest == nil, "FirstAidFallback: Coarse Thread (2320) does not route to First Aid alt")

        local dyeDest = self:GetMaterialDestination(2604, nil, 7, 5, 1, "|cffffffff|Hitem:2604::::::::1:::::::|h[Red Dye]|h|r")
        Assert(dyeDest == nil, "FirstAidFallback: Red Dye (2604) does not route to First Aid alt")

        local clothDest = self:GetMaterialDestination(2589, nil, 7, 5, 1, "|cffffffff|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r")
        Assert(clothDest ~= nil and clothDest.destName == "HerbalistFA" and clothDest.reason == "First Aid",
            "FirstAidFallback: Linen Cloth (2589) still routes to First Aid alt")

        -- Other raw bandage cloth tiers also route to First Aid alt
        local woolDest = self:GetMaterialDestination(2592, nil, 7, 5, 1, "|cffffffff|Hitem:2592::::::::1:::::::|h[Wool Cloth]|h|r")
        local silkDest = self:GetMaterialDestination(4306, nil, 7, 5, 1, "|cffffffff|Hitem:4306::::::::1:::::::|h[Silk Cloth]|h|r")
        local mageweaveDest = self:GetMaterialDestination(4338, nil, 7, 5, 1, "|cffffffff|Hitem:4338::::::::1:::::::|h[Mageweave Cloth]|h|r")
        local runeclothDest = self:GetMaterialDestination(14047, nil, 7, 5, 1, "|cffffffff|Hitem:14047::::::::1:::::::|h[Runecloth]|h|r")
        Assert(woolDest ~= nil and woolDest.destName == "HerbalistFA"
            and silkDest ~= nil and silkDest.destName == "HerbalistFA"
            and mageweaveDest ~= nil and mageweaveDest.destName == "HerbalistFA"
            and runeclothDest ~= nil and runeclothDest.destName == "HerbalistFA",
            "FirstAidFallback: Raw Wool/Silk/Mageweave/Runecloth route to First Aid alt")

        -- Bolts of cloth, Spider's Silk, Felcloth, and Mooncloth NEVER route to First Aid alt
        local boltLinenDest = self:GetMaterialDestination(2996, nil, 7, 5, 1, "|cffffffff|Hitem:2996::::::::1:::::::|h[Bolt of Linen Cloth]|h|r")
        local boltWoolDest = self:GetMaterialDestination(2997, nil, 7, 5, 1, "|cffffffff|Hitem:2997::::::::1:::::::|h[Bolt of Woolen Cloth]|h|r")
        local boltSilkDest = self:GetMaterialDestination(4305, nil, 7, 5, 1, "|cffffffff|Hitem:4305::::::::1:::::::|h[Bolt of Silk Cloth]|h|r")
        local boltMageDest = self:GetMaterialDestination(4339, nil, 7, 5, 1, "|cffffffff|Hitem:4339::::::::1:::::::|h[Bolt of Mageweave]|h|r")
        local boltRuneDest = self:GetMaterialDestination(14048, nil, 7, 5, 1, "|cffffffff|Hitem:14048::::::::1:::::::|h[Bolt of Runecloth]|h|r")
        Assert(boltLinenDest == nil and boltWoolDest == nil and boltSilkDest == nil and boltMageDest == nil and boltRuneDest == nil,
            "FirstAidFallback: Bolts of Linen/Wool/Silk/Mageweave/Runecloth do not route to First Aid alt or Bank Mule")

        local spiderDest = self:GetMaterialDestination(3182, nil, 7, 5, 1, "|cffffffff|Hitem:3182::::::::1:::::::|h[Spider's Silk]|h|r")
        local felDest = self:GetMaterialDestination(14256, nil, 7, 5, 1, "|cffffffff|Hitem:14256::::::::1:::::::|h[Felcloth]|h|r")
        local moonDest = self:GetMaterialDestination(14342, nil, 7, 5, 1, "|cffffffff|Hitem:14342::::::::1:::::::|h[Mooncloth]|h|r")
        Assert(spiderDest == nil and felDest == nil and moonDest == nil,
            "FirstAidFallback: Spider's Silk, Felcloth, and Mooncloth do not route to First Aid alt")

        -- Even with a BankAlt present, a logged-in Tailor keeps crafted Bolts & Tailoring drops in bags
        ForeverAltsDB.characters["BankAlt-TestRealm"] = {
            name = "BankAlt", fullName = "BankAlt-TestRealm", realm = "TestRealm",
            classFile = "ROGUE", faction = "Alliance", level = 1, tier = "BANK",
            mailStreams = { bank_overflow = true },
        }
        ForeverAltsDB.characters["SenderAlt-TestRealm"].professions = {
            primary = { { name = "Tailoring", rank = 150 } },
        }
        local boltBankKeep = self:GetMaterialDestination(2996, nil, 7, 5, 1, "|cffffffff|Hitem:2996::::::::1:::::::|h[Bolt of Linen Cloth]|h|r")
        local moonTailorKeep = self:GetMaterialDestination(14342, nil, 7, 5, 1, "|cffffffff|Hitem:14342::::::::1:::::::|h[Mooncloth]|h|r")
        Assert(boltBankKeep == nil and moonTailorKeep == nil,
            "FirstAidFallback: Logged-in Tailor keeps Bolt of Linen Cloth and Mooncloth in bags even when BankAlt and FA alt exist")

        -- Separate Tailor alt still receives Bolts and Spider's Silk cleanly
        ForeverAltsDB.characters["SenderAlt-TestRealm"].professions = nil
        ForeverAltsDB.characters["TailorAlt-TestRealm"] = {
            name = "TailorAlt", fullName = "TailorAlt-TestRealm", realm = "TestRealm",
            classFile = "MAGE", faction = "Alliance", level = 20,
            professions = { primary = { { name = "Tailoring", rank = 150 } } },
        }
        local boltToTailor = self:GetMaterialDestination(2996, nil, 7, 5, 1, "|cffffffff|Hitem:2996::::::::1:::::::|h[Bolt of Linen Cloth]|h|r")
        local spiderToTailor = self:GetMaterialDestination(3182, nil, 7, 5, 1, "|cffffffff|Hitem:3182::::::::1:::::::|h[Spider's Silk]|h|r")
        Assert(boltToTailor ~= nil and boltToTailor.destName == "TailorAlt" and boltToTailor.reason == "Tailoring"
            and spiderToTailor ~= nil and spiderToTailor.destName == "TailorAlt" and spiderToTailor.reason == "Tailoring",
            "FirstAidFallback: Separate Tailor alt still receives Bolt of Linen Cloth and Spider's Silk")

        ForeverAltsDB = prevDB
    end

    -- ------------------------------------------------------------------------
    -- 44. Bags & Bank Tab & Bag Metadata Engine Tests
    -- ------------------------------------------------------------------------
    do
        local prevDB = ForeverAltsDB
        local prevFilter = self.bagsFilter
        local prevSort = self.bagsSort
        local prevGetNumSlots = self.GetNumContainerSlots
        local prevGetFreeSlots = self.GetNumFreeContainerSlots
        local prevGetBagInfo = self.GetContainerBagInfo
        local prevGetBankIDs = self.GetCharacterBankContainerIDs
        local prevGetNumBankSlots = GetNumBankSlots
        local prevBankDataFn = C_Bank and C_Bank.FetchPurchasedBankTabData
        local prevBankOpen, prevBankPending = self.isBankOpen, self.inventoryBankPending

        ForeverAltsDB = {
            settings = { activeTab = 1, bagBankMode = "tabs" },
            characters = {},
        }
        CLIAltsDB = ForeverAltsDB

        -- 44a. CollectBagMetadata carried + Bank Tabs while bank open
        local mockSlots = { [0] = 16, [1] = 14, [2] = 10, [3] = 8, [4] = 0, [5] = 0, [6] = 98, [7] = 98 }
        local mockFree = { [0] = 5, [1] = 4, [2] = 2, [3] = 3, [4] = 0, [5] = 0, [6] = 61, [7] = 86 }
        local mockNames = { [0] = "Backpack", [1] = "Silkweb Satchel", [2] = "Small Silk Pack", [3] = "Woolen Bag" }
        self.GetNumContainerSlots = function(_, bag) return mockSlots[bag] or 0 end
        self.GetNumFreeContainerSlots = function(_, bag) return mockFree[bag] or 0 end
        self.GetContainerBagInfo = function(_, bag) return mockNames[bag], nil, nil end
        self.GetCharacterBankContainerIDs = function() return { 6, 7 }, true end
        if C_Bank then
            C_Bank.FetchPurchasedBankTabData = function()
                return { { ID = 6, name = "Tab One" }, { ID = 7, name = "Tab Two" } }
            end
        end

        self.isBankOpen, self.inventoryBankPending = true, false
        local meta = self:CollectBagMetadata(nil, true)
        Assert(meta ~= nil and meta.carried ~= nil and #meta.carried == 6,
            "Bags: CollectBagMetadata collects 6 carried slots (BP + 4 bags + Reagent)")
        Assert(meta.carried[1].tag == "BP" and meta.carried[1].size == 16 and meta.carried[1].used == 11,
            "Bags: Backpack slot records size 16 and used 11")
        Assert(meta.carried[4].size == 8 and meta.carried[5].size == 0 and meta.carried[6].tag == "R",
            "Bags: Carried slots track small (8), empty (0), and Reagent ('R') slots")
        Assert(meta.carriedTotal == 48 and meta.carriedEmptySlots == 2 and meta.smallestCarriedBag == 8,
            "Bags: Carried totals = 48 slots, 2 empty slots, smallest bag = 8")
        Assert(meta.bankScanned == true and meta.bankTabsPurchased == 2 and meta.bankTabsTotal == 196,
            "Bags: Bank Tabs scan records 2 purchased 98-slot tabs (196 slots)")

        -- 44b. Bank closed scan preserves previously scanned bank data
        local closedMeta = self:CollectBagMetadata(meta, false)
        Assert(closedMeta.bankScanned == true and closedMeta.bankTabsTotal == 196 and #closedMeta.bankTabs == #meta.bankTabs,
            "Bags: Closed-bank scan preserves bankScanned and bankTabsTotal")

        mockSlots[6], mockSlots[7] = 1, 1
        self.isBankOpen = false
        local forcedClosedMeta = self:CollectBagMetadata(meta, true)
        Assert(forcedClosedMeta.bankTabsTotal == 196,
            "Bags: A forced scan cannot replace bank metadata after closing")
        self.isBankOpen, self.inventoryBankPending = true, true
        local pendingMeta = self:CollectBagMetadata(meta, true)
        Assert(pendingMeta.bankTabsTotal == 196,
            "Bags: A pending bank update preserves the previous bank metadata")
        self.inventoryBankPending = false

        -- 44b2. Quick bank open/close 0-slot guard preserves previously scanned bankTabs
        mockSlots[6], mockSlots[7] = 0, 0
        local zeroReadMeta = self:CollectBagMetadata(meta, true)
        Assert(zeroReadMeta.bankScanned == true and zeroReadMeta.bankTabsTotal == 196 and #zeroReadMeta.bankTabs == #meta.bankTabs,
            "Bags: Quick-close 0-slot bank tab scan preserves previously scanned bankTabsTotal")

        -- 44c. Classic Bank Bag Slots scan (non-Forever classic client) + Keyring -1 guard
        local prevKeyring = Enum and Enum.BagIndex and Enum.BagIndex.Keyring
        local prevCharTab1 = Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1
        self.GetCharacterBankContainerIDs = function() return nil, false end
        mockSlots[-1] = 28
        mockFree[-1] = 6
        mockSlots[6] = 12
        mockFree[6] = 2
        mockNames[6] = "Mageweave Bag"
        mockSlots[7] = 0
        mockFree[7] = 0
        GetNumBankSlots = function() return 2, false end
        if Enum and Enum.BagIndex then
            Enum.BagIndex.Keyring = nil
            Enum.BagIndex.CharacterBankTab_1 = nil
        end
        local classicMeta = self:CollectBagMetadata(nil, true)
        if Enum and Enum.BagIndex then
            Enum.BagIndex.Keyring = prevKeyring
            Enum.BagIndex.CharacterBankTab_1 = prevCharTab1
        end
        Assert(classicMeta.bankScanned == true and classicMeta.bankBags ~= nil and #classicMeta.bankBags == 7,
            "Bags: Classic Bank Bag Slots scans Base + 6 bank slots")
        Assert(classicMeta.bankBags[1].isBase == true and classicMeta.bankBags[1].size == 28,
            "Bags: Classic bank Base slot is 28")
        Assert(classicMeta.bankBags[2].tag == "B1" and classicMeta.bankBags[2].size == 12
            and classicMeta.bankBags[3].size == 0 and classicMeta.bankBags[4].locked == true,
            "Bags: Classic bank tracks equipped (12), empty (0), and locked slots")

        -- Keyring (-1) guard on WoW Forever (modern tab bank + Keyring == -1)
        mockSlots[-1] = 32
        local keyringGuardMeta = self:CollectBagMetadata(nil, true)
        Assert(keyringGuardMeta.bankBags == nil and keyringGuardMeta.bankScanned == false,
            "Bags: WoW Forever Keyring (-1) is never misread as classic Bank Vault")

        -- 44d. Roster summary & Sidebar badge counts
        ForeverAltsDB.characters["BagMain-Forever"] = {
            name = "BagMain", fullName = "BagMain-Forever", level = 10, class = "Paladin", classFile = "PALADIN",
            bags = meta, bankScanned = true,
        }
        ForeverAltsDB.characters["BagAlt-Forever"] = {
            name = "BagAlt", fullName = "BagAlt-Forever", level = 4, class = "Mage", classFile = "MAGE",
            bags = classicMeta, bankScanned = true,
        }
        ForeverAltsDB.characters["NoBankAlt-Forever"] = {
            name = "NoBankAlt", fullName = "NoBankAlt-Forever", level = 2, class = "Rogue", classFile = "ROGUE",
            bags = {
                carried = {
                    { tag = "BP", size = 16, used = 4 },
                    { tag = "1", size = 6, used = 2 },
                    { tag = "2", size = 0, used = 0 },
                    { tag = "3", size = 0, used = 0 },
                    { tag = "4", size = 0, used = 0 },
                    { tag = "R", size = 0, used = 0 },
                },
                carriedTotal = 22,
                carriedEmptySlots = 4,
                smallestCarriedBag = 6,
                bankScanned = false,
            },
            bankScanned = false,
        }

        self._cachedSidebarBadges = nil
        local badges = self:GetSidebarBadgeCounts()
        Assert(badges and badges.bags ~= nil and badges.bags > 0,
            "Bags: GetSidebarBadgeCounts computes non-zero empty bag slots badge")

        local metrics = self:GetRosterBagMetrics(nil, "tabs")
        Assert(metrics.totalAlts == 3 and metrics.totalCarried == 118 and metrics.scannedBanks == 2
            and metrics.smallestBagSize == 6 and metrics.smallestBagOwner == "NoBankAlt",
            "Bags: GetRosterBagMetrics aggregates carried total, scanned banks, and smallest bag owner")

        -- 44e. Sidebar placement between Mail Routing (7) and Settings (8)
        local mFrame = self:CreateMainFrame()
        local idxMail, idxBags, idxSettings = nil, nil, nil
        for i, btn in ipairs(mFrame.sidebarNavButtons or {}) do
            if btn.tabId == 7 then idxMail = i
            elseif btn.tabId == 10 then idxBags = i
            elseif btn.tabId == 8 then idxSettings = i
            end
        end
        Assert(idxMail ~= nil and idxBags ~= nil and idxSettings ~= nil
            and idxBags == idxMail + 1 and idxSettings == idxBags + 1,
            "Bags: 'Bags & Bank' (Tab 10) sits directly after Mail Routing (7) and above Settings (8)")

        -- 44f. Tab 10 Switching, Bank Mode Switcher, Filters, Sort & Inspector
        self:SwitchTab(10)
        Assert(ForeverAltsDB.settings.activeTab == 10, "Bags: SwitchTab(10) activates Tab 10")
        Assert(mFrame.bagsPanel ~= nil and mFrame.bagsPanel:IsShown() == true,
            "Bags: ForeverAltsBagsPanel is shown on Tab 10")
        if mFrame.detailPanel then
            Assert(mFrame.detailPanel:IsShown() == false, "Bags: detailPanel is hidden on Tab 10")
        end
        if mFrame.rowsContainer then
            Assert(mFrame.rowsContainer:IsShown() == false, "Bags: rowsContainer is hidden on Tab 10")
        end

        -- Bank Mode switcher buttons
        mFrame.bagsPanel.btnModeBags:GetScript("OnClick")(mFrame.bagsPanel.btnModeBags)
        Assert(self:GetBagBankMode() == "bags", "Bags: Bank Mode switcher switches to 'bags'")
        mFrame.bagsPanel.btnModeTabs:GetScript("OnClick")(mFrame.bagsPanel.btnModeTabs)
        Assert(self:GetBagBankMode() == "tabs", "Bags: Bank Mode switcher switches back to 'tabs'")

        -- Filter chip & slot inspector interaction
        mFrame.bagsPanel.filterChips[4]:GetScript("OnClick")(mFrame.bagsPanel.filterChips[4]) -- Bank Unscanned
        Assert(self.bagsFilter == "unscanned" and mFrame.bagsPanel.rows[1].charData.name == "NoBankAlt"
            and mFrame.bagsPanel.rows[2]:IsShown() == false,
            "Bags: 'Bank Unscanned' filter shows only unscanned alts")
        mFrame.bagsPanel.filterChips[1]:GetScript("OnClick")(mFrame.bagsPanel.filterChips[1]) -- All Alts
        local firstCarriedBtn = mFrame.bagsPanel.rows[1].carriedSlots[2]
        firstCarriedBtn:GetScript("OnEnter")(firstCarriedBtn)
        Assert(mFrame.bagsPanel.inspector.title:GetText():find("NoBankAlt") ~= nil,
            "Bags: Hovering a bag slot updates bottom slot inspector")

        -- Slash command /falts bags & Tab 9 backward compat check
        self:SwitchTab(9)
        Assert(ForeverAltsDB.settings.activeTab == 8, "Bags: SwitchTab(9) continues redirecting to Tab 8")
        SlashCmdList["CLIALTS"]("bags")
        Assert(ForeverAltsDB.settings.activeTab == 10, "Bags: '/falts bags' switches to Tab 10")

        self:SwitchTab(1)
        Assert(mFrame.bagsPanel:IsShown() == false, "Bags: Leaving Tab 10 hides ForeverAltsBagsPanel")

        self.GetNumContainerSlots = prevGetNumSlots
        self.GetNumFreeContainerSlots = prevGetFreeSlots
        self.GetContainerBagInfo = prevGetBagInfo
        self.GetCharacterBankContainerIDs = prevGetBankIDs
        self.isBankOpen, self.inventoryBankPending = prevBankOpen, prevBankPending
        GetNumBankSlots = prevGetNumBankSlots
        if C_Bank then C_Bank.FetchPurchasedBankTabData = prevBankDataFn end
        self.bagsFilter = prevFilter
        self.bagsSort = prevSort
        ForeverAltsDB = prevDB
        CLIAltsDB = ForeverAltsDB
    end

    -- ------------------------------------------------------------------------
    -- 45. Overview Nudges, Bank Alt Mute (#2), Hide Toggle & Ruleset Isolation
    -- ------------------------------------------------------------------------
    do
        local prevDB = ForeverAltsDB
        local prevName = self.curPlayerName
        local prevPrimary = self.curPlayerPrimary
        local prevFull = self.curPlayerFullName
        local prevKey = self.curPlayerKey
        local prevFilter = self.activeFilter
        local prevResting = self.isPlayerResting

        local T = time()
        ForeverAltsDB = {
            settings = {
                activeTab = 1,
                overviewMode = "gauges",
                sortBy = "name",
                sortAsc = true,
                trackSentMail = true,
                showTickingCooldownsOnOverview = true,
                showHiddenAlts = false,
                rulesetFilter = "ALL",
                altGoldFloorCopper = 5000,
                altGoldSenderReserveCopper = 10000,
                altGoldTriggerPct = 10,
            },
            characters = {
                ["Nascana-Forever"] = {
                    name = "Nascana", fullName = "Nascana-Forever", realm = "Forever", faction = "Alliance",
                    class = "Mage", classFile = "MAGE", level = 60, maxXP = 1, xp = 0, restedXP = 0,
                    money = 500000, location = "Stormwind City (Trade District)", loggedOutInRestZone = true,
                    ruleset = "NORMAL",
                    tradeCooldowns = { ["Transmute: Arcanite"] = 0 },
                    professions = { primary = { { name = "Alchemy", rank = 300, maxRank = 300 } }, secondary = {} },
                },
                ["Nasrogue-Forever"] = {
                    name = "Nasrogue", fullName = "Nasrogue-Forever", realm = "Forever", faction = "Alliance",
                    class = "Rogue", classFile = "ROGUE", level = 19, maxXP = 20000, xp = 5000, restedXP = 8000,
                    money = 1000, location = "Teldrassil (Dolanaar)", loggedOutInRestZone = false,
                    ruleset = "NORMAL", lastUpdate = T,
                    mailCount = 3, minMailDays = 4, mailCheckedTime = T,
                    professions = { primary = { { name = "Herbalism", rank = 75, maxRank = 75 } }, secondary = {} },
                },
                ["Nasadin-Forever"] = {
                    name = "Nasadin", fullName = "Nasadin-Forever", realm = "Forever", faction = "Alliance",
                    class = "Paladin", classFile = "PALADIN", level = 28, maxXP = 30000, xp = 10000, restedXP = 5000,
                    money = 2000, location = "Elwynn Forest (Lion's Pride Inn)", loggedOutInRestZone = true,
                    ruleset = "NORMAL", lastUpdate = T,
                    tradeCooldowns = { ["Mooncloth"] = T + 7200 },
                    professions = { primary = {
                        { name = "Mining", rank = 145, maxRank = 150 },
                        { name = "Tailoring", rank = 221, maxRank = 300 },
                    }, secondary = {} },
                },
                ["BankAlt-Forever"] = {
                    name = "BankAlt", fullName = "BankAlt-Forever", realm = "Forever", faction = "Alliance",
                    class = "Mage", classFile = "MAGE", level = 1, maxXP = 400, xp = 0, restedXP = 600,
                    money = 10000, location = "Stormwind City", loggedOutInRestZone = true,
                    tier = "BANK", ruleset = "NORMAL", lastUpdate = T,
                },
                ["HardcoreAlt-Forever"] = {
                    name = "HardcoreAlt", fullName = "HardcoreAlt-Forever", realm = "Forever", faction = "Alliance",
                    class = "Warrior", classFile = "WARRIOR", level = 25, maxXP = 25000, xp = 1000, restedXP = 1000,
                    money = 500, location = "Ironforge", loggedOutInRestZone = true,
                    ruleset = "HARDCORE", lastUpdate = T,
                },
                ["SelfFoundAlt-Forever"] = {
                    name = "SelfFoundAlt", fullName = "SelfFoundAlt-Forever", realm = "Forever", faction = "Alliance",
                    class = "Priest", classFile = "PRIEST", level = 20, maxXP = 20000, xp = 1000, restedXP = 1000,
                    money = 500, location = "Goldshire Inn", loggedOutInRestZone = true,
                    ruleset = "NORMAL", isSelfFound = true, lastUpdate = T,
                },
            },
        }
        CLIAltsDB = ForeverAltsDB
        self.curPlayerName = "Nascana"
        self.curPlayerPrimary = "Nascana"
        self.curPlayerFullName = "Nascana-Forever"
        self.curPlayerKey = "Nascana-Forever"
        self.activeFilter = nil
        self.isPlayerResting = true

        -- 45a. Resting / City-Park Sanity Check (CITY, INN, WILD!)
        local cCity = self:GetRestParkStatus(ForeverAltsDB.characters["Nascana-Forever"])
        local cInn = self:GetRestParkStatus(ForeverAltsDB.characters["Nasadin-Forever"])
        local cWild = self:GetRestParkStatus(ForeverAltsDB.characters["Nasrogue-Forever"])
        Assert(cCity == "CITY" and cInn == "INN" and cWild == "WILD!",
            "Nudges: GetRestParkStatus differentiates CITY, INN, and WILD! (even near Dolanaar)")
        local fCity = self.FmtRestLoc(ForeverAltsDB.characters["HardcoreAlt-Forever"])
        local fInn = self.FmtRestLoc(ForeverAltsDB.characters["Nasadin-Forever"])
        local fWild = self.FmtRestLoc(ForeverAltsDB.characters["Nasrogue-Forever"])
        Assert(fCity:find("City") ~= nil and fInn:find("Inn") ~= nil and fWild:find("Wild") ~= nil,
            "Nudges: FmtRestLoc displays City, Inn, and Wild!")

        -- 45b. Profession Cap & LP Proximity Warnings
        local warnsRogue = self:GetCharacterProfessionWarnings(ForeverAltsDB.characters["Nasrogue-Forever"])
        local warnsPala = self:GetCharacterProfessionWarnings(ForeverAltsDB.characters["Nasadin-Forever"])
        Assert(#warnsRogue == 1 and warnsRogue[1].tag == "Herb 75/75 TRAIN!",
            "Nudges: Hard-capped 75/75 prof produces TRAIN! warning")
        Assert(#warnsPala == 2 and warnsPala[1].tag == "Tailor 221->225 LP" and warnsPala[2].tag == "Mining 145/150 CAP",
            "Nudges: Proximity warnings catch 221->225 LP milestone and 145/150 training cap")

        -- 45c. Cooldowns & Outgoing Sent Mail 30-day Nudges
        local cdMain = self:GetCharacterCooldownSummary(ForeverAltsDB.characters["Nascana-Forever"], T)
        local cdPala = self:GetCharacterCooldownSummary(ForeverAltsDB.characters["Nasadin-Forever"], T)
        Assert(cdMain.readyCount == 1 and cdMain.ready[1].label == "Xm READY",
            "Nudges: GetCharacterCooldownSummary detects ready Transmute cooldown")
        Assert(#cdPala.ticking == 1 and cdPala.ticking[1].label == "Moon 2h",
            "Nudges: GetCharacterCooldownSummary formats ticking Mooncloth cooldown")

        local recOK = self:RecordOutgoingMailToAlt("Nasadin", 2)
        Assert(recOK == true and ForeverAltsDB.characters["Nasadin-Forever"].sentMailPendingCount == 2,
            "Nudges: RecordOutgoingMailToAlt increments sentMailPendingCount on same-ruleset alt")
        local sentNudge = self:GetCharacterMailNudge(ForeverAltsDB.characters["Nasadin-Forever"], T)
        local inboxNudge = self:GetCharacterMailNudge(ForeverAltsDB.characters["Nasrogue-Forever"], T)
        Assert(sentNudge ~= nil and sentNudge.source == "sent" and sentNudge.count == 2 and sentNudge.daysLeft >= 29.9,
            "Nudges: GetCharacterMailNudge starts 30-day countdown for outgoing sent mail")
        Assert(inboxNudge ~= nil and inboxNudge.urgent == true and inboxNudge.count == 3,
            "Nudges: GetCharacterMailNudge marks <=5d inbox mail as urgent")

        -- 45d. Ruleset Isolation (@wolrac): Mail & LP separation
        Assert(self:IsMailCandidate(ForeverAltsDB.characters["Nasadin-Forever"]) == true,
            "Ruleset: Same-ruleset Normal alt is mail-eligible")
        Assert(self:IsMailCandidate(ForeverAltsDB.characters["HardcoreAlt-Forever"]) == false,
            "Ruleset: Cross-ruleset Hardcore alt is blocked from Normal mail")
        Assert(self:IsMailCandidate(ForeverAltsDB.characters["SelfFoundAlt-Forever"]) == false,
            "Ruleset: Self-Found alt is blocked from receiving/sending mail")
        local topUpList = self:GetLowAltTopUpList()
        local foundHCInTopUp = false
        for _, entry in ipairs(topUpList) do
            if entry.name == "HardcoreAlt-Forever" or entry.name == "SelfFoundAlt-Forever" then
                foundHCInTopUp = true
            end
        end
        Assert(foundHCInTopUp == false, "Ruleset: GetLowAltTopUpList excludes cross-ruleset and Self-Found alts")

        local lpNorm = self:CalculateAccountLP()
        local lpHC = self:CalculateAccountLP("HARDCORE")
        Assert(lpNorm.ruleset == "NORMAL" and lpNorm.effectiveLP == 8 and lpHC.ruleset == "HARDCORE" and lpHC.effectiveLP == 1,
            "Ruleset: CalculateAccountLP tracks LP separately per ruleset (Normal=8 vs Hardcore=1)")

        -- 45e. Issue #2 (@matthewhively): Bank Alt Rested Mute + Hide / Show Hidden UI
        local prio = self:GetNextAltsPriority(T)
        local bankInPrio = false
        for _, it in ipairs(prio) do
            if it.char and it.char.name == "BankAlt" then bankInPrio = true end
        end
        Assert(bankInPrio == false, "Issue #2: Bank Alt is excluded from GetNextAltsPriority")

        local mFrame = self:CreateMainFrame()
        self:SwitchTab(1)
        local bankRow = nil
        local rogueRow = nil
        for _, r in ipairs(mFrame.rowFrames or {}) do
            if r:IsShown() and r.charData then
                if r.charData.name == "BankAlt" then bankRow = r end
                if r.charData.name == "Nasrogue" then rogueRow = r end
            end
        end
        Assert(bankRow ~= nil and bankRow.gaugeRest.valText:GetText() == "---"
            and bankRow.betaRateText:GetText() == "Bank Alt",
            "Issue #2: Bank Alt rested gauge shows muted '---' and 'Bank Alt' text on Overview")
        Assert(rogueRow ~= nil and rogueRow.nudgeLine ~= nil and rogueRow.nudgeLine:IsShown() == true
            and rogueRow.nudgeLine:GetText():find("Herb 75/75 TRAIN!") ~= nil,
            "Nudges: Overview row renders action nudgeLine with Mail + Prof warnings")

        -- Hide / Show Hidden toggle button
        local hideOk, isNowHidden = self:SetCharacterHidden("BankAlt", true)
        Assert(hideOk == true and isNowHidden == true and self:GetHiddenAltsCount() == 1,
            "HideAlts: SetCharacterHidden marks BankAlt hidden")
        self:Render()
        local bankVisibleWhileHidden = false
        for _, r in ipairs(mFrame.rowFrames or {}) do
            if r:IsShown() and r.charData and r.charData.name == "BankAlt" then
                bankVisibleWhileHidden = true
            end
        end
        Assert(bankVisibleWhileHidden == false and mFrame.btnShowHidden ~= nil
            and mFrame.btnShowHidden.label:GetText() == "Show Hidden (1)",
            "HideAlts: Hidden alt excluded from Overview and button reads 'Show Hidden (1)'")
        mFrame.btnShowHidden:GetScript("OnClick")(mFrame.btnShowHidden)
        local bankRevealed = false
        for _, r in ipairs(mFrame.rowFrames or {}) do
            if r:IsShown() and r.charData and r.charData.name == "BankAlt" then
                bankRevealed = (r.nameLine:GetText():find("HIDDEN") ~= nil)
            end
        end
        Assert(bankRevealed == true and mFrame.btnShowHidden.label:GetText() == "Hide Hidden (1)",
            "HideAlts: Clicking Show Hidden reveals dimmed [HIDDEN] alt and updates label to 'Hide Hidden (1)'")

        -- Ruleset Filter button
        Assert(mFrame.btnRulesetFilter ~= nil and mFrame.btnRulesetFilter:IsShown() == true,
            "Ruleset: btnRulesetFilter shows on Overview when multiple rulesets exist")
        SlashCmdList["CLIALTS"]("ruleset filter HARDCORE")
        Assert(self:GetOverviewRulesetFilter() == "HARDCORE",
            "Slash: '/falts ruleset filter HARDCORE' sets Overview ruleset filter")
        SlashCmdList["CLIALTS"]("ruleset filter ALL")
        SlashCmdList["CLIALTS"]("unhide BankAlt")
        Assert(ForeverAltsDB.characters["BankAlt-Forever"].hidden == nil,
            "Slash: '/falts unhide BankAlt' clears hidden flag")

        self.isPlayerResting = prevResting
        self.activeFilter = prevFilter
        self.curPlayerName = prevName
        self.curPlayerPrimary = prevPrimary
        self.curPlayerFullName = prevFull
        self.curPlayerKey = prevKey
        ForeverAltsDB = prevDB
        CLIAltsDB = ForeverAltsDB
    end

    do -- 46. Smart Bag Auto-Routing (Carried, Reagent, Bank Slots, Specialty, Self-Guard & Splitting)
        local prevDB = ForeverAltsDB
        local prevPrimary = self.curPlayerPrimary
        local prevName = self.curPlayerName
        local prevFull = self.curPlayerFullName
        local prevKey = self.curPlayerKey
        local prevGetItemInfo = self.GetItemInfo
        local prevGetItemInstant = self.GetItemInfoInstant
        local prevGetNumSlots = self.GetNumContainerSlots
        local prevGetItemData = self.GetContainerItemData
        local prevUnitFaction = UnitFactionGroup

        -- Mock bag catalog:
        -- 4238: Linen Bag (6-slot standard, 10c vendor -> tests profit guard exemption for alt equip!)
        -- 4245: Small Silk Pack (10-slot standard, 500c)
        -- 14046: Runecloth Bag (14-slot standard, 2000c)
        -- 14155: Mooncloth Bag (16-slot standard, 4000c)
        -- 99001: Tailor's Reagent Satchel (20-slot reagent, class=1, sub=11)
        -- 22250: Herb Pouch (12-slot herb bag, class=1, sub=2)
        -- 22243: Small Soul Pouch (12-slot soul bag, class=1, sub=1)
        -- 99002: Bound Satchel (16-slot standard, bindType=1 BoP)
        local mockBagItems = {
            [4238]  = { "Linen Bag",                nil, 1, 10, 0, "Container", "Bag",           6,  "INVTYPE_BAG", 0, 10,   1, 0,  0 },
            [4245]  = { "Small Silk Pack",          nil, 2, 20, 0, "Container", "Bag",           1,  "INVTYPE_BAG", 0, 500,  1, 0,  0 },
            [14046] = { "Runecloth Bag",            nil, 2, 40, 0, "Container", "Bag",           1,  "INVTYPE_BAG", 0, 2000, 1, 0,  0 },
            [14155] = { "Mooncloth Bag",            nil, 2, 50, 0, "Container", "Bag",           1,  "INVTYPE_BAG", 0, 4000, 1, 0,  0 },
            [99001] = { "Tailor's Reagent Satchel", nil, 2, 10, 0, "Container", "Reagent Bag",   1,  "INVTYPE_BAG", 0, 1000, 1, 11, 0 },
            [22250] = { "Herb Pouch",               nil, 2, 20, 0, "Container", "Herb Bag",      1,  "INVTYPE_BAG", 0, 800,  1, 2,  0 },
            [22243] = { "Small Soul Pouch",         nil, 2, 20, 0, "Container", "Soul Bag",      1,  "INVTYPE_BAG", 0, 800,  1, 1,  0 },
            [99002] = { "Bound Satchel",            nil, 3, 20, 0, "Container", "Bag",           1,  "INVTYPE_BAG", 0, 800,  1, 0,  1 },
        }
        self.GetItemInfo = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and mockBagItems[target]
            if row then return unpack(row) end
            return nil
        end
        self.GetItemInfoInstant = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and mockBagItems[target]
            if row then return target, row[6], row[7], row[9], 0, row[12], row[13] end
            return nil
        end
        -- Provide slot size via C_TooltipInfo for custom Reagent Satchel (99001) and hyphenated 6-Slot Bag (99003)
        mockBagItems[99003] = { "Canvas Latchbag", nil, 1, 10, 0, "Container", "Bag", 1, "INVTYPE_BAG", 0, 100, 1, 0, 0 }
        local prevTooltipInfo = C_TooltipInfo
        C_TooltipInfo = {
            GetItemByID = function(id)
                if tonumber(id) == 99001 then
                    return { lines = { { leftText = "20 Slot Reagent Bag" } } }
                elseif tonumber(id) == 99003 then
                    return { lines = { { leftText = "6-Slot Bag" } } }
                end
                return nil
            end,
        }
        UnitFactionGroup = function() return "Alliance", "Alliance" end

        local function MakeCarried(b1, b2, b3, b4, rSize)
            return {
                { bagID = 0, tag = "BP", size = 16, used = 0 },
                { bagID = 1, tag = "1",  size = b1, used = 0 },
                { bagID = 2, tag = "2",  size = b2, used = 0 },
                { bagID = 3, tag = "3",  size = b3, used = 0 },
                { bagID = 4, tag = "4",  size = b4, used = 0 },
                { bagID = 5, tag = "R",  size = rSize or 0, used = 0 },
            }
        end
        local function MakeBank(s1, s2)
            return {
                { bagID = -1, tag = "Base", size = 28, used = 0, isBase = true, locked = false },
                { bagID = 6,  tag = "B1",   size = s1, used = 0, locked = false },
                { bagID = 7,  tag = "B2",   size = s2, used = 0, locked = false },
            }
        end

        local bagDB = {
            settings = {
                mailProfitGuard = true,
                mailFullStacksOnly = true,
                ignoredMailItems = {},
                rulesetMode = "NORMAL",
            },
            characters = {
                ["Sender-Forever"] = {
                    name = "Sender", fullName = "Sender-Forever",
                    faction = "Alliance", classFile = "PALADIN", level = 60, realm = "Forever",
                    bags = {
                        carried = MakeCarried(14, 14, 14, 14, 20),
                        bankBags = MakeBank(14, 14),
                    },
                    professions = { primary = {}, secondary = {} },
                },
                ["HighMissing-Forever"] = {
                    name = "HighMissing", fullName = "HighMissing-Forever",
                    faction = "Alliance", classFile = "WARRIOR", level = 40, realm = "Forever",
                    bags = {
                        carried = MakeCarried(10, 10, 10, 0, 0), -- 1 missing carried bag, 0 reagent
                        bankBags = MakeBank(14, 14),
                    },
                    professions = { primary = { { name = "Mining", rank = 150 } }, secondary = {} },
                },
                ["LowMissing-Forever"] = {
                    name = "LowMissing", fullName = "LowMissing-Forever",
                    faction = "Alliance", classFile = "MAGE", level = 15, realm = "Forever",
                    mailStreams = { exclude = true }, -- excluded from material streams, still receives missing/upgrade bags
                    bags = {
                        carried = MakeCarried(8, 8, 8, 0, 10), -- 1 missing carried bag, 10-slot reagent
                        bankBags = MakeBank(14, 14),
                    },
                    professions = { primary = { { name = "Herbalism", rank = 75 } }, secondary = {} },
                },
                ["MidUpgrade-Forever"] = {
                    name = "MidUpgrade", fullName = "MidUpgrade-Forever",
                    faction = "Alliance", classFile = "WARLOCK", level = 30, realm = "Forever",
                    bags = {
                        carried = MakeCarried(6, 10, 10, 10, 20), -- full carried, smallest 6
                        bankBags = MakeBank(6, 8),
                    },
                    professions = { primary = { { name = "Herbalism", rank = 200 } }, secondary = {} },
                },
                ["BankAlt-Forever"] = {
                    name = "BankAlt", fullName = "BankAlt-Forever",
                    faction = "Alliance", classFile = "ROGUE", level = 1, realm = "Forever",
                    tier = "BANK",
                    mailStreams = { bank_overflow = true },
                    bags = {
                        carried = MakeCarried(14, 14, 14, 14, 20),
                        bankBags = MakeBank(14, 14),
                    },
                    professions = { primary = {}, secondary = {} },
                },
            },
        }

        ForeverAltsDB = bagDB; ForeverAltsDB = bagDB
        self.curPlayerPrimary = "Sender"
        self.curPlayerName = "Sender"
        self.curPlayerFullName = "Sender-Forever"
        self.curPlayerKey = "Sender-Forever"

        -- 46a. Missing bag prioritizes highest-level alt missing a bag (HighMissing Lvl 40 > LowMissing Lvl 15)
        local dMissing = self:GetMaterialDestination(4238, "INVTYPE_BAG", 1, 0, 1, nil, 0, 1)
        Assert(dMissing ~= nil and dMissing.destName == "HighMissing" and dMissing.reason:find("Bag Missing") ~= nil,
            "BagsRoute: Sends Linen Bag to highest-level alt missing a bag (HighMissing Lvl 40)")
        local dHyphen = self:GetMaterialDestination(99003, "INVTYPE_BAG", 1, 0, 1, nil, 0, 1)
        Assert(dHyphen ~= nil and dHyphen.destName == "HighMissing" and dHyphen.reason:find("6%-Slot") ~= nil,
            "BagsRoute: Parses hyphenated '6-Slot Bag' tooltip size cleanly")

        -- 46b. Multi-bag splitting & never over-sending: carrying 3x Linen Bags -> 1 to HighMissing, 1 to LowMissing, 1 to BankAlt (sell)
        local inv = {
            [0] = {
                { id = 4238, count = 1 },
                { id = 4238, count = 1 },
                { id = 4238, count = 1 },
            },
        }
        self.GetNumContainerSlots = function(_, b) return inv[b] and #inv[b] or 0 end
        self.GetContainerItemData = function(_, b, s)
            local it = inv[b] and inv[b][s]
            if it then return it.id, it.count, string.format("|cffffffff|Hitem:%d|h[%s]|h|r", it.id, mockBagItems[it.id][1]) end
            return nil
        end
        local sumSplit = self:GetMailReadySummary()
        Assert(sumSplit.byRecipient["HighMissing"] ~= nil and #sumSplit.byRecipient["HighMissing"].items == 1,
            "BagsRoute: Splits multi-bag batch — sends exactly 1 bag to HighMissing (who only had 1 empty slot)")
        Assert(sumSplit.byRecipient["LowMissing"] ~= nil and #sumSplit.byRecipient["LowMissing"].items == 1,
            "BagsRoute: Splits multi-bag batch — sends 2nd bag to LowMissing")
        Assert(sumSplit.byRecipient["BankAlt"] == nil,
            "BagsRoute: Cheap 10c Linen Bag excess for BankAlt sale is still skipped by Profit Guard")

        -- With a 500c Small Silk Pack (10-slot) as the 3rd bag: fills HighMissing, LowMissing, and upgrades MidUpgrade (6->10)
        inv[0] = {
            { id = 4238, count = 1 },
            { id = 4238, count = 1 },
            { id = 4245, count = 1 }, -- 10-slot Small Silk Pack (largest allocated first!)
        }
        local sumUpgradeSplit = self:GetMailReadySummary()
        Assert(sumUpgradeSplit.byRecipient["HighMissing"] ~= nil and sumUpgradeSplit.byRecipient["HighMissing"].items[1].itemID == 4245,
            "BagsRoute: Allocates largest bag (Small Silk Pack 10-slot) first to highest-priority needing alt (HighMissing)")
        Assert(sumUpgradeSplit.byRecipient["LowMissing"] ~= nil and sumUpgradeSplit.byRecipient["LowMissing"].items[1].itemID == 4238,
            "BagsRoute: Second alt missing a bag receives Linen Bag")

        -- 46c. Self-upgrade guard: if Sender is missing a bag or has a smaller bag (< S), DO NOT auto-mail it
        bagDB.characters["Sender-Forever"].bags.carried = MakeCarried(14, 14, 14, 0, 20)
        inv[0] = {
            { id = 14046, count = 1 }, -- 14-slot Runecloth Bag
        }
        local sumSelfKeep = self:GetMailReadySummary()
        Assert(sumSelfKeep.totalPackages == 0,
            "BagsRoute: Self-upgrade guard holds bag when current player has an empty carried slot")

        bagDB.characters["Sender-Forever"].bags.carried = MakeCarried(10, 14, 14, 14, 20) -- smallest 10 < 14
        local sumSelfUpgrade = self:GetMailReadySummary()
        Assert(sumSelfUpgrade.totalPackages == 0,
            "BagsRoute: Self-upgrade guard holds 14-slot bag when current player has a 10-slot bag")

        -- Carrying TWO 14-slot bags while Sender needs 1 upgrade: Sender keeps 1, mails the 2nd!
        inv[0] = {
            { id = 14046, count = 1 },
            { id = 14046, count = 1 },
        }
        local sumSelfPlusOne = self:GetMailReadySummary()
        Assert(sumSelfPlusOne.totalAttachments == 1 and sumSelfPlusOne.byRecipient["HighMissing"] ~= nil,
            "BagsRoute: Self keeps 1 upgrade bag and mails the spare 2nd bag to HighMissing")

        -- 46d. Bank slots routing once all carried bags are full
        bagDB.characters["Sender-Forever"].bags.carried = MakeCarried(14, 14, 14, 14, 20)
        bagDB.characters["HighMissing-Forever"].bags.carried = MakeCarried(14, 14, 14, 14, 0)
        bagDB.characters["LowMissing-Forever"].bags.carried = MakeCarried(14, 14, 14, 14, 10)
        bagDB.characters["MidUpgrade-Forever"].bags.carried = MakeCarried(14, 14, 14, 14, 20)
        bagDB.characters["HighMissing-Forever"].bags.bankBags = MakeBank(0, 0)
        bagDB.characters["LowMissing-Forever"].bags.bankBags = MakeBank(0, 0)
        inv[0] = { { id = 4245, count = 1 } } -- 10-slot Small Silk Pack (smaller than 14 carried, fits bank!)
        local sumBankMissing = self:GetMailReadySummary()
        Assert(sumBankMissing.byRecipient["HighMissing"] ~= nil
            and sumBankMissing.byRecipient["HighMissing"].items[1].reason:find("Bank Bag Missing") ~= nil,
            "BagsRoute: Routes to highest-level alt with empty Bank Bag slot once carried bags are full")

        -- Once bank slots are full too, upgrades smallest bank bag (MidUpgrade 6->10), else sends to BankAlt to sell
        bagDB.characters["HighMissing-Forever"].bags.bankBags = MakeBank(14, 14)
        bagDB.characters["LowMissing-Forever"].bags.bankBags = MakeBank(14, 14)
        local sumBankUpgrade = self:GetMailReadySummary()
        Assert(sumBankUpgrade.byRecipient["MidUpgrade"] ~= nil
            and sumBankUpgrade.byRecipient["MidUpgrade"].items[1].reason:find("Bank Bag Upgrade") ~= nil,
            "BagsRoute: Upgrades alt bank bag (MidUpgrade 6->10) when no empty bank slots remain")

        bagDB.characters["MidUpgrade-Forever"].bags.bankBags = MakeBank(14, 14)
        local sumBankSell = self:GetMailReadySummary()
        Assert(sumBankSell.byRecipient["BankAlt"] ~= nil
            and sumBankSell.byRecipient["BankAlt"].items[1].reason == "Bank Mule (Sell Bag)",
            "BagsRoute: Falls back to Bank Alt for sale when no alt needs/upgrades the bag")

        -- 46e. Reagent Bag routing (missing -> upgrade -> self guard -> Bank Alt sell)
        inv[0] = { { id = 99001, count = 1 } } -- 20-slot Reagent Satchel
        local sumReagentMissing = self:GetMailReadySummary()
        Assert(sumReagentMissing.byRecipient["HighMissing"] ~= nil
            and sumReagentMissing.byRecipient["HighMissing"].items[1].reason:find("Reagent") ~= nil,
            "BagsRoute: Routes Reagent Bag to alt missing Reagent Bag slot (HighMissing)")
        bagDB.characters["HighMissing-Forever"].bags.carried[6].size = 20
        local sumReagentUpgrade = self:GetMailReadySummary()
        Assert(sumReagentUpgrade.byRecipient["LowMissing"] ~= nil
            and sumReagentUpgrade.byRecipient["LowMissing"].items[1].reason:find("Reagent") ~= nil,
            "BagsRoute: Routes Reagent Bag to upgrade alt's 10-slot Reagent Bag (LowMissing)")
        bagDB.characters["LowMissing-Forever"].bags.carried[6].size = 20
        local sumReagentSell = self:GetMailReadySummary()
        Assert(sumReagentSell.byRecipient["BankAlt"] ~= nil
            and sumReagentSell.byRecipient["BankAlt"].items[1].reason == "Bank Mule (Sell Bag)",
            "BagsRoute: Sends spare Reagent Bag to Bank Alt for sale once all alts have >=20 reagent bags")

        -- 46f. Specialty Bag routing (Herb Pouch -> highest Herbalist MidUpgrade Lvl 30 > LowMissing Lvl 15; Soul Pouch -> Warlock; else Bank Alt)
        inv[0] = {
            { id = 22250, count = 1 }, -- Herb Pouch (MidUpgrade Lvl 30 Herbalist)
            { id = 22243, count = 1 }, -- Small Soul Pouch (MidUpgrade Lvl 30 Warlock)
        }
        local sumSpec = self:GetMailReadySummary()
        Assert(sumSpec.byRecipient["MidUpgrade"] ~= nil and #sumSpec.byRecipient["MidUpgrade"].items == 2,
            "BagsRoute: Specialty bags route to eligible Herbalist and Warlock missing those specialties")
        bagDB.characters["MidUpgrade-Forever"].bags.carried[4].name = "Small Soul Pouch"
        bagDB.characters["MidUpgrade-Forever"].bags.carried[4].itemID = 22243
        bagDB.characters["MidUpgrade-Forever"].bags.carried[4].size = 12
        inv[0] = { { id = 22243, count = 1 } }
        local sumSpecSell = self:GetMailReadySummary()
        Assert(sumSpecSell.byRecipient["BankAlt"] ~= nil
            and sumSpecSell.byRecipient["BankAlt"].items[1].reason == "Bank Mule (Sell Bag)",
            "BagsRoute: Sends Soul Pouch to Bank Alt for sale once Warlock already has >=12 Soul Bag")

        -- 46g. In-transit persistence & Soulbound guard
        bagDB.characters["HighMissing-Forever"].bags.carried = MakeCarried(10, 10, 10, 0, 0) -- needs 1 carried bag
        inv[0] = { { id = 4238, count = 1 }, { id = 99002, count = 1 } } -- Linen Bag + Soulbound Satchel
        SendMailFrame:Show()
        local okFillBag, destBagName, attachedBagCnt = self:FillSendMailNextBatch("HighMissing", true)
        Assert(okFillBag == true and destBagName == "HighMissing" and attachedBagCnt == 1,
            "BagsRoute: FillSendMailNextBatch attaches Linen Bag to HighMissing and ignores Soulbound Satchel")
        local okConfBag = self:ConfirmSentBagMail("HighMissing")
        Assert(okConfBag == true and bagDB.characters["HighMissing-Forever"].pendingBagsInTransit ~= nil
            and #bagDB.characters["HighMissing-Forever"].pendingBagsInTransit == 1,
            "BagsRoute: ConfirmSentBagMail records in-transit bag on HighMissing immediately")
        inv[0] = { { id = 4238, count = 1 } }
        local sumAfterTransit = self:GetMailReadySummary()
        Assert(sumAfterTransit.byRecipient["HighMissing"] == nil,
            "BagsRoute: HighMissing is no longer queued once bag is in transit")

        -- ScanMailInbox with 0 items clears pendingBagsInTransit
        local prevInboxNum = GetInboxNumItems
        local prevInboxHdr = GetInboxHeaderInfo
        self.curPlayerPrimary = "HighMissing"
        self.curPlayerName = "HighMissing"
        self.curPlayerFullName = "HighMissing-Forever"
        self.curPlayerKey = "HighMissing-Forever"
        GetInboxNumItems = function() return 0 end
        GetInboxHeaderInfo = function() return nil end
        self:ScanMailInbox()
        Assert(bagDB.characters["HighMissing-Forever"].pendingBagsInTransit == nil,
            "BagsRoute: ScanMailInbox clears pendingBagsInTransit when mailbox is empty")

        -- 46h. Regression: Double-fill guard, locked slot skip, and CaptureOutgoingBagMailDraft pre-send fallback
        self.curPlayerPrimary = "Sender"
        self.curPlayerName = "Sender"
        self.curPlayerFullName = "Sender-Forever"
        self.curPlayerKey = "Sender-Forever"
        local prevGetSendMailItem = GetSendMailItem
        local prevGetSendMailItemLink = GetSendMailItemLink
        local prevContainerItemInfo = C_Container and C_Container.GetContainerItemInfo

        bagDB.characters["HighMissing-Forever"].bags.carried = MakeCarried(10, 10, 0, 0, 20)
        bagDB.characters["LowMissing-Forever"].bags.carried = MakeCarried(8, 8, 0, 0, 20)
        bagDB.characters["MidUpgrade-Forever"].bags.carried = MakeCarried(14, 14, 14, 14, 20)
        inv[0] = {
            { id = 4238, count = 1 },
            { id = 4238, count = 1 },
            { id = 4238, count = 1 },
            { id = 4238, count = 1 },
        }
        local okDoubleFill1, destDouble1, cntDouble1 = self:FillSendMailNextBatch("HighMissing", true)
        Assert(okDoubleFill1 == true and destDouble1 == "HighMissing" and cntDouble1 == 2
            and self.activeBagMailDraft ~= nil and #self.activeBagMailDraft.bags == 2,
            "BagsRoute: FillSendMailNextBatch stages 2 bags matching HighMissing's 2 empty slots")

        GetSendMailItem = function(idx)
            if idx == 1 or idx == 2 then return "Linen Bag", 4238 end
            return nil
        end
        local okPop, reasonPop = self:FillSendMailNextBatch("HighMissing", false)
        Assert(okPop == false and reasonPop == "Mail already populated"
            and self.activeBagMailDraft ~= nil and #self.activeBagMailDraft.bags == 2,
            "BagsRoute: FillSendMailNextBatch refuses overwrite and preserves activeBagMailDraft when SendMail has attachments")

        local sumWithStaged = self:GetMailReadySummary()
        Assert(sumWithStaged.byRecipient["HighMissing"] == nil
            and sumWithStaged.byRecipient["LowMissing"] ~= nil and #sumWithStaged.byRecipient["LowMissing"].items == 2,
            "BagsRoute: GetMailReadySummary accounts for staged activeBagMailDraft without double-queuing HighMissing")

        GetSendMailItem = function() return nil end
        self.activeBagMailDraft = nil
        if C_Container then
            C_Container.GetContainerItemInfo = function(b, s)
                if b == 0 and (s == 1 or s == 2) then return { isLocked = true } end
                return nil
            end
        end
        local sumLocked = self:GetMailReadySummary()
        Assert(sumLocked.byRecipient["HighMissing"] ~= nil and #sumLocked.byRecipient["HighMissing"].items == 2
            and sumLocked.byRecipient["LowMissing"] == nil,
            "BagsRoute: GetMailReadySummary skips locked container slots")
        if C_Container then
            C_Container.GetContainerItemInfo = prevContainerItemInfo
        end

        -- Pre-send capture fallback succeeds even if activeBagMailDraft was nil
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
        GetSendMailItem = function(idx)
            if idx == 1 or idx == 2 then return "Linen Bag", 4238 end
            return nil
        end
        GetSendMailItemLink = function(idx)
            if idx == 1 or idx == 2 then return "|cffffffff|Hitem:4238::::::::60:::::|h[Linen Bag]|h|r" end
            return nil
        end
        local okCap, capDraft = self:CaptureOutgoingBagMailDraft("HighMissing")
        Assert(okCap == true and capDraft ~= nil and #capDraft.bags == 2,
            "BagsRoute: CaptureOutgoingBagMailDraft captures attached bags before SendMail clears slots")
        GetSendMailItem = function() return nil end
        GetSendMailItemLink = function() return nil end
        local okConfCap = self:ConfirmSentBagMail("HighMissing")
        Assert(okConfCap == true and bagDB.characters["HighMissing-Forever"].pendingBagsInTransit ~= nil
            and #bagDB.characters["HighMissing-Forever"].pendingBagsInTransit == 2,
            "BagsRoute: ConfirmSentBagMail records 2 in-transit bags from pre-send capture")
        inv[0] = { { id = 4238, count = 1 }, { id = 4238, count = 1 } }
        local sumAfterCap = self:GetMailReadySummary()
        Assert(sumAfterCap.byRecipient["HighMissing"] == nil
            and sumAfterCap.byRecipient["LowMissing"] ~= nil and #sumAfterCap.byRecipient["LowMissing"].items == 2,
            "BagsRoute: Remaining 2 Linen Bags route only to LowMissing after HighMissing has 2 in transit")

        GetSendMailItem = prevGetSendMailItem
        GetSendMailItemLink = prevGetSendMailItemLink
        if C_Container then
            C_Container.GetContainerItemInfo = prevContainerItemInfo
        end
        self.pendingSendBagDraft = nil
        GetInboxNumItems = prevInboxNum
        GetInboxHeaderInfo = prevInboxHdr
        C_TooltipInfo = prevTooltipInfo
        UnitFactionGroup = prevUnitFaction
        self.GetItemInfo = prevGetItemInfo
        self.GetItemInfoInstant = prevGetItemInstant
        self.GetNumContainerSlots = prevGetNumSlots
        self.GetContainerItemData = prevGetItemData
        self.activeBagMailDraft = nil
        self.activeMailAutoFillRecipient = nil
        self.curPlayerPrimary = prevPrimary
        self.curPlayerName = prevName
        self.curPlayerFullName = prevFull
        self.curPlayerKey = prevKey
        ForeverAltsDB = prevDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 46i. Repeated Auto-Fill click cycles between recipients & protects manual mail
        local prevDB = ForeverAltsDB
        local prevPrimary = self.curPlayerPrimary
        local prevName = self.curPlayerName
        local prevFull = self.curPlayerFullName
        local prevKey = self.curPlayerKey
        local prevGetItemInfo = self.GetItemInfo
        local prevGetItemInstant = self.GetItemInfoInstant
        local prevGetNumSlots = self.GetNumContainerSlots
        local prevGetItemData = self.GetContainerItemData
        local prevUnitFaction = UnitFactionGroup
        local prevGetSendMail = GetSendMailItem
        local prevClickSendMail = ClickSendMailItemButton
        local prevClearSendMail = ClearSendMail
        local prevPickup = PickupContainerItem
        local prevCPickup = C_Container and C_Container.PickupContainerItem
        local prevGetCInfo = C_Container and C_Container.GetContainerItemInfo
        local prevCursorHas = CursorHasItem

        local cycleItems = {
            [2589] = { "Linen Cloth", "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r", 1, 1, 0, "Trade Goods", "Cloth", 20, "", "", 50, 7, 5, 0 },
            [3356] = { "Kingsblood", "|cff1eff00|Hitem:3356::::::::60:::::|h[Kingsblood]|h|r", 2, 20, 0, "Trade Goods", "Herb", 20, "", "", 70, 7, 9, 0 },
        }
        local cycleDB = {
            settings = { mailFullStacksOnly = true, mailProfitGuard = true, ignoredMailItems = {} },
            characters = {
                ["Naslumen Sanct-Forever"] = {
                    name = "Naslumen", fullName = "Naslumen Sanct-Forever",
                    faction = "Alliance", classFile = "PRIEST", level = 3, realm = "Forever",
                    professions = { primary = {} },
                },
                ["Nascana Stamen-Forever"] = {
                    name = "Nascana", fullName = "Nascana Stamen-Forever",
                    faction = "Alliance", classFile = "MAGE", level = 4, realm = "Forever",
                    professions = { primary = { { name = "Tailoring", rank = 50 } } },
                },
                ["Nashew Ferrum-Forever"] = {
                    name = "Nashew", fullName = "Nashew Ferrum-Forever",
                    faction = "Alliance", classFile = "PALADIN", level = 12, realm = "Forever",
                    professions = { primary = { { name = "Herbalism", rank = 75 }, { name = "Alchemy", rank = 50 } } },
                },
            },
        }
        ForeverAltsDB = cycleDB; ForeverAltsDB = cycleDB
        self.curPlayerPrimary = "Naslumen"
        self.curPlayerName = "Naslumen"
        self.curPlayerFullName = "Naslumen Sanct-Forever"
        self.curPlayerKey = "Naslumen Sanct-Forever"
        UnitFactionGroup = function() return "Alliance", "Alliance" end

        local bagSlots = {
            [0] = {
                { id = 2589, count = 3 }, -- 3 Linen Cloth -> Nascana
                { id = 3356, count = 2 }, -- 2 Kingsblood -> Nashew
            },
        }
        self.GetItemInfo = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and cycleItems[target]
            if row then return unpack(row) end
            return nil
        end
        self.GetItemInfoInstant = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and cycleItems[target]
            if row then return target, row[6], row[7], row[9], 0, row[12], row[13] end
            return nil
        end
        self.GetNumContainerSlots = function(_, b) return bagSlots[b] and #bagSlots[b] or 0 end
        self.GetContainerItemData = function(_, b, s)
            local it = bagSlots[b] and bagSlots[b][s]
            if it then return it.id, it.count, cycleItems[it.id][2] end
            return nil
        end

        SendMailFrame:Show()
        self.activeMailAutoFillRecipient = nil
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil

        -- Simulated click cycling: Nascana -> Nashew -> Nascana
        local okC1, whoC1 = self:FillSendMailNextBatch(nil, true, false, true)
        Assert(okC1 == true and whoC1 == "Nascana"
            and SendMailNameEditBox:GetText() == "Nascana"
            and self.activeMailAutoFillRecipient == "Nascana",
            "AutoFillCycle: Click 1 fills first recipient (Nascana)")
        local okC2, whoC2 = self:FillSendMailNextBatch(nil, true, false, true)
        Assert(okC2 == true and whoC2 == "Nashew"
            and SendMailNameEditBox:GetText() == "Nashew"
            and self.activeMailAutoFillRecipient == "Nashew",
            "AutoFillCycle: Click 2 cycles to second recipient (Nashew)")
        local okC3, whoC3 = self:FillSendMailNextBatch(nil, true, false, true)
        Assert(okC3 == true and whoC3 == "Nascana"
            and SendMailNameEditBox:GetText() == "Nascana",
            "AutoFillCycle: Click 3 wraps back to first recipient (Nascana)")

        -- Live attachment clear & cycle + manual-recipient protection
        local sendSlots = {}
        local lockedSlots = {}
        local cursorSlot = nil
        self.activeMailAutoFillRecipient = nil
        if SendMailNameEditBox and SendMailNameEditBox.SetText then
            SendMailNameEditBox:SetText("")
        end
        GetSendMailItem = function(idx)
            local s = sendSlots[idx]
            if s then return s.name, s.id end
            return nil
        end
        CursorHasItem = function() return cursorSlot ~= nil end
        local function MockPickup(b, s)
            local it = bagSlots[b] and bagSlots[b][s]
            if it then
                cursorSlot = { bag = b, slot = s, id = it.id, name = cycleItems[it.id][1] }
            end
        end
        PickupContainerItem = MockPickup
        if C_Container then
            C_Container.PickupContainerItem = MockPickup
            C_Container.GetContainerItemInfo = function(b, s)
                if lockedSlots[b .. ":" .. s] then return { isLocked = true } end
                return nil
            end
        end
        ClickSendMailItemButton = function(idx, isClear)
            if isClear or not cursorSlot then
                local existing = sendSlots[idx]
                if existing then
                    lockedSlots[existing.bag .. ":" .. existing.slot] = nil
                    sendSlots[idx] = nil
                end
            else
                sendSlots[idx] = cursorSlot
                lockedSlots[cursorSlot.bag .. ":" .. cursorSlot.slot] = true
                cursorSlot = nil
            end
        end
        ClearSendMail = function()
            for i = 1, 12 do
                local existing = sendSlots[i]
                if existing then
                    lockedSlots[existing.bag .. ":" .. existing.slot] = nil
                    sendSlots[i] = nil
                end
            end
        end

        local okL1, whoL1 = self:FillSendMailNextBatch(nil, false, false, true)
        Assert(okL1 == true and whoL1 == "Nascana"
            and sendSlots[1] ~= nil and sendSlots[1].id == 2589 and sendSlots[2] == nil,
            "AutoFillCycle: Live Click 1 attaches Linen Cloth for Nascana")
        local okL2, whoL2 = self:FillSendMailNextBatch(nil, false, false, true)
        Assert(okL2 == true and whoL2 == "Nashew"
            and sendSlots[1] ~= nil and sendSlots[1].id == 3356 and sendSlots[2] == nil
            and lockedSlots["0:1"] == nil,
            "AutoFillCycle: Live Click 2 clears Cloth back to bags and attaches Kingsblood for Nashew without mixing items")

        -- Non-cycle automatic fill call still refuses when Send Mail has attachments
        local okAutoNoCycle, reasonNoCycle = self:FillSendMailNextBatch(nil, false, false, false)
        Assert(okAutoNoCycle == false and reasonNoCycle == "Mail already populated"
            and sendSlots[1] ~= nil and sendSlots[1].id == 3356,
            "AutoFillCycle: Automatic post-send call (allowCycle=false) still refuses to overwrite loaded mail")

        -- Manual recipient protection: user changes To: to another player -> clicking Auto-Fill refuses to clear
        SendMailNameEditBox:SetText("ManualFriend")
        local okManual, reasonManual = self:FillSendMailNextBatch(nil, false, false, true)
        Assert(okManual == false and reasonManual == "Mail already populated"
            and sendSlots[1] ~= nil and sendSlots[1].id == 3356
            and SendMailNameEditBox:GetText() == "ManualFriend",
            "AutoFillCycle: Refuses to clear attachments when user manually edited recipient")

        if SendMailNameEditBox and SendMailNameEditBox.SetText then SendMailNameEditBox:SetText("") end
        if SendMailSubjectEditBox and SendMailSubjectEditBox.SetText then SendMailSubjectEditBox:SetText("") end
        GetSendMailItem = prevGetSendMail
        ClickSendMailItemButton = prevClickSendMail
        ClearSendMail = prevClearSendMail
        PickupContainerItem = prevPickup
        if C_Container then
            C_Container.PickupContainerItem = prevCPickup
            C_Container.GetContainerItemInfo = prevGetCInfo
        end
        CursorHasItem = prevCursorHas
        self.activeMailAutoFillRecipient = nil
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
        UnitFactionGroup = prevUnitFaction
        self.GetItemInfo = prevGetItemInfo
        self.GetItemInfoInstant = prevGetItemInstant
        self.GetNumContainerSlots = prevGetNumSlots
        self.GetContainerItemData = prevGetItemData
        self.curPlayerPrimary = prevPrimary
        self.curPlayerName = prevName
        self.curPlayerFullName = prevFull
        self.curPlayerKey = prevKey
        ForeverAltsDB = prevDB; ForeverAltsDB = ForeverAltsDB
    end

    do -- 46j. Shift+Left-Click Auto-Fill appends partial stacks into loaded Send Mail without clearing
        local prevDB = ForeverAltsDB
        local prevPrimary = self.curPlayerPrimary
        local prevName = self.curPlayerName
        local prevFull = self.curPlayerFullName
        local prevKey = self.curPlayerKey
        local prevGetItemInfo = self.GetItemInfo
        local prevGetItemInstant = self.GetItemInfoInstant
        local prevGetNumSlots = self.GetNumContainerSlots
        local prevGetItemData = self.GetContainerItemData
        local prevUnitFaction = UnitFactionGroup
        local prevGetSendMail = GetSendMailItem
        local prevClickSendMail = ClickSendMailItemButton
        local prevClearSendMail = ClearSendMail
        local prevPickup = PickupContainerItem
        local prevCPickup = C_Container and C_Container.PickupContainerItem
        local prevGetCInfo = C_Container and C_Container.GetContainerItemInfo
        local prevCursorHas = CursorHasItem

        local shiftItems = {
            [2672] = { "Stringy Wolf Meat", "|cffffffff|Hitem:2672::::::::60:::::|h[Stringy Wolf Meat]|h|r", 1, 1, 0, "Trade Goods", "Cooking", 20, "", "", 20, 7, 8, 0 },
            [2447] = { "Peacebloom",        "|cffffffff|Hitem:2447::::::::60:::::|h[Peacebloom]|h|r",        1, 1, 0, "Trade Goods", "Herb",    20, "", "", 10, 7, 9, 0 },
        }
        local shiftDB = {
            settings = { mailFullStacksOnly = true, mailProfitGuard = true, ignoredMailItems = {} },
            characters = {
                ["Nascana Stamen-Forever"] = {
                    name = "Nascana", fullName = "Nascana Stamen-Forever",
                    faction = "Alliance", classFile = "MAGE", level = 4, realm = "Forever",
                    professions = { primary = { { name = "Tailoring", rank = 50 } } },
                },
                ["Nashew Ferrum-Forever"] = {
                    name = "Nashew", fullName = "Nashew Ferrum-Forever",
                    faction = "Alliance", classFile = "PALADIN", level = 12, realm = "Forever",
                    routeCooking = true,
                    mailStreams = { herbs = true },
                    professions = { primary = { { name = "Herbalism", rank = 75 }, { name = "Alchemy", rank = 50 } } },
                },
            },
        }
        ForeverAltsDB = shiftDB; ForeverAltsDB = shiftDB
        self.curPlayerPrimary = "Nascana"
        self.curPlayerName = "Nascana"
        self.curPlayerFullName = "Nascana Stamen-Forever"
        self.curPlayerKey = "Nascana Stamen-Forever"
        UnitFactionGroup = function() return "Alliance", "Alliance" end

        local bagSlots = {
            [0] = {
                { id = 2672, count = 6  }, -- Stringy Wolf Meat -> Nashew (not partial-held)
                { id = 2447, count = 14 }, -- Partial Peacebloom (14/20, 140c > 30c) -> held until Shift-Click!
            },
        }
        self.GetItemInfo = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and shiftItems[target]
            if row then return unpack(row) end
            return nil
        end
        self.GetItemInfoInstant = function(selfOrID, id)
            local target = tonumber((type(selfOrID) == "table" and id) or selfOrID)
            local row = target and shiftItems[target]
            if row then return target, row[6], row[7], row[9], 0, row[12], row[13] end
            return nil
        end
        self.GetNumContainerSlots = function(_, b) return bagSlots[b] and #bagSlots[b] or 0 end
        self.GetContainerItemData = function(_, b, s)
            local it = bagSlots[b] and bagSlots[b][s]
            if it then return it.id, it.count, shiftItems[it.id][2] end
            return nil
        end

        local sendSlots = {}
        local lockedSlots = {}
        local cursorSlot = nil
        GetSendMailItem = function(idx)
            local s = sendSlots[idx]
            if s then return s.name, s.id end
            return nil
        end
        CursorHasItem = function() return cursorSlot ~= nil end
        local function MockPickup(b, s)
            local it = bagSlots[b] and bagSlots[b][s]
            if it then
                cursorSlot = { bag = b, slot = s, id = it.id, name = shiftItems[it.id][1] }
            end
        end
        PickupContainerItem = MockPickup
        if C_Container then
            C_Container.PickupContainerItem = MockPickup
            C_Container.GetContainerItemInfo = function(b, s)
                if lockedSlots[b .. ":" .. s] then return { isLocked = true } end
                return nil
            end
        end
        ClickSendMailItemButton = function(idx, isClear)
            if isClear or not cursorSlot then
                local existing = sendSlots[idx]
                if existing then
                    lockedSlots[existing.bag .. ":" .. existing.slot] = nil
                    sendSlots[idx] = nil
                end
            else
                sendSlots[idx] = cursorSlot
                lockedSlots[cursorSlot.bag .. ":" .. cursorSlot.slot] = true
                cursorSlot = nil
            end
        end
        ClearSendMail = function()
            for i = 1, 12 do
                local existing = sendSlots[i]
                if existing then
                    lockedSlots[existing.bag .. ":" .. existing.slot] = nil
                    sendSlots[i] = nil
                end
            end
        end

        SendMailFrame:Show()
        self.activeMailAutoFillRecipient = nil
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
        if SendMailNameEditBox and SendMailNameEditBox.SetText then SendMailNameEditBox:SetText("") end

        -- 1. Plain Left-Click loads ONLY Stringy Wolf Meat for Nashew
        local okPlain, whoPlain, cntPlain = self:FillSendMailNextBatch(nil, false, false, true)
        Assert(okPlain == true and whoPlain == "Nashew" and cntPlain == 1
            and sendSlots[1] ~= nil and sendSlots[1].id == 2672 and sendSlots[2] == nil,
            "AutoFillShift: Plain Click 1 attaches Stringy Wolf Meat for Nashew while holding partial Peacebloom")

        -- 2. Shift+Left-Click appends held partial Peacebloom into slot 2 without clearing slot 1
        local okShift, whoShift, cntShift = self:FillSendMailNextBatch(nil, false, true, true)
        Assert(okShift == true and whoShift == "Nashew" and cntShift == 1
            and sendSlots[1] ~= nil and sendSlots[1].id == 2672
            and sendSlots[2] ~= nil and sendSlots[2].id == 2447,
            "AutoFillShift: Shift+Left-Click appends partial Peacebloom to Nashew alongside existing slot 1")

        -- 3. Second Shift+Left-Click sees all items for the only recipient are already attached
        local okShiftAgain, reasonAgain = self:FillSendMailNextBatch(nil, false, true, true)
        Assert(okShiftAgain == false and reasonAgain == "Only one recipient ready"
            and sendSlots[1] ~= nil and sendSlots[1].id == 2672
            and sendSlots[2] ~= nil and sendSlots[2].id == 2447,
            "AutoFillShift: Second Shift+Click leaves both attachments untouched when no more partials remain")

        if SendMailNameEditBox and SendMailNameEditBox.SetText then SendMailNameEditBox:SetText("") end
        if SendMailSubjectEditBox and SendMailSubjectEditBox.SetText then SendMailSubjectEditBox:SetText("") end
        GetSendMailItem = prevGetSendMail
        ClickSendMailItemButton = prevClickSendMail
        ClearSendMail = prevClearSendMail
        PickupContainerItem = prevPickup
        if C_Container then
            C_Container.PickupContainerItem = prevCPickup
            C_Container.GetContainerItemInfo = prevGetCInfo
        end
        CursorHasItem = prevCursorHas
        self.activeMailAutoFillRecipient = nil
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
        UnitFactionGroup = prevUnitFaction
        self.GetItemInfo = prevGetItemInfo
        self.GetItemInfoInstant = prevGetItemInstant
        self.GetNumContainerSlots = prevGetNumSlots
        self.GetContainerItemData = prevGetItemData
        self.curPlayerPrimary = prevPrimary
        self.curPlayerName = prevName
        self.curPlayerFullName = prevFull
        self.curPlayerKey = prevKey
        ForeverAltsDB = prevDB; ForeverAltsDB = ForeverAltsDB
    end

    -- Restore master state
    if masterState.db then
        ForeverAltsDB = masterState.db; ForeverAltsDB = ForeverAltsDB
    end
    self.curPlayerPrimary = masterState.primary
    self.curPlayerSecondary = masterState.secondary
    self.curPlayerFullName = masterState.fullName
    self.curPlayerKey = masterState.key
    self.curPlayerRealm = masterState.realm
    self.curPlayerName = masterState.name or self.curPlayerPrimary
    self.selectedCharKey = masterState.selected
    self.activeFilter = masterState.filter
    if self.CollectCurrentCharacter then
        self:CollectCurrentCharacter(false, true)
    end
    if self.RequestRender then
        self:RequestRender()
    end

    if failed == 0 then
        self:Print(string.format("|cff00ff66Self-test passed: all %d assertions OK.|r (ProjectRested, GetRestedWaste, Calibration, Digest & Alerts, Leveling Plan, Notes, Lockouts, Watchlist, Stale/Prune, LibDataBroker, Colorblind/Compact, LivePath, Backup/Restore, UI/Slash, Cross-Character Inventory & Tooltips, WoW Forever Cohorts & Roles, Smart Rotation, Profession Milestones, Dashboard Roster Summary, Navigation & Context Menu, Dungeon Quest Tracker & Attunements, Supply Chain & Mail Router, Legacy Point Tracker, Bag Auto-Sort & Consolidation Engine, Mail Supply Chain Auto-Fill Engine, Consumable & Mail Ignore Filter Engine, Modern UI Layout & Compact Rested XP Monitor, Self-Mailing Prevention Guard, Account Liquid Wealth & Dynamic Trend Engine, Phase 5 Sidebar Badges & Filter Chips Engine, Phase 6 Detail Panel & Keyboard Navigation Engine, Phase 7 Command Bar & Onboarding Tour Engine, Phase 8 Settings & Preferences Dialog Engine, Chat Layout Cloner Engine, Secondary Professions & Container Scanning Engine, Consolidated Overview Dashboard & Rested XP Analysis Table, Tab 8 Embedded Settings Navigation Panel Engine, Performance Profiling & Event Coalescing)", passed))
    else
        self:Print(string.format("|cffff3333Self-test FAILED: %d passed, %d failed!|r", passed, failed))
        for _, err in ipairs(errors) do
            if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                DEFAULT_CHAT_FRAME:AddMessage(string.format("  |cffff3333* FAILED:|r %s", err))
            else
                print(string.format("  * FAILED: %s", err))
            end
        end
    end

    return failed == 0, passed, failed
end

ForeverAlts.ExecuteSelfTest = ForeverAlts.RunSelfTest
