# UI art

Picture pieces for the screens: ForgeGUI's GUI sheets, or any PNG. It's optional. While
`Config.uiArt` is `false` (the default), or a piece has no image id yet, every screen is drawn
by Kit exactly as before.

- `manifest.json`: the list of pieces. `uiart.py` writes it.
- `src/shared/Hunter/UiArt.luau`: the same list for the game. It's generated, so don't edit it
  by hand.
- `<screen>/<name>.png`: the pieces, one folder per screen or set (`prompt/`, `tip/`, `hud/`...).
- `uiart.py`: the tool. Run `python3 tools/ui/art/uiart.py -h`; its header explains every field.

The game already has three slots for art:

| Slot | Where it shows |
|---|---|
| `panel_prompt` | the small question card's frame (`client/UI/Prompt.luau`) |
| `button_primary` | that card's main button face |
| `panel_tip` | a tooltip's frame (`client/UI/Tip.luau`); uses `panel_prompt` until it has its own |

In code, `Art.dress(frameOrButton, "name")` and `Art.image("name", props)` in `client/UI/Art.luau`
place a piece. Words never go in the art: labels stay TextLabels.

## Steps

1. **Make the art.** Leave out all text. Use a transparent background (or one plain colour).
   Keep each piece to 1024 px a side at most. For ForgeGUI, read the cautions in `docs/HANDOFF.md`
   section 3 first.
2. **Cut the sheet into pieces.** List one name per piece, in reading order:
   `python3 tools/ui/art/uiart.py split sheet.png --into prompt --names panel_prompt,button_primary`
   - `--dry-run` shows what it would cut.
   - `--gap 8` keeps a sparkle with its icon.
   - `--mode background` is for an opaque sheet.

   The tool trims each piece, writes the PNGs, the manifest and `UiArt.luau`, and prints each
   piece's nine-slice centre.
3. **Check the nine-slice.** `list` shows each piece's centre.
   - `slice NAME x0,y0,x1,y1` sets the centre by hand. A hand-set centre survives a re-cut.
   - `slice NAME none` keeps the piece's aspect ratio instead (icons).
   - `slice NAME auto` goes back to the worked-out centre.
   - Add `--scale S` to any of these to set how big the corners are on screen.
4. **Look at it without Studio.** `lune run tests/ui_art_check -- --dump board.json` writes a
   board, then `node tools/gui_render/shoot.js --dump board.json --png board.png --no-topbar`
   draws it. The board shows the prompt drawn by Kit next to the same prompt in the art. Any
   screenshot (`tools/ui/screens`) also draws published pieces from these PNGs.
5. **Publish.** Each piece becomes a Roblox Image, and its id goes into the manifest and
   `UiArt.luau`. Use any one of these:
   - **Studio and the bridge.** Run `python3 tools/studio_bridge/bridge.py serve`, click the
     plugin's **BRIDGE > Connect**, then run `python3 tools/studio_bridge/bridge.py import ui`.
     It writes the ids back for you.
   - **The plugin alone.** Click **MESH KIT > UI art (pick the PNGs)**. Copy `ServerStorage.UiArt`
     over `src/shared/Hunter/UiArt.luau`, then run `python3 tools/ui/art/uiart.py sync`.
   - **Open Cloud.** Run `python3 tools/ui/art/uiart.py upload --user <your user id>` (or
     `--group <id>`) with `ROBLOX_API_KEY` set; `bash tools/upload_all.sh` does it too. In a
     cloud session, save the key as a network secret for `apis.roblox.com` in the environment's
     settings. Never paste it in a chat.
   - **By hand.** Use Studio's Asset Manager > Bulk Import, then `uiart.py set NAME=ID`.
6. **Turn it on.** Set `uiArt = true` in `src/shared/Config.luau`. A piece shows as soon as it has
   an id.
7. **Check.** Run `python3 tools/ui/art/uiart.py check` and `lune run tests/ui_art_check`.

If you cut a piece again and its pixels have changed, its id goes back to 0, and you need to
publish it again.
