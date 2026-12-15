"""Cache CC0 sources using the published checksums. Run from the project root."""
from pathlib import Path
import requests,hashlib,json,concurrent.futures,sys
base=Path('art')
models='can_rusted cardboard_box_01 dry_branches_medium_01 rubber_boots vintage_electric_kettle wooden_bowl_01 wooden_broom Rockingchair_01 alarm_clock_01 antique_ceramic_vase_01 book_encyclopedia_set_01 brass_candleholders brass_pot_02 carved_wooden_elephant ceiling_fan desk_lamp_arm_01 dining_chair_02 fancy_picture_frame_01 lightbulb_01 mantel_clock_01 old_bed_frame ornate_mirror_01 painted_wooden_chair_01 painted_wooden_nightstand painted_wooden_shelves painted_wooden_sofa painted_wooden_table portable_cassette_player pot_enamel_01 potted_plant_01 rubber_duck_toy sofa_02 standing_picture_frame_01 television_02 throw_pillows_01 vintage_cabinet_01 vintage_day_bed vintage_grandfather_clock_01 vintage_oil_lamp vintage_telephone_wall_clock vintage_wooden_drawer_01 wine_bottles_01 wooden_bookshelf_worn wooden_bucket_01 wooden_crate_01 wooden_stool_02 wooden_table_02'.split()
textures='old_wooden_floor_02 wood_table_worn wood_cabinet_worn_long worn_mossy_plasterwall worn_cracked_plaster rough_plaster_broken peeling_painted_wall weathered_peeling_timber dirty_carpet distressed_painted_planks rusty_painted_metal worn_plaster_wall dry_decay_leaves decrepit_wallpaper damaged_plaster herringbone_parquet oak_wood_planks dirty_tiles blue_plaster_weathered brown_leather patterned_plaster_wall grey_plaster_02 quatrefoil_jacquard_fabric red_oak_veneer blue_floor_tiles_01'.split()
def request(url):
    for i in range(3):
        try:
            r=requests.get(url,timeout=35,headers={'User-Agent':'EighthStep-local-art/1.0'});r.raise_for_status();return r.content
        except Exception:
            if i==2:raise

def one(k):
    dest=base/k; dest.mkdir(exist_ok=True)
    def download(p,data):
        f=dest/p; f.parent.mkdir(exist_ok=True)
        if f.exists() and hashlib.md5(f.read_bytes()).hexdigest()==data['md5']:return
        buf=request(data['url']);assert hashlib.md5(buf).hexdigest()==data['md5'],data['url'];f.write_bytes(buf)
    try:
        manifest=dest/'source.json'
        if not manifest.exists():
            data=json.loads(request('https://api.polyhaven.com/files/'+k))
            if k in textures:
                files={t+'.jpg':data[t]['1k']['jpg']for t in ['Diffuse','nor_gl','arm']if t in data}
            else:
                g=data['gltf']['1k']['gltf'].copy();files=g.pop('include');files['model.gltf']=g
            manifest.write_text(json.dumps(files,indent=2))
        files=json.loads(manifest.read_text())
        for n,d in files.items():download(n,d)
        print(k,sum(a['size']for a in files.values())//1024,flush=True)
    except Exception as e:print('FAIL',k,repr(e),flush=True)
if __name__=='__main__':
    with concurrent.futures.ThreadPoolExecutor(6) as pool:list(pool.map(one,sys.argv[1:] or textures+models))