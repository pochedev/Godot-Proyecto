extends Control

@onready var jugador_label = $HUD/JugadorLabel
@onready var tiempo_label = $HUD/TiempoLabel
@onready var puntaje_label = $HUD/PuntajeLabel
@onready var palabras_label = $HUD/PalabrasLabel

var jugador_actual := 1
var puntaje := {1: 0, 2: 0}

var tiempo_por_turno := 30
var tiempo_restante := tiempo_por_turno

var direccion := Vector2.ZERO
var inicio := Vector2.ZERO

const FILAS = 10
const COLUMNAS = 10
var tablero = []

var letras_seleccionadas := []
var botones_seleccionados := []
var palabras_base = [
	"GODOT",
	"ANDROID",
	"JUEGO",
	"CODIGO",
	"RED",
	"TURNO",
	"TIMER"
]


var palabras_pendientes = []
var palabras_encontradas = []

var botones_bloqueados := []

@onready var confirmar_btn = $ConfirmarBtn
@onready var grid = $Grid
@onready var turn_timer: Timer = $TurnTimer
@onready var correct = $AudioStreamPlayer

func _ready():
	randomize()
	palabras_pendientes = palabras_base.duplicate()
	generar_tablero()
	conectar_botones()
	confirmar_btn.pressed.connect(_on_confirmar_pressed)
	turn_timer.timeout.connect(_on_turn_timer_timeout)
	iniciar_turno()
	print(palabras_label)

func generar_tablero():
	inicializar_tablero()

	for palabra in palabras_base:
		colocar_palabra(palabra)

	var letras = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var index = 0

	for fila in range(FILAS):
		for col in range(COLUMNAS):
			if tablero[fila][col] == "":
				tablero[fila][col] = letras[randi() % letras.length()]

			var boton = grid.get_child(index)
			boton.text = tablero[fila][col]
			index += 1
			

func conectar_botones():
	for i in range(grid.get_child_count()):
		var boton = grid.get_child(i)
		if boton is Button:
			@warning_ignore("integer_division")
			var fila = i / COLUMNAS
			var col = i % COLUMNAS
			boton.pressed.connect(_on_boton_presionado.bind(boton, fila, col))

			
func _on_boton_presionado(boton: Button, fila: int, col: int):
	if boton.disabled:
		return
	var pos = Vector2(col, fila)

	# Desmarcar si ya estaba seleccionado
	if botones_seleccionados.has(boton):
		desmarcar_hasta(boton)
		return

	# Primer clic
	if botones_seleccionados.is_empty():
		inicio = pos
		botones_seleccionados.append(boton)
		letras_seleccionadas.append(boton.text)
		boton.modulate = Color(0.5, 0.8, 1)
		return

	# Segundo clic: definir dirección
	if direccion == Vector2.ZERO:
		var delta = pos - inicio
		direccion = Vector2(sign(delta.x), sign(delta.y))
		if not direccion_valida(direccion):
			return


	# Validar que siga la dirección
	var esperado = inicio + direccion * botones_seleccionados.size()
	if pos != esperado:
		return

	botones_seleccionados.append(boton)
	letras_seleccionadas.append(boton.text)
	boton.modulate = Color(0.5, 0.8, 1)

	

func _on_confirmar_pressed():
	if letras_seleccionadas.is_empty():
		return

	var palabra = "".join(letras_seleccionadas)

	if not palabras_pendientes.has(palabra):
		print("Palabra inválida:", palabra)
		limpiar_seleccion()
		return

	print("Palabra válida:", palabra)
	palabras_pendientes.erase(palabra)
	palabras_encontradas.append(palabra)
	puntaje[jugador_actual] += 1
	correct.play()
	actualizar_hud()

	# Marcar letras encontradas (solo visual)
	for boton in botones_seleccionados:
		boton.modulate = Color(0.4, 0.8, 0.4)

	limpiar_seleccion()

	letras_seleccionadas.clear()
	botones_seleccionados.clear()
	direccion = Vector2.ZERO

	# 🏁 ¿Fin del juego?
	if palabras_pendientes.is_empty():
		fin_del_juego()
		


func limpiar_seleccion():
	for boton in botones_seleccionados:
		if boton.modulate != Color(0.4, 0.8, 0.4): # si NO es palabra encontrada
			boton.modulate = Color.WHITE

	letras_seleccionadas.clear()
	botones_seleccionados.clear()
	direccion = Vector2.ZERO

func inicializar_tablero():
	tablero.clear()
	for i in range(FILAS):
		tablero.append([])
		for j in range(COLUMNAS):
			tablero[i].append("")
			
func colocar_palabra(palabra):
	var direcciones = [
		Vector2(1, 0),   # horizontal
		Vector2(0, 1),   # vertical
		Vector2(1, 1),   # diagonal
		Vector2(-1, 1)   # diagonal inversa
	]

	for intento in range(100):
		var dir = direcciones.pick_random()
		var fila = randi() % FILAS
		var col = randi() % COLUMNAS

		var valido = true
		for i in range(palabra.length()):
			var f = fila + int(dir.y) * i
			var c = col + int(dir.x) * i

			if f < 0 or f >= FILAS or c < 0 or c >= COLUMNAS:
				valido = false
				break

			if tablero[f][c] != "" and tablero[f][c] != palabra[i]:
				valido = false
				break

		if valido:
			for i in range(palabra.length()):
				var f = fila + int(dir.y) * i
				var c = col + int(dir.x) * i
				tablero[f][c] = palabra[i]
			return true

	return false
	
func direccion_valida(dir: Vector2) -> bool:
	var d = Vector2(sign(dir.x), sign(dir.y))
	return d in [
		Vector2(1, 0), Vector2(-1, 0),
		Vector2(0, 1), Vector2(0, -1),
		Vector2(1, 1), Vector2(-1, 1),
		Vector2(1, -1), Vector2(-1, -1)
	]

func desmarcar_hasta(boton: Button):
	while botones_seleccionados.size() > 0:
		var ultimo = botones_seleccionados.pop_back()
		letras_seleccionadas.pop_back()
		ultimo.modulate = Color.WHITE
		if ultimo == boton:
			break

	if botones_seleccionados.is_empty():
		direccion = Vector2.ZERO


func iniciar_turno():
	tiempo_restante = tiempo_por_turno
	print("Turno del Jugador ", jugador_actual)
	actualizar_hud()
	turn_timer.start()
	
	
func _on_turn_timer_timeout():
	tiempo_restante -= 1
	actualizar_hud()
	print("Tiempo:", tiempo_restante)

	if tiempo_restante <= 0:
		cambiar_turno()
		
func cambiar_turno():
	turn_timer.stop()
	limpiar_seleccion()

	jugador_actual = 2 if jugador_actual == 1 else 1
	iniciar_turno()
	
func fin_del_juego():
	turn_timer.stop()
	print("FIN DEL JUEGO")

	var escena_victoria = load("res://victory_screem.tscn").instantiate()
	get_tree().root.add_child(escena_victoria)

	escena_victoria.set_ganador(puntaje[1], puntaje[2])

	queue_free()

func actualizar_hud():
	jugador_label.text = "Turno: Jugador %d" % jugador_actual
	tiempo_label.text = "Tiempo: %d" % tiempo_restante
	puntaje_label.text = "P1: %d  |  P2: %d" % [puntaje[1], puntaje[2]]

	palabras_label.text = "[b]PALABRAS:[/b]\n"

	for palabra in palabras_base:
		if palabra in palabras_encontradas:
			palabras_label.text += "[s]" + palabra + "[/s]\n"
		else:
			palabras_label.text += palabra + "\n"

func palabra_encontrada(palabra):
	if palabra not in palabras_encontradas:
		palabras_encontradas.append(palabra)
		actualizar_hud()
