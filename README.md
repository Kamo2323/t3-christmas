# T3 Code Christmas Edition

A holiday overhaul for T3 Code Desktop that keeps the pitch-black stock dark palette intact. Pick either the full interactive custom frontend (snowfall, clickable header fairy lights, frosted composer with Shake snow and Hide snow controls, subtle page touches, and 11 hidden secrets) or the lightweight pure-CSS theme.

![T3 Code Christmas Edition dark chat view](docs/hero.png)

## For AI agents

Paste one of these two prompts straight into any coding agent in T3 Code (Claude, Codex, Gemini) on Windows or macOS. Full machine-readable instructions live in [`AGENTS.md`](AGENTS.md).

**Live interactive frontend (prebuilt release, no local build required):**

```text
Install the T3 Christmas live frontend from github.com/Kamo2323/t3-christmas
```

**Standalone pure-CSS theme (activates immediately):**

```text
Install the T3 Christmas theme from github.com/Kamo2323/t3-christmas
```

**Use one at a time.** The live frontend is built to sit on the stock T3 Code dark theme (`t3-code`). The CSS theme (`T3 Christmas Dark`) is built to run on the normal bundled frontend.

## What you get

![Interactive Christmas secrets, model picker easter egg, and page badges](docs/secrets.png)

### Live custom frontend (`v1.1.0`)

- **Interactive snowfall canvas:** gentle cursor-reactive snow crystals over the stock dark canvas, with Gentle, Blizzard, and Off controls.
- **Clickable fairy lights:** 13 draped glass bulbs across the chat header with three palettes (Classic, Warm candlelight, Aurora) and a wave-chase animation.
- **Antigravity-style frosted composer:** soft snowdrift and corner icicles along the top rim of the prompt box with hover **Shake snow** and **Hide snow** controls.
- **Sidebar winter sky and Workshop menu:** aurora and evergreen silhouettes inside the sidebar header, a clickable Santa hat on the T3 logo, and a footer popover to toggle every effect or chimes (muted by default).
- **Subtle touches across five more views:** frosted top hairlines plus interactive secrets in the Model Picker (`Santa-4.5 Express`), Usage (`Workshop meters`), Issues (`Naughty & Nice list`), Pull requests (`Ready to unwrap`), and Settings (Appearance snowflake indicator, footer version pill, and crackling Yule Hearth).
- **Built on T3 Code Nightly `0.1.16` (build `5992`):** served locally from static files on disk via T3 Code's built-in custom frontend loader so no dev server needs to stay running.

### Standalone CSS theme (`t3-christmas-dark.json`)

- Pure CSS with inline base64 SVG textures and zero external network requests.
- Adds drifting two-layer snow, twinkling header lights, a sidebar pine ridge, a frosted composer rim, and a ruby-gold send button to stock T3 Code without switching frontends.

<details>
<summary>11 hidden holiday secrets (spoiler hints)</summary>

1. **Jingle Bulbs:** click five fairy lights along the chat header in a row.
2. **Frosty Desk Buddy:** hover the composer snowdrift and click **Shake snow** three times.
3. **Midnight Sleigh:** tap the Santa hat on the T3 logo three times.
4. **North Pole Dispatch:** send a prompt containing `let it snow`, `ho ho ho`, or `grinch`.
5. **Wishing Star:** click the Christmas countdown badge on a new thread.
6. **North Pole Overdrive:** enter the Konami code outside any text input.
7. **Cozy Hearth:** click **Stoke fire** inside **Settings > Appearance**.
8. **Santa's Model:** search `santa`, `rudolph`, `reindeer`, `elf`, `north pole`, or `christmas` in the Model Picker.
9. **Workshop Meters:** click the **Workshop meters** pill on the Usage page.
10. **Checked Twice:** click the **Naughty & Nice list** badge on the Issues page.
11. **Ready to Unwrap:** click the **Ready to unwrap** badge on the Pull requests page.

</details>

## Manual install

Prefer the web installer page with copy buttons? Open [kamo2323.github.io/t3-christmas](https://kamo2323.github.io/t3-christmas/).

### Option 1: Live custom frontend

Downloads the prebuilt zip from [Releases](https://github.com/Kamo2323/t3-christmas/releases/latest) to `~/.t3-christmas/dist` and copies the path to your clipboard. Background auto-updates stay **off** by default.

**macOS / Linux:**

```bash
curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash
```

**Windows (PowerShell):**

```powershell
irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1 | iex
```

Then in T3 Code Desktop:
1. Open **View > Use Custom Frontend...** (tap `Alt` on Windows or Linux if the menu bar is hidden).
2. Paste the path from your clipboard (`~/.t3-christmas/dist`) and click **Trust and Use**.

### Option 2: Standalone CSS theme

1. Copy [`t3-christmas-dark.json`](t3-christmas-dark.json) (or download it from [kamo2323.github.io/t3-christmas](https://kamo2323.github.io/t3-christmas/)).
2. Open **Settings > Appearance > + Add theme** in T3 Code, paste the JSON, and pick **T3 Christmas Dark**.

## Updates (opt-in, off by default)

Background auto-updates are **off by default**. The installer never creates a background job unless you explicitly choose to opt in.

- **Default (manual updates):** on startup, the live frontend makes one read-only fetch to `manifest.json` in this repo. When a newer release exists, the Workshop popover and **Settings > Appearance** show a small notice with a one-click copy button for the manual update command. Re-running the installer swaps assets first and replaces `index.html` last so T3 Code hot-reloads cleanly.
- **Optional background auto-updates:** when you run the installer interactively in a terminal, it asks once whether you want background auto-updates (default: **No**). You can also opt in explicitly with `--auto-update` (macOS/Linux) or `-AutoUpdate` (Windows). Opting in registers a local 6-hour scheduled check (macOS LaunchAgent, Linux user crontab, or Windows Scheduled Task) that checks `manifest.json` and replaces `~/.t3-christmas/dist` only when a newer version ships.

## Switch back and uninstall

### Switch back

- **From live frontend:** open **View > Restore Bundled Frontend** in T3 Code.
- **From CSS theme:** pick **T3 Code** (or any other theme) in **Settings > Appearance** (`Cmd+Option+A` on macOS, `Ctrl+Alt+A` on Windows/Linux).

### Uninstall completely

First switch back using the steps above, then remove local files (and any opt-in scheduled update task if you enabled it):

**macOS / Linux:**

```bash
curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --uninstall
```

**Windows (PowerShell):**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -Uninstall
```

To remove only the CSS theme, delete `~/.t3/userdata/themes/t3-christmas-dark.json`.

## License

MIT. See [LICENSE](LICENSE).
