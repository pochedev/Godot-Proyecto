extends Node

# --- ESTRUCTURA DE SOCKET "DESDE CERO" ---

class MiSocket:
	var stream: StreamPeerTCP
	var id: int
	var esta_activo: bool = false

	func _init(_stream: StreamPeerTCP, _id: int = -1):
		stream = _stream
		id = _id
		esta_activo = true

	# FUNCIÓN DEL BUFFER: Empaquetar y enviar
	func enviar_paquete(datos: Variant):
		if stream.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			var buffer = var_to_bytes(datos)
			# Insertamos el tamaño al inicio (Header manual de 4 bytes)
			stream.put_32(buffer.size()) 
			stream.put_data(buffer)

	# FUNCIÓN DEL BUFFER: Leer y desempaquetar
	func leer_paquete() -> Variant:
		stream.poll()
		if stream.get_available_bytes() < 4: return null
		
		# Leer el header para saber cuánto esperar
		var tamano = stream.get_32()
		if stream.get_available_bytes() >= tamano:
			var datos = stream.get_data(tamano)
			return bytes_to_var(datos[1])
		return null

# --- LÓGICA DEL SERVIDOR (PC) ---

var servidor_fisico: TCPServer
var clientes_conectados: Array[MiSocket] = []

func crear_servidor(puerto: int):
	servidor_fisico = TCPServer.new()
	var error = servidor_fisico.listen(puerto)
	if error == OK:
		print("[SERVER] Escuchando en puerto: ", puerto)
	return error

func actualizar_servidor():
	# Función "Accept" manual
	if servidor_fisico.is_connection_available():
		var nuevo_stream = servidor_fisico.take_connection()
		var nuevo_cliente = MiSocket.new(nuevo_stream, clientes_conectados.size())
		clientes_conectados.append(nuevo_cliente)
		print("[SERVER] Móvil conectado. ID asignado: ", nuevo_cliente.id)

	# Procesar datos de cada socket
	for c in clientes_conectados:
		var datos = c.leer_paquete()
		if datos != null:
			print("[SERVER] Recibido de cliente ", c.id, ": ", datos)
			c.enviar_paquete("Mensaje recibido por la PC")

# --- LÓGICA DEL CLIENTE (Móvil) ---

var socket_cliente: MiSocket

func conectar_a_pc(ip: String, puerto: int):
	var stream = StreamPeerTCP.new()
	var err = stream.connect_to_host(ip, puerto)
	socket_cliente = MiSocket.new(stream)
	print("[CLIENT] Intentando conectar a ", ip)

func actualizar_cliente():
	if socket_cliente:
		var datos = socket_cliente.leer_paquete()
		if datos != null:
			print("[CLIENT] La PC dice: ", datos)

# --- BUCLE DE EJECUCIÓN ---

func _process(_delta):
	# Si este script corre en la PC:
	if servidor_fisico and servidor_fisico.is_listening():
		actualizar_servidor()
	
	# Si este script corre en el móvil:
	if socket_cliente:
		actualizar_cliente()
