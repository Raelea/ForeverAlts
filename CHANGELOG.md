# Changelog

All notable changes to **ForeverAlts** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.7.3] - 2026-12-17

### Fixed
- **First Aid Strictly Raw Bandage Cloth (`fcf4f02`)**: Replaced the `isTailoringSupply` blacklist fallback with strict `FIRST_AID_CLOTH_IDS` / `FIRST_AID_CLOTH_NAMES` allowlists and `TAILORING_BOLT_IDS` in `data.lua`, ensuring `FA: ON` alts only receive raw bandage cloth (+ First Aid manuals). `Bolt of Linen Cloth`, `Bolt of Woolen Cloth`, `Bolt of Silk Cloth`, `Bolt of Mageweave`, `Bolt of Runecloth`, `Spider's Silk`, `Felcloth`, `Mooncloth`, and vendor threads/dyes/bleach no longer fall back to First Aid and remain in your Tailor's bags when no other Tailor exists (covered in `tests/selftest.lua` block `43`).
- **Shift+Left-Click Partial Stack Append (`49f0296`)**: Updated `FillSendMailNextBatch` (`data.lua`) so holding Shift and clicking `[ AUTO-FILL ]` while an alt is already loaded checks for newly unlocked partial gathering stacks (`not IsContainerSlotLocked`) and appends them into the remaining free Send Mail slots instead of exiting early with `"Only <Alt> has mail-ready items"` (covered in `tests/selftest.lua` block `46j`).

## [1.7.2] - 2026-12-17

### Added
- **Auto-Fill Recipient Cycling**: Clicking `[ AUTO-FILL ]` or running `/fillmail` repeatedly before sending now clears the previously auto-filled attachments back into bags (`ClearSendMailAttachments`) and advances to the next alt in the mail queue with a `[n/total]` progress message (`ui.lua`, `core.lua`, `data.lua`).
  - Added `allowCycle` and `activeMailAutoFillRecipient` tracking so explicit user clicks cycle cleanly while automatic `MAIL_SEND_SUCCESS` timers keep `allowCycle = false` and refuse to overwrite loaded mail.
  - Protects manually edited recipients (refusing to clear if the `To:` field no longer matches `activeMailAutoFillRecipient`) and never mixes items across recipients.
  - Added block `46i` unit tests in `tests/selftest.lua` covering simulated multi-alt cycling, live attachment clearing without mixing, `allowCycle = false` safety, and manual-recipient protection; added `ClearSendMail` to `.luacheckrc` and `tests/stub.lua`.

## [1.7.1] - 2026-12-17

### Fixed
- **Duplicate Bag Auto-Fill & Pre-Send Capture**: Fixed an issue where `autoFillMailOnSend` could queue extra bags to an alt (such as sending 4 bags when an alt only needed 2):
  - Removed `MAIL_SUCCESS` from outgoing mail confirmation/auto-fill handling (`core.lua`), leaving `MAIL_SEND_SUCCESS` with `mailAutoFillTimerPending` timer coalescing.
  - Added `SendMailMailButton` `PreClick` and `SendMail` hooks calling `CaptureOutgoingBagMailDraft()` using `GetSendMailItemLink` / `GetSendMailItem` so sent bags are recorded in `pendingBagsInTransit` even if `activeBagMailDraft` was cleared before clicking Send.
  - Added `HasAnySendMailAttachment()` guard to `FillSendMailNextBatch()` to refuse overwriting an already-populated Send Mail window and preserve `activeBagMailDraft` when 0 items attach, updated `CreateVirtualBagStates()` to reflect currently staged Send Mail bag attachments, and filtered `isLocked` container slots out of `GetMailReadySummary()`.
  - Added block `46h` regression tests in `tests/selftest.lua` covering double-fill refusal, draft preservation, locked-slot skipping, and `CaptureOutgoingBagMailDraft` pre-send fallback.

## [1.7.0] - 2026-12-17

### Added
- **Smart Bag Auto-Routing**: Automatically detects loose tradeable bags in your inventory (`GetBagItemInfo`, `ParseBagTooltipMeta` with `(%d+)[%s%-]+[Ss]lot`) and routes them to same-faction/realm alts via `[ AUTO-FILL ]` (`ResolveBagDestination`):
  - **Self-Upgrade Guard**: Never auto-mails a bag if it fills an empty slot or is a slot-count upgrade for the currently logged-in character (personal, reagent, bank bag slots, or eligible specialty bag).
  - **Priority Routing**: Sends loose bags first to the highest-level alt missing a personal bag slot, then to the highest-level alt needing a personal bag slot upgrade, then to alts missing or upgrading reagent/bank bag slots, then specialty bags to eligible alts missing them, and finally falls back to your designated Bank Alt for sale.
  - **Largest-First Splitting & In-Transit Tracking**: Splits multiple carried bags across needy alts without exceeding any recipient's usable slots, exempts alt upgrade routes from the sell-vs-mail profit guard, tracks `pendingBagsInTransit` via `ConfirmSentBagMail` until cleared by `ScanMailInbox`, and refreshes mail routing immediately on `PLAYER_EQUIPMENT_CHANGED`, `MAIL_SHOW`, and `MAIL_INBOX_UPDATE`.
  - **Unit Tests**: Added test block `46` (`46a`–`46g`) covering missing/upgrade priority, multi-bag splitting, self-upgrade guard, bank/reagent/specialty bags, excluded stream handling, tooltip parsing, in-transit tracking, and soulbound guards.

## [1.6.1] - 2026-12-17

### Fixed
- **Keyboard Pass-Through While Window Open**: Enabled `SetPropagateKeyboardInput(true)` by default on `ForeverAltsMainFrame` (and in `OnShow`, `OnHide`, `OnKeyUp`, focused edit boxes, and unhandled keys) so movement (`W`/`A`/`S`/`D`, `Space`) and outside keybinds work normally while ForeverAlts is open. Handled `ESCAPE`, `UP`/`DOWN`, and compact-mode `ENTER` keys are still consumed cleanly outside `InCombatLockdown()`.
- **0%-Rested `CORE` Alts Recommended in Next Session**: Replaced the unconditional flat `+25,000` `CORE` bonus in `CalculateRotationScore()` with rested-cap-progress urgency (`capProgress * 100,000`) plus a proportional `+15%` `CORE` boost applied only once an alt has `>= 5%` rested XP, and filtered `< 1%` rested alts out of `GetNextAltsPriority()` so `0%`-rested `CORE` characters never jump ahead of rested alts.

## [1.6.0] - 2026-12-17

Thanks to **`@matthewhively`** ([GitHub #2](https://github.com/nasroht/ForeverAlts/issues/2)) and **`@wolrac`** (CurseForge) for the bug reports and feature requests included in this release!

### Added
- **Overview 30-Second Login Action Nudges**:
  - **Resting / City-Park Sanity Check (`CITY` · `INN` · `WILD!`)**: `GetRestParkStatus()` checks authoritative rest state (`IsResting()` / clean logout state) before distinguishing major capital cities (`CITY`) from taverns (`INN`) or misparked outdoor logouts (`WILD!` even near inns like Dolanaar). Displayed on Overview rows, the Detail Panel, and `World & Locks` / Rested table view (`FmtRestLoc`).
  - **Mail Expiry & Outgoing Sent-Mail Nudges**: `ScanMailInbox()` + `RecordOutgoingMailToAlt()` track both scanned mailbox timers and outgoing mail sent to same-ruleset alts (30-day countdown cleared on mailbox check, configurable `trackSentMail`) and display urgent/warning pills (`[MAIL! 3 · 4d]`, `[MAIL 1 · 9d]`) on Overview rows and login digests.
  - **Profession Cap & Legacy Point Proximity Warnings**: `GetProfessionMilestoneInfo()` and `GetCharacterProfessionWarnings()` warn within 10 skill points of training walls (`75/150/225`) and `150/225/300` Legacy Point milestones (`[TRAIN!]`, `[CAP]`, `[LP]`) on Overview rows and Tab 4 (`[CAP SOON]`, `[LP SOON]`).
  - **Passive Gold Cooldowns on Overview**: Displays ready & ticking Alchemy/Tailoring cooldowns (`[Xm READY]`, `[Moon READY]`, `[Xm 14h]`) directly alongside Rested XP and in the `NEXT SESSION` badge.
- **Hide Any Alt & `Show / Hide Hidden` Button (`@matthewhively`, #2)**: Hide/unhide any alt via right-click context menu, the Detail Panel `Hide` button, or `/falts hide` (`/falts hidden`), plus a **`Show Hidden (N)` / `Hide Hidden (N)`** toggle button in the Overview controls bar. Hidden alts stay excluded from Overview & `Next Session` while still tracking bags, gold, and mail on login.
- **Ruleset Separation (`@wolrac`)**: Added `GetCharacterRuleset()`, `SetCharacterRuleset()`, and an Overview Ruleset filter button (`/falts ruleset [filter|alt mode]`). Mail Routing & Petty Cash Top-Ups are isolated per Ruleset (`NORMAL`, `PVP`, `RP`, `RPPVP`, `HARDCORE`) and block Self-Found alts, while Legacy Points (`CalculateAccountLP`) track separately per Ruleset.

### Changed
- **Bank Alt Rested XP Suppression (`@matthewhively`, #2)**: Characters flagged `tier == "BANK"` (or `ignoreRested == true`) now render a muted `---` rested circle and `"Bank Alt"` status on Overview instead of a capped warning ring, and are excluded from `Next Session` and rested alert totals.

## [1.5.2] - 2026-12-17

### Fixed
- **Sidebar Badge Contrast & Dynamic Width (`Bags & Bank` / `World & Locks`)**: Replaced the solid-amber/dark-text warning badge style (whose black `OUTLINE` smeared small counts into an unreadable dark blob) with a translucent amber pill, bright `warn` text, and `12px` monospace outlined font matching `Overview` and `Mail Routing`. Also added dynamic badge width sizing in `Render()` and right-edge label clamping so 2–3+ digit counts (e.g., total empty bag slots across alts) render crisply without clipping or overlapping the menu label.

## [1.5.1] - 2026-12-17

### Fixed
- **Character Detail Drawer Text Overflow**: Bounded `MAIL & SUPPLY STREAM` (`mailCard.stream`) to the card's width with 2-line word wrapping (`13px` font, `SetMaxLines(2)`), left-aligned `mailCard.pending` cleanly underneath, and increased `mailCard` height (`114px`) for clear spacing above the bottom action buttons. Also added right-edge bounds and wrapping/truncation guards across the detail header (`detailName`/`detailSub`), `LOCATION & STATUS`, `PROFESSIONS & COOLDOWNS`, `SAVED INSTANCES & LOCKOUTS`, and the mail stream tooltip.

## [1.5.0] - 2026-12-17

### Added
- **Bags & Bank Tab (`Tab 10`, `/falts bags` / `/falts 10`)**: Added a dedicated sidebar menu item placed directly after **Mail Routing** and above **Settings**, displaying every tracked character with visual square slots for both equipped bags (`BP + 4 Bags + Reagent`) and bank storage labeled with each bag's slot size and color-coded by capacity tier (`Empty`, `6-8`, `10-12`, `14+`).
- **Interactive Bank Mode Switcher**: Toggle live between **Bank Bag Slots** (`Base Vault + B1..B6`) and **Bank Tabs (98-slot)** (`T1..T9`), plus one-click switching on alts scanned under the alternate mode.
- **KPI Strip, Filters, Sorting & Slot Inspector**: Added roster totals (`Total Carried Slots`, `Total Bank Slots`, `Empty Bag Slots`, `Smallest Equipped Bag`), filter chips (`All Alts`, `Empty Slots`, `Small Bags (<10)`, `Bank Unscanned`), multi-mode sorting (`Smallest Bags`, `Most Empty`, `Capacity`, `Level`, `Name`), sidebar empty-slot badge counter, and a bottom slot inspector bar with bag tooltips and upgrade hints.
- **Bag & Bank Metadata Scanner**: Added `CollectBagMetadata()`, `GetNumFreeContainerSlots()`, `GetContainerBagInfo()`, `GetCharacterBagSummary()`, and `GetRosterBagMetrics()`, wired into inventory scans plus `PLAYERBANKBAGSLOTS_CHANGED` and `BANK_TABS_CHANGED` events.

### Fixed
- **WoW Forever Keyring (`-1`), Reagent Bag (`5`) & Quick-Close Bank Guards**: Updated `CollectBagMetadata()` to skip the classic bank-bag fallback when `C_Bank` Character Bank Tabs are active or when `BANK_CONTAINER` matches `Enum.BagIndex.Keyring` (`-1`), resolve classic bank bag fallbacks past `lastBag` (avoiding Reagent Bag `5`), and preserve existing `bankTabs` / `bankBags` on 0-slot mid-close reads.

## [1.4.6] - 2026-12-17

### Fixed
- **First Aid Cloth Fallback Excludes Vendor Threads & Dyes**: In `GetMaterialDestination`, vendor tailoring supplies (Coarse/Fine/Silken/Heavy Silken/Rune/Eternium Thread, Bleach, and vendor dyes) under `Trade Goods -> Cloth` (`classID == 7, subclassID == 5`) now only route to a Tailoring/Cloth recipient and no longer fall back to `FA: ON` (First Aid) alts or Bank Mules when no Tailor recipient is available. Actual cloth (Linen, Wool, Silk, Mageweave, Runecloth, etc.) continues routing to Tailoring first and falling back to First Aid.

## [1.4.5] - 2026-12-17

### Changed
- **Petty Cash Top-Up 10% Hysteresis Threshold (`altGoldTriggerPct`)**: Same-faction alts are now topped all the way up to your target `X`, and are not nagged again until their effective gold (`on-hand + pendingGoldInTransit`) drops to `<= 10%` of `X` (configurable `1–100%`). Updated the `[ TOP UP (N) ]` tooltip to display both the active trigger threshold and target `X`.

### Added
- **Gold/Silver & Threshold Slash Syntax**: `/falts topup <Xg|Xs|pct N|fill|off>` now supports gold targets (e.g. `/falts topup 2g`, `/falts topup 1.5g`), silver targets (`50s` or bare `75`), and trigger percentage (`pct 15` / `threshold 15`), with expanded unit tests covering the 10% boundary and gold/silver parsing.

## [1.4.4] - 2026-12-16

### Added
- **Auto-Sync Chat Layout to All Alts**: Designate a master character (Settings → `[ CHAT LAYOUT CLONER ]` or `/falts syncchat <character_name>`) to automatically apply its chat windows, tabs, font sizes, colors, message groups, channels, and positions to every alt upon login via WoW's live Lua API (persisting through server-side `chat-cache.txt` sync). Includes change-signature detection when editing the master character, safe `InCombatLockdown()` deferral until `PLAYER_REGEN_ENABLED`, a `[ Re-Sync All Alts ]` button (`/falts syncchat now`), and `/falts syncchat off`.
- **Smart Full-Stack Gathering Mail (`mailFullStacksOnly`, ON by default)**: Holds partial Common/White (`quality <= 1`) stacks of Leather, Herbs, and Ore & Stone until full stacks to minimize 30c-per-slot postage, while Uncommon+ (`quality >= 2`) rare materials and Cloth continue mailing immediately. Toggle in the Tab 7 banner or `/falts fullstacks [on|off]`, and **Shift + Left-Click** `[ AUTO-FILL ]` anytime to flush profitable partials (e.g. when leaving a zone).
- **Postage Profit Guard (`mailProfitGuard`, ON by default)**: Never mails any stack whose total vendor value (`sellPrice * count`) is `<= 30c` (1 attachment slot postage), even when Shift-flushing, while exempting zero-vendor-price valuable items (Enchanting mats, Lockboxes, Mage Scrolls) and Learnable recipes (`/falts profitguard [on|off]`).
- **Low-Alt Petty Cash Top-Up (`[ TOP UP (N) ]`)**: Shows a `[ TOP UP (N) ]` button on `SendMailFrame` whenever you are logged into a character with spare gold above your `1g` reserve and same-faction alts are below your `50s` floor, pre-filling recipient and exact copper deficit for 1-click review (`/falts topup <silver|fill|off>`). Tracks in-transit gold (`pendingGoldInTransit`) immediately on `MAIL_SEND_SUCCESS` so funded alts drop off the queue and auto-advance to the next alt, allows repeated clicks before sending to cycle through alts, and clears automatically once the recipient loots their mailbox.
- **Multi-Version "What's New" History**: The What's New popup (`ForeverAltsWhatsNewPopup`) now renders the latest 4 versions (`1.4.4` down to `1.4.1`) in a scrollable panel divided by version headers.

### Fixed
- **Chat Layout Cloner Voice Window, Clickability & Docking**: Fixed `0` being passed to modern WoW boolean C-APIs (`SetChatWindowShown`, `SetChatWindowLocked`, `SetChatWindowUninteractable`), which previously popped open Blizzard's hidden Voice Transcription (`ChatFrame3`) window and made copied chat windows uninteractable. Now excludes and self-heals `ChatFrame3` (Voice Transcription), preserves multi-tab dock indices (`2+`), recovers docked sub-tabs from legacy v1 snapshots, uses Blizzard `FCF_*` docking/closing helpers cleanly, and guards against `fontSize = 0` and `InCombatLockdown()`.

## [1.4.3] - 2026-12-16

### Added
- **Once-Per-Account "What's New" Update Popup**: Displays a compact retro-themed summary of new features on the first login after updating, and immediately marks `lastSeenVersion` account-wide so it never repeats when switching between alts. Includes a `[x] Show What's New on updates` opt-out checkbox, safe deferral while in combat (`InCombatLockdown()`), and `/falts whatsnew` (`/falts changelog`) to reopen anytime or toggle `on`/`off`.

## [1.4.2] - 2026-12-16

### Added
- **Multi-Select Mail Routing & Bank Overflow**: Replaced single-select mail presets with multi-select stream checkboxes in the Mail Routing dialog (`Cloth`, `Herbs`, `Ore & Stone`, `Leather & Hides`, `Enchanting Mats`, `Gems / Elemental / Misc`, `BoE Gear (Green+)`, `Lockboxes`, `Bank Overflow (Catch-All)`, and `Exclude`), so Bank Alts can explicitly claim BoEs, Leathers, Ores, or Misc Trade Goods while keeping Enchanting mats separate or acting as catch-all overflow.
- **Overflow Maxed (300) Crafters to Bank**: Added `skipMaxedCrafters` setting (enabled by default; toggleable in the Tab 7 banner, Settings Dialog, or `/falts overflowbank`) so auto-matched rank-300 crafters stop claiming crafting materials and automatically overflow them to the Bank Alt unless explicitly overridden.
- **Tab 7 Active Mail Routing Summary Banner**: Added an at-a-glance summary strip on Tab 7 showing the resolved recipient for every material category (`Cloth`, `Herbs`, `Ore`, `Leather`, `Ench`, `Misc`, `BoE`, `Lockbox`, `Scrolls`, `Overflow`).

### Fixed
- **Learnable vs. Bank Recipe Routing**: Recipes now only route as learnable to alts who actually have that profession and haven't learned it yet (never falsely routing recipes to a Bank Alt as a learner); unneeded or duplicate recipes cleanly fall back to the Bank Alt (`Bank Mule (Unneeded Recipe)` / `Bank Mule (Duplicate Recipe)`).
- **White Gear Protection**: Explicitly preserved White/Common equipment (`quality == 1`) in player bags while continuing to route White crafting trade goods normally.
- **WoW Forever (`16001`) Container Numbering**: Fixed carried bag scanning (`Enum.BagIndex.Backpack` `0` through `Enum.BagIndex.ReagentBag` `5`) and Mail Routing so the Reagent Bag is scanned as carried inventory, Keyring (`-1`) and unimplemented `-3` are excluded, and character bank tabs are scanned via `C_Bank.FetchPurchasedBankTabIDs` (`CharacterBankTab_1`–`CharacterBankTab_9`, `6`–`14`) with snapshot rollback on unavailable bank reads.

## [1.4.1] - 2026-12-09

### Fixed
- **Mage Comprehension Scrolls Mail Routing**: Added pattern matching for untranslated WoW Forever Comprehension world drops (`Scroll: <gibberish>`) and missing deciphered scrolls (`Scroll of Liminal Passage`, `Scroll of Imbue Lesser Frost`, `Scroll of Imbue Spellbreak`), plus modern `C_Item.GetItemInfo` fallback in `ForeverAlts.GetItemInfo` and `FindMageScrollReceiver` candidate scanning so designated Mages receive both untranslated and deciphered scrolls reliably.
- **Time to Cap & Cross-Faction Sorting**: Made Alliance/Horde faction grouping an opt-in setting (`Group By Faction`, disabled by default; toggleable in Settings or via `/falts groupfaction`) so sorting by Time to Cap and other columns strictly orders the entire roster across both factions. Fixed `maxXP == 0` characters being falsely flagged as rested-capped/wasting and ensured stale/incomplete/max-level characters sort cleanly at the bottom.
- **Legacy Points (LP) Calculation**: Rewrote Legacy Point tracking to match current WoW Forever rules: whole integers (1 LP per milestone) at Levels 25/45/60 (deduplicated per unique class) and Skill 150/225/300 for the 6 primary crafting professions only (deduplicated account-wide; Skinning, Mining, Herbalism, and secondary skills award 0 LP). Added `/falts lp bonus <n>` to account for PvP, Exploration, and Dungeon/Raid LP.
- **`/fa` Slash Command Conflict with ForeverAuras**: Added `/falts` as an always-registered short alias and automatically yield `/fa` when ForeverAuras is installed/loaded (or `/FA` is already claimed).
- Preserve rested XP in intermediate snapshots when the raw XP maximum is unavailable, even after the saved maximum has been restored. Include raw and saved rested XP in diagnostics.
- Preserve character level and XP when logout teardown returns a stale positive level and unavailable XP values. Retain the highest confirmed level per character session, use the `PLAYER_LEVEL_UP` payload, and accept legitimate zero XP after leveling.
- Store basic progress before auxiliary collectors run so unrelated collection errors cannot block progress snapshots. Preserve cached auxiliary data at logout and after collector exceptions.

### Added
- `/falts` short slash command alias (conflict-free alongside `/foreveralts` and `/forever`).
- `/falts lp bonus <0-65|reset>` to add PvP, Exploration, and Dungeon/Raid Legacy Points on top of auto-scanned character/crafting milestones.
- `Group By Faction` toggle in Settings (Tab 8) and `/falts groupfaction` command.
- `/fa diagnostics [character]` reports saved snapshots, recent collection errors, and bounded per-character API/event traces for investigating save failures.
- Character-saving regression coverage, including the captured level 1-to-2 teardown sequence and forced manual snapshots via `/fa save`.

### Changed
- Keep `PLAYER_LEAVING_WORLD` diagnostics-only and omit the additional `UNIT_LEVEL` handler. Diagnostics build 4 retains the logout fix without adding collection or analytics calls on those events.

## [1.4.0] - 2026-11-24

### Added
- **Mage Comprehension Scrolls Routing (Tiers 1–4)**: Added support for designating a single alt to automatically receive all 28 WoW Forever Mage Comprehension Scrolls via Mail Routing (`[ MAGE SCROLLS ]` toggle in the Mail Routing dialog, `/fa scrolls <name>`, or `scrolls <name>` in the command bar). Enabling it on one character automatically clears any previous designation, routes scrolls even when *Auto-Mail Consumables* is disabled, and never mails scrolls to yourself when logged into the designated Mage.

### Fixed
- **CurseForge Packaging Assets**: Updated `.pkgmeta` so runtime font and ring gauge textures (`media/VT323-Regular.ttf`, `media/ring_bg.tga`, `media/ring_swipe.tga`) are included in packaged releases.
- **Performance & Session Initialization**: Throttled the bag sort button `OnUpdate` watcher (`0.15s` accumulator), avoided re-running full login/session initialization on subsequent `PLAYER_ENTERING_WORLD` zone transitions, and removed hardcoded addon folder names from ring texture paths.

## [1.3.3] - 2026-10-18

### Fixed
- **Combat Lockdown & Protected Action Taint (ADDON_ACTION_BLOCKED)**: Removed deprecated `SetOverrideBindingClick` and `ClearOverrideBindings` protected API calls from `OnShow`, `OnHide`, and `PLAYER_REGEN_DISABLED`. Window closing on ESC is handled natively via Blizzard's `UISpecialFrames` system without any taint or protected key overrides, allowing the addon to be opened, toggled, and closed smoothly during combat or high-load encounters without triggering UI action blocked errors.
- **Combat Safety Test Coverage**: Added simulation of Blizzard's protected function combat enforcement in unit tests and automated regression assertions ensuring combat-safe Show/Hide lifecycle handling.

## [1.3.2] - 2026-10-17

### Fixed & Improved
- **Overview Tab "TIME TO CAP" Sorting**: Resolved an issue where sorting by Time To Cap failed to order alts actively accumulating rested XP. Introduced continuous time-to-cap scoring where urgent/wasting alts sort first, followed by capped alts (0s), ascending time remaining until cap, with max-level characters cleanly grouped at the end.
- **Rested XP Sorting by Percentage**: Sorted characters by the normalized rested percentage (`r.currentRested / char.maxXP * 100`) matching the exact value displayed in the circular gauge, preventing higher-level alts with small percentages from superseding low-level alts at 150% cap.
- **Overview Tab "CHARACTER" Column Sort by Level**: Clicking the `CHARACTER` column header on the Overview dashboard now sorts by character level (highest level first: 60 → 1, tie-breaking alphabetically), providing immediate one-click progression ordering without cluttering the consolidated gauge layout.
- **Level Sort Direction Polish**: Clicking `level` or `CHARACTER` on Overview now defaults to descending (highest level 60 first) on first click, reversing to ascending on second click.

## [1.3.1] - 2026-10-17

### Added
- **Third-Party Bag Addon Auto-Detection**: Added instantaneous in-memory detection of third-party bag management and alt tracking addons (`Bagnon`, `Baganator`, `AdiBags`, `ArkInventory`, `BetterBags`, `Inventorian`, `Combuctor`, `LiteBag`, `tdBag2`, `cargBags_Nivaya`, and `Altoholic`).
- **Conflict Auto-Resolution for Bag Sort Button**: When a supported third-party bag addon is loaded, ForeverAlts automatically disables and hides its duplicate `[S]` sort button to eliminate interface clutter, issuing a single polite chat notice on first login.
- **Granular Tooltip Split & Mail Router Tag Retention**: Split cross-character item hover tooltips into independent controls (`showAltCountTooltips` and `showMailRouteTooltips`). When Bagnon, Baganator, or Altoholic is detected, duplicate alt item counts are suppressed while **Inter-Alt Mail Router destination tags remain fully active** (`[Mail Router] Send to: <Alt> (<Reason>)`).
- **Dynamic Auto-Restoration & Manual Overrides**: If third-party bag addons are uninstalled or disabled in the future, ForeverAlts automatically detects their removal on login and restores its default `[S]` button and alt item tooltips. Full manual control is supported via `/fa sortbtn`, `/fa tooltip`, and the Settings Dialog.

## [1.3.0] - 2026-10-17

### Added
- **Instant ESC Key Dismissal**: Pressing `ESC` anywhere while viewing the addon cleanly dismisses open dialogs, clears input focus, or closes the main panel immediately without opening the World of Warcraft game menu.
- **Overview Table View Toggle**: Added interactive `[ View: Gauges | View: Table ]` view toggle button to the filter bar and `/fa view` slash command, allowing instant switching between visual gauges and condensed analysis columns.
- **Pending Mail Tooltip Inspection**: Hovering over the pending mail counter on character cards now reveals a full itemized tooltip breakdown including item names, stack counts, and quality color borders.

### Improved & Fixed
- **UI Strata & HUD Elevation (`DIALOG`)**: Elevated the main window to the `DIALOG` frame strata, ensuring it renders strictly above action bars, custom HUDs, combat text, and unit frames; elevated all overlay modals to `FULLSCREEN_DIALOG`.
- **Rested Accumulation Rate Consistency**: Unified rested rate calculations across the entire interface. The character dossier now displays the exact offline resting accrual rate (`+146 XP/hr`) matching the gauge hover tooltips rather than active combat grinding rates.
- **Streamlined Time to Cap Column**: Replaced redundant numeric rested pool values in the Overview table with a single, vertically centered **TIME TO CAP** countdown (`Caps in ...`, `At Cap`, or `Level Cap Reached`).
- **Dossier Avatar & Identity Simplification**: Replaced the placeholder avatar initial with the character's level badge and simplified the identity subline to cleanly show race and class.
- **Engine Performance**: Added reusable scratch buffers and column metadata caching to eliminate table render allocations.

## [1.2.2] - 2026-10-16

### Added
- **`/fa version` Slash Command**: Instantly prints the installed ForeverAlts version (`v1.2.2`) and CurseForge project reference (`#1747176`) to the chat window (aliases: `/fa ver`, `/fa -v`, `/fa --version`).
- **Interactive Terminal Command Prompt Support**: Added `version` to the bottom command bar and autocomplete list, with live feedback on the current build.
- **`CLIAlts:PrintVersion()` API**: Programmatic helper for version inspection across modules and diagnostics.

### Fixed & Improved
- **Detail Panel Rested Card Boundaries**: Fixed unbounded FontStrings in the character detail dossier (`restedCard.perkLine` and `restedCard.rate`). Added strict right border anchors, disabled word wrap, and reduced secondary font size to 11pt, eliminating all text overflow past card borders across all addon UI scales (80%–145%).
- **Rested XP Gauge Level Accuracy**: Gauge percentage now displays exact character level rested percentage (e.g. `12.6%` / `454 XP`) rather than the normalized cap ratio.
- **Character Identity Isolation**: Resolved player identification collision where characters sharing a first name (e.g. "Nas Brother" vs "Nas Uncle") could cross-match live session rested data.
- **Early Login Zero Guard**: Prevented early login client zeroes and wilderness logout uninitialized flags from overwriting saved rested XP or money pools.
- **Sidebar Tab & Badge Explanations**: Added rich tooltips explaining each navigation tab and unassigned / alert badge counter.
- **Play Next Session Cards**: Redesigned recommendation engine into modern "Next Session" priority cards with actionable leveling targets.

## [1.2.1] - 2026-10-15

### Changed
- **Rebrand to ForeverAlts**: Dedicated exclusively to World of Warcraft: Forever.
- **CurseForge Integration**: Updated packaging for new CurseForge project ID `1747176`.
- **Slash Commands**: Registered primary commands `/foreveralts`, `/fa`, and `/forever` (with `/clialts` and `/ca` preserved as legacy aliases).
- **Dual SavedVariables**: Added seamless `ForeverAltsDB` and `CLIAltsDB` aliasing so existing character data and configurations carry forward automatically.
- **Media**: Added official ForeverAlts CRT terminal emblem and updated project documentation.

## [1.2.0] - 2026-10-15

### Added
- **Modern Executive Dashboard**: Complete UI overhaul featuring a high-resolution 1440px wide executive layout, large 18pt typography, class-colored avatar rings, and visual level XP and Rested XP progress bars.
- **"Play Next" Intelligence & Leveling Session Planner**: Intelligent rotation scoring banner with actionable alt cards, Rested XP burn rates, and automated session planning.
- **WoW Forever & Classic Suite (Components 1–6)**:
  - **Component 1 (Roster Categorization & Cohorts)**: Core, Alt, and Bank cohorts with dynamic target leveling goals ("Target Level Reached") and WoW Forever dual-name surname recognition.
  - **Component 2 (Smart Rotation Engine)**: Calibrated for WoW Forever's *Well Rested* legacy perk (Ranks 0–5) and offline rested calculations.
  - **Component 3 (Profession Milestones)**: Training thresholds, cooldown monitors, and recipe eligibility tracking.
  - **Component 4 (Automated Dungeon Quest Tracker)**: Pre-requisite quest chain tracking and dungeon readiness overview.
  - **Component 5 (Inter-Alt Mail & Supply Chain Router)**: Auto-fill button on `SendMailFrame`, intelligent material destination routing, and instant recipe recognition.
  - **Component 6 (Legacy Point Progress Tracker)**: In-game LP tracking for milestone rewards.
- **Secondary Profession Opt-In Routing**:
  - Dedicated character-level toggles for Cooking (Meat & Fish) and First Aid (Cloth / Bandages) in the Mail Route Dialog, modern detail card, and slash commands (`/ca cook`, `/ca firstaid`).
  - Cooking and First Aid materials default to safely ignored (kept in player bags) unless explicitly enabled on an alt.
- **Bag Management & Auto-Sort Engine**:
  - Built-in `[S]` auto-sort button anchored directly to the backpack (`ContainerFrame1` / `ContainerFrameCombinedBags`) with self-healing visibility monitoring.
  - Automated multi-bag stack consolidation and fallback sorting engine across Vanilla, Classic Era, and Retail clients.
- **Cross-Character Inventory & Bank Item Hover Tooltips**: Hover over any item in the world, bags, or bank to view exact item counts held across all tracked alts on the realm.
- **Dedicated Settings & Preferences Dialog (`/ca settings`)**: Theme picker (Dracula, Amber CRT, Green CRT, Cyberpunk, Classic Dark), font scaling, audio toggles, and feature controls.
- **Chat Layout Cloner Engine (`/ca clonechat`)**: Clone chat window dimensions, tabs, font sizes, colors, and channels across alts.
- **Account Liquid Wealth & Dynamic Trend Engine**: Real-time liquid gold calculation and weekly trend indicators.

### Fixed
- Fixed container item link scanning on Classic Era and WoW Forever 1.12 6-argument container APIs so items and recipes in bags are immediately recognized.
- Restored direct container frame parenting and frame level layering for the bag auto-sort button to eliminate visual occlusion under WoW's `toplevel="true"` bag windows.
- Fixed cross-faction mailing guards and self-mailing prevention checks.
- Eliminated all potential UI taint on Blizzard action bars and bag micro-buttons by decoupling container visibility inspection into an unhooked event watcher.

---

## [1.1.0] - 2026-10-13

### Added
- **Colorblind-Safe Phosphor Theme (`SAFE`)**: Added high-contrast cerulean blue, sky blue, slate, and vivid amber/gold CRT palette (`COLORBLIND` / `SAFE`) accessible via title bar theme cycle, prompt command (`> theme safe`, `> theme colorblind`), or slash command (`/ca theme safe`).
- **One-Key Compact Mode (`C`)**: Added one-key toggle with `C` key and `[ C: COMPACT ]` title bar button. Hides the XP bar column in Tab 1 and rest bar in Tab 2 (reducing line width from 85 to 68 characters) and automatically shrinks the main window from 780px to 630px for narrow windows and high UI scaling (130%–145%). Keypress is focus-aware, preserving full functionality of the terminal prompt.
- **Monochrome-Safe Capped Indicators**: Replaced reliance on red/green colors with unambiguous textual glyphs and alert markers:
  - Capped rested percentage marked with an explicit asterisk (`150%*`).
  - Rested ETA displays `[CAP]` when full and `!1d 2h` with amber styling when actively wasting.
  - Rested visual bar displays solid hash glyphs `[##########] 150%*` for capped alts vs step blocks `[========..]` for accruing alts.
  - Minimap and LibDataBroker tooltips display `[!]` and `[*]` tags with amber warning colors instead of red vs green.
- **Optional LibDataBroker-1.1 Integration**: Added LDB data source object (`CLIAlts`) for Titan Panel, Bazooka, ChocolateBar, and other broker displays. Shows capped alt count, total rested XP waste, and quick summary with zero memory overhead when LDB is absent.
- **Hearthstone Location & Inactivity Pruner**:
  - Added bind location tracking (`HEARTH` column in Tab 1) via `GetBindLocation()`.
  - Added stale alt flag (`STALE`) for characters not visited in N days.
  - Added bulk prune command (`/ca prune <days> [confirm]` and `> prune <days>`) with a retro ASCII confirmation modal dialog.
- **Interactive Item Watchlist & Chat Linking**:
  - Hooked `ChatEdit_InsertLink` so Shift-clicking any item in bags, bank, or chat pastes directly into the terminal prompt.
  - Parsed item IDs (`|Hitem:(%d+)`) to ensure resilience against localized clients and duplicate item names.
  - Dropped watchlist counts automatically cleaned up upon item removal.
- **Raid & Dungeon Lockout Gap Finder**: Added `> unlocked <instance>` / `/ca unlocked <instance>` to find characters eligible for raids or dungeons with no active lockout for the reset cycle, complete with raid aliases and auto-complete suggestions.
- **Per-Alt Notes System**: Added `> note <name> <text>` / `/ca note <name> <text>` for customizable character notes (e.g. `farm mooncloth`, `banker`), integrated into character tooltips, Dossier modal, search filters, and table sorting.
- **Leveling Session Planner**: Added `> plan [hours]` / `/ca plan [hours]` to calculate session schedules based on live session XP/hour tracking and calibrated rested pool burn rates.
- **Unified Login Digest**: Added consolidated boxed ASCII login banner (<= 5 lines) showing capped alts, ready cooldowns, expiring mail, and reset timers, with category toggles via `/ca alerts`.
- **Performance Profiling & Automated Self-Test**:
  - Added `/ca perf` displaying exponential moving averages (EMA) for Collect and Render runtimes in milliseconds, plus addon memory usage.
  - Added `/ca selftest` suite containing 11 assertion sections covering rested projections, waste calculations, calibration, compact mode, and phosphor themes.

### Changed
- Standardized slash command aliases to `/clialts`, `/cli`, and `/ca`.
- Optimized watchlist event updates to drop redundant iterations.
- Dynamically resized border lines to match table width across normal and compact layouts.

---

## [1.0.0] - 2026-10-12

### Added
- **Retro Monospace CRT Terminal TUI**: DEC VT220 style ASCII interface with green, amber, cyan, and monochrome phosphor palettes.
- **Interactive Terminal Prompt (`>`)**: Full command prompt with up/down command history, tab auto-completion, and direct commands.
- **5 Dashboard Tabs**: Overview, Rested XP Monitor, Professions & Recipes, Economy / Bags / Bank, and Cooldowns & Instance Lockouts.
- **Rested XP Engine & Projection**: Accurate offline accumulation formulas for inns/cities (10 days) vs wilderness (40 days).
- **WoW Forever Custom Perks**: Native support for Well Rested legacy perk ranks (0–5).
- **Rested XP Waste Tracker**: Monitors time sitting at rested cap and accrued wasted XP.
- **Item Watchlist**: Bag and bank tracking for specific items.
- **Gold History & ASCII Sparklines**: 90-day snapshot history and status bar sparkline rendering.
- **Mail Expiry Tracking**: Inbox scan and login warnings for mail expiring in <= 3 days.
- **In-Game CSV Export**: Spreadsheets-ready CSV exporter.
- **Minimap Orbiting Button**: Movable circular ASCII button with quick-look tooltip.
