-- Regression tests for character snapshots. Run: lua5.1 tests/character_saving.lua
-- Each fixture loads the real data/core modules into an isolated WoW environment.
local passed, failed = 0, 0

local function Fixture(level, xp, maxXP)
    local env = setmetatable({}, { __index = _G })
    env._G = env
    env.clock, env.level, env.xp, env.maxXP, env.money = 100, level or 28, xp or 1234, maxXP or 30000, 12345
    env.rested = 500
    env.frames, env.timers = {}, {}
    env.time = function() return 100000 + env.clock end
    env.date = os.date
    env.GetTime = function() return env.clock end
    env.UnitName = function() return "Test", "Bear" end
    env.GetRealmName = function() return "Forever" end
    env.UnitLevel = function() return env.level end
    env.UnitXP = function() return env.xp end
    env.UnitXPMax = function() return env.maxXP end
    env.GetXPExhaustion = function() return env.rested end
    env.GetMoney = function() return env.money end
    env.IsResting = function() return false end
    env.GetZoneText = function() return "Duskwood" end
    env.UnitClass = function() return "Druid", "DRUID" end
    env.UnitRace = function() return "Night Elf", "NightElf" end
    env.UnitFactionGroup = function() return "Alliance", "Alliance" end
    env.wipe = function(t) for key in pairs(t) do t[key] = nil end return t end
    env.DEFAULT_CHAT_FRAME = { AddMessage = function() end }
    env.C_Timer = { After = function(_, callback) table.insert(env.timers, callback) end }
    env.SlashCmdList = {}
    env.CreateFrame = function()
        local frame = { scripts = {} }
        function frame:RegisterEvent() end
        function frame:SetScript(name, callback) self.scripts[name] = callback end
        table.insert(env.frames, frame)
        return frame
    end
    local addon = {}
    for _, file in ipairs({ "data.lua", "core.lua" }) do
        local chunk = assert(loadfile(file))
        setfenv(chunk, env)("ForeverAlts", addon)
    end
    addon.RequestRender = function() end
    addon:InitDB()
    addon:CacheCurrentPlayer()
    addon:CollectCurrentCharacter(false, true)
    env.addon = addon
    env.char = function() return env.ForeverAltsDB.characters["Test Bear"] end
    env.event = function(event, ...)
        local frame = env.frames[#env.frames]
        return frame.scripts.OnEvent(frame, event, ...)
    end
    return env
end

local function Test(name, callback)
    local ok, err = pcall(callback)
    if ok then
        passed = passed + 1
    else
        failed = failed + 1
        io.stderr:write("FAIL: " .. name .. ": " .. tostring(err) .. "\n")
    end
end

Test("logout flushes progress even while a throttled collection is pending", function()
    local f = Fixture()
    f.level, f.xp = 29, 70
    f.event("PLAYER_XP_UPDATE", "player")
    assert(f.char().level == 28, "fixture must have a pending throttled collection")
    f.event("PLAYER_LOGOUT")
    assert(f.char().level == 29 and f.char().xp == 70 and f.char().cleanLogout)
end)

local fields = {
    CollectProfessions = "professions", CollectTradeCooldowns = "tradeCooldowns",
    CollectKnownRecipes = "knownRecipes", CollectLockouts = "lockouts",
    CollectWatchlistCounts = "watchlistCounts", CollectInventory = "inventory",
    CollectDungeonQuests = "dungeonQuests", CollectActiveDungeonQuests = "activeQuests",
}

for method, field in pairs(fields) do
    Test(method .. " failure preserves progress and its previous data", function()
        local f = Fixture()
        local previous = f.char()[field]
        f.addon[method] = function() error("injected " .. method .. " failure") end
        f.level, f.xp, f.money, f.clock = 29, 70, 13000, 110
        f.addon:CollectCurrentCharacter(false, true)
        assert(f.char().level == 29 and f.char().xp == 70 and f.char().money == 13000)
        assert(f.char()[field] == previous, "failed collector must preserve its previous data")
        local errors = f.ForeverAltsDB.collectionErrors
        assert(errors and errors[#errors].collector == method, "failure must be recorded")
    end)
end

Test("basic progress is saved before optional collectors run", function()
    local f = Fixture()
    f.level, f.xp = 29, 70
    f.addon.CollectInventory = function()
        assert(f.char().level == 29 and f.char().xp == 70)
        return {}
    end
    f.addon:CollectCurrentCharacter(false, true)
    assert(not f.ForeverAltsDB.collectionErrors, "collector should see the new snapshot")
end)

Test("logout preserves auxiliary data without querying tearing-down APIs", function()
    local f = Fixture()
    local inventory = f.char().inventory
    for method in pairs(fields) do
        f.addon[method] = function() error("optional collector called during logout") end
    end
    f.level, f.xp = 29, 70
    f.event("PLAYER_LOGOUT")
    assert(f.char().level == 29 and f.char().cleanLogout)
    assert(f.char().inventory == inventory)
    assert(not f.ForeverAltsDB.collectionErrors, "logout should not query optional collectors")
end)

for _, invalid in ipairs({ 0, -1, "nil" }) do
    Test("logout retains the saved XP tuple when level is " .. tostring(invalid), function()
        local f = Fixture()
        f.level = invalid ~= "nil" and invalid or nil
        f.xp, f.maxXP = 0, 0
        f.event("PLAYER_LOGOUT")
        assert(f.char().level == 28 and f.char().xp == 1234 and f.char().maxXP == 30000)
    end)
end

Test("a malformed inventory record cannot block a level update", function()
    local f = Fixture()
    f.char().inventory = { [123] = 5 }
    f.level, f.xp = 29, 70
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().level == 29 and f.char().xp == 70)
    f.event("PLAYER_LOGOUT")
    assert(f.char().level == 29 and f.char().cleanLogout)
end)

Test("a failed collector does not prevent the remaining collectors from updating", function()
    local f = Fixture()
    f.addon.CollectTradeCooldowns = function() error("injected cooldown failure") end
    local inventory = { [765] = { bag = 4 } }
    f.addon.CollectInventory = function() return inventory end
    f.level, f.xp = 29, 70
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().inventory == inventory and f.char().level == 29)
end)

Test("invalid collector return values preserve the previous snapshot", function()
    local f = Fixture()
    local inventory = f.char().inventory
    f.addon.CollectInventory = function() return nil end
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().inventory == inventory)
    assert(f.ForeverAltsDB.collectionErrors[1].collector == "CollectInventory")
end)

Test("save command forces a fresh collection instead of reporting cached data", function()
    local f = Fixture()
    f.level, f.xp = 29, 70
    f.SlashCmdList.FOREVERALTS("save")
    assert(f.char().level == 29 and f.char().xp == 70)
end)

Test("diagnostics inspect stored data without triggering another collection", function()
    local f = Fixture()
    local previous = f.char()
    f.addon.CollectCurrentCharacter = function() error("diagnostics must not collect") end
    f.SlashCmdList.FOREVERALTS("diagnostics")
    assert(f.char() == previous)
end)

Test("collection failure history is bounded", function()
    local f = Fixture()
    f.addon.CollectInventory = function() error("injected inventory failure") end
    for _ = 1, 25 do f.addon:CollectCurrentCharacter(false, true) end
    assert(#f.ForeverAltsDB.collectionErrors == 20)
end)

Test("level-up event is retained when UnitLevel still returns the previous level", function()
    local f = Fixture()
    f.event("PLAYER_LEVEL_UP", 29)
    f.xp, f.maxXP, f.clock = 70, 32000, 110
    f.event("PLAYER_XP_UPDATE", "player")
    f.event("PLAYER_LOGOUT")
    assert(f.char().level == 29 and f.char().xp == 70, "event level must survive stale UnitLevel at logout")
end)

Test("logout cannot downgrade a level already observed during the session", function()
    local f = Fixture()
    f.level, f.xp = 29, 70
    f.addon:CollectCurrentCharacter(false, true)
    f.level = 28
    f.event("PLAYER_LOGOUT")
    assert(f.char().level == 29 and f.char().xp == 70)
end)

Test("zero XP after a level-up replaces the previous level's XP", function()
    local f = Fixture()
    f.event("PLAYER_LEVEL_UP", 29)
    f.level, f.xp, f.maxXP, f.clock = 29, 0, 32000, 110
    f.event("PLAYER_XP_UPDATE", "player")
    assert(f.char().level == 29 and f.char().xp == 0)
end)

Test("trace records the raw and stored levels during final logout", function()
    local f = Fixture()
    f.event("PLAYER_LEVEL_UP", 29)
    f.event("PLAYER_LOGOUT")
    local trace = f.ForeverAltsDB.characterTrace["Test Bear"]
    local final = trace[#trace]
    assert(final.reason == "PLAYER_LOGOUT" and final.rawLevel == 28 and final.level == 29)
end)

Test("trace stays bounded while retaining the last level-up evidence", function()
    local f = Fixture()
    f.event("PLAYER_LEVEL_UP", 29)
    for _ = 1, 50 do f.addon:CollectCurrentCharacter(false, true) end
    local trace = f.ForeverAltsDB.characterTrace["Test Bear"]
    assert(#trace == 40 and trace.lastLevelUp.eventValue == 29 and trace.lastLevelUp.rawLevel == 28)
end)

Test("observed levels are isolated by character identity", function()
    local f = Fixture()
    f.event("PLAYER_LEVEL_UP", 29)
    f.addon.curPlayerPrimary, f.addon.curPlayerFullName, f.addon.curPlayerKey = "Other", "Other Bear", "Other Bear"
    f.level, f.xp, f.maxXP = 6, 100, 3600
    local char = f.addon:CollectCurrentCharacter(false, true)
    assert(char.level == 6 and char.name == "Other Bear")
end)

Test("PLAYER_LEAVING_WORLD records diagnostics without collecting unavailable data", function()
    local f = Fixture()
    local snapshot = f.char()
    f.addon.CollectCurrentCharacter = function() error("world-leaving event must not collect") end
    f.UnitClass = function() return nil end
    f.UnitRace = function() return nil end
    f.UnitFactionGroup = function() return nil end
    f.level, f.xp, f.maxXP = 1, 0, 0
    f.event("PLAYER_LEAVING_WORLD")
    assert(f.char() == snapshot and snapshot.classFile == "DRUID" and snapshot.faction == "Alliance")
    local trace = f.ForeverAltsDB.characterTrace["Test Bear"]
    assert(trace[#trace].reason == "event:PLAYER_LEAVING_WORLD")
end)

Test("UNIT_LEVEL does not introduce an additional collection or analytics path", function()
    local f = Fixture()
    f.addon:InitSessionXP()
    local snapshot = f.char()
    f.level, f.xp, f.maxXP, f.rested = 1, 0, 0, nil
    f.event("UNIT_LEVEL", "player")
    assert(f.char() == snapshot)
    assert(f.addon.sessionXP.level == 28 and f.addon.sessionXP.restedBurned == 0)
end)

Test("captured level 1-to-2 logout trace preserves progress when APIs revert to 1/0/0", function()
    -- Observed in WoW Forever: level-up arg=2 while UnitLevel=1; one second
    -- later APIs report 2/13/900, but leaving-world and logout report 1/0/0.
    local f = Fixture(1, 361, 400)
    f.event("PLAYER_LEVEL_UP", 2)
    f.level, f.xp, f.maxXP, f.clock = 2, 13, 900, 101
    f.event("PLAYER_XP_UPDATE", "player")
    f.event("PLAYER_CAMPING")
    f.clock, f.level, f.xp, f.maxXP = 122, 1, 0, 0
    f.event("PLAYER_LEAVING_WORLD")
    f.event("PLAYER_LOGOUT")
    local char = f.char()
    assert(char.level == 2 and char.xp == 13 and char.maxXP == 900 and char.cleanLogout)
    local trace = f.ForeverAltsDB.characterTrace["Test Bear"]
    local final = trace[#trace]
    assert(final.reason == "PLAYER_LOGOUT" and final.rawLevel == 1 and final.rawXP == 0 and final.rawMaxXP == 0)
    assert(final.level == 2 and final.xp == 13 and final.maxXP == 900)
end)

for _, unavailable in ipairs({ "nil", "zero" }) do
    Test("intermediate teardown collection preserves rested XP when exhaustion returns " .. unavailable, function()
        local f = Fixture()
        f.addon.exhaustionReceived = true
        f.event("PLAYER_CAMPING")
        f.level, f.xp, f.maxXP = 1, 0, 0
        f.rested = unavailable == "zero" and 0 or nil
        f.event("PLAYER_LEAVING_WORLD")
        f.addon:CollectCurrentCharacter(false, true, "deferred")
        assert(f.char().restedXP == 500, "intermediate collection must preserve rested XP")
        f.event("PLAYER_LOGOUT")
        assert(f.char().restedXP == 500 and f.char().cleanLogout)
        local trace = f.ForeverAltsDB.characterTrace["Test Bear"]
        assert(trace[#trace].restedXP == 500)
        if unavailable == "zero" then assert(trace[#trace].rawRestedXP == 0) end
    end)
end

Test("a genuine exhausted pool clears saved rested XP during live gameplay", function()
    local f = Fixture()
    f.addon.exhaustionReceived = true
    f.rested = nil
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().restedXP == 0)
    f.xp, f.maxXP = 0, 0
    f.event("PLAYER_LEAVING_WORLD")
    f.event("PLAYER_LOGOUT")
    assert(f.char().restedXP == 0, "logout must not resurrect a depleted pool")
end)

local function InventoryFixture()
    local f = Fixture()
    f.timers = {}
    f.bagCount, f.bankCount = 9, 5
    f.Enum = { BagIndex = { Backpack = 0, ReagentBag = 5, CharacterBankTab_1 = 6, CharacterBankTab_9 = 14 },
        BankType = { Character = 0 } }
    f.bankIDs = { 6 }
    f.C_Bank = {
        FetchPurchasedBankTabIDs = function() return f.bankIDs end,
        FetchNumPurchasedBankTabs = function() return #f.bankIDs end,
    }
    f.C_Container = { ContainerIDToInventoryID = function(id) return id + 100 end }
    f.GetInventoryItemID = function() return nil end
    f.addon.GetNumContainerSlots = function(_, id)
        if id == 0 or id == 6 then return 2 end
        return 0
    end
    f.containerReader = f.addon.GetContainerItemData
    f.addon.GetContainerItemData = function(_, id, slot)
        if slot == 1 and id == 0 and f.bagCount > 0 then return 12037, f.bagCount end
        if slot == 1 and id == 6 and f.bankCount > 0 then return 12037, f.bankCount end
        return nil, 0
    end
    f.char().inventory = { [12037] = { bag = 9, bank = 5 } }
    f.char().inventoryFreshness = { bags = true, bank = true }
    return f
end

local function BeginInventorySession(f, isReload)
    f.addon.CreateMinimapButton = function() end
    f.frames[#f.frames].hasAnnounced = true
    f.event("PLAYER_LOGIN")
    f.event("PLAYER_ENTERING_WORLD", not isReload, isReload)
end

Test("failed bank inventory scans preserve the Bags and Bank metadata", function()
    local f = InventoryFixture()
    local getSlots = f.addon.GetNumContainerSlots
    f.addon.isBankOpen = true
    f.char().bags = { bankScanned = true, bankTabsTotal = 48, bankTabs = { { size = 48 } } }
    f.addon.GetNumContainerSlots = function(self, id)
        if id == 6 then return nil end
        return getSlots(self, id)
    end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventoryFreshness.bank == false and f.char().inventory[12037].bank == 5)
    assert(f.char().bags.bankTabsTotal == 48 and f.char().bags.bankTabs[1].size == 48)
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().bags.bankTabsTotal == 48 and f.char().bags.bankTabs[1].size == 48)
    f.addon.GetNumContainerSlots = getSlots
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventoryFreshness.bank == true and f.char().bags.bankTabsTotal == 2)
end)

for _, event in ipairs({ "PLAYERBANKBAGSLOTS_CHANGED", "BANK_TABS_CHANGED" }) do
    Test(event .. " respects bank sessions and the recent-close window", function()
        local f = InventoryFixture()
        f.event(event, 0)
        assert(f.char().inventoryFreshness.bank == true)
        f.event("BANKFRAME_OPENED")
        f.event(event, 0)
        assert(f.char().inventoryFreshness.bank == false and f.addon.inventoryBankPending)
        local fresh = InventoryFixture()
        fresh.event("BANKFRAME_OPENED")
        fresh.event("BANKFRAME_CLOSED")
        fresh.clock = fresh.clock + 1
        fresh.event(event, 0)
        assert(fresh.char().inventoryFreshness.bank == false)
        assert(fresh.ForeverAltsDB.bankFreshnessTrace["Test Bear"][1].reason == event .. ": bank closed")
    end)
end

for _, isReload in ipairs({ false, true }) do
    Test((isReload and "reload" or "login") .. " bank initialization does not taint fresh or stale snapshots", function()
        for _, fresh in ipairs({ true, false }) do
            local f = InventoryFixture()
            f.char().inventoryFreshness.bank = fresh
            BeginInventorySession(f, isReload)
            f.event("PLAYERBANKSLOTS_CHANGED", 1)
            assert(f.char().inventoryFreshness.bank == fresh and f.char().inventory[12037].bank == 5)
            assert(not f.ForeverAltsDB.bankFreshnessTrace)
        end
    end)
end

Test("closed-bank events after login do not taint the bank", function()
    local f = InventoryFixture()
    BeginInventorySession(f, false)
    f.clock = f.clock + 2.1
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    assert(f.char().inventoryFreshness.bank == true and f.char().inventory[12037].bank == 5)
    assert(not f.ForeverAltsDB.bankFreshnessTrace)
end)

Test("bank events while open still mark the bank uncertain", function()
    local f = InventoryFixture()
    BeginInventorySession(f, false)
    f.event("BANKFRAME_OPENED")
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.event("BANKFRAME_CLOSED")
    assert(f.char().inventoryFreshness.bank == false)
    assert(f.ForeverAltsDB.bankFreshnessTrace["Test Bear"][2].reason == "BANKFRAME_CLOSED: pending bank scan cancelled")
end)

Test("late bank event after a quick close remains uncertain during login", function()
    local f = InventoryFixture()
    BeginInventorySession(f, false)
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    assert(f.char().inventoryFreshness.bank == false)
    assert(f.ForeverAltsDB.bankFreshnessTrace["Test Bear"][1].reason == "PLAYERBANKSLOTS_CHANGED: bank closed")
end)

for _, instanceType in ipairs({ "none", "party" }) do
    Test(instanceType .. " world entry ignores initialization but preserves existing bank freshness", function()
        for _, fresh in ipairs({ true, false }) do
            local f = InventoryFixture()
            BeginInventorySession(f, false)
            f.event("BANKFRAME_OPENED")
            f.event("BANKFRAME_CLOSED")
            f.char().inventoryFreshness.bank = fresh
            f.clock = f.clock + 820
            f.IsInInstance = function() return instanceType ~= "none", instanceType end
            f.event("PLAYER_LEAVING_WORLD")
            f.event("PLAYER_ENTERING_WORLD", false, false)
            f.event("PLAYERBANKSLOTS_CHANGED", 1)
            assert(f.char().inventoryFreshness.bank == fresh and f.char().inventory[12037].bank == 5)
            assert(not f.ForeverAltsDB.bankFreshnessTrace)
            f.clock = f.clock + 3
            f.event("PLAYERBANKSLOTS_CHANGED", 2)
            assert(f.char().inventoryFreshness.bank == fresh)
            assert(not f.ForeverAltsDB.bankFreshnessTrace)
        end
    end)
end

Test("world entry immediately after a bank close retains bank-change warnings", function()
    local f = InventoryFixture()
    BeginInventorySession(f, false)
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYER_LEAVING_WORLD")
    f.event("PLAYER_ENTERING_WORLD", false, false)
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    assert(f.char().inventoryFreshness.bank == false)
    assert(f.ForeverAltsDB.bankFreshnessTrace["Test Bear"][1].context.worldEvent == "PLAYER_ENTERING_WORLD")
end)

for _, delay in ipairs({ 1.999, 2, 2.001 }) do
    Test("closed-bank event " .. delay .. " seconds after close uses the two-second window", function()
        local f = InventoryFixture()
        f.event("BANKFRAME_OPENED")
        f.event("BANKFRAME_CLOSED")
        local timers = #f.timers
        f.clock = f.clock + delay
        f.event("PLAYERBANKSLOTS_CHANGED", 7)
        assert(f.char().inventoryFreshness.bank == (delay > 2))
        assert(f.char().inventory[12037].bank == 5 and #f.timers == timers)
        local history = f.ForeverAltsDB.bankFreshnessTrace and f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
        if delay <= 2 then
            assert(history and history[1].context.slot == 7)
        else
            assert(not history)
        end
    end)
end

Test("the most recent bank close starts the late-event window", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.clock = 105
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.clock = 106
    f.event("PLAYERBANKSLOTS_CHANGED", 7)
    assert(f.char().inventoryFreshness.bank == false)
    assert(f.ForeverAltsDB.bankFreshnessTrace["Test Bear"][1].context.sinceBankClose == 1)
end)

Test("bank staleness records event and pending close, but not recovery", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.clock = 101
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.clock = 102
    f.event("BANKFRAME_CLOSED")
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    assert(#history == 2)
    assert(history[1].timestamp == 100101 and history[1].reason == "PLAYERBANKSLOTS_CHANGED: bank open")
    assert(history[2].timestamp == 100102 and history[2].reason == "BANKFRAME_CLOSED: pending bank scan cancelled")
    f.event("BANKFRAME_OPENED")
    f.timers[#f.timers]()
    assert(f.char().inventoryFreshness.bank == true and #history == 2)
end)

Test("bank staleness history retains only the latest two causes", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    for i = 1, 3 do
        f.clock = 100 + i * 0.5
        f.event("PLAYERBANKSLOTS_CHANGED", i)
    end
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    assert(#history == 2 and history[1].context.slot == 2 and history[2].context.slot == 3)
    assert(history[2].reason == "PLAYERBANKSLOTS_CHANGED: bank closed")
    assert(history[2].bankOpen == nil and history[2].bankPending == nil)
end)

Test("quick visit to an already stale bank does not add a cause", function()
    local f = InventoryFixture()
    f.char().inventoryFreshness.bank = false
    f.addon:RecordBankStale("previous bank issue")
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    assert(#history == 1 and history[1].reason == "previous bank issue")
end)

Test("closed-bank events record slot, location and timing even while already stale", function()
    local f = InventoryFixture()
    f.IsInInstance = function() return true, "party" end
    f.GetZoneText = function() return "Shadowfang Keep" end
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.event("BANKFRAME_CLOSED")
    f.clock = 100.25
    f.event("PLAYER_LEAVING_WORLD")
    f.clock = 101
    f.event("PLAYERBANKSLOTS_CHANGED", 37)
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    local c = history[1].context
    assert(c.slot == 37 and c.zone == "Shadowfang Keep" and c.instanceType == "party")
    assert(c.sinceBankClose == 1 and c.worldEvent == "PLAYER_LEAVING_WORLD" and c.sinceWorldEvent == 0.75)
    f.clock = 101.5
    f.event("PLAYERBANKSLOTS_CHANGED", 38)
    assert(#history == 2 and history[2].context.slot == 38)
    assert(f.char().inventoryFreshness.bank == false and f.char().inventory[12037].bank == 5)
end)

Test("bank event context leaves unseen world events unknown", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYERBANKSLOTS_CHANGED", 4)
    local c = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"][1].context
    assert(c.slot == 4 and c.zone == "Duskwood")
    assert(c.sinceBankClose == 0 and c.worldEvent == nil and c.sinceWorldEvent == nil)
end)

Test("bank scan failure records the underlying cause", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.C_Bank.FetchPurchasedBankTabIDs = function() error("injected bank API failure") end
    f.addon:ScanCurrentInventory(true)
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    assert(#history == 1 and history[1].reason:find("injected bank API failure", 1, true))
    assert(f.char().inventoryFreshness.bank == false and f.char().inventory[12037].bank == 5)
end)

Test("logout staleness records why and survives a new character snapshot", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYER_LOGOUT")
    local history = f.ForeverAltsDB.bankFreshnessTrace["Test Bear"]
    assert(#history == 1 and history[1].reason == "PLAYER_LOGOUT: bank closed within one second")
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.ForeverAltsDB.bankFreshnessTrace["Test Bear"] == history)
end)

Test("diagnostics display the selected character's bank staleness history", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    local lines = {}
    f.addon.Print = function(_, message) table.insert(lines, message) end
    f.addon:PrintCollectionDiagnostics("Test")
    local output = table.concat(lines, "\n")
    assert(output:find("Recent bank staleness: Test Bear", 1, true))
    assert(output:find("PLAYERBANKSLOTS_CHANGED: bank closed", 1, true))
    assert(output:find(f.date("%Y-%m-%d %H:%M:%S", 100100), 1, true))
    assert(output:find("slot=1 zone=Duskwood", 1, true))
    assert(output:find("since bank close=0.0s", 1, true))
end)

Test("reagent bag and bank use distinct Forever container IDs", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    local getSlots = f.addon.GetNumContainerSlots
    local getItem = f.addon.GetContainerItemData
    f.addon.GetNumContainerSlots = function(self, id)
        assert(id >= 0, "negative containers must not be scanned")
        if id == 5 then return 1 end
        return getSlots(self, id)
    end
    f.addon.GetContainerItemData = function(self, id, slot)
        if id == 5 then return 2447, 5 end
        if id == 6 and slot == 1 then return 2447, 51 end
        return getItem(self, id, slot)
    end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[2447].bag == 5 and f.char().inventory[2447].bank == 51)
    assert(f.char().inventoryFreshness.bags and f.char().inventoryFreshness.bank)
end)

Test("all purchased bank IDs are scanned, including the last bank bag", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.bankIDs = { 6, 14 }
    local getSlots = f.addon.GetNumContainerSlots
    local getItem = f.addon.GetContainerItemData
    f.addon.GetNumContainerSlots = function(self, id)
        if id >= 7 and id <= 13 then error("unowned bank container was scanned") end
        if id == 14 then return 1 end
        return getSlots(self, id)
    end
    f.addon.GetContainerItemData = function(self, id, slot)
        if id == 14 then return 2589, 7 end
        return getItem(self, id, slot)
    end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[2589].bank == 7 and f.char().inventoryFreshness.bank)
end)

Test("reagent bag updates while closed bank keeps its saved snapshot", function()
    local f = InventoryFixture()
    f.C_Bank.FetchPurchasedBankTabIDs = function() error("bank was read while closed") end
    local getSlots = f.addon.GetNumContainerSlots
    local getItem = f.addon.GetContainerItemData
    f.addon.GetNumContainerSlots = function(self, id)
        if id == 5 then return 1 end
        return getSlots(self, id)
    end
    f.addon.GetContainerItemData = function(self, id, slot)
        if id == 5 then return 12037, 5 end
        return getItem(self, id, slot)
    end
    f.addon:ScanCurrentInventory(false)
    assert(f.char().inventory[12037].bag == 14 and f.char().inventory[12037].bank == 5)
    assert(f.char().inventoryFreshness.bags and f.char().inventoryFreshness.bank)
end)

Test("incomplete or invalid bank ID lists preserve the bank snapshot", function()
    for _, ids in ipairs({ {}, { 7 }, { 6, 6 }, { 6, 5 }, { 6, 15 } }) do
        local f = InventoryFixture()
        f.addon.isBankOpen = true
        f.bankIDs = ids
        f.bankCount = 6
        f.addon:ScanCurrentInventory(true)
        assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
    end
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.C_Bank.FetchNumPurchasedBankTabs = function() return 2 end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("incomplete occupied slot information preserves previous bag contents", function()
    local f = InventoryFixture()
    f.addon.GetContainerItemData = f.containerReader
    f.C_Container = { GetContainerItemInfo = function(id, slot)
        if id == 0 and slot == 1 then return { itemID = 12037 } end
    end }
    f.addon:ScanCurrentInventory(false)
    assert(f.char().inventory[12037].bag == 9 and f.char().inventoryFreshness.bags == false)
end)

Test("pending bank transfer on close preserves bank and marks it uncertain", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.bagCount, f.bankCount = 8, 6
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.event("BAG_UPDATE_DELAYED")
    assert(f.char().inventoryFreshness.bank == false)
    f.event("BANKFRAME_CLOSED")
    for i = 2, #f.timers do f.timers[i]() end -- invalidated callbacks, then bags only
    assert(f.char().inventory[12037].bag == 8 and f.char().inventory[12037].bank == 5)
    assert(f.char().inventoryFreshness.bags == true and f.char().inventoryFreshness.bank == false)
    f.event("BANKFRAME_OPENED")
    f.timers[#f.timers]()
    assert(f.char().inventory[12037].bank == 6 and f.char().inventoryFreshness.bank == true)
end)

Test("quick bank visit without changes preserves freshness and skips stale callback", function()
    local f = InventoryFixture()
    local bankReads = 0
    local getSlots = f.addon.GetNumContainerSlots
    f.addon.GetNumContainerSlots = function(self, id)
        if id == 6 then bankReads = bankReads + 1 end
        return getSlots(self, id)
    end
    f.event("BANKFRAME_OPENED")
    assert(f.char().inventoryFreshness.bank == true)
    f.event("BANKFRAME_CLOSED")
    for _, timer in ipairs(f.timers) do timer() end
    assert(bankReads == 0 and f.char().inventory[12037].bank == 5)
    assert(f.char().inventoryFreshness.bank == true)
end)

Test("quick bank visit does not clear existing uncertainty", function()
    local f = InventoryFixture()
    f.char().inventoryFreshness.bank = false
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    for _, timer in ipairs(f.timers) do timer() end
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("old callback cannot execute during a new bank session", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.bankCount = 6
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.timers[2]()
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == true)
    f.timers[3]()
    assert(f.char().inventory[12037].bank == 6 and f.char().inventoryFreshness.bank == true)
end)

Test("bank event while closed cannot initiate a bank read", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    local timers = #f.timers
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    assert(f.char().inventoryFreshness.bank == false and #f.timers == timers)
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("direct scans cannot clear freshness while a newer update is pending", function()
    local f = InventoryFixture()
    f.event("BAG_UPDATE_DELAYED")
    f.addon:ScanCurrentInventory(false)
    assert(f.addon.inventoryScanPending and f.char().inventoryFreshness.bags == false)
    f.bagCount = 8
    f.event("PLAYER_LOGOUT")
    assert(f.char().inventory[12037].bag == 9 and f.char().inventoryFreshness.bags == false)
end)

Test("pending direct scans defer until the scheduled update", function()
    local f = InventoryFixture()
    f.event("BAG_UPDATE_DELAYED")
    f.bagCount = 8
    f.addon:ScanCurrentInventory(false)
    assert(f.char().inventory[12037].bag == 9 and f.char().inventoryFreshness.bags == false)
    f.timers[1]()
    assert(f.char().inventory[12037].bag == 8 and f.char().inventoryFreshness.bags == true)
end)

for _, failingBank in ipairs({ false, true }) do
    Test("partial " .. (failingBank and "bank" or "bag") .. " failure preserves that snapshot", function()
        local f = InventoryFixture()
        f.addon.isBankOpen = true
        f.bagCount, f.bankCount = 8, 6
        local get = f.addon.GetContainerItemData
        f.addon.GetContainerItemData = function(self, id, slot)
            if slot == 2 and ((id == 6 and failingBank) or (id == 0 and not failingBank)) then error("injected") end
            return get(self, id, slot)
        end
        f.addon:ScanCurrentInventory(true)
        assert(f.char().inventory[12037].bag == (failingBank and 8 or 9))
        assert(f.char().inventory[12037].bank == (failingBank and 5 or 6))
        assert(f.char().inventoryFreshness.bags == failingBank)
        assert(f.char().inventoryFreshness.bank == not failingBank)
    end)
end

Test("empty accessible bank clears old bank counts", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.bankCount = 0
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bag == 9 and f.char().inventory[12037].bank == nil)
    assert(f.char().inventoryFreshness.bank == true)
end)

Test("zero-slot main bank preserves old bank counts", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.addon.GetNumContainerSlots = function(_, id) return id == 0 and 2 or 0 end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("unavailable optional bank container preserves old counts", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.addon.GetNumContainerSlots = function(_, id)
        if id == 7 then return nil end
        if id == 0 or id == 6 then return 2 end
        return 0
    end
    f.bankIDs = { 6, 7 }
    f.bankCount = 6
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("zero-slot bank bag without equipment mapping preserves the bank snapshot", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.bankCount = 0
    f.bankIDs = { 6, 7 }
    f.C_Container.ContainerIDToInventoryID = function(id) if id ~= 7 then return id + 100 end end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("zero-slot bank bag with unknown inventory ID remains uncertain", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.bankCount = 0
    f.bankIDs = { 6, 7 }
    f.C_Container.ContainerIDToInventoryID = function(id) if id == 7 then return 0 end return id + 100 end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("zero slots on an equipped bank bag preserve the bank snapshot", function()
    local f = InventoryFixture()
    f.addon.isBankOpen = true
    f.bankIDs = { 6, 7 }
    f.GetInventoryItemID = function(_, id) if id == 107 then return 999 end end
    f.bankCount = 6
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
    f.GetInventoryItemID = function() return nil end
    f.addon:ScanCurrentInventory(true)
    assert(f.char().inventory[12037].bank == 6 and f.char().inventoryFreshness.bank == true)
end)

Test("later inventory events restart the quiet period", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.bankCount = 6
    f.timers[2]()
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
    f.timers[3]()
    assert(f.char().inventory[12037].bank == 6 and f.char().inventoryFreshness.bank == true)
end)

Test("reload while a bank update is pending persists uncertainty", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.bagCount, f.bankCount = 8, 6
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.event("BAG_UPDATE_DELAYED")
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYER_LOGOUT")
    assert(f.char().inventoryFreshness.bank == false and f.char().inventoryFreshness.bags == false)
    assert(f.char().inventory[12037].bank == 5 and f.char().inventory[12037].bag == 9)
    f.addon:ScanCurrentInventory(false)
    assert(f.char().inventory[12037].bag == 9 and f.char().inventoryFreshness.bags == false)
end)

Test("fresh session retains bank uncertainty and updates only the bags", function()
    local old = InventoryFixture()
    old.event("BANKFRAME_OPENED")
    old.timers[1]()
    old.event("PLAYERBANKSLOTS_CHANGED", 1)
    old.event("BAG_UPDATE_DELAYED")
    old.event("BANKFRAME_CLOSED")
    old.event("PLAYER_LOGOUT")
    local saved = old.ForeverAltsDB

    local fresh = InventoryFixture()
    fresh.ForeverAltsDB = saved
    fresh.bagCount = 8
    fresh.addon:CacheCurrentPlayer()
    fresh.addon:CollectCurrentCharacter(false, true)
    assert(fresh.char().inventory[12037].bag == 8 and fresh.char().inventory[12037].bank == 5)
    assert(fresh.char().inventoryFreshness.bags == true and fresh.char().inventoryFreshness.bank == false)
end)

Test("logout immediately after a clean bank close conservatively marks bank uncertain", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.event("BANKFRAME_CLOSED")
    f.event("PLAYER_LOGOUT")
    assert(f.char().inventory[12037].bank == 5 and f.char().inventoryFreshness.bank == false)
end)

Test("character snapshots do not clear a pending bank update", function()
    local f = InventoryFixture()
    f.event("BANKFRAME_OPENED")
    f.timers[1]()
    f.event("PLAYERBANKSLOTS_CHANGED", 1)
    f.addon:CollectCurrentCharacter(false, true)
    assert(f.char().inventoryFreshness.bank == false and f.char().inventory[12037].bank == 5)
end)

Test("diagnostics identify uncertain snapshots even when an item is absent", function()
    local f = InventoryFixture()
    f.char().inventory = {}
    f.char().inventoryFreshness.bank = false
    local lines = {}
    f.addon.Print = function(_, message) table.insert(lines, message) end
    f.addon:PrintCollectionDiagnostics()
    local output = table.concat(lines, "\n")
    assert(output:find("Test Bear", 1, true))
    assert(output:find("Inventory: bags=fresh; bank=may be outdated", 1, true))
end)

print(string.format("Character saving regressions: %d passed, %d failed", passed, failed))
assert(failed == 0, "Character saving regressions failed")
