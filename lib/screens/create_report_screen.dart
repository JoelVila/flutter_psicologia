import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';

import 'package:psicologia_app/services/image_helper.dart';

class CreateReportScreen extends StatefulWidget {
  final String citaId;
  final String pacienteId;
  final String pacienteNombre;
  final String fechaCita;

  final String? pacienteFoto;

  const CreateReportScreen({
    super.key,
    required this.citaId,
    required this.pacienteId,
    required this.pacienteNombre,
    required this.fechaCita,
    this.pacienteFoto,
  });

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _notasController = TextEditingController();
  final _diagnosticoController = TextEditingController();
  final List<TextEditingController> _tareasControllers = [];
  double _progreso = 3.0; // 1 to 5
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Iniciar con un campo de tarea vacío por defecto
    _addTarea();
  }

  void _addTarea() {
    setState(() {
      _tareasControllers.add(TextEditingController());
    });
  }

  void _removeTarea(int index) {
    setState(() {
      _tareasControllers[index].dispose();
      _tareasControllers.removeAt(index);
    });
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _notasController.dispose();
    _diagnosticoController.dispose();
    for (var controller in _tareasControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _guardarInforme() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) throw Exception('No autenticado');

      final pId = int.tryParse(widget.pacienteId);
      final cId = int.tryParse(widget.citaId);

      if (pId == null || cId == null) {
        throw Exception(
            'IDs inválidos: Cita=${widget.citaId}, Paciente=${widget.pacienteId}');
      }

      // Recoger tareas (solo las que no estén vacías)
      final List<String> tareasList = _tareasControllers
          .map((c) => c.text.trim())
          .where((text) => text.isNotEmpty)
          .toList();

      await ApiService.crearInformeSesion(
        token: token,
        idCita: cId,
        idPaciente: pId,
        tituloInforme: _tituloController.text.isNotEmpty 
            ? _tituloController.text.trim() 
            : 'Sin Título',
        notasSesion: _notasController.text,
        diagnostico: _diagnosticoController.text.isNotEmpty
            ? _diagnosticoController.text
            : null,
        evaluacionProgreso: _progreso.toInt(),
        tareas: tareasList,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe guardado correctamente')),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Redactar Informe'),
        elevation: 0,
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        foregroundColor: theme.colorScheme.onSurface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildSectionTitle('Título del informe *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tituloController,
                decoration: _inputDecoration('Ej: Evaluación Inicial'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Este campo es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('Resumen de la Sesión *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notasController,
                maxLines: 5,
                decoration: _inputDecoration(
                    'Resumen de lo hablado y trabajado durante la sesión.'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Este campo es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('Diagnóstico / Impresión Clínica'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _diagnosticoController,
                maxLines: 2,
                decoration: _inputDecoration(
                    'Evolución del diagnóstico o notas clínicas relevantes.'),
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('Evaluación de Progreso (1-5)'),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('1',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Slider(
                      value: _progreso,
                      min: 1,
                      max: 5,
                      divisions: 4,
                      label: _progreso.round().toString(),
                      onChanged: (value) => setState(() => _progreso = value),
                      activeColor: const Color(0xFF1E5EFF),
                    ),
                  ),
                  const Text('5',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle('Tareas para el Paciente'),
                  TextButton.icon(
                    onPressed: _addTarea,
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    label: const Text('Añadir Tarea'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF1E5EFF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._tareasControllers.asMap().entries.map((entry) {
                int idx = entry.key;
                TextEditingController ctrl = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: ctrl,
                          decoration: _inputDecoration(
                              'Ej: Practicar mindfulness 10 min al día'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: Colors.redAccent),
                        onPressed: () => _removeTarea(idx),
                      ),
                    ],
                  ),
                );
              }),
              if (_tareasControllers.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No se han asignado tareas específicas.',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    ),
                  ),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _guardarInforme,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E5EFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'GUARDAR INFORME Y TAREAS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Theme.of(context).colorScheme.surface
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFE0E7FF),
            backgroundImage: ImageHelper.getImageProvider(widget.pacienteFoto),
            child: widget.pacienteFoto == null || widget.pacienteFoto!.isEmpty
                ? Text(
                    widget.pacienteNombre.isNotEmpty
                        ? widget.pacienteNombre[0]
                        : 'P',
                    style: const TextStyle(
                        color: Color(0xFF1E5EFF), fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.pacienteNombre,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                'Cita: ${widget.fechaCita}',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[400]
                      : Colors.grey[600],
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
      hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1E5EFF), width: 2),
      ),
      contentPadding: const EdgeInsets.all(16),
    );
  }
}
