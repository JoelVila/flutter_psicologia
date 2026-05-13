import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';

class PsychologistOnboardingScreen extends StatefulWidget {
  final bool isEditing;

  const PsychologistOnboardingScreen({super.key, this.isEditing = false});

  @override
  State<PsychologistOnboardingScreen> createState() =>
      _PsychologistOnboardingScreenState();
}

class _PsychologistOnboardingScreenState
    extends State<PsychologistOnboardingScreen> {
  bool _isLoading = false;
  int _maxPacientes = 5;

  // Horario por día: {activo, inicio, fin}
  final Map<String, Map<String, dynamic>> _horario = {
    'lunes': {'activo': true, 'inicio': '09:00', 'fin': '17:00'},
    'martes': {'activo': true, 'inicio': '09:00', 'fin': '17:00'},
    'miercoles': {'activo': true, 'inicio': '09:00', 'fin': '17:00'},
    'jueves': {'activo': true, 'inicio': '09:00', 'fin': '17:00'},
    'viernes': {'activo': true, 'inicio': '09:00', 'fin': '17:00'},
  };

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _cargarHorarioExistente();
    }
  }

  /// Carga el horario existente del perfil del psicólogo
  void _cargarHorarioExistente() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final perfil = authProvider.perfil;
    if (perfil == null) return;

    final horarioData = perfil['horario'];
    if (horarioData != null && horarioData is Map) {
      for (final entry in horarioData.entries) {
        final key = entry.key.toString();
        if (_horario.containsKey(key) && entry.value is Map) {
          final config = entry.value as Map;
          _horario[key] = {
            'activo': config['activo'] ?? false,
            'inicio': config['inicio'] ?? '09:00',
            'fin': config['fin'] ?? '17:00',
          };
        }
      }
    }

    final maxP = perfil['max_pacientes_dia'];
    if (maxP != null && maxP is int) {
      _maxPacientes = maxP;
    }

    setState(() {});
  }

  static const List<String> _horasDisponibles = [
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
  ];

  String _nombreDia(String key) {
    const nombres = {
      'lunes': 'Lunes',
      'martes': 'Martes',
      'miercoles': 'Miércoles',
      'jueves': 'Jueves',
      'viernes': 'Viernes',
    };
    return nombres[key] ?? key;
  }

  int _calcularHoras(String inicio, String fin) {
    final h1 = int.parse(inicio.split(':')[0]);
    final h2 = int.parse(fin.split(':')[0]);
    return h2 - h1;
  }

  Future<void> _guardar() async {
    // Validar que al menos un día esté activo
    final diasActivos = _horario.values.where((d) => d['activo'] == true);
    if (diasActivos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes activar al menos un día'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validar horas
    for (final entry in _horario.entries) {
      if (entry.value['activo'] == true) {
        final horas = _calcularHoras(
          entry.value['inicio'] as String,
          entry.value['fin'] as String,
        );
        if (horas <= 0 || horas > 8) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${_nombreDia(entry.key)}: el horario debe ser entre 1 y 8 horas',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;

      await ApiService.guardarOnboarding(
        token: token,
        horario: _horario,
        maxPacientesDia: _maxPacientes,
      );

      if (mounted) {
        if (widget.isEditing) {
          // Recargar perfil y volver atrás
          await authProvider.obtenerPerfil();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Disponibilidad actualizada correctamente'),
                backgroundColor: Color(0xFF10B981),
              ),
            );
            Navigator.pop(context);
          }
        } else {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/psychologist-home',
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceAll('Exception: ', ''),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardTheme.color,
        elevation: 0,
        automaticallyImplyLeading: widget.isEditing,
        leading: widget.isEditing
            ? IconButton(
                icon: Icon(Icons.arrow_back,
                    color: Theme.of(context).colorScheme.onSurface),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text(
          widget.isEditing ? 'Editar Disponibilidad' : 'Configuración Inicial',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // Header
          Container(
            color: isDark ? const Color(0xFF1E1E2C) : const Color(0xFFEBF0FF),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E5EFF).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.schedule,
                      color: Color(0xFF1E5EFF), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Configura tu disponibilidad',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Horario laboral y máximo de pacientes diarios',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sección Horario
                  Text(
                    'Horario semanal',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Máximo 8 horas por día',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),

                  ..._horario.entries
                      .map((entry) => _buildDayCard(entry.key, entry.value)),

                  const SizedBox(height: 24),

                  // Sección Máximo Pacientes
                  Text(
                    'Máximo de pacientes por día',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildPatientCounter(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Botón guardar
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E5EFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Guardar y Continuar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCard(String dayKey, Map<String, dynamic> config) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activo = config['activo'] as bool;
    final inicio = config['inicio'] as String;
    final fin = config['fin'] as String;
    final horas = activo ? _calcularHoras(inicio, fin) : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262640) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: activo
              ? const Color(0xFF1E5EFF).withOpacity(0.3)
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : const Color(0xFFE5E7EB)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Toggle
              SizedBox(
                height: 28,
                child: Switch(
                  value: activo,
                  onChanged: (v) => setState(() => config['activo'] = v),
                  activeThumbColor: const Color(0xFF1E5EFF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _nombreDia(dayKey),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: activo
                        ? Theme.of(context).colorScheme.onSurface
                        : Colors.grey,
                  ),
                ),
              ),
              if (activo)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: horas > 8
                        ? Colors.red.withOpacity(0.1)
                        : const Color(0xFF1E5EFF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${horas}h',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: horas > 8 ? Colors.red : const Color(0xFF1E5EFF),
                    ),
                  ),
                ),
            ],
          ),
          if (activo) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildTimeDropdown(
                    label: 'Inicio',
                    value: inicio,
                    onChanged: (v) => setState(() => config['inicio'] = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTimeDropdown(
                    label: 'Fin',
                    value: fin,
                    onChanged: (v) => setState(() => config['fin'] = v),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeDropdown({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            items: _horasDisponibles.map((h) {
              return DropdownMenuItem(
                value: h,
                child: Text(h, style: const TextStyle(fontSize: 14)),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPatientCounter() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262640) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: _maxPacientes > 1
                ? () => setState(() => _maxPacientes--)
                : null,
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E5EFF).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.remove, color: Color(0xFF1E5EFF), size: 20),
            ),
          ),
          const SizedBox(width: 20),
          Column(
            children: [
              Text(
                '$_maxPacientes',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                'pacientes máx/día',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          IconButton(
            onPressed: _maxPacientes < 20
                ? () => setState(() => _maxPacientes++)
                : null,
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E5EFF).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Color(0xFF1E5EFF), size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
