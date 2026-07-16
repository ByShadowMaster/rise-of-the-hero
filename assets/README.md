# Third-party assets naming

Convention used in this project (common in shipped games):

```
assets/{vendor}_{pack-slug}/
```

- **vendor** — source (`kenney`, `kaykit`, …)
- **pack-slug** — lowercase kebab-case pack name
- **No version in the folder name** — avoids breaking every `res://` path on pack updates
- **Version / license** — recorded below and in each pack’s `License.txt` / `Overview.html`

| Folder | Pack | Version |
|---|---|---|
| `kenney_fantasy-town-kit` | Fantasy Town Kit | 2.0 |
| `kenney_mini-forest` | Mini Forest | 1.0 |
| `kenney_modular-dungeon-kit` | Modular Dungeon Kit | 1.0 |
| `kenney_modular-cave-kit` | Modular Cave Kit | 1.0 |
| `kenney_graveyard-kit` | Graveyard Kit | 5.0 |
| `kenney_cube-pets` | Cube Pets | 1.0 |
| `kenney_nature-kit` | Nature Kit | 1.0 |
| `kenney_castle-kit` | Castle Kit | 1.0 |
| `kenney_blocky-characters` | Blocky Characters | 2.0 |
| `kenney_mini-dungeon` | Mini Dungeon | 1.0 |
| `kenney_platformer-kit` | Platformer Kit | (current Kenney release) |
| `kaykit_adventurers` | Character Pack: Adventurers | 1.0 |

Preferred model path inside each Kenney kit: `Models/GLB format/*.glb`  
(Nature Kit ships GLBs under `Models/GLTF format/`.)
