import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/models/ticket.dart';
import 'package:psicologia_app/screens/create_ticket_screen.dart';
import 'package:psicologia_app/screens/ticket_chat_screen.dart';
import 'package:psicologia_app/utils/ui_utils.dart';

class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  State<SupportTicketsScreen> createState() => _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen> {
  bool _isLoading = true;
  List<Ticket> _tickets = [];
  String? _error;
  final Set<int> _selectedIds = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _fetchTickets();
  }

  Future<void> _fetchTickets() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _selectedIds.clear();
      _isSelectionMode = false;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('No autenticado');

      final data = await ApiService.listarTickets(token: token);
      setState(() {
        _tickets = data.map((json) => Ticket.fromJson(json)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteSelectedTickets() async {
    if (_selectedIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Tickets'),
        content: Text(
            '¿Estás seguro de que deseas eliminar ${_selectedIds.length} ticket(s)?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCELAR')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ELIMINAR', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;

      await ApiService.eliminarTicketsMasivo(
          token: token, ids: _selectedIds.toList());

      UIUtils.showCustomError(context, 'Tickets eliminados correctamente');
      _fetchTickets();
    } catch (e) {
      UIUtils.showCustomError(context, 'Error: $e');
      setState(() => _isLoading = false);
    }
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedIds.add(id);
        _isSelectionMode = true;
      }
    });
  }

  Color _getStatusColor(String estado) {
    switch (estado) {
      case 'abierto':
        return Colors.green;
      case 'en_progreso':
        return Colors.orange;
      case 'cerrado':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  _isSelectionMode = false;
                  _selectedIds.clear();
                }),
              )
            : null,
        title: Text(_isSelectionMode
            ? '${_selectedIds.length} seleccionados'
            : 'Soporte Técnico'),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent),
              onPressed: _deleteSelectedTickets,
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchTickets,
            ),
        ],
      ),
      body: Column(
        children: [
          // Banner de Futura Actualización
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade900, Colors.blue.shade700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.amber, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Próxima Actualización',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Estamos mejorando el sistema de soporte técnico. Pronto tendrás nuevas funciones interactivas.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Error: $_error', textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _fetchTickets,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : _tickets.isEmpty
                        ? const Center(
                            child:
                                Text('No tienes tickets de soporte abiertos.'),
                          )
                        : ListView.builder(
                            itemCount: _tickets.length,
                            itemBuilder: (context, index) {
                              final ticket = _tickets[index];
                              final isSelected =
                                  _selectedIds.contains(ticket.idTicket);

                              return Card(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                elevation: isSelected ? 4 : 1,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: isSelected
                                      ? BorderSide(
                                          color: Theme.of(context).primaryColor,
                                          width: 2)
                                      : BorderSide.none,
                                ),
                                child: ListTile(
                                  leading: _isSelectionMode
                                      ? Checkbox(
                                          value: isSelected,
                                          onChanged: (_) =>
                                              _toggleSelection(ticket.idTicket),
                                        )
                                      : null,
                                  title: Text(
                                    ticket.asunto,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(ticket.descripcion,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color:
                                                  _getStatusColor(ticket.estado)
                                                      .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              ticket.estadoLabel.toUpperCase(),
                                              style: TextStyle(
                                                color: _getStatusColor(
                                                    ticket.estado),
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Prioridad: ${ticket.prioridadLabel}',
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  trailing: _isSelectionMode
                                      ? null
                                      : const Icon(Icons.chevron_right),
                                  onTap: () {
                                    if (_isSelectionMode) {
                                      _toggleSelection(ticket.idTicket);
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              TicketChatScreen(ticket: ticket),
                                        ),
                                      ).then((_) => _fetchTickets());
                                    }
                                  },
                                  onLongPress: () {
                                    if (!_isSelectionMode) {
                                      _toggleSelection(ticket.idTicket);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateTicketScreen(),
                  ),
                ).then((_) => _fetchTickets());
              },
              label: const Text('Nuevo Ticket'),
              icon: const Icon(Icons.add),
            ),
    );
  }
}
