import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:psicologia_app/utils/ui_utils.dart';

class NotificationsInboxScreen extends StatefulWidget {
  const NotificationsInboxScreen({super.key});

  @override
  State<NotificationsInboxScreen> createState() =>
      _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState extends State<NotificationsInboxScreen> {
  bool _isLoading = true;
  List<dynamic> _notifications = [];
  String? _error;

  // Gestión de selección
  final Set<int> _selectedIds = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('No autenticado');

      final data = await ApiService.obtenerNotificaciones(token: token);
      setState(() {
        _notifications = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(int idNotif) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;
      await ApiService.marcarNotificacionLeida(
          token: token, idNotificacion: idNotif);

      // Update local state
      setState(() {
        final index =
            _notifications.indexWhere((n) => n['id_notificacion'] == idNotif);
        if (index != -1) {
          _notifications[index]['leido'] = true;
        }
      });
    } catch (e) {
      // Fail silently or show snackbar
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;
      await ApiService.marcarTodasComoLeidas(token: token);

      setState(() {
        for (var n in _notifications) {
          n['leido'] = true;
        }
      });
    } catch (e) {
      UIUtils.showCustomError(context, 'Error: $e');
    }
  }

  Future<void> _deleteNotification(int idNotif) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;
      await ApiService.eliminarNotificacion(
          token: token, idNotificacion: idNotif);

      setState(() {
        _notifications.removeWhere((n) => n['id_notificacion'] == idNotif);
        _selectedIds.remove(idNotif);
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      });
    } catch (e) {
      UIUtils.showCustomError(context, 'Error al eliminar: $e');
    }
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar notificaciones'),
        content: Text(
            '¿Estás seguro de que quieres eliminar ${_selectedIds.length} notificaciones?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
                  const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;
      await ApiService.eliminarMultiplesNotificaciones(
          token: token, ids: _selectedIds.toList());

      setState(() {
        _notifications
            .removeWhere((n) => _selectedIds.contains(n['id_notificacion']));
        _selectedIds.clear();
        _isSelectionMode = false;
      });

      if (mounted) {
        UIUtils.showCustomError(context, 'Notificaciones eliminadas');
      }
    } catch (e) {
      UIUtils.showCustomError(context, 'Error: $e');
    }
  }

  IconData _getIconForType(String? tipo) {
    switch (tipo) {
      case 'motivacion':
        return Icons.auto_awesome;
      case 'cita':
        return Icons.calendar_today;
      case 'soporte':
        return Icons.support_agent;
      default:
        return Icons.notifications;
    }
  }

  Color _getColorForType(String? tipo) {
    switch (tipo) {
      case 'motivacion':
        return Colors.amber;
      case 'cita':
        return Colors.blue;
      case 'soporte':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedIds.clear();
                  });
                },
              )
            : null,
        title: _isSelectionMode
            ? Text('${_selectedIds.length} seleccionadas')
            : const Text('Buzón de Notificaciones'),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _deleteSelected,
            )
          else ...[
            if (_notifications.any((n) => n['leido'] == false))
              TextButton(
                onPressed: _markAllAsRead,
                child: const Text('Leer todas',
                    style: TextStyle(color: Colors.white)),
              ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadNotifications,
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: $_error', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadNotifications,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : _notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none,
                              size: 80, color: Colors.grey.withOpacity(0.5)),
                          const SizedBox(height: 16),
                          const Text(
                            'No tienes notificaciones aún',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final notif = _notifications[index];
                        final idNotif = notif['id_notificacion'];
                        final isLeido = notif['leido'] ?? false;
                        final isSelected = _selectedIds.contains(idNotif);
                        final fechaStr = notif['fecha_envio'];
                        final DateTime fecha =
                            DateTime.parse(fechaStr).toLocal();
                        final String formattedDate =
                            DateFormat('dd MMM, HH:mm').format(fecha);

                        return Dismissible(
                          key: Key('notif_$idNotif'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child:
                                const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (direction) {
                            _deleteNotification(idNotif);
                          },
                          child: Card(
                            elevation: isLeido ? 1 : 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            color: isSelected
                                ? Colors.blue.withOpacity(0.1)
                                : null,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: isSelected
                                  ? const BorderSide(
                                      color: Colors.blue, width: 2)
                                  : isLeido
                                      ? BorderSide.none
                                      : BorderSide(
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withOpacity(0.3),
                                          width: 1),
                            ),
                            child: InkWell(
                              onTap: () {
                                if (_isSelectionMode) {
                                  setState(() {
                                    if (isSelected) {
                                      _selectedIds.remove(idNotif);
                                      if (_selectedIds.isEmpty) {
                                        _isSelectionMode = false;
                                      }
                                    } else {
                                      _selectedIds.add(idNotif);
                                    }
                                  });
                                } else {
                                  if (!isLeido) {
                                    _markAsRead(idNotif);
                                  }
                                  // Posible navegación según tipo
                                }
                              },
                              onLongPress: () {
                                setState(() {
                                  _isSelectionMode = true;
                                  _selectedIds.add(idNotif);
                                });
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_isSelectionMode)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            right: 12.0, top: 4),
                                        child: Icon(
                                          isSelected
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color: isSelected
                                              ? Colors.blue
                                              : Colors.grey,
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: _getColorForType(notif['tipo'])
                                            .withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        _getIconForType(notif['tipo']),
                                        color: _getColorForType(notif['tipo']),
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  notif['titulo'] ??
                                                      'Notificación',
                                                  style: TextStyle(
                                                    fontWeight: isLeido
                                                        ? FontWeight.w500
                                                        : FontWeight.bold,
                                                    fontSize: 16,
                                                    color: isLeido
                                                        ? Colors.grey[700]
                                                        : Colors.white,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                formattedDate,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[500],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            notif['mensaje'] ?? '',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: isLeido
                                                  ? Colors.grey[600]
                                                  : Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isLeido && !_isSelectionMode)
                                      Container(
                                        margin: const EdgeInsets.only(
                                            left: 8, top: 4),
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).primaryColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
