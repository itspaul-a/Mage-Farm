# MageFarm

A World of Warcraft addon for tracking mage instance farming runs—raw gold, loot value, gold per hour (GPH), run times, deaths, failed runs, repairs, 5/hr instance lockouts, goals, and visual progression.

Built for WoW Forever (`Interface: 16001`) with a catalog of 35 Classic and WoW Forever dungeons and wings.

---

## Features

### Automatic Run Tracking
- Automatically detects entry into **party dungeons selected on your main screen** and starts/resumes runs across corpse runs and vendor trips.
- Ignores **raids** and **unselected dungeons** so non-farm instances never trigger the Live HUD, toast notifications, or false lockout entries.
- Tracks **inside time**, **outside time**, **raw gold looted**, **vendor value**, **AH bonus value**, **repair costs**, **deaths** (with timestamps), **mob kills**, and **notable drops**.
- Supports **multi-wing instance resolution** (Scarlet Monastery, Dire Maul, Blackrock Spire, Stratholme) via map/subzone detection.
- Detects instance resets (`INSTANCE_RESET_SUCCESS`) to automatically finalize the previous run and prepare a fresh entry.
- Keeps up to 250 saved runs per dungeon to keep `SavedVariables` lightweight.

### Completed vs. Failed Runs
- Explicitly log wipes or aborted pulls as **Failed** instead of discarding or polluting clear stats:
  - **Live HUD**: click the red **Failed** button.
  - **Dungeon Detail view**: **Shift+Left-click** the active run row in Run History.
  - **Slash command**: `/mf fail` (or `/mf failed`).
- Failed runs always save (even if short/empty), increment `failedRuns` counters (per-dungeon, session, and all-time), reset clean streaks, skip PB/mastery/achievement toasts, and still contribute actual gold, loot, repairs, deaths, and time to net profit and GPH.
- Average clear time (`avgTimeSec`) is calculated from completed runs only, and clean rate divides clean runs by total attempts (`runs + failedRuns`).

### Loot Valuation & Pricing
- Parses localized loot and money chat messages (with combat-safe fallback handling if `PLAYER_MONEY` is blocked).
- Automatically resolves uncached items via `GET_ITEM_INFO_RECEIVED`.
- Uses the higher of **vendor floor** or **Auction House market price** for non-poor, non-BoP items:
  - Supports **Auctionator** (`API.v1`) and **TradeSkillMaster** (`DBMarket`), plus a quick **AH: On / Vendor Only** toggle in the header.
- Records notable drops (Rare/Epic+, Uncommon+ BoE, Recipes, and Trade Goods) with icons, counts, total value, and hyperlink tooltips.

### Live Farming HUD
- Compact, movable, lockable on-screen overlay showing:
  - Active dungeon & status (`IN INSTANCE` / `OUTSIDE (VENDOR/RESET)`)
  - Live timer and real-time GPH
  - Raw gold & total value
  - Deaths & free bag slots
  - Rolling 5/hr instance lockout counter with countdown to the next free slot
- Quick action buttons:
  - **Finish** (Left-click: finish & save, Right-click: discard)
  - **Failed** (mark active run as failed & save)
  - **Reset** (reset instances when outside)
  - **Stats** (toggle main window)
- Auto-shows in `"instance"` mode only for dungeons selected on your main screen; can also be toggled manually via minimap right-click, addon compartment, or `/mf hud`.

### Main Dashboard & Dungeon Detail View
- **Gallery Home View**
  - Customizable grid of dungeon cards featuring high-res art, mastery rank badge, live indicator or clean-streak pill, per-dungeon goal bar, run/fail/death counts, average GPH, and raw gold.
  - Header summary strip with session & all-time totals, free bag slots, interactive lockout tooltip (right-click to clear), **This Char / All Chars** scope toggle, **AH / Vendor Only** toggle, and editable **Global Gold Goal** bar (tracked against farmed profit or current wallet gold).
  - **Dungeon Picker** modal with search and category filters (`All`, `Popular`, `Classic`, `Forever`) to control which dungeons appear on the main screen and are auto-tracked.
- **Dungeon Detail View**
  - Hero banner with mastery progress bar, editable per-dungeon goal (Gold Earned or Run Count), and instance reset button.
  - 6 KPI cards: Raw Gold Earned, Loot & Total Value, GPH, Run Timing, Deaths & Clean Streak (including Failed count), and Net Profit & Repairs.
  - **Notable Drops & Gold Mix** breakdown (Raw / Vendor / AH percentages + item list with hover tooltips).
  - **Completion / Failed Toast** notifications with optional sound effects (celebrates fastest run PB, raw gold PB, GPH PB, mastery rank-ups, clean streaks, and completed goals).

### Run History & Progress Graphs
Switch between four tabs at the top-right of the Run History panel:
- **History** — Scrollable list of live, completed, and failed runs with PB tags (`[FAST]`, `[RAW PB]`, `[GPH PB]`), red highlighting for `[FAILED]` rows, hover details, and right-click delete.
- **Time** — Connected line graph of inside time per run (cyan completed trend line, green PB marker, red failed markers that don't skew the trend, dashed gold average line, plus Avg / Best / Last 5 summary).
- **Gold** — Stacked bar chart per run (gold raw + cyan loot value, red-tinted failed bars with baseline pip, dashed average total line, plus Avg Raw / Avg Total / Best summary).
- **W/F** — Cumulative **Wins** (green) vs. **Fails** (red) over time with bottom outcome pips to visualize streaks, plus Wins / Fails / Win Rate % / Last 10 % summary.

All graph tabs include full-height hover hitboxes with vertical crosshairs and rich run tooltips, pooled frame/line/texture reuse, and a **Last 20 / Show All** toggle when a dungeon has more than 20 runs.

### Mastery Tiers
Each dungeon tracks a mastery rank based on completed runs (with a +25% bonus from clean 0-death runs):

| Tier | Score Required |
|---|---|
| Unproven | 0 |
| Apprentice | 1 |
| Frostweaver | 10 |
| Battlemage | 25 |
| Archmage | 50 |
| Grand Magus | 100 |

---

## Optional Dependencies
- **ForeverDungeonJournal** — Provides high-resolution `.blp` dungeon card and banner artwork (falls back to built-in loading screens and icons if unavailable).
- **Auctionator** — Used for AH loot pricing (`API.v1`).
- **TradeSkillMaster** — Used for AH loot pricing (`DBMarket`) if Auctionator is not loaded.

---

## Installation
1. Clone or download this repository into your WoW AddOns folder as **`MageFarm`**:
   ```
   World of Warcraft/_forever_/Interface/AddOns/MageFarm/
   ```
2. Ensure `MageFarm.toc` sits directly inside `Interface/AddOns/MageFarm/`.
3. Restart the WoW client (or enable **MageFarm** on the AddOns screen) so all `.lua` files and optional artwork are indexed.

> **Note:** If you update **ForeverDungeonJournal** while WoW is running, fully restart the client so WoW indexes its updated `.blp` texture files rather than showing green missing-texture placeholders.

---

## Slash Commands & Controls

| Command | Action |
|---|---|
| `/mf` or `/magefarm` | Toggle the main MageFarm window |
| `/mf hud` | Toggle the Live Farming HUD |
| `/mf finish` / `/mf end` | Finish and save the active run |
| `/mf fail` / `/mf failed` | Mark the active run as failed and save |
| `/mf discard` | Discard the active run without saving |
| `/mf reset` | Reset instances (must be outside) |
| `/mf minimap` | Toggle minimap button visibility |
| `/mf clearlockouts` | Clear tracked hourly lockouts |
| `/mf debug` | Print live instance, money, and active run diagnostics |

**Minimap / Addon Compartment Button**
- **Left-Click**: Open/close main tracker window
- **Right-Click**: Toggle Live HUD
- **Drag** (minimap button): Reposition around the minimap

---

## Project Structure

```
MageFarm/
├── MageFarm.toc               # Addon manifest, metadata, and load order
├── Core/
│   ├── Init.lua               # Namespace, SavedVariables defaults, helpers, callback bus
│   ├── Pricing.lua            # Localized loot/money parsing & Auctionator/TSM valuation
│   ├── Lockouts.lua           # Rolling 5/hr instance lockout tracking & bag space helper
│   ├── Progress.lua           # Per-dungeon/global stats, mastery ranks, goals, achievements
│   ├── RunTracker.lua         # Event listeners, run lifecycle, death/repair/loot tracking
│   └── Minimap.lua            # Minimap button, compartment click handler, slash commands
├── Data/
│   └── Dungeons.lua           # 35 Classic & WoW Forever dungeons, art lookup, wing resolver
└── UI/
    ├── Theme.lua              # Color palette, backdrop/button/progress bar helpers, main frame
    ├── CelebrationToast.lua   # Completion, PB, achievement, and failed-run toast popup
    ├── DungeonPicker.lua      # Searchable dungeon catalog modal with category filters
    ├── RunGraphs.lua          # Pooled Time, Gold, and Wins/Fails graph renderer
    ├── DetailView.lua         # Per-dungeon KPIs, notable drops, tabbed Run History/graphs
    ├── HomeView.lua           # Dungeon gallery grid, session strip, global goal editor
    └── LiveHUD.lua            # Compact movable in-game farming overlay
```

## Saved Variables
- `MageFarmDB` (account-wide): selected dungeons, run history, hourly lockouts, dungeon goals, global goal, and settings.
- `MageFarmCharDB` (per-character): active run state, last entered instance metadata, and window/HUD positions.

---

## License
No license file is currently specified.
