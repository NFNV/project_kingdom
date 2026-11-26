extends SceneTree
## Exercise the complete presentation adapter across its real battle poses.
var arena: Node2D
var checks := 0
var failures: Array[String] = []
var largest_shift := 0.0
var largest_label := ""
func _initialize() -> void: run.call_deferred()
func check(ok: bool, words: String) -> void:
 checks+=1
 if not ok:
  failures.append(words)
  push_error(words)
func ticks(n := 3) -> void:
 for i in n: await process_frame
func planted(figure: Node2D, label: String) -> void:
 var ratio: float = absf(figure.body.position.y)/figure.height
 if ratio>largest_shift:
  largest_shift = ratio
  largest_label = label
 # Re-read the current rendered pose rather than trusting its saved shadow points.
 var feet: Array = figure.pose_contacts()
 var lowest := -INF
 for foot in feet: lowest = maxf(lowest,(figure.body.transform*foot.point).y)
 check(not feet.is_empty() and absf(lowest)<.01,label+" has a visible sole on the ground plane")
 check(figure.ground_contacts.size() in [1,2] and figure.ground_contacts.all(func(f): return f.width>0 and is_finite(f.point.y)),label+" has valid contact shadows beneath its feet")
 check(figure.body.scale.is_equal_approx(Vector2.ONE),label+" keeps the existing character scale")
 check(absf(figure.body.position.y)<=figure.height*.05,label+" needs only a small foot registration correction")
func run() -> void:
 arena = load("res://experiments/turn_based_lab_v01/arena.tscn").instantiate()
 root.add_child(arena)
 arena.set_sound(false)
 await ticks()
 for kind in ["patrol","captain"]:
  arena.reset_battle(kind)
  await ticks()
  for figure in arena.figures.values():
   figure.set_process(false)
   var label: String = kind+" "+figure.member.id
   for time in [0.0,1.0,2.0]:
    figure.elapsed = time
    if figure.member.side=="party": figure.motion.idle_clock = [0.0,3.7,4.05][int(time)]
    figure._process(0)
    planted(figure,label+" idle "+str(time))
   for action in ["attack","defend","fire"]:
    figure.begin(action)
    var p: Dictionary = figure.choreography
    for time in [p.approach*.5,p.approach+p.windup*.5,p.impact,p.impact+p.recovery*.5,p.duration]:
     figure.action_time = time
     figure._process(0)
     planted(figure,label+" "+action+" "+str(time))
    figure.rest()
   figure.hurt()
   figure._process(.05)
   planted(figure,label+" hit reaction")
   figure.rest()
   figure._process(0)
 # Background changes must not introduce a different sprite registration or scale.
 for id in arena.Battlefield.IDS:
  arena.set_environment(id)
  await ticks()
  for figure in arena.figures.values():
   figure._process(0)
   planted(figure,id+" "+figure.member.id)
 arena.queue_free()
 await ticks()
 print("BATTLE GROUNDING ",checks-failures.size(),"/",checks," FAILURES ",failures)
 print("Largest foot correction: ",largest_shift," of sprite height · ",largest_label)
 quit(0 if failures.is_empty() else 1)
