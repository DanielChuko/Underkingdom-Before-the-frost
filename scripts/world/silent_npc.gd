extends "res://scripts/world/npc.gd"
## A townsperson who gets on with their work (the smith, the fletcher, the
## quartermaster): no dialogue in the script, so no talk prompt and pressing
## E does nothing. With a dialogue_id (the Foreman) it behaves like any NPC.


func get_prompt() -> String:
	if dialogue_id == "" and bark_key == "":
		return ""
	return super.get_prompt()


func interact(player) -> void:
	if dialogue_id == "" and bark_key == "":
		return
	super.interact(player)
