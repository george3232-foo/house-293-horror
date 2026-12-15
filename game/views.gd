extends Node
const views={
    'street':[],
    'approach':[[.15,-.188,10.46],[-3.65,1.36,1.98]],
    'bicycle':[[2.31,.113,5.2],[-.38,-.85,3.56]],
    'veranda':[[-3.31,1.574,2.45],[-2.03,1.16,.04]],
    'garden':[[-3.81,.88,-8.21],[-4.26,1.13,-6.13]],
    'porch':[[-3.19,1.59,1.32],[-2.53,1.23,-.47]],
    'threshold':[[-2.704,1.52,.68],[-3.51,1.49,-2.64]],
    'entry':[[-2.64,1.56,-.56],[-4.68,1.15,-2.32]],
    'hall':[[-1.046,1.575,-1.884],[-4.36,1.258,-.734]],
    'reverse':[[-3.28,1.599,-1.67],[-2.61,1.276,.14]],
    'living':[[-6.894,1.562,-1.822],[-8.238,1.152,1.128]],
    'study':[[-7.368,1.556,-3.903],[-8.17,1.213,-5.482]],
    'kitchen':[[-.756,1.585,-4.061],[-2.377,1.187,-5.313]],
    'pantry':[[-5.021,1.553,-4.006],[-5.154,1.095,-5.56]],
    'stairs':[[-.574,1.567,-2.895],[-4.809,3.241,-2.98]],
    'landing':[[-6.497,4.432,-3.074],[-3.213,3.932,-2.606]],
    'bath':[[-5.876,4.419,-4.21],[-5.363,4.187,-4.96]],
    'east':[[-2.147,4.397,-4.171],[-.793,3.931,-3.651]],
    'attic':[[-8.05,4.363,-2.406],[-8.31,3.974,1.911]],
    'bedside':[[-8.213,4.43,.817],[-8.28,4.031,2.657]],
    'window':[[-8.123,4.297,2.388],[-7.881,2.791,6.753]],
    'street_beam':[],
    'hall_moon':[[-1.046,1.575,-1.884],[-4.36,1.258,-.734]],
    'kitchen_moon':[[-.756,1.585,-4.061],[-2.377,1.187,-5.313]],
    'attic_moon':[[-8.05,4.363,-2.406],[-8.31,3.974,1.911]],
    'collapse':[[-3.214,1.613,-1.666],[-4.342,2.569,-.906]],
    'fourth':[[-3.96,1.279,-1.65],[-5.107,.816,-.81]],
    'low':[[-3.34,.924,-1.54],[-4.168,.267,-1.113]],
    'trail':[[-8.216,4.244,-2.573],[-8.245,2.869,-1.159]],
    'gable':[[-8.536,4.342,-1.323],[-7.45,4.668,.286]],
    'treads':[[-5.426,4.118,-2.998],[-2.976,1.556,-2.861]],
    'glass':[[-8.328,1.529,.927],[-7.22,1.105,1.297]],
    'glass_moon':[[-8.328,1.529,.927],[-7.22,1.105,1.297]],
    'scullery':[[-1.304,1.249,-4.734],[-2.699,.739,-5.32]],
    'torch':[[-6.935,1.563,-1.996],[-8.213,1.018,1.112]]
}
# Room and hinge regression views. The same list runs against the exported game.
const clearances={
    'passage':[[-7.64,1.525,-4.371],[-5.85,1.398,-4.386]],
    'return':[[-5.387,1.583,-4.498],[-7.895,1.24,-4.527]],
    'study_wide':[[-7.086,1.592,-4.482],[-9.089,1.158,-4.674]],
    'chair':[[-8.412,1.543,-4.127],[-8.991,.637,-4.74]],
    'desk':[[-7.226,1.586,-4.219],[-8.414,.897,-5.1]],
    'shelves':[[-8.269,1.48,-4.8],[-9.262,1.101,-4.904]],
    'dresser':[[-7.72,1.568,-1.096],[-9.056,1.127,-1.264]],
    'mantel':[[-7.781,1.544,-1.474],[-8.114,1.387,-3.576]],
    'counter':[[-3.124,1.555,-4.594],[-2.91,1.425,-5.61]],
    'dining_side':[[-3.712,1.425,-1.689],[-5.433,.705,-.762]],
    'stair_turn':[[-6.315,4.475,-3.081],[-6.86,4.169,-1.319]],
    'landing_back':[[-3.912,4.334,-2.017],[-6.734,3.876,-2.655]],
    'landing_shelf':[[-6.324,4.197,-2.376],[-5.202,3.709,-1.512]],
    'vase':[[-4.502,3.79,-2.094],[-5.221,3.597,-1.544]],
    'dormer':[[-5.802,4.308,-2.035],[-2.818,4.155,-1.154]],
    'dormer_head':[[-3.061,4.348,-1.773],[-2.533,4.652,-.385]],
    'stair_roof':[[-4.85,3.959,-2.937],[-6.893,4.635,-2.923]],
    'bath_open':[[-6.163,4.363,-3.011],[-6.45,4.531,-4.679]],
    'bath_back':[[-5.141,4.317,-4.287],[-6.714,4.287,-4.292]],
    'storage':[[-4.702,4.351,-4.271],[-2.887,3.574,-4.653]],
    'east_entry':[[-3.562,4.361,-4.078],[-2.124,4.328,-4.204]],
    'east_half':[[-3.562,4.361,-4.078],[-2.124,4.328,-4.204]],
    'east_open':[[-1.668,4.329,-3.404],[-1.672,4.354,-4.636]],
    'east_return':[[-1.289,4.37,-3.577],[-2.497,4.446,-4.216]],
    'east_floor':[[-1.735,4.32,-3.452],[-1.209,3.103,-4.744]],
    'west_open':[[-6.26,4.391,-2.989],[-7.841,4.193,-3.165]],
    'west_back':[[-8.331,4.344,-2.292],[-6.871,4.42,-2.984]],
    'west_corner':[[-7.659,4.237,-2.601],[-8.785,3.61,-4.696]],
    'west_ridge':[[-8.054,4.318,.272],[-8.015,4.913,-3.414]],
    'west_bed':[[-8.206,4.273,1.011],[-8.992,3.766,.026]],
    'west_sill':[[-8.168,4.439,1.409],[-8.096,3.379,2.199]]
}
func studies(host,out):
    var preview=host.inspection
    for key in ['tin','music','portraitA','cassette']:
        var tex=preview.present(host.house.nodes[key],key)
        for i in 3:
            preview.angle=[-.48,.08,.61][i];preview.tilt=.36 if key!='cassette' else .93
            preview.update_view()
            for frame in 3:await RenderingServer.frame_post_draw
            tex.get_image().save_png(out+'/'+key+str(i)+'.png')
        preview.clear()
func run(host,out):
    var h=host.house
    var cam=host.cam
    var stats={}
    DirAccess.make_dir_recursive_absolute(out)
    var fit=OS.get_cmdline_user_args().has('--clearances')
    var cameras=clearances if fit else views
    for key in cameras:
        if fit:
            for name in h.phase:
                h.phase[name]=1. if name in ['pantry','study','bedroom','bath','nursery','drawer'] else 0.
            if key=='east_entry':h.phase.bedroom=0.
            if key=='east_half':h.phase.bedroom=.5
            if key in ['chair','shelves','study_wide']:h.phase.drawer=0.
            if key in ['chair','study_wide','shelves','desk']:h.phase.study=0.
            if key in ['landing_back','landing_shelf','vase','dormer','stair_turn','stair_roof']:h.phase.nursery=0.
        h.phase.front=0. if key in ['street','street_beam','porch','approach','veranda','garden','bicycle'] else 1.
        h.torch=key not in ['street','window','hall_moon','attic_moon','kitchen_moon','approach','glass_moon']
        h.sync()
        var v=cameras[key]
        if not v.size():
            cam.transform=Transform3D(host.player.SPAWN_BASIS,host.player.CAPTURE);cam.fov=host.player.LENS
        if v.size():
            cam.position=h.v3(v[0]);cam.look_at(h.v3(v[1]));cam.fov=61.
        h.view(true)
        host.grounds.update_view(cam.position,cam.fov,true)
        for i in 5:await RenderingServer.frame_post_draw
        var prev=Time.get_ticks_usec()
        var samples=[]
        for i in (24 if host.bench else 3):
            await RenderingServer.frame_post_draw
            var now=Time.get_ticks_usec()
            samples.append((now-prev)*.001);prev=now
        samples.sort()
        var img=get_viewport().get_texture().get_image()
        img.save_jpg(out+'/'+key+'.jpg',.964)
        if key=='street':img.save_png(out+'/street.png')
        stats[key]=[samples[samples.size()/2],samples[int(samples.size()*.9)],Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.]
        print('VIEW ',key,' ',stats[key])
    var file=FileAccess.open(out+'/stats.json',FileAccess.WRITE)
    file.store_string(JSON.stringify(stats,'  '));file.close()
    if fit:await studies(host,out)
    host.shutdown()
