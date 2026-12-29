extends SceneTree
func _initialize():
 call_deferred("go")
func go():
 var g=load("res://game/Main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 var good="https://github.com/Chasmet/Wagora-/releases/download/v0.3.1/WAGORA-0.3.1-arm64.apk"
 var payload={"tag_name":"v0.3.1","assets":[{"name":"WAGORA-0.3.1-arm64.apk","browser_download_url":good}]}
 g._update_result(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(payload).to_utf8_buffer())
 assert(g.latest_url==good and g.home_update.visible)
 payload.tag_name="v0.3.0"
 g._update_result(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(payload).to_utf8_buffer())
 assert(g.latest_url.is_empty() and not g.home_update.visible)
 payload.tag_name="v0.3.2";payload.assets[0].browser_download_url="https://example.com/not-wagora.apk"
 g._update_result(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(payload).to_utf8_buffer())
 assert(g.latest_url.is_empty())
 print("MAJ nouveau dépôt : nouvelle version, version égale et URL étrangère vérifiées")
 quit()
