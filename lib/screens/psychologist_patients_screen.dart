import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/patient_history_screen.dart';

class PsychologistPatientsScreen extends StatefulWidget {
  const PsychologistPatientsScreen({super.key});

  @override
  State<PsychologistPatientsScreen> createState() =>
      _PsychologistPatientsScreenState();
}

class _PsychologistPatientsScreenState
    extends State<PsychologistPatientsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<_PatientData> _patients = [];
  List<_PatientData> _filteredPatients = [];


  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _searchController.addListener(_filterPatients);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        _patients = _extractPatients(citas);
        _filteredPatients = _patients;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<_PatientData> _extractPatients(List<Cita> citas) {
    final Map<String, _PatientData> patientsMap = {};

    for (final cita in citas) {
      final key = cita.pacienteNombre;
      if (key.isEmpty) continue;

      if (!patientsMap.containsKey(key)) {
        patientsMap[key] = _PatientData(
          id: cita.pacienteId,
          nombre: cita.pacienteNombre,
          email:
              '${cita.pacienteNombre.toLowerCase().replaceAll(' ', '.')}@example.com',
          telefono:
              '+569${(cita.pacienteNombre.length * 12345678).toString().substring(0, 8)}',
          foto: cita.pacienteFoto,
        );
      }

      patientsMap[key]!.totalSesiones++;
      if (cita.estado == 'completada') {
        patientsMap[key]!.completadas++;
      } else if (cita.estado == 'programada') {
        patientsMap[key]!.proximas++;
      }
    }

    return patientsMap.values.toList();
  }

  void _filterPatients() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredPatients = _patients.where((patient) {
        return patient.nombre.toLowerCase().contains(query) ||
            patient.email.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mis Pacientes',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1E5EFF)),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Error al cargar pacientes',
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

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: Column(
        children: [
          _buildSearchSection(),
          Expanded(
            child: _buildPatientsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          // Search bar
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar paciente...',
                hintStyle: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 14,
                ),
                prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),

        ],
      ),
    );
  }


  Widget _buildPatientsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            '${_filteredPatients.length} pacientes',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: _filteredPatients.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _filteredPatients.length,
                  itemBuilder: (context, index) {
                    return _buildPatientCard(_filteredPatients[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No hay pacientes',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientCard(_PatientData patient) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Info
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFE0E7FF),
                backgroundImage: ImageHelper.getImageProvider(patient.foto),
                child: patient.foto == null || patient.foto!.isEmpty
                    ? Text(
                        patient.nombre.isNotEmpty
                            ? patient.nombre[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(
                          color: Color(0xFF1E5EFF),
                          fontSize: 18,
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
                      patient.nombre,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.email_outlined,
                            size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            patient.email,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone_outlined,
                            size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 6),
                        Text(
                          patient.telefono,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Stats badges
          Row(
            children: [
              _buildStatBadge(
                '${patient.totalSesiones} sesiones',
                const Color(0xFFF1F5F9),
                const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              _buildStatBadge(
                '${patient.completadas} completadas',
                const Color(0xFFFEF3C7),
                const Color(0xFF92400E),
              ),
              const SizedBox(width: 8),
              _buildStatBadge(
                '${patient.proximas} próximas',
                const Color(0xFF1E5EFF),
                Colors.white,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Ver Historial button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PatientHistoryScreen(
                      patientId: patient.id,
                      patientName: patient.nombre,
                      patientEmail: patient.email,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Ver Historial'),
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    isDark ? Colors.grey[400] : const Color(0xFF64748B),
                side: BorderSide(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }
}

// Helper class for patient data
// Helper class for patient data
class _PatientData {
  final String id;
  final String nombre;
  final String email;
  final String telefono;
  final String? foto;
  int totalSesiones = 0;
  int completadas = 0;
  int proximas = 0;


  _PatientData({
    required this.id,
    required this.nombre,
    required this.email,
    required this.telefono,
    this.foto,
  });
}
