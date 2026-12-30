extends RefCounted
# WebP bruts pour que les textures de détail puissent être chargées à la
# demande, une seule fois pour les dix chapitres. Voir tools/prepare_materials.gd.
static var _cache={}
static func read_texture(id:String)->Texture2D:
 if _cache.has(id):return _cache[id]
 var raw=FileAccess.get_file_as_bytes("res://assets/textures/"+id+".wtx")
 var img=Image.new()
 if img.load_webp_from_buffer(raw)!=OK:return null
 if id=="terrain":img.convert(Image.FORMAT_L8)
 img.generate_mipmaps()
 var texture=ImageTexture.create_from_image(img)
 _cache[id]=texture
 return texture
static func terrain()->Texture2D:return read_texture("terrain")
static func finish(mat:StandardMaterial3D,id:String)->StandardMaterial3D:
 mat.albedo_texture=read_texture(id)
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 return mat

# Préserver les teintes et les normales d'origine. Les matériaux importés
# sont partagés avec les cinématiques, donc travailler par instance.
static func dress(root:Node3D)->void:
 var local_materials={}
 for mi in root.find_children("*","MeshInstance3D",true,false):
  if not mi.mesh:continue
  for i in mi.mesh.get_surface_count():
   var mat=mi.get_active_material(i)
   if not mat is StandardMaterial3D or mat.albedo_texture or mat.emission_enabled:continue
   if not (mi.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV):continue
   var name=mat.resource_name.to_lower()
   var id=""
   if name.contains("scarf") or name.contains("canvas") or name.contains("leather"):id="tissu"
   elif name.contains("jade plate") or name.contains("enamel") or mat.metallic>.56:id="patine"
   if id.is_empty():continue
   if not local_materials.has(mat):
    var detailed:StandardMaterial3D=mat.duplicate()
    detailed.albedo_color=mat.albedo_color.lightened(.034)
    local_materials[mat]=finish(detailed,id)
   mi.set_surface_override_material(i,local_materials[mat])
