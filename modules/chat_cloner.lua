-- ============================================================================
-- ForeverAlts: Chat Layout Cloner Engine
-- File: modules/chat_cloner.lua
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}

-- ----------------------------------------------------------------------------
-- Internal Helpers
-- ----------------------------------------------------------------------------

local function HasMessageGroup(messages, target)
    if type(messages) ~= "table" then return false end
    for _, grp in ipairs(messages) do
        if grp == target then
            return true
        end
    end
    return false
end

local function IsVoiceTranscriptionWindow(index, cf, name, messages)
    if cf and VoiceTranscriptionFrame and cf == VoiceTranscriptionFrame then
        return true
    end
    if cf and cf.isVoiceTranscription == true then
        return true
    end
    if cf and ChatFrame_IsVoiceTranscription then
        local ok, res = pcall(ChatFrame_IsVoiceTranscription, cf)
        if ok and res then return true end
    end
    if cf and ChatFrameUtil and ChatFrameUtil.IsVoiceTranscription then
        local ok, res = pcall(ChatFrameUtil.IsVoiceTranscription, cf)
        if ok and res then return true end
    end
    if HasMessageGroup(messages, "VOICE_TEXT") then
        return true
    end
    if index == 3 and type(name) == "string" and name ~= "" then
        if (VOICE and name == VOICE)
            or (VOICE_CHAT_TRANSCRIPTION and name == VOICE_CHAT_TRANSCRIPTION)
            or name == "Voice"
            or name == "Voice Transcription" then
            return true
        end
    end
    return false
end

local function IsSpeechToTextEnabled()
    if GetCVarBool then
        local ok, enabled = pcall(GetCVarBool, "speechToText")
        if ok and enabled == true then return true end
    end
    if C_VoiceChat and C_VoiceChat.IsTranscribing then
        local ok, active = pcall(C_VoiceChat.IsTranscribing)
        if ok and active == true then return true end
    end
    return false
end

local function ParseDockState(docked)
    if type(docked) == "number" then
        if docked > 0 then
            return true, docked
        end
        return false, nil
    elseif docked == true then
        return true, nil
    end
    return false, nil
end

local function IsValidCoordinate(v)
    return type(v) == "number" and v == v and math.abs(v) < 5000
end

local function ApplyWindowPosition(cf, win)
    if not (cf and win and win.point and win.relativePoint
        and IsValidCoordinate(win.x) and IsValidCoordinate(win.y)
        and cf.ClearAllPoints and cf.SetPoint) then
        return
    end
    pcall(function()
        cf:ClearAllPoints()
        local rel = (win.relativeTo and _G[win.relativeTo]) or UIParent
        cf:SetPoint(win.point, rel, win.relativePoint, win.x, win.y)
        if type(win.width) == "number" and win.width > 0 and cf.SetWidth then
            cf:SetWidth(win.width)
        end
        if type(win.height) == "number" and win.height > 0 and cf.SetHeight then
            cf:SetHeight(win.height)
        end
        if FCF_SavePositionAndDimensions then
            FCF_SavePositionAndDimensions(cf)
        end
    end)
end

local function CountEffectiveWindows(snapshot)
    if not snapshot or not snapshot.windows then return 0 end
    if snapshot.version and snapshot.version >= 2 and type(snapshot.numWindows) == "number" then
        return snapshot.numWindows
    end
    local count = 0
    for i, win in pairs(snapshot.windows) do
        if type(win) == "table" then
            local idx = tonumber(win.index) or tonumber(i)
            if not IsVoiceTranscriptionWindow(idx, nil, win.name, win.messages) then
                count = count + 1
            end
        end
    end
    return count
end

local function ApplyWindowAppearanceAndGroups(index, cf, win)
    if win.name then
        if FCF_SetWindowName then pcall(FCF_SetWindowName, cf, win.name) end
        if SetChatWindowName then pcall(SetChatWindowName, index, win.name) end
    end
    if type(win.fontSize) == "number" and win.fontSize > 0 then
        if FCF_SetChatWindowFontSize then pcall(FCF_SetChatWindowFontSize, nil, cf, win.fontSize) end
        if SetChatWindowSize then pcall(SetChatWindowSize, index, win.fontSize) end
    end
    if win.r and win.g and win.b then
        if FCF_SetWindowColor then pcall(FCF_SetWindowColor, cf, win.r, win.g, win.b) end
        if SetChatWindowColor then pcall(SetChatWindowColor, index, win.r, win.g, win.b) end
    end
    if win.alpha ~= nil then
        if FCF_SetWindowAlpha then pcall(FCF_SetWindowAlpha, cf, win.alpha) end
        if SetChatWindowAlpha then pcall(SetChatWindowAlpha, index, win.alpha) end
    end

    -- Strict Lua booleans: passing 0 to modern WoW C-APIs evaluates truthy!
    local isUninteractable = (win.uninteractable == true)
    if FCF_SetUninteractable then pcall(FCF_SetUninteractable, cf, isUninteractable) end
    if SetChatWindowUninteractable then pcall(SetChatWindowUninteractable, index, isUninteractable) end

    local isLocked = (win.locked == true)
    if FCF_SetLocked then pcall(FCF_SetLocked, cf, isLocked) end
    if SetChatWindowLocked then pcall(SetChatWindowLocked, index, isLocked) end

    if ChatFrame_RemoveAllMessageGroups and ChatFrame_AddMessageGroup and win.messages then
        pcall(ChatFrame_RemoveAllMessageGroups, cf)
        for _, grp in ipairs(win.messages) do
            if grp ~= "VOICE_TEXT" then
                pcall(ChatFrame_AddMessageGroup, cf, grp)
            end
        end
    end

    if ChatFrame_RemoveAllChannels and ChatFrame_AddChannel and win.channels then
        pcall(ChatFrame_RemoveAllChannels, cf)
        for _, ch in ipairs(win.channels) do
            pcall(ChatFrame_AddChannel, cf, ch)
        end
    end
end

local function CleanupVoiceFrame(index, cf, liveShown, liveDocked)
    if FCF_SetUninteractable then pcall(FCF_SetUninteractable, cf, false) end
    if SetChatWindowUninteractable then pcall(SetChatWindowUninteractable, index, false) end
    if (liveShown or liveDocked) and not IsSpeechToTextEnabled() then
        if FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
        if SetChatWindowDocked then pcall(SetChatWindowDocked, index, false) end
        if SetChatWindowShown then pcall(SetChatWindowShown, index, false) end
        if cf.Hide then pcall(cf.Hide, cf) end
        local tab = _G["ChatFrame" .. index .. "Tab"]
        if tab and tab.Hide then pcall(tab.Hide, tab) end
    end
end

local function CloseSurplusFrame(index, cf)
    if FCF_Close then
        pcall(FCF_Close, cf)
        return
    end
    if FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
    if SetChatWindowDocked then pcall(SetChatWindowDocked, index, false) end
    if SetChatWindowShown then pcall(SetChatWindowShown, index, false) end
    if cf.Hide then pcall(cf.Hide, cf) end
    local tab = _G["ChatFrame" .. index .. "Tab"]
    if tab and tab.Hide then pcall(tab.Hide, tab) end
end

local function FormatSigNum(v)
    if type(v) == "number" then
        return string.format("%.3f", v)
    end
    return ""
end

local function ComputeChatLayoutSignature(snapshot)
    if not snapshot or type(snapshot.windows) ~= "table" then return "" end
    local numWins = NUM_CHAT_WINDOWS or 10
    local parts = {}
    for i = 1, numWins do
        local win = snapshot.windows[i]
        if type(win) == "table" and not IsVoiceTranscriptionWindow(i, nil, win.name, win.messages) then
            local msgs = type(win.messages) == "table" and table.concat(win.messages, ",") or ""
            local chans = type(win.channels) == "table" and table.concat(win.channels, ",") or ""
            local entry = table.concat({
                tostring(i),
                tostring(win.name or ""),
                FormatSigNum(win.fontSize),
                FormatSigNum(win.r),
                FormatSigNum(win.g),
                FormatSigNum(win.b),
                FormatSigNum(win.alpha),
                tostring(win.docked == true),
                tostring(win.dockIndex or ""),
                tostring(win.locked == true),
                tostring(win.uninteractable == true),
                tostring(win.point or ""),
                tostring(win.relativeTo or ""),
                tostring(win.relativePoint or ""),
                FormatSigNum(win.x),
                FormatSigNum(win.y),
                FormatSigNum(win.width),
                FormatSigNum(win.height),
                msgs,
                chans,
            }, "|")
            table.insert(parts, entry)
        end
    end
    return table.concat(parts, ";")
end

local function ResolveCharacterRecord(self, charQuery)
    if not ForeverAltsDB or not ForeverAltsDB.characters then return nil, nil end
    local q = charQuery
    if not q or q == "" then
        q = self.curPlayerKey
        if not q and self.GetPlayerNames then
            local _, _, full = self:GetPlayerNames()
            q = full and self:GetCharacterKey(full)
        end
    end
    if not q or q == "" then return nil, nil end
    if ForeverAltsDB.characters[q] then
        return q, ForeverAltsDB.characters[q]
    end
    if self.FindCharacter then
        local found, foundKey = self:FindCharacter(q)
        if found and foundKey then
            return foundKey, found
        end
    end
    return nil, nil
end

-- ----------------------------------------------------------------------------
-- Chat Layout Cloner Engine (Feature 16)
-- ----------------------------------------------------------------------------

function ForeverAlts:CaptureChatSettings(charKey)
    local targetKey, char = ResolveCharacterRecord(self, charKey)
    if not targetKey then return false, "No character identified." end
    if not ForeverAltsDB or not ForeverAltsDB.characters then return false, "DB not initialized." end
    if not char then return false, "Character record not found." end

    if not GetChatWindowInfo then
        return false, "Chat API not available."
    end

    local numWins = NUM_CHAT_WINDOWS or 10
    local windows = {}
    local winCount = 0

    for i = 1, numWins do
        local ok, name, fontSize, r, g, b, alpha, shown, locked, docked, uninteractable = pcall(GetChatWindowInfo, i)
        if ok and name and name ~= "" then
            local cf = _G["ChatFrame" .. i]

            -- Registered message groups (SAY, YELL, GUILD, PARTY, RAID, etc.)
            local messages = {}
            if GetChatWindowMessages then
                local okMsg, msgList = pcall(function() return { GetChatWindowMessages(i) } end)
                if okMsg and msgList then
                    messages = msgList
                end
            end

            local isShown = (shown == true or shown == 1)
            local isDocked, dockIndex = ParseDockState(docked)
            if i == 1 then
                isDocked = true
                dockIndex = dockIndex or 1
            end

            -- Exclude Voice Transcription and inactive/closed windows with stale names
            if not IsVoiceTranscriptionWindow(i, cf, name, messages)
                and (i == 1 or isShown or isDocked) then
                winCount = winCount + 1

                -- Registered channels (e.g. General, Trade, LocalDefense)
                local channels = {}
                if GetChatWindowChannels then
                    local okChan, chanList = pcall(function() return { GetChatWindowChannels(i) } end)
                    if okChan and chanList then
                        for c = 1, #chanList, 2 do
                            local chName = chanList[c]
                            if chName and chName ~= "" then
                                table.insert(channels, chName)
                            end
                        end
                    end
                end

                local resolvedFontSize = fontSize or 14
                if resolvedFontSize == 0 and cf and cf.GetFont then
                    local okF, _, fSize = pcall(cf.GetFont, cf)
                    if okF and type(fSize) == "number" and fSize > 0 then
                        resolvedFontSize = math.floor(fSize + 0.5)
                    end
                end

                -- Window position & dimensions
                local point, relName, relativePoint, x, y, width, height
                if cf then
                    if cf.GetPoint then
                        local okPt, pt, relTo, relPt, px, py = pcall(cf.GetPoint, cf, 1)
                        if okPt and pt then
                            point = pt
                            relativePoint = relPt or pt
                            x = px or 0
                            y = py or 0
                            if type(relTo) == "table" and relTo.GetName then
                                relName = relTo:GetName()
                            elseif type(relTo) == "string" then
                                relName = relTo
                            end
                            relName = relName or "UIParent"
                        end
                    end
                    if cf.GetWidth then
                        local okW, w = pcall(cf.GetWidth, cf)
                        if okW and w and w > 0 then width = math.floor(w + 0.5) end
                    end
                    if cf.GetHeight then
                        local okH, h = pcall(cf.GetHeight, cf)
                        if okH and h and h > 0 then height = math.floor(h + 0.5) end
                    end
                end

                windows[i] = {
                    index = i,
                    name = name,
                    fontSize = resolvedFontSize,
                    r = r or 0,
                    g = g or 0,
                    b = b or 0,
                    alpha = alpha or 0,
                    shown = isShown,
                    locked = (locked == true or locked == 1),
                    docked = isDocked,
                    dockIndex = dockIndex,
                    uninteractable = (uninteractable == true or uninteractable == 1),
                    messages = messages,
                    channels = channels,
                    point = point,
                    relativeTo = relName,
                    relativePoint = relativePoint,
                    x = x,
                    y = y,
                    width = width,
                    height = height,
                }
            end
        end
    end

    local snapshot = {
        version = 2,
        timestamp = time(),
        numWindows = winCount,
        windows = windows,
    }

    local oldSig = char.chatSettings and ComputeChatLayoutSignature(char.chatSettings) or nil
    char.chatSettings = snapshot
    local cached = self.cachedCurrentChar
    if cached and (cached.key == targetKey or cached.name == targetKey or cached.fullName == targetKey) then
        cached.chatSettings = snapshot
    end

    local settings = ForeverAltsDB.settings
    if settings and settings.chatAutoSync == true and settings.chatMasterSource == targetKey then
        local newSig = ComputeChatLayoutSignature(snapshot)
        if oldSig ~= nil and oldSig ~= newSig then
            settings.chatMasterRevision = (settings.chatMasterRevision or 0) + 1
        end
    end

    return true, winCount
end

function ForeverAlts:CopyChatSettings(sourceCharKey, targetCharKey)
    if InCombatLockdown and InCombatLockdown() then
        return false, "Cannot copy chat layout during combat. Try again after combat ends."
    end

    if not sourceCharKey or sourceCharKey == "" then
        return false, "No source character selected."
    end

    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return false, "Database not initialized."
    end

    local sourceChar = ForeverAltsDB.characters[sourceCharKey]
    if not sourceChar then
        local found = self:FindCharacter(sourceCharKey)
        if found then
            sourceChar = found
            sourceCharKey = found.fullName or found.name or sourceCharKey
        end
    end

    if not sourceChar then
        return false, string.format("Source character '%s' not found.", tostring(sourceCharKey))
    end

    local snapshot = sourceChar.chatSettings
    if not snapshot or not snapshot.windows or not next(snapshot.windows) then
        local displayName = sourceChar.fullName or sourceChar.name or sourceCharKey
        return false, string.format("No chat snapshot found for %s. Log in to %s first to capture.", displayName, displayName)
    end

    local targetKey = targetCharKey or self.curPlayerKey
    if not targetKey then
        local _, _, full = self:GetPlayerNames()
        targetKey = full and self:GetCharacterKey(full)
    end

    local numWins = NUM_CHAT_WINDOWS or 10
    local isLegacySnapshot = (not snapshot.version or snapshot.version < 2)

    -- Normalize source snapshot in deterministic 1..numWins order, skipping Voice Transcription
    local indexedSource = {}
    for k, win in pairs(snapshot.windows) do
        if type(win) == "table" then
            local idx = tonumber(win.index) or tonumber(k)
            if idx and idx >= 1 and idx <= numWins and not indexedSource[idx] then
                indexedSource[idx] = win
            end
        end
    end

    local targetWindows = {}
    for i = 1, numWins do
        local win = indexedSource[i]
        if win then
            local cf = _G["ChatFrame" .. i]
            if cf and not IsVoiceTranscriptionWindow(i, cf, win.name, win.messages) then
                local winDocked, winDockIndex = ParseDockState(win.dockIndex or win.docked)
                local winShown = (win.shown == true)
                if i == 1 then
                    winDocked = true
                    winDockIndex = winDockIndex or 1
                    winShown = true
                elseif isLegacySnapshot and not winDocked and not winShown and win.relativeTo == "ChatFrame1" then
                    -- Recover docked sub-tabs from v1 snapshots that dropped dock indices > 1
                    winDocked = true
                end
                targetWindows[i] = {
                    index = i,
                    cf = cf,
                    win = win,
                    docked = winDocked,
                    dockIndex = winDockIndex,
                    shown = winShown,
                }
            end
        end
    end

    -- Self-heal Voice Transcription frames and close surplus target windows before applying
    for i = 1, numWins do
        local cf = _G["ChatFrame" .. i]
        if cf then
            local liveName, liveShown, liveDocked
            if GetChatWindowInfo then
                local okInfo, lName, _, _, _, _, lShown, _, lDocked = pcall(GetChatWindowInfo, i)
                if okInfo then
                    liveName = lName
                    liveShown = (lShown == true or lShown == 1)
                    liveDocked = ParseDockState(lDocked)
                end
            end

            local liveMessages = {}
            if GetChatWindowMessages then
                local okMsg, msgList = pcall(function() return { GetChatWindowMessages(i) } end)
                if okMsg and msgList then liveMessages = msgList end
            end

            if IsVoiceTranscriptionWindow(i, cf, liveName, liveMessages) then
                CleanupVoiceFrame(i, cf, liveShown, liveDocked)
            elseif i >= 3 and not targetWindows[i] then
                local isFrameVisible = (cf.IsShown and cf:IsShown()) or false
                if liveShown or liveDocked or isFrameVisible then
                    CloseSurplusFrame(i, cf)
                end
            end
        end
    end

    local copiedCount = 0
    local dockedToApply = {}
    local activeDockedFrame = nil

    for i = 1, numWins do
        local entry = targetWindows[i]
        if entry then
            local win = entry.win
            local cf = entry.cf
            copiedCount = copiedCount + 1

            ApplyWindowAppearanceAndGroups(i, cf, win)

            if i == 1 then
                if SetChatWindowShown then pcall(SetChatWindowShown, 1, true) end
                if cf.Show then pcall(cf.Show, cf) end
                ApplyWindowPosition(cf, win)
                if entry.shown then activeDockedFrame = cf end
            elseif entry.docked then
                table.insert(dockedToApply, entry)
                if entry.shown then activeDockedFrame = cf end
            else
                if FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
                if SetChatWindowDocked then pcall(SetChatWindowDocked, i, false) end
                if SetChatWindowShown then pcall(SetChatWindowShown, i, true) end
                if cf.Show then pcall(cf.Show, cf) end
                local tab = _G["ChatFrame" .. i .. "Tab"]
                if tab and tab.Show then pcall(tab.Show, tab) end
                ApplyWindowPosition(cf, win)
                local isLocked = (win.locked == true)
                if FCF_SetLocked then pcall(FCF_SetLocked, cf, isLocked) end
                if SetChatWindowLocked then pcall(SetChatWindowLocked, i, isLocked) end
            end
        end
    end

    -- Dock sorted sub-tabs at contiguous positions starting at 2
    table.sort(dockedToApply, function(a, b)
        local da = a.dockIndex or a.index
        local db = b.dockIndex or b.index
        if da ~= db then
            return da < db
        end
        return a.index < b.index
    end)

    for pos, entry in ipairs(dockedToApply) do
        local targetDockIdx = pos + 1
        if SetChatWindowShown then pcall(SetChatWindowShown, entry.index, true) end
        if FCF_DockFrame then
            pcall(FCF_DockFrame, entry.cf, targetDockIdx, false)
        elseif SetChatWindowDocked then
            pcall(SetChatWindowDocked, entry.index, targetDockIdx)
        end
        local tab = _G["ChatFrame" .. entry.index .. "Tab"]
        if tab and tab.Show then pcall(tab.Show, tab) end
        local isLocked = (entry.win.locked == true)
        if FCF_SetLocked then pcall(FCF_SetLocked, entry.cf, isLocked) end
        if SetChatWindowLocked then pcall(SetChatWindowLocked, entry.index, isLocked) end
    end

    local selectFrame = activeDockedFrame or _G["ChatFrame1"]
    if FCF_SelectDockFrame and selectFrame then
        pcall(FCF_SelectDockFrame, selectFrame)
    elseif SetChatWindowShown then
        if _G["ChatFrame1"] then
            pcall(SetChatWindowShown, 1, selectFrame == _G["ChatFrame1"])
        end
        for _, entry in ipairs(dockedToApply) do
            pcall(SetChatWindowShown, entry.index, entry.cf == selectFrame)
        end
    end

    if FCF_DockUpdate then
        pcall(FCF_DockUpdate)
    end

    -- Re-capture current character's new layout so DB reflects the applied changes
    self:CaptureChatSettings(targetKey)

    local srcName = sourceChar.fullName or sourceChar.name or sourceCharKey
    return true, string.format("Copied chat layout from %s (%d windows updated).", srcName, copiedCount)
end

function ForeverAlts:GetChatProfilesList()
    local list = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return list
    end

    for k, c in pairs(ForeverAltsDB.characters) do
        if c.chatSettings and c.chatSettings.windows and next(c.chatSettings.windows) then
            local effectiveCount = CountEffectiveWindows(c.chatSettings)
            if effectiveCount > 0 then
                local isCur = self:IsCurrentPlayer(c)
                table.insert(list, {
                    key = k,
                    name = c.fullName or c.name or k,
                    realm = c.realm or "Forever",
                    class = c.classFile or c.class or "WARRIOR",
                    numWindows = effectiveCount,
                    timestamp = c.chatSettings.timestamp or 0,
                    isCurrent = isCur,
                })
            end
        end
    end

    table.sort(list, function(a, b)
        if a.isCurrent ~= b.isCurrent then
            return not a.isCurrent
        end
        return (a.name or "") < (b.name or "")
    end)

    return list
end

function ForeverAlts:GetChatAutoSyncConfig()
    local s = ForeverAltsDB and ForeverAltsDB.settings
    if not s then
        return false, nil, 0
    end
    return (s.chatAutoSync == true), s.chatMasterSource, (tonumber(s.chatMasterRevision) or 0)
end

function ForeverAlts:SetChatAutoSync(enabled, sourceCharKey)
    if not ForeverAltsDB then return false, "Database not initialized." end
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    local settings = ForeverAltsDB.settings

    if enabled == false then
        settings.chatAutoSync = false
        self.pendingChatAutoSync = nil
        return true, "Chat Auto-Sync to all alts disabled."
    end

    local query = (sourceCharKey and sourceCharKey ~= "") and sourceCharKey or settings.chatMasterSource
    local resolvedKey, sourceChar = ResolveCharacterRecord(self, query)
    if not resolvedKey or not sourceChar then
        return false, string.format("Source character '%s' not found.", tostring(query or ""))
    end

    local curKey, curChar = ResolveCharacterRecord(self, nil)
    if curKey and curKey == resolvedKey then
        self:CaptureChatSettings(resolvedKey)
    end

    local snap = sourceChar.chatSettings
    if not snap or not snap.windows or not next(snap.windows) then
        local displayName = sourceChar.fullName or sourceChar.name or resolvedKey
        return false, string.format("No chat snapshot found for %s. Log in to %s first to capture.", displayName, displayName)
    end

    local newRev = (tonumber(settings.chatMasterRevision) or 0) + 1
    settings.chatAutoSync = true
    settings.chatMasterSource = resolvedKey
    settings.chatMasterRevision = newRev

    local displayName = sourceChar.fullName or sourceChar.name or resolvedKey
    if curKey and curKey ~= resolvedKey and curChar then
        if InCombatLockdown and InCombatLockdown() then
            self.pendingChatAutoSync = true
            return true, string.format("Auto-Sync ON (%s): will apply after combat & on alt login.", displayName)
        end
        local ok, copyMsg = self:CopyChatSettings(resolvedKey, curKey)
        if not ok then
            return false, copyMsg
        end
        curChar.chatSyncedFrom = resolvedKey
        curChar.chatSyncedRevision = newRev
        self.pendingChatAutoSync = nil
        return true, string.format("Auto-Sync ON (%s): applied now & all other alts will sync on login.", displayName)
    end

    return true, string.format("Auto-Sync ON (%s): all other alts will sync on login.", displayName)
end

function ForeverAlts:ForceResyncAllAltsChat(fallbackSourceKey)
    if not ForeverAltsDB then return false, "Database not initialized." end
    local enabled, masterKey = self:GetChatAutoSyncConfig()
    if not enabled or not masterKey then
        if fallbackSourceKey and fallbackSourceKey ~= "" then
            return self:SetChatAutoSync(true, fallbackSourceKey)
        end
        return false, "Select a master chat source first."
    end

    local resolvedMaster, masterChar = ResolveCharacterRecord(self, masterKey)
    if not resolvedMaster or not masterChar then
        return false, "Configured master chat character not found."
    end

    local curKey, curChar = ResolveCharacterRecord(self, nil)
    if curKey and curKey == resolvedMaster then
        self:CaptureChatSettings(resolvedMaster)
    end

    local snap = masterChar.chatSettings
    if not snap or not snap.windows or not next(snap.windows) then
        local displayName = masterChar.fullName or masterChar.name or resolvedMaster
        return false, string.format("No chat snapshot found for %s. Log in to %s first to capture.", displayName, displayName)
    end

    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    local newRev = (tonumber(ForeverAltsDB.settings.chatMasterRevision) or 0) + 1
    ForeverAltsDB.settings.chatMasterSource = resolvedMaster
    ForeverAltsDB.settings.chatMasterRevision = newRev

    if ForeverAltsDB.characters then
        for k, c in pairs(ForeverAltsDB.characters) do
            if type(c) == "table" and k ~= resolvedMaster then
                c.chatSyncedRevision = nil
            end
        end
    end

    local displayName = masterChar.fullName or masterChar.name or resolvedMaster
    if curKey and curKey ~= resolvedMaster and curChar then
        if InCombatLockdown and InCombatLockdown() then
            self.pendingChatAutoSync = true
            return true, string.format("Re-Sync queued (%s): will apply after combat & on alt login.", displayName)
        end
        local ok, copyMsg = self:CopyChatSettings(resolvedMaster, curKey)
        if not ok then
            return false, copyMsg
        end
        curChar.chatSyncedFrom = resolvedMaster
        curChar.chatSyncedRevision = newRev
        self.pendingChatAutoSync = nil
        return true, string.format("Re-Synced from %s now; all other alts will sync on next login.", displayName)
    end

    return true, string.format("Re-Sync queued from %s: all other alts will sync on next login.", displayName)
end

function ForeverAlts:MaybeAutoSyncChatOnLogin(targetCharKey)
    local enabled, masterKey, rev = self:GetChatAutoSyncConfig()
    if not enabled or not masterKey then
        return false, nil
    end

    local targetKey, targetChar = ResolveCharacterRecord(self, targetCharKey)
    local resolvedMaster, masterChar = ResolveCharacterRecord(self, masterKey)
    if not targetKey or not targetChar or not resolvedMaster or not masterChar then
        return false, nil
    end
    if targetKey == resolvedMaster then
        return false, nil
    end

    local snap = masterChar.chatSettings
    if not snap or not snap.windows or not next(snap.windows) then
        return false, nil
    end

    if targetChar.chatSyncedFrom == resolvedMaster and targetChar.chatSyncedRevision == rev then
        return false, nil
    end

    if InCombatLockdown and InCombatLockdown() then
        self.pendingChatAutoSync = true
        return false, "Deferred until combat ends."
    end

    local ok, msg = self:CopyChatSettings(resolvedMaster, targetKey)
    if ok then
        targetChar.chatSyncedFrom = resolvedMaster
        targetChar.chatSyncedRevision = rev
        self.pendingChatAutoSync = nil
        return true, msg
    end
    return false, msg
end
