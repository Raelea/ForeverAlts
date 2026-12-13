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

local function TraceContains(f, kind, fragment)
    for _, entry in ipairs(f.ForeverAltsDB.inventoryTrace or {}) do
        if entry.kind == kind and entry.detail:find(fragment, 1, true) then return true end
    end
    return false
end

Test("inventory diagnostics capture bank callback after close", function()
    local f = Fixture()
    f.ForeverAltsDB.settings.inventoryTrace = true
    f.timers = {}
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    assert(#f.timers == 1)
    f.timers[1]()
    assert(TraceContains(f, "execute", "bank=true pendingBank=true open=false"))
    assert(TraceContains(f, "scan", "path=scheduled/direct open=false requestedBank=true"))
end)

Test("inventory diagnostics reveal a callback spanning bank sessions", function()
    local f = Fixture()
    f.ForeverAltsDB.settings.inventoryTrace = true
    f.timers = {}
    f.event("BANKFRAME_OPENED")
    f.event("BANKFRAME_CLOSED")
    f.event("BANKFRAME_OPENED")
    assert(#f.timers == 1)
    f.timers[1]()
    assert(TraceContains(f, "execute", "bank=true pendingBank=true open=true"))
end)

for _, failingBank in ipairs({ false, true }) do
    Test("inventory diagnostics capture partial " .. (failingBank and "bank" or "bag") .. " scan", function()
        local f = Fixture()
        f.ForeverAltsDB.settings.inventoryTrace = true
        f.ForeverAltsDB.settings.inventoryTraceItem = 123
        f.addon.GetNumContainerSlots = function(_, bag) if bag == 0 or bag == -1 then return 2 end return 0 end
        f.addon.GetContainerItemData = function(_, bag, slot)
            if ((bag == -1) == failingBank) and slot == 2 then error("injected partial scan") end
            return 123, 1
        end
        local inv = f.addon:CollectInventory({ [123] = { bag = 8, bank = 9 } }, true)
        assert(inv[123].bag == (failingBank and 2 or 1))
        assert(inv[123].bank == (failingBank and 1 or 2))
        assert(TraceContains(f, "scan", failingBank and "bankOK=false" or "bagOK=false"))
        assert(TraceContains(f, "scan", "injected partial scan"))
        assert(TraceContains(f, "scan", "oldItem=8/9"))
    end)
end

Test("inventory diagnostics capture pending update at logout and world leaving", function()
    local f = Fixture()
    f.ForeverAltsDB.settings.inventoryTrace = true
    f.timers = {}
    f.event("BAG_UPDATE_DELAYED")
    f.event("PLAYER_LEAVING_WORLD")
    f.event("PLAYER_LOGOUT")
    assert(TraceContains(f, "event", "PLAYER_LEAVING_WORLD arg=nil open=nil timer=true"))
    assert(TraceContains(f, "event", "PLAYER_LOGOUT arg=nil open=nil timer=true"))
end)

Test("inventory trace is opt-in and bounded", function()
    local f = Fixture()
    f.addon:InventoryTrace("test", "disabled")
    assert(not f.ForeverAltsDB.inventoryTrace)
    f.SlashCmdList.FOREVERALTS("invtrace on 123")
    for i = 1, 310 do f.addon:InventoryTrace("test", tostring(i)) end
    assert(#f.ForeverAltsDB.inventoryTrace == 300)
    assert(f.ForeverAltsDB.inventoryTrace[1].detail == "11")
    f.SlashCmdList.FOREVERALTS("invtrace off")
    f.addon:InventoryTrace("test", "disabled")
    assert(#f.ForeverAltsDB.inventoryTrace == 300)
end)

Test("inventory lookup trace identifies per-character bag and bank counts", function()
    local f = Fixture()
    f.ForeverAltsDB.settings.inventoryTrace = true
    f.addon.ResolveWatchItem = function() return 123 end
    f.addon.GetCharactersList = function()
        return { { key = "Test Bear", inventory = { [123] = { bag = 1, bank = 13 } } } }
    end
    local total, breakdown = f.addon:GetItemInventorySummary(123)
    assert(total == 14 and #breakdown == 1)
    assert(TraceContains(f, "lookup-character", "item=123 character=Test Bear bag=1 bank=13"))
    assert(TraceContains(f, "lookup", "item=123 total=14 characters=1"))
end)

print(string.format("Character saving regressions: %d passed, %d failed", passed, failed))
assert(failed == 0, "Character saving regressions failed")
