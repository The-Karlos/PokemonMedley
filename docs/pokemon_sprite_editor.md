# Pokémon sprite editor

On Windows, double-click `tools\pokemon_sprite_editor.bat`, or run from the
repository root:

```powershell
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File .\tools\pokemon_sprite_editor.ps1
```

Choose a Pokémon's `gfx\pokemon\<name>\front.png`, or open it directly:

```powershell
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File .\tools\pokemon_sprite_editor.ps1 -Pokemon .\gfx\pokemon\bulbasaur
```

The frame selector chooses a square frame from the vertically stacked front
sprite sheet. Select a color and drag to paint; **Duplicate frame** appends a
copy. **Undo sprite edit** undoes a paint stroke or duplication. The color
swatches come from the front and back sprites plus white and black. The editor
does not edit the back sprite, shiny palette, or the palette colors themselves.

Select **Entrance** or **Idle**, edit the script, and press **Play**. The preview
uses the normal Game Boy animation speed (about 59.7 frames per second), including repeat
commands; some game situations also play a slower variant or add cries and
pauses outside the script. It does not simulate those surrounding effects.

The script uses the same commands as the game:

```asm
	setrepeat 2
	frame 1, 10
	frame 0, 5
	dorepeat 1
	endanim
```

Use decimal numbers. Frame 0 is the base image; other numbers refer to subsequent images in the
sheet. Durations are in game frames; zero means 256. `setrepeat` sets the
repeat count and `dorepeat` jumps to a **zero-based command index**, counting
commands but not blank lines or comments. When inserting or removing commands,
adjust any affected jump indices. `endanim` returns the picture to frame 0.

**Save** writes the modified `front.png`, `anim.asm`, and/or `anim_idle.asm`
in the selected Pokémon directory. It checks both scripts, shared palette
colors, tile limits, and external changes before replacing source files.
Fully transparent pixels in an edited front image become opaque white. Some
existing sprites may have mismatched front/back palettes or nonterminating
scripts; the editor reports these instead of saving an invalid result. Unown
forms share a palette, so all their front and back images are checked together.

Run `make` using the project's normal build environment to generate the
dimensions, 2bpp graphics, frame/bitmask data, and ROM. The editor does not
modify generated files or rebuild the ROM automatically. It does not delete
or reorder frames; removing or inserting script commands can change jump
indices as described above.

To run the editor tests, build the existing tools and have RGBDS on `PATH`, then:

```powershell
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File .\tools\tests\pokemon_sprite_editor_tests.ps1
```
