extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var Campaign = load("res://features/battle/campaign.gd")
	var test_file := "res://artifacts/logs/campaign-test-%d.cfg" % OS.get_process_id()
	var p = Campaign.new(test_file)
	assert(p.owned==[6,7,8,9] and p.saved_party==[6,7])
	assert(p.draw().is_empty() and p.points==0)
	assert(p.finish(1,0)=="" and p.cleared==0)
	p.finish(0,1)
	p.finish(0,2)
	assert(p.cleared==0 and p.points==0)
	for level in 5:
		assert(p.unlocked(level) and not p.unlocked(level+1))
		var before: int = p.points
		p.finish(level,0)
		p = Campaign.new(test_file)
		assert(p.points==before+Campaign.PRIZES[level] and p.cleared==level+1)
	p.finish(0,0)
	assert(p.cleared==5 and p.points==1200 and p.unlocked(5))
	p.finish(5,0)
	p.finish(5,0)
	p = Campaign.new(test_file)
	assert(p.best==2 and p.streak==2)
	p.finish(5,1)
	assert(p.streak==0 and p.best==2)
	var old_save := ConfigFile.new()
	old_save.set_value("player","cleared",7)
	old_save.set_value("player","points",400)
	assert(old_save.save(test_file)==OK)
	var migrated = Campaign.new(test_file)
	assert(migrated.cleared==3 and migrated.legacy==7 and migrated.points==400)
	migrated.finish(2,0)
	assert(Campaign.new(test_file).points==400)
	p.save()
	var distribution := {"王牌":0,"精英":0,"小怪":0}
	for roll in 100:
		distribution[Campaign.tier_for(roll,p.remaining())] += 1
	assert(distribution=={"王牌":5,"精英":15,"小怪":80})
	p.rng.seed = 124
	for i in 10:
		var before: int = p.points
		var old: Array = p.owned.duplicate()
		var drop: Dictionary = p.draw()
		assert(not drop.is_empty() and p.points==before-100 and drop.id not in old)
		assert(drop.id in Campaign.new(test_file).owned)
	var sandbox = Campaign.new("")
	sandbox.points = 5000
	sandbox.load_failed = true
	assert(sandbox.draw().is_empty() and sandbox.owned.size()==4 and sandbox.points==5000)
	sandbox.load_failed = false
	for i in 16:
		var old: Array = sandbox.owned.duplicate()
		var result: Dictionary = sandbox.draw()
		assert(result.id not in old and sandbox.owned.size()==5+i)
	assert(sandbox.draw().is_empty() and sandbox.points==3400)
	var pools: Dictionary = p.remaining()
	pools["小怪"] = []
	pools["精英"] = [3]
	pools["王牌"] = [0]
	assert(Campaign.total_weight(pools)==20)
	assert(Campaign.tier_for(4,pools)=="王牌" and Campaign.tier_for(5,pools)=="精英")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_file))
	print("PASS campaign persistence, five stages, migration, streak, rewards, rarity, unique draws and full collection")
	quit()
