import bpy, math, os, json, struct
from pathlib import Path
from mathutils import Vector
ROOT=Path(os.environ['WAGORA_WORLD_ROOT'])
D=json.loads((ROOT/'Registre-WAGORA-Lot02.json').read_text())
scene=bpy.context.scene
for i,ch in enumerate(D['chapters']):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    folder=ROOT/'assets'/f'CH{i+1:02d}-{ch["slug"]}'
    def load(stem,offset=0):
        path=folder/f'WAGORA-CH{i+1:02d}-{stem}.glb'
        binary=path.read_bytes()
        j=json.loads(binary[20:20+struct.unpack_from('<I',binary,12)[0]])
        palette={a['name']:a['pbrMetallicRoughness']['baseColorFactor'] for a in j['materials']}
        before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(path))
        objs=[o for o in bpy.data.objects if o not in before]
        for o in objs:
            if o.parent not in objs:o.location.y-=offset
            if o.animation_data:o.animation_data_clear()
            if o.type=='MESH':
                for mat in o.data.materials:
                    if mat and mat.use_nodes:
                        bs=next((x for x in mat.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None)
                        if mat.name.split('.')[0] in palette:mat.diffuse_color=palette[mat.name.split('.')[0]]

        return objs
    load('Panorama-anime');load('Gare-anime')
    rails=load('Rail-Droit')
    # Blender inverse glTF axis conversion maps Godot +Z to Blender -Y.
    for j in range(1,6):
        for o in rails:
            if o.type!='MESH':continue
            cp=o.copy();cp.data=o.data;bpy.context.collection.objects.link(cp);cp.location.y-=8*j
    bpy.ops.object.camera_add(location=(-7.4,11.0,6.0));cam=bpy.context.object
    cam.rotation_euler=(Vector((0,-14,2.5))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=25
    scene.camera=cam;scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=1100;scene.render.resolution_y=650;scene.render.resolution_percentage=100
    sh=scene.display.shading;sh.light='STUDIO';sh.studiolight_rotate_z=0.5;sh.color_type='MATERIAL';sh.show_shadows=True;sh.show_cavity=True;sh.cavity_type='BOTH';sh.curvature_ridge_factor=.32;sh.curvature_valley_factor=.6;sh.background_type='WORLD';sh.show_specular_highlight=True
    hx=ch['sky_color'].lstrip('#');scene.world.color=tuple((int(hx[n:n+2],16)/255)**2.2 for n in (0,2,4))
    scene.view_settings.view_transform='Standard'
    scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=88;scene.render.filepath=str(ROOT/'previews_final'/f'CH{i+1:02d}.jpg')
    bpy.ops.render.render(write_still=True)
