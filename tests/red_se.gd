extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var a=preload("res://ui/rifleman.gd").new()
	root.add_child(a)
	a.setup({"side":1,"hp":100},Vector2(100,100))
	assert(a.heading=="SW" and a.flip_h)
	var data=preload("res://art/living/red_se/animations.json").data
	for s in [1,-1]:
		a.face(Vector2(s,1))
		for clip in ["Idle","Walk","Aim","Shoot"]:
			a.enter(clip)
			a.select_clip()
			var name=clip+"_SE"
			assert(a.animation==name and a.flip_h==(s<0))
			var cfg=data.animations[name]
			assert(a.sprite_frames.get_frame_count(name)==cfg.count)
			assert(a.sprite_frames.get_animation_speed(name)==cfg.fps)
			assert(a.sprite_frames.get_animation_loop(name)==cfg.loop)
			for i in int(cfg.count):
				a.frame=i
				a.render(1.0,0.0)
				assert(a.sprite_frames.get_frame_texture(name,i).resource_path.ends_with(cfg.frames[i].file))
				assert(a.offset==Vector2.ZERO and a.scale.is_equal_approx(Vector2.ONE*0.644))
				assert(a.position==Vector2(100,100))
			assert(a.muzzle().is_equal_approx(Vector2(100,100)+Vector2(28*s,10)*0.644))
	print("PASS Red SE SW / all 20 textures, anchor, scale, fps, loop, muzzle")
	quit()
