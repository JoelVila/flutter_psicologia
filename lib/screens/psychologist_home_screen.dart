import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/profile_screen.dart';
import 'package:psicologia_app/screens/psychologist_reports_screen.dart';
import 'package:psicologia_app/screens/psychologist_billing_screen.dart';
import 'package:psicologia_app/screens/psychologist_patients_screen.dart';
import 'package:psicologia_app/screens/psychologist_agenda_screen.dart';
import 'package:psicologia_app/screens/appointment_details_screen.dart';
import 'package:psicologia_app/screens/create_report_screen.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class PsychologistHomeScreen extends StatefulWidget {
  const PsychologistHomeScreen({super.key});

  @override
  State<PsychologistHomeScreen> createState() => _PsychologistHomeScreenState();
}

class _PsychologistHomeScreenState extends State<PsychologistHomeScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  List<Cita> _todasLasCitas = [];
  String? _error;
  bool _stripeCompletado = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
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
          await ApiService.obtenerCitasPsicologo(token: token, estado: 'todas');
      setState(() {
        _todasLasCitas = citas;
        _isLoading = false;
      });

      // Check Stripe Status
      _checkStripeStatus(token);

      // Check for pending reports
      _checkPendingReports(token, citas);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkPendingReports(String token, List<Cita> citas) async {
    try {
      final inform = await ApiService.obtenerInformesPsicologo(token: token);

      // Filter completed appointments that don't have a report
      final completedCitas =
          citas.where((c) => c.estado == 'completada').toList();
      final pendingCitas = completedCitas.where((cita) {
        // Check if report exists for this appointment ID
        final hasReport =
            inform.any((i) => i['id_cita']?.toString() == cita.id);
        return !hasReport;
      }).toList();

      if (pendingCitas.isNotEmpty && mounted) {
        // Show warning dialog
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showPendingReportsDialog(pendingCitas);
        });
      }
    } catch (e) {
      print('Error checking pending reports: $e');
    }
  }

  Future<void> _checkStripeStatus(String token) async {
    try {
      final completed =
          await ApiService.getStripeOnboardingStatus(token: token);
      if (mounted) {
        setState(() {
          _stripeCompletado = completed;
        });
      }
    } catch (e) {
      print('Error checking Stripe status: $e');
    }
  }

  void _showPendingReportsDialog(List<Cita> pendingCitas) {
    showDialog(
      context: context,
      barrierDismissible: true, // Allow dismissing by tapping outside
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Informes Pendientes'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tienes ${pendingCitas.length} citas finalizadas sin informe. Es necesario completarlos.',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: pendingCitas.length > 3 ? 3 : pendingCitas.length,
                  itemBuilder: (context, index) {
                    final cita = pendingCitas[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFE0E7FF),
                        backgroundImage:
                            ImageHelper.getImageProvider(cita.pacienteFoto),
                        child: cita.pacienteFoto == null ||
                                cita.pacienteFoto!.isEmpty
                            ? Text(
                                cita.pacienteNombre.isNotEmpty
                                    ? cita.pacienteNombre[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                    color: Color(0xFF1E5EFF), fontSize: 12),
                              )
                            : null,
                      ),
                      title: Text(cita.pacienteNombre,
                          style: const TextStyle(fontSize: 14)),
                      subtitle: Text(
                        DateFormat('dd/MM - HH:mm').format(cita.fecha),
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.pop(context); // Close dialog
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CreateReportScreen(
                                citaId: cita.id,
                                pacienteId: cita.pacienteId,
                                pacienteNombre: cita.pacienteNombre,
                                fechaCita:
                                    DateFormat('dd/MM/yyyy').format(cita.fecha),
                                pacienteFoto: cita.pacienteFoto,
                              ),
                            ),
                          ).then((_) => _cargarDatos()); // Reload on return
                        },
                        child: const Text('Redactar'),
                      ),
                    );
                  },
                ),
              ),
              if (pendingCitas.length > 3)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '...y ${pendingCitas.length - 3} más.',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Recordar más tarde',
                style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  // Helper para obtener la imagen de perfil (URL o base64)
  ImageProvider? _getProfileImage(Map<String, dynamic>? perfil) {
    return ImageHelper.getImageProvider(perfil?['foto_perfil']?.toString());
  }

  // Obtener citas de hoy
  List<Cita> get _citasHoy {
    final now = DateTime.now();
    return _todasLasCitas
        .where((cita) =>
            cita.fecha.year == now.year &&
            cita.fecha.month == now.month &&
            cita.fecha.day == now.day &&
            cita.estado != 'cancelada')
        .toList();
  }

  // Contar pacientes únicos (simplificado)
  int get _totalPacientes {
    final pacientes = _todasLasCitas.map((c) => c.pacienteNombre).toSet();
    return pacientes.length;
  }

  // Calcular ingresos del mes
  double get _ingresosEsteMes {
    final now = DateTime.now();
    final citasMes = _todasLasCitas.where((cita) =>
        cita.fecha.year == now.year &&
        cita.fecha.month == now.month &&
        cita.estado == 'completada');
    return citasMes.fold(0, (sum, cita) => sum + cita.precio);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final perfil = authProvider.perfil;
    final String userName;
    if (perfil != null &&
        perfil['nombre'] != null &&
        perfil['nombre'].toString().isNotEmpty) {
      userName = perfil['nombre'];
    } else if (perfil?['nombre_completo'] != null) {
      userName = perfil!['nombre_completo'];
    } else {
      userName = authProvider.user?.nombre ??
          authProvider.user?.email.split('@').first ??
          'Psicólogo';
    }
    final isVerified =
        perfil?['verificado'] == 1 || perfil?['verificado'] == true;

    if (authProvider.token == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        children: [
          _buildGradientHeader(userName, isVerified),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _cargarDatos,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStripeBanner(),
                      _buildQuickActions(),
                      const SizedBox(height: 24),
                      _buildCitasHoySection(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildGradientHeader(String userName, bool isVerified) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8B5CF6),
            Color(0xFF1E5EFF),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildUserRow(userName, isVerified),
              const SizedBox(height: 24),
              _buildStatsRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserRow(String userName, bool isVerified) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final perfil = authProvider.perfil;
    final fotoPerfilImage = _getProfileImage(perfil);

    return Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Colors.white24,
          backgroundImage: fotoPerfilImage,
          child: fotoPerfilImage == null
              ? Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : 'P',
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
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Hola, $userName',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  if (isVerified)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(Icons.verified,
                          color: Color(0xFF10B981), size: 18),
                    ),
                ],
              ),
              const Text(
                'Bienvenido a tu panel',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            Navigator.pushNamed(context, '/notifications-inbox');
          },
          icon: const Icon(Icons.notifications_outlined, color: Colors.white70),
        ),
        IconButton(
          onPressed: () async {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            await authProvider.logout();
            if (mounted) {
              Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
            }
          },
          icon: const Icon(Icons.logout, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _buildStatCard(
            'Pacientes', _totalPacientes.toString(), Icons.people_outline),
        const SizedBox(width: 12),
        _buildStatCard(
            'Ingresos', '${_ingresosEsteMes.toStringAsFixed(0)}€', Icons.euro),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildActionButton('Pacientes', Icons.people, const Color(0xFF8B5CF6),
            () {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistPatientsScreen()));
        }),
        _buildActionButton(
            'Agenda', Icons.calendar_month, const Color(0xFF1E5EFF), () {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistAgendaScreen()));
        }),
        _buildActionButton(
            'Facturas', Icons.receipt_long, const Color(0xFF10B981), () {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistBillingScreen()));
        }),
      ],
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color),
          ),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface,
            )),
      ],
    );
  }

  Widget _buildCitasHoySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Citas de hoy',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const PsychologistAgendaScreen()),
                );
              },
              child: const Text(
                'Ver todas',
                style: TextStyle(
                  color: Color(0xFF1E5EFF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildCitasContent(),
      ],
    );
  }

  Widget _buildCitasContent() {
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
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Error al cargar datos',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
            TextButton(
              onPressed: _cargarDatos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_citasHoy.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: _citasHoy.map((cita) => _buildCitaCard(cita)).toList(),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48),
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
      child: Column(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 48,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'No tienes citas programadas para hoy',
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCitaCard(Cita cita) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AppointmentDetailsScreen(cita: cita),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFFE0E7FF),
              backgroundImage: ImageHelper.getImageProvider(cita.pacienteFoto),
              child: cita.pacienteFoto == null || cita.pacienteFoto!.isEmpty
                  ? Text(
                      cita.pacienteNombre.isNotEmpty
                          ? cita.pacienteNombre[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(
                        color: Color(0xFF1E5EFF),
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cita.pacienteNombre.isNotEmpty
                        ? cita.pacienteNombre
                        : 'Paciente',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Theme.of(context).colorScheme.onSurface
                          : const Color(0xFF1E293B),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${cita.hora} - Videollamada',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E5EFF).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                cita.estado == 'en_curso' ? 'En curso' : 'Próxima',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF1E5EFF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStripeBanner() {
    if (_stripeCompletado) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  color: Color(0xFFD97706)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pagos no configurados',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Para poder recibir pagos de tus pacientes, debes vincular tu cuenta con Stripe.',
            style: TextStyle(color: Color(0xFF92400E), fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _configurarPagos,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Configurar Pagos ahora'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _configurarPagos() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      final url = await ApiService.getStripeOnboardingUrl(token: token);
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'No se pudo abrir el enlace';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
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
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistPatientsScreen()),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistBillingScreen()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const PsychologistReportsScreen()),
            );
          } else if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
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
            icon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: 'Pacientes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: 'Facturas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description_outlined),
            label: 'Informes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
