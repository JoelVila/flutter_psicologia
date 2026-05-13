import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/profile_screen.dart';
import 'package:psicologia_app/screens/search_psychologist_screen.dart';
import 'package:psicologia_app/screens/patient_reports_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int _selectedIndex = 0;
  int _selectedTab = 0; // 0 = Próximas, 1 = Historial
  bool _isLoading = true;
  List<Cita> _citas = [];
  String? _error;
  bool _quizCompleted = false;

  @override
  void initState() {
    super.initState();
    _cargarCitas();
    _checkQuizStatus();
    _comprobarNotificaciones();
  }

  Future<void> _checkQuizStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _quizCompleted = prefs.getBool('quiz_completed') ?? false;
      });
    }
  }

  Future<void> _comprobarNotificaciones() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      final notificaciones =
          await ApiService.obtenerNotificaciones(token: token);
      final pendientes =
          notificaciones.where((n) => n['leida'] == false).toList();

      if (pendientes.isNotEmpty && mounted) {
        _mostrarNotificacionPopup(pendientes.first);
      }
    } catch (e) {
      debugPrint('Error al comprobar notificaciones: $e');
    }
  }

  void _mostrarNotificacionPopup(Map<String, dynamic> notificacion) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.notifications_active, color: Color(0xFF1E5EFF)),
            const SizedBox(width: 10),
            Text(
              'Recordatorio',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          notificacion['mensaje'],
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              final token = authProvider.token;
              if (token != null) {
                try {
                  await ApiService.marcarNotificacionLeida(
                    token: token,
                    idNotificacion: notificacion['id_notificacion'],
                  );
                } catch (e) {
                  debugPrint('Error al marcar leída: $e');
                }
              }
              if (mounted) Navigator.of(context).pop();
            },
            child: const Text(
              'Entendido',
              style: TextStyle(
                color: Color(0xFF1E5EFF),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cargarCitas() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      setState(() {
        _isLoading = false;
        _error = 'No autenticado';
      });
      return;
    }

    try {
      final citas =
          await ApiService.obtenerMisCitas(token: token, estado: 'todas');
      setState(() {
        _citas = citas;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  ImageProvider? _getProfileImage(Map<String, dynamic>? perfil) {
    return ImageHelper.getImageProvider(perfil?['foto_perfil']?.toString());
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userName = authProvider.user?.nombre ??
        authProvider.perfil?['nombre'] ??
        authProvider.user?.email.split('@').first ??
        'Usuario';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _cargarCitas,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(userName),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSearchButton(),
                      if (!_quizCompleted) ...[
                        const SizedBox(height: 24),
                        _buildMatchingQuizCard(),
                      ],
                      const SizedBox(height: 24),
                      _buildMisCitasSection(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildHeader(String userName) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final perfil = authProvider.perfil;
    final fotoPerfilImage = _getProfileImage(perfil);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFF1E5EFF),
            backgroundImage: fotoPerfilImage,
            child: fotoPerfilImage == null
                ? Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hola, $userName',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  '¿Cómo te sientes hoy?',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[400]
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, '/notifications-inbox');
            },
            icon: Icon(
              Icons.notifications_outlined,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          IconButton(
            onPressed: () async {
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              await authProvider.logout();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/', (route) => false);
              }
            },
            icon: Icon(
              Icons.logout,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
                builder: (context) => const SearchPsychologistScreen()),
          );
          if (result == true && mounted) {
            _cargarCitas();
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E5EFF),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.search),
        label: const Text(
          'Buscar Psicólogo',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildMatchingQuizCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E5EFF), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E5EFF).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¿Buscas al psicólogo ideal?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Haz nuestro test de 1 minuto y encontraremos tu match perfecto.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    await Navigator.pushNamed(context, '/matching-quiz');
                    _checkQuizStatus(); // Recargar estado al volver
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1E5EFF),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Hacer Test',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.auto_awesome,
            color: Colors.white.withOpacity(0.2),
            size: 60,
          ),
        ],
      ),
    );
  }

  Widget _buildMisCitasSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mis Citas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        _buildTabButtons(),
        const SizedBox(height: 16),
        _buildCitasList(),
      ],
    );
  }

  Widget _buildTabButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedTab = 0),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _selectedTab == 0
                    ? const Color(0xFF1E5EFF)
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: _selectedTab == 0
                      ? const Color(0xFF1E5EFF)
                      : Theme.of(context).colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: Center(
                child: Text(
                  'Próximas',
                  style: TextStyle(
                    color: _selectedTab == 0
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.6)
                            : const Color(0xFF1E293B).withOpacity(0.6)),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedTab = 1),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _selectedTab == 1
                    ? const Color(0xFF1E5EFF)
                    : (Theme.of(context).brightness == Brightness.dark
                        ? Theme.of(context).colorScheme.surface
                        : Colors.white),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: _selectedTab == 1
                      ? const Color(0xFF1E5EFF)
                      : Theme.of(context).colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: Center(
                child: Text(
                  'Historial',
                  style: TextStyle(
                    color: _selectedTab == 1
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withOpacity(0.6)
                            : const Color(0xFF1E293B).withOpacity(0.6)),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCitasList() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surface
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 48, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text('No hay citas disponibles',
                style: TextStyle(color: Colors.grey[500], fontSize: 16)),
            const SizedBox(height: 8),
            TextButton(
                onPressed: _cargarCitas, child: const Text('Actualizar')),
          ],
        ),
      );
    }

    final citas = _selectedTab == 0
        ? _citas
            .where((c) => [
                  'programada',
                  'confirmada',
                  'pendiente',
                  'pendiente_pago',
                  'en_curso'
                ].contains(c.estado))
            .toList()
        : _citas
            .where((c) => ['completada', 'cancelada'].contains(c.estado))
            .toList();

    if (citas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surface
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 48,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[700]
                    : Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              _selectedTab == 0
                  ? 'No tienes citas próximas'
                  : 'No tienes citas en el historial',
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[500]
                      : Colors.grey[500],
                  fontSize: 16),
            ),
          ],
        ),
      );
    }

    return Column(children: citas.map((cita) => _buildCitaCard(cita)).toList());
  }

  Widget _buildCitaCard(Cita cita) {
    final isVideollamada = cita.tipo == 'videollamada';
    final estadoColor = [
      'programada',
      'pendiente',
      'confirmada',
      'pendiente_pago'
    ].contains(cita.estado)
        ? const Color(0xFF1E5EFF)
        : (cita.estado == 'en_curso' || cita.estado == 'completada'
            ? const Color(0xFF10B981)
            : const Color(0xFFEF4444));

    final estadoText = ['programada', 'pendiente', 'confirmada']
            .contains(cita.estado)
        ? 'Confirmada'
        : (cita.estado == 'pendiente_pago'
            ? 'Pendiente Pago'
            : (cita.estado == 'en_curso'
                ? 'En curso'
                : (cita.estado == 'completada' ? 'Completada' : 'Cancelada')));

    return InkWell(
      onTap: () async {
        final result = await Navigator.pushNamed(
            context, '/appointment-details',
            arguments: cita);
        if (result == true && mounted) _cargarCitas();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surface
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Builder(builder: (context) {
              final foto = ImageHelper.getImageProvider(cita.psicologoFoto);
              final inicial = cita.psicologoNombre.isNotEmpty
                  ? cita.psicologoNombre.split(' ').first[0].toUpperCase()
                  : 'P';
              return CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFFE0E7FF),
                backgroundImage: foto,
                child: foto == null
                    ? Text(
                        inicial,
                        style: const TextStyle(
                            color: Color(0xFF1E5EFF),
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      )
                    : null,
              );
            }),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cita.psicologoNombre.isNotEmpty
                        ? cita.psicologoNombre
                        : 'Psicólogo',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : const Color(0xFF1E293B),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 4),
                  Text(
                      '${cita.fecha.day} ${_getMonthName(cita.fecha.month)} - ${cita.hora}',
                      style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600])),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: estadoColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(estadoText,
                  style: TextStyle(
                      fontSize: 12,
                      color: estadoColor,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic'
    ];
    return months[month - 1];
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surface
            : Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5)),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) async {
          if (index == 1) {
            final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                    builder: (context) => const SearchPsychologistScreen()));
            if (result == true && mounted) _cargarCitas();
          } else if (index == 2) {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const PatientReportsScreen()));
          } else if (index == 3) {
            Navigator.push(context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()));
          } else {
            setState(() => _selectedIndex = index);
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surface
            : Colors.white,
        selectedItemColor: const Color(0xFF1E5EFF),
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedFontSize: 12,
        unselectedFontSize: 12,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Citas'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Buscar'),
          BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined), label: 'Informes'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }
}
