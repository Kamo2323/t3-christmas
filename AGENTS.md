# Agent installation guide for T3 Code Christmas Edition

Follow these exact steps when a user asks you to install, switch, update, or uninstall T3 Code Christmas Edition from `github.com/Kamo2323/t3-christmas`.

Never clone and build T3 Code from source. Always use the prebuilt GitHub Release asset (`t3-christmas-frontend-dist.zip`) or the standalone theme JSON (`t3-christmas-dark.json`).

Use **one mode at a time**:
- The **live frontend** runs on top of the stock T3 Code dark theme (`t3-code`).
- The **CSS theme** (`T3 Christmas Dark`) runs on the normal bundled T3 Code frontend.

---

## Prompt 1: Install the T3 Christmas live frontend

Matches requests like:
`Install the T3 Christmas live frontend from github.com/Kamo2323/t3-christmas`

### Step 1: Download and extract the prebuilt frontend (auto-update OFF by default)

Run the non-interactive installer for the current OS. Do **not** pass `-AutoUpdate` or `--auto-update` unless the user explicitly asks for background auto-updates.

**Windows (PowerShell):**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -NoAutoUpdate
```

**macOS or Linux (bash):**

```bash
curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --no-auto-update
```

This downloads `t3-christmas-frontend-dist.zip` from the latest GitHub Release, installs the static build atomically to `~/.t3-christmas/dist` (Windows: `%USERPROFILE%\.t3-christmas\dist`), leaves background auto-updates off, and copies the path to the user's clipboard.

### Step 2: Verify the installed files

Confirm that both `~/.t3-christmas/dist/index.html` and `~/.t3-christmas/dist/assets` exist and are non-empty.

### Step 3: Set the stock dark T3 Code theme

The live frontend is designed for the stock pitch-black T3 Code dark theme. If T3 Code's theme MCP tools are available in your session:

1. Call `t3_theme_read`.
2. Call `t3_theme_set` with `{ "themeId": "t3-code", "appearance": "dark" }`.

If those MCP tools are not available, leave the theme step for the user and remind them to choose **T3 Code (Dark)** in **Settings > Appearance**.

### Step 4: Hand the user the one-click activation step

T3 Code Desktop requires the user to confirm custom frontends in its **Trust and Use** dialog. Do **not** edit `desktop-settings.json` directly to bypass that confirmation.

Reply with:
1. The exact installed path (already copied to their clipboard), for example `C:\Users\<user>\.t3-christmas\dist` on Windows or `/Users/<user>/.t3-christmas/dist` on macOS.
2. Activation steps: in T3 Code Desktop, open **View > Use Custom Frontend...** (tap `Alt` on Windows or Linux if the menu bar is hidden), paste the path, and click **Trust and Use**.
3. Switch-back and uninstall steps: open **View > Restore Bundled Frontend** to return to stock T3 Code at any time, or run the installer with `-Uninstall` / `--uninstall` to delete `~/.t3-christmas`.
4. Note that background auto-updates are off by default, and the Workshop popover and Settings show a notice whenever a newer release is available.

---

## Prompt 2: Install the T3 Christmas theme

Matches requests like:
`Install the T3 Christmas theme from github.com/Kamo2323/t3-christmas`

### Step 1: Locate the T3 Code themes directory

If T3 Code's `t3_theme_read` MCP tool is available, call `t3_theme_read` first and use its returned `themesDir`. Otherwise use `~/.t3/userdata/themes` (`%USERPROFILE%\.t3\userdata\themes` on Windows).

### Step 2: Download `t3-christmas-dark.json` atomically (temp file + rename)

**Windows (PowerShell):**

```powershell
$dir = Join-Path $HOME ".t3\userdata\themes"
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$tmp = Join-Path $dir ".t3-christmas-dark.json.tmp"
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/t3-christmas-dark.json" -OutFile $tmp -UseBasicParsing
Move-Item -LiteralPath $tmp -Destination (Join-Path $dir "t3-christmas-dark.json") -Force
```

(If `t3_theme_read` returned a different `themesDir`, use that path for `$dir`.)

**macOS or Linux (bash):**

```bash
DIR="$HOME/.t3/userdata/themes"
mkdir -p "$DIR"
curl -fsSL "https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/t3-christmas-dark.json" -o "$DIR/.t3-christmas-dark.json.tmp"
mv -f "$DIR/.t3-christmas-dark.json.tmp" "$DIR/t3-christmas-dark.json"
```

Verify the saved file exists and parses as valid JSON with `"id": "t3-christmas-dark"`.

### Step 3: Activate the theme immediately

- **If `t3_theme_set` MCP tool is available:** call `t3_theme_set` with `{ "themeId": "t3-christmas-dark", "appearance": "dark" }`. This activates **T3 Christmas Dark** live in T3 Code with zero manual clicks.
- **Otherwise:** if `t3` CLI is on PATH, run `t3 theme set t3-christmas-dark`; if not, tell the user to open **Settings > Appearance** and select **T3 Christmas Dark**.

### Step 4: Confirm and give switch-back / uninstall steps

Reply with:
1. Confirmation that **T3 Christmas Dark** is installed at `<themesDir>/t3-christmas-dark.json` and active.
2. Reminder to use one mode at a time: if they previously enabled the live custom frontend, click **View > Restore Bundled Frontend** so the CSS theme runs on the normal bundled frontend.
3. Switch-back and uninstall steps: pick **T3 Code** (or any other theme) in **Settings > Appearance** (or run `t3_theme_set` with `{ "themeId": "t3-code", "appearance": "dark" }`), and delete `<themesDir>/t3-christmas-dark.json` to remove it completely.

---

## Updating and uninstalling

- **Manual update (live frontend):** re-run the Step 1 command above. New assets are copied first and `index.html` is swapped last so T3 Code reloads cleanly.
- **Opt-in auto-update (only if the user asks):** pass `-AutoUpdate` (Windows) or `--auto-update` (macOS/Linux).
- **Uninstall live frontend:** in T3 Code click **View > Restore Bundled Frontend**, then run:
  - Windows: `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -Uninstall`
  - macOS/Linux: `curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --uninstall`
- **Uninstall CSS theme:** switch back to `t3-code` in **Settings > Appearance** and delete `~/.t3/userdata/themes/t3-christmas-dark.json`.
