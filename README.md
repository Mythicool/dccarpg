# Dungeon Crawler Carl — Floors One and Two

An unofficial fan-made action RPG built with Godot 4.7.2. The campaign covers chapters 15–41 of the first book and includes a separate combat arena.

## Windows release

In a local installation with builds, run `Play.cmd` for v11 or `Play.cmd v10` for Chapter 40. The new release resumes its own `build/first_floor_v11.json`. On the opening menu, **R** imports v10 first, then searches v9 through v4. **H** starts at the Chapter 40 all-clear with a representative kit. **K** starts just before the Chapter 40 escape.

Press **E** to continue into Chapter 41. Walk back or press **E** again to run the clear stretch. At the stairs follow the marker past the carts and around the rim. **F** punches, **C** calls for Magic Missile, **Space** rolls and **Q** drinks a potion. **I** shows the ledger. The checkpoint in the production trailer is the end of this release.

## Run from source

Install [Git LFS](https://git-lfs.com/) and the standard edition of [Godot](https://godotengine.org/). Clone the project with Git so the models, fonts and audio download with the source.

```sh
git lfs install
git clone https://github.com/Mythicool/dccarpg.git
cd dccarpg
git lfs pull
```

Import `project.godot` in Godot, wait for the assets to finish importing, then press **F5**. Press **Esc** on the opening menu to start at chapter 15. Move with **WASD** or left click, interact with **E**, and press **F1** for the full controls.

The public version uses initials in the HUD. The original portrait sheets are private and optional. Local saves and Windows builds stay in `build/`.

## Credits

The novels, characters and setting belong to Matt Dinniman. This fan project is unaffiliated with the author and publisher. See [CREDITS.md](CREDITS.md) for the adaptation notes, sources and asset licenses.
