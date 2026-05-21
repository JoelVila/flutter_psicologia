import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/models/ticket.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:psicologia_app/config/app_config.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:intl/intl.dart';

class TicketChatScreen extends StatefulWidget {
  final Ticket ticket;

  const TicketChatScreen({super.key, required this.ticket});

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  late IO.Socket _socket;
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isConnected = false;
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _initSocket();
  }

  Future<void> _loadHistory() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final history = await ApiService.obtenerMensajesTicket(
        token: authProvider.token!,
        idTicket: widget.ticket.idTicket,
      );

      if (mounted) {
        setState(() {
          _messages.clear();
          // Añadir descripción inicial como primer mensaje
          _messages.add({
            'mensaje': widget.ticket.descripcion,
            'remitente': 'Yo',
            'tipo_emisor': 'paciente',
            'imagen': widget.ticket.imagenAdjunta,
            'fecha_envio': widget.ticket.fechaCreacion?.toIso8601String(),
          });

          _messages.addAll(history.cast<Map<String, dynamic>>());
          _isLoadingHistory = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      print('DEBUG: Error cargando historial: $e');
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  void _initSocket() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    print('DEBUG: Iniciando Socket en ${AppConfig.baseUrl}');

    // Usamos tanto polling como websocket para asegurar la conexión inicial
    _socket = IO.io(AppConfig.baseUrl, <String, dynamic>{
      'transports': ['polling', 'websocket'],
      'autoConnect': true,
    });

    _socket.onConnect((_) {
      print('DEBUG: Socket conectado con éxito');
      if (mounted) {
        setState(() => _isConnected = true);
        _socket.emit('join_ticket', {'ticket_id': widget.ticket.idTicket});
      }
    });

    _socket.on('new_message', (data) {
      print('DEBUG: Nuevo mensaje recibido: $data');
      if (mounted) {
        setState(() {
          _messages.add(data);
          _scrollToBottom();
        });
      }
    });

    _socket.onDisconnect((_) {
      print('DEBUG: Socket desconectado');
      if (mounted) setState(() => _isConnected = false);
    });

    _socket.onConnectError((err) => print('DEBUG: Socket Connect Error: $err'));
    _socket.onError((err) => print('DEBUG: Socket Error: $err'));

    _socket.connect();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;

    final messageData = {
      'ticket_id': widget.ticket.idTicket,
      'mensaje': _messageController.text.trim(),
      'remitente': user?.nombre ?? 'Usuario',
      'tipo_emisor': authProvider.role ?? 'paciente',
    };

    print('DEBUG: Enviando mensaje: $messageData');
    _socket.emit('send_message', messageData);
    _messageController.clear();
  }

  @override
  void dispose() {
    _socket.emit('leave_ticket', {'ticket_id': widget.ticket.idTicket});
    _socket.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.ticket.asunto, style: const TextStyle(fontSize: 16)),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isConnected ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  _isConnected ? 'En vivo' : 'Desconectado',
                  style: TextStyle(
                    fontSize: 11,
                    color: _isConnected ? Colors.green[200] : Colors.red[200],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: _isLoadingHistory
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final authProvider =
                          Provider.of<AuthProvider>(context, listen: false);

                      // Lógica para determinar si el mensaje es mío
                      // Si soy paciente y el mensaje es tipo 'paciente', es mío.
                      // Si soy admin y el mensaje es tipo 'admin', es mío.
                      final bool isMe = msg['tipo_emisor'] == authProvider.role;
                      final bool isBot = msg['tipo_emisor'] == 'bot';

                      return _ChatBubble(
                        message: msg['mensaje'] ?? '',
                        isMe: isMe,
                        isBot: isBot,
                        sender: msg['remitente'] ?? 'Sistema',
                        timestamp: msg['fecha_envio'] ?? msg['timestamp'] ?? '',
                        image: msg['imagen'],
                      );
                    },
                  ),
                ),
                if (widget.ticket.estado == 'cerrado')
                  Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    color: Colors.grey[800],
                    child: const Text(
                      'Este ticket está cerrado y no admite más mensajes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontStyle: FontStyle.italic, color: Colors.white),
                    ),
                  )
                else
                  _buildMessageInput(),
              ],
            ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -1),
            blurRadius: 5,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Escribe un mensaje...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon:
                Icon(Icons.send, color: Theme.of(context).colorScheme.primary),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final String message;
  final bool isMe;
  final bool isBot;
  final String sender;
  final String timestamp;
  final String? image;

  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.isBot,
    required this.sender,
    required this.timestamp,
    this.image,
  });

  @override
  Widget build(BuildContext context) {
    Color bubbleColor;
    if (isMe) {
      bubbleColor = Theme.of(context).colorScheme.primary;
    } else if (isBot) {
      bubbleColor = Colors.deepPurple[400]!;
    } else {
      bubbleColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight:
                isMe ? const Radius.circular(0) : const Radius.circular(16),
            bottomLeft:
                isMe ? const Radius.circular(16) : const Radius.circular(0),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Text(
                isBot ? '🤖 $sender' : sender,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: (isMe || isBot) ? Colors.white70 : Colors.black54,
                ),
              ),
            if (image != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode(image!),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              message,
              style: TextStyle(
                color: (isMe || isBot) ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            if (timestamp.isNotEmpty)
              Text(
                _formatTimestamp(timestamp),
                style: TextStyle(
                  fontSize: 8,
                  color: (isMe || isBot) ? Colors.white60 : Colors.black45,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(String ts) {
    try {
      final dt = DateTime.parse(ts);
      return DateFormat('HH:mm').format(dt.toLocal());
    } catch (_) {
      return '';
    }
  }
}

extension on DateTime {
  String toIsoformatString() => toIso8601String();
}
