"""Write the redistribution inventory from the material maps actually in the game."""
from pathlib import Path
import json,hashlib,re
base=Path('game/data');spec=json.loads((base/'inside.json').read_text());keys=set();report={}
for maps in spec['mat'].values():keys.update(k for k in maps if k)
for src in Path('art').glob('*/source.json'):
    for file in json.loads(src.read_text()):
        p=src.parent/file
        if p.suffix=='.jpg' and p.exists() and 'm'+hashlib.sha1(p.read_bytes()).hexdigest()[:12] in keys:
            report[src.parent.name]='https://polyhaven.com/a/'+src.parent.name
for key in ['mossy_forest','aerial_grass_rock','bark_brown_02','brick_wall_001','brick_wall_005','dark_brick_wall','forest_leaves_02','roof_slates_02','roof_slates_03','rough_wood','wood_peeling_paint_weathered','worn_plaster_wall','worn_mossy_plasterwall','rough_plaster_broken','worn_cracked_plaster','wood_cabinet_worn_long','weathered_peeling_timber','distressed_painted_planks','old_wooden_floor_02','decrepit_wallpaper','blue_plaster_weathered','rusty_painted_metal','dirty_carpet']:
    report[key]='https://polyhaven.com/a/'+key
header='''HOUSE 293    /    THE EIGHTH STEP

Original offline game based on the House 293 exterior study.
The exterior composition follows Blender Guru’s abandoned house tutorial.
https://www.youtube.com/watch?v=1aNnERnHRZg

Engine: Godot 4.7.2. See GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt.
Typefaces: Lato and Liberation Serif. See the included OFL notices.
Foley, score and ambient beds synthesized locally for the game and explorer.

Two rug textures adapted from public domain Open Access photographs,
The Metropolitan Museum of Art, New York (CC0).
Silk Animal Carpet, object 446642
https://www.metmuseum.org/art/collection/search/446642
Salor Main Carpet, object 452598
https://www.metmuseum.org/art/collection/search/452598

Models, surface scans and environment textures from Poly Haven (CC0).
https://polyhaven.com/license
'''
Path('delivery/EighthStep/CREDITS.txt').write_text(header+'\n'+'\n'.join(sorted(report.values()))+'\n');print(len(report),'asset pages')