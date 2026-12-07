# EpicTip Changelog

## v08.12.26

### Fixed
- Settings no longer throw a Lua error when opening a page with checkboxes on the current retail client
- Cursor glow settings now apply straight away instead of after a reload
- Click glow works (it was never hooked up) and has its own settings: on/off, size and duration
- Ring thickness slider shows the right value after picking 20
- Turning EpicTip off now stops all of its event handling, not just the tooltip changes
- Stat weights used the first spec of your class instead of your current spec
- Classic clients no longer error when an item tooltip asks for stat values
- PvP ratings are shown on your own tooltip only; the game doesn't give addons other players' ratings on Retail
- Mythic+ rating now shows for other players, not just yourself
- Item stat comparison works on Classic Era, TBC and Mists
- Extra tooltip lines (M+, PvP, item level) could vanish after an inspect finished
- Keystone rewards for keys above +10 now use the +10 values instead of showing nothing
- Equipped item comparison now updates when you change gear
- Spec/class line hiding now works with localized class names and multi-word specs
- Translations for German, Spanish, French, Korean, Russian and Chinese are now loaded

### Performance
- Mount info looks up the mount for each aura directly instead of scanning the whole mount journal
- Buff/debuff icons, cursor glow tail, tooltip styling and font updates no longer create new tables on every tooltip or frame
- Tooltip lines are looked up once and reused instead of building their names every time
- Inspect data is cached per player and capped in size

### Removed
- Debug slash commands; `/et` opens settings, `/et enable`, `/et disable` and the ring/glow show, hide and toggle commands remain
- Unused internal modules, settings and translation strings left over from older versions

### Changed
- Settings pages that had tabs across the top now list them in the left sidebar under their section
- Each settings page shows its name at the top
- The settings sidebar scrolls when the list is longer than the window
- Cursor Glow and Ring settings show all their sections on one page
- Clicking a line on the Overview page opens the page for that setting
- Updated for WoW 12.2.0

## v27.03.26.5f

### Fixed
- Mythic+ rating was never showing — `AddToTooltip` was not wired into the tooltip pipeline
- Mythic+ rating for self returned nil — was passing GUID instead of unit token `"player"` to `GetPlayerMythicPlusRatingSummary`
- M+ tooltip lines overlapping — duplicate `AddToTooltip` call removed, tier title switched from `AddDoubleLine` to `AddLine`

### Added
- StaticData now fully wired into the tooltip system
- Mythic+ player tooltip: score coloured by rating bracket via `StaticData.GetMythicRatingColor`
- Mythic+ player tooltip: tier title (`the Umbral` / `the Umbral Hero`) shown when rating threshold reached
- Mythic+ player tooltip: next reward milestone shown with points needed and reward name
- Mythic+ player tooltip: per-dungeon best key breakdown using `C_ChallengeMode.GetMapInfo`
- Keystone item tooltip: gear and vault ilvl rewards with track name e.g. `Hero 3/6`
- Keystone item tooltip: crest type and count
- Keystone item tooltip: dungeon mount drop name where applicable
- Affix spell tooltips: hovering Tyrannical, Fortified, Xal'atath's Bargain etc. now shows affix description from `StaticData.seasonalAffixes`
- Mount tooltip: drop rate percentage shown for known rare mounts
- PvP tooltip: per-bracket rating with rank name (Combatant through Gladiator) and colour
- PvP tooltip: win/loss record and win percentage per bracket
- PvP tooltip: next rank milestone with points needed
- PvP rank thresholds and colours added to StaticData (`GetPvPRank`, `GetNextPvPRank`)
