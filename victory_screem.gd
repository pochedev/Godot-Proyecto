extends Control

func set_ganador(puntaje1, puntaje2):

	if puntaje1 > puntaje2:
		$VBoxContainer/Ganador.text = "Jugador 1"
	elif puntaje2 > puntaje1:
		$VBoxContainer/Ganador.text = "Jugador 2"
	else:
		$VBoxContainer/Ganador.text = "Empate"
	

func _on_volver_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
