import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:psicologia_app/screens/create_report_screen.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/appointment_details_screen.dart';

class PatientHistoryScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String patientEmail;

  const PatientHistoryScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.patientEmail,
  });

  @override
  State<PatientHistoryScreen> createState() => _PatientHistoryScreenState();
}

class _PatientHistoryScreenState extends State<PatientHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _error;
  List<Cita> _citas = [];
  List<Map<String, dynamic>> _informes = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargarDatos();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
      // 1. Obtener todas las citas y filtrar por paciente
      // Usamos 'todas' para traer historial completo (ahora usando obtenerCitasPsicologo)
      final allCitas =
          await ApiService.obtenerCitasPsicologo(token: token, estado: 'todas');
      final filteredCitas = allCitas.where((c) {
        // Comparar ID es lo más seguro, pero si viene vacío u otro formato, comparamos nombres como fallback
        if (c.pacienteId.isNotEmpty && widget.patientId.isNotEmpty) {
          return c.pacienteId == widget.patientId;
        }
        return c.pacienteNombre == widget.patientName;
      }).toList();

      // 2. Obtener informes (si existe el endpoint)
      List<Map<String, dynamic>> filteredInformes = [];
      try {
        final allInformes =
            await ApiService.obtenerInformesPsicologo(token: token);
        filteredInformes = allInformes.where((i) {
          // Backend returns nested 'paciente' object
          final pacienteObj = i['paciente'];
          final pId =
              (pacienteObj is Map ? pacienteObj['id'] : i['id_paciente'])
                      ?.toString() ??
                  '';
          final pName = (pacienteObj is Map
                      ? '${pacienteObj['nombre']} ${pacienteObj['apellido']}'
                      : i['paciente_nombre'])
                  ?.toString()
                  .trim() ??
              '';

          if (pId.isNotEmpty && widget.patientId.isNotEmpty) {
            return pId == widget.patientId;
          }
          return pName == widget.patientName;
        }).toList();
      } catch (e) {
        print('Error cargando informes (puede que no haya): $e');
        // No bloqueamos la pantalla si fallan los informes
      }

      setState(() {
        _citas = filteredCitas;
        _informes = filteredInformes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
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
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE0E7FF),
              backgroundImage: ImageHelper.getImageProvider(
                _citas.isNotEmpty ? _citas.first.pacienteFoto : null,
              ),
              child: _citas.isEmpty || _citas.first.pacienteFoto == null
                  ? Text(
                      widget.patientName.isNotEmpty
                          ? widget.patientName[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(
                        color: Color(0xFF1E5EFF),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.patientName,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Historial Clínico',
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[500],
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1E5EFF),
          unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey[500],
          indicatorColor: const Color(0xFF1E5EFF),
          tabs: const [
            Tab(text: 'Citas'),
            Tab(text: 'Informes'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E5EFF)))
          : _error != null
              ? Center(child: Text('Error: $_error'))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCitasTab(),
                    _buildInformesTab(),
                  ],
                ),
    );
  }

  Widget _buildCitasTab() {
    if (_citas.isEmpty) {
      return _buildEmptyState('No hay citas registradas');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _citas.length,
      itemBuilder: (context, index) {
        final cita = _citas[index];
        return _buildCitaCard(cita);
      },
    );
  }

  Widget _buildInformesTab() {
    if (_informes.isEmpty) {
      return _buildEmptyState('No hay informes médicos');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _informes.length,
      itemBuilder: (context, index) {
        final informe = _informes[index];
        return _buildInformeCard(informe);
      },
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildCitaCard(Cita cita) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    // Check if report exists for this appointment
    bool hasReport = _informes.any((informe) {
      final informeCitaId = informe['id_cita']?.toString();
      return informeCitaId == cita.id;
    });

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E5EFF).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.calendar_today_outlined,
                  color: Color(0xFF1E5EFF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('dd MMMM yyyy').format(cita.fecha),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${cita.hora} - ${cita.tipo}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[400] : Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusIndicator(cita.estado),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Report Badge or Button
              if (hasReport)
                _buildReportCompleteBadge(cita)
              else if (cita.estado.toLowerCase() == 'completada')
                _buildCreateReportButton(cita)
              else
                const SizedBox.shrink(),

              // Details Button
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AppointmentDetailsScreen(cita: cita),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Ver Detalles'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF1E5EFF),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(String status) {
    Color color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildReportCompleteBadge(Cita cita) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(isDark ? 0.2 : 0.05),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.green.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_outline, size: 14, color: Colors.green),
          const SizedBox(width: 4),
          Text(
            'Informe Completo',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.green[300] : Colors.green[800],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () {
              final informe = _informes.firstWhere((i) => i['id_cita']?.toString() == cita.id, orElse: () => {});
              if (informe.isNotEmpty) {
                try {
                  final int idInforme = informe['id'] ?? informe['id_informe'];
                  ApiService.descargarInformePdf(idInforme);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: Icon(Icons.download, size: 16, color: isDark ? Colors.green[300] : Colors.green[800]),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateReportButton(Cita cita) {
    return SizedBox(
      height: 30,
      child: ElevatedButton.icon(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateReportScreen(
                citaId: cita.id,
                pacienteId: widget.patientId,
                pacienteNombre: widget.patientName,
                fechaCita: DateFormat('dd/MM/yyyy').format(cita.fecha),
                pacienteFoto: cita.pacienteFoto,
              ),
            ),
          );
          if (result == true) _cargarDatos();
        },
        icon: const Icon(Icons.edit_note, size: 14),
        label: const Text('Redactar Informe', style: TextStyle(fontSize: 12)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E5EFF),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }

  Widget _buildInformeCard(Map<String, dynamic> informe) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    final titulo = informe['titulo'] ?? 'Informe Sin Título';
    final fechaRaw = informe['fecha_creacion'] ?? informe['fecha'];
    String fechaStr = '';
    if (fechaRaw != null) {
      try {
        fechaStr = DateFormat('dd MMM yyyy').format(DateTime.parse(fechaRaw));
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFFD97706).withOpacity(0.2)
                  : const Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.article_outlined,
              color: Color(0xFFD97706),
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (fechaStr.isNotEmpty)
                  Text(
                    fechaStr,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[500],
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf,
                size: 20, color: Color(0xFF1E5EFF)),
            onPressed: () {
              try {
                final int idInforme = informe['id'] ?? informe['id_informe'];
                ApiService.descargarInformePdf(idInforme);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error al abrir informe: $e')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _mostrarDocumentacion(BuildContext context, String documentacion) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Try to decode as base64 image
    Widget contenido;
    try {
      // Check if it looks like a base64 image (data:image/... or raw base64)
      String base64Data = documentacion;
      if (documentacion.contains(',')) {
        base64Data = documentacion.split(',').last;
      }
      final bytes = base64Decode(base64Data);
      contenido = InteractiveViewer(
        child: Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                documentacion,
                style: TextStyle(
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
            );
          },
        ),
      );
    } catch (_) {
      // If not an image, show as text
      contenido = Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Text(
            documentacion,
            style: TextStyle(
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ),
      );
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    color: isDark
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFF1E5EFF),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Documentación adjunta',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              child: contenido,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completada':
        return Colors.green;
      case 'programada':
      case 'confirmada':
        return const Color(0xFF1E5EFF);
      case 'cancelada':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
