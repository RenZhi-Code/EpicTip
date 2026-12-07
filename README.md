# EpicTip

EpicTip adds useful information to World of Warcraft's tooltips and lets you choose how they look and where they appear. It shows a player's item level, spec and role, their buffs and debuffs, and who in your group is targeting them. On Retail it also shows Mythic+ ratings, your own PvP ratings, and the mount a player is riding. Type `/et` to open the settings. The first page is an overview of every feature, showing whether each one is on or off. Click a line to jump straight to its settings.

It runs on Retail, WoW Forever and the Classic versions (Classic Era, TBC, Wrath and Mists). Features that need something a version of the game doesn't have, such as Mythic+ on Classic, are only offered where they work. On Forever, the spec shown is your main talent tree with the points spent in each tree.

## Players

- Item level, spec and role, read by inspecting the player. You can turn inspecting off if you'd rather not send any inspect requests.
- Class and role icons.
- Guild rank and what the player is targeting.
- AFK, DND, offline, dead and ghost status.
- The raid marker on the unit.
- Which members of your group are targeting the unit.
- Buff and debuff icons. You can show only your own, and choose how many to show and how big they are.
- Player and NPC health bars can be shown or hidden.

## Retail extras

- Mythic+ rating, coloured by bracket, shown as the score, the highest key, both, or in detail with runs completed and success rate. Your seasonal title and the points to your next reward are included.
- Your own PvP ratings for each bracket, with the season's wins and losses, your rank, and the points to the next one.
- The mount a player is riding: its name, type and source, whether you have it, and the drop rate for some rare mounts.

## Items

- Item type, slot, item level, stack size and where the item comes from.
- Hold Shift to compare an item's stats with what you're wearing in that slot.
- On Retail, an upgrade or downgrade percentage based on your spec's stat weights.
- On Retail, the rewards a keystone gives: end-of-dungeon and Great Vault item levels, crests, and any mount drop.
- On Retail, extra lines in your character sheet's stat tooltips showing what a rating is really worth after diminishing returns, and how much more you need for the next breakpoint.

## Position

- Where tooltips appear: the game's default spot, following your mouse, a smart position that avoids the screen edges, or a fixed spot you choose.
- For the fixed spot, drag the anchor to where you want it, or set the anchor point and offsets by hand.

## Appearance

- Background colour, opacity and an optional fade.
- Background tinted by your reaction to the unit, or by a player's class.
- Border colour and width, with class-coloured borders on players if you like.
- Overall scale and maximum width.
- Choice of the game's fonts, with separate sizes for the title, headings, info lines and descriptions.
- Lines you can hide: "PvP", the right-click hint, and the spec and class line.
- Tooltips can be hidden in combat.

In dungeons, raids and scenarios, the game limits what addons can read about other players, so EpicTip pauses its extra lines there. The "Apply Cosmetics In Instances" setting keeps your scale, colours, fonts and width in those places too.

## Cursor effects

- **Cursor glow:** a glow that follows your mouse. Choose the texture, size, opacity and colour (your class colour or one you pick). Add a trailing tail in four styles, a pulse, and a flash where you click. It can show only in combat, or hide in combat.
- **Cursor ring:** a ring around your mouse. Choose its thickness, size and colour (class, high-visibility green or one you pick), with separate opacity in and out of combat.

## Profiles

Settings are saved per profile. You can create, copy, switch and reset profiles from the Profiles page.

## Slash commands

| Command | What it does |
|---|---|
| `/et` or `/epictip` | Open the settings |
| `/et enable`, `/et disable` | Turn the addon on or off |
| `/et ring show`, `hide`, `toggle` | Show, hide or toggle the cursor ring |
| `/et ring enable`, `disable` | Turn the cursor ring on or off |
| `/et glow enable`, `disable`, `toggle` | Turn the cursor glow on or off |

## Languages

English, with partial German, Spanish, French, Korean, Russian, and Simplified and Traditional Chinese.

## Installing

Download the latest release and unzip it into your `Interface\AddOns` folder, so that you end up with `Interface\AddOns\EpicTip`. Then restart the game or type `/reload`.

## Licence

All rights reserved. You are welcome to download and use the addon, but please do not copy, change or re-upload it without permission. See the LICENSE file for the details.
