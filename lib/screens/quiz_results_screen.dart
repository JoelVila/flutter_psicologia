import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/psicologo.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/psychologist_detail_screen.dart';
import 'package:psicologia_app/widgets/star_rating.dart';
import 'package:psicologia_app/utils/ui_utils.dart';

class QuizResultsScreen extends StatefulWidget {
  final String areaApoyo;
  const QuizResultsScreen({super.key, required this.areaApoyo});

  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  bool _isLoading = true;
  List<Psicologo> _matches = [];
  String? _error;
  Map<String, String> _especialidadesMap = {};

  @override
  void initState() {
    super.initState();
    _inicializarDatos();
  }

  Future<void> _inicializarDatos() async {
    await _cargarEspecialidades();
    await _cargarMatches();
  }

  Future<void> _cargarEspecialidades() async {
    try {
      final especialidades = await ApiService.getEspecialidades();
      if (!mounted) return;
      setState(() {
        _especialidadesMap = {
          for (var e in especialidades)
            e['id'].toString(): e['nombre'] as String
        };
      });
    } catch (e) {
      debugPrint('Error cargando especialidades: $e');
    }
  }

  void _convertirEspecialidadesANombres(Psicologo psicologo) {
    if (_especialidadesMap.isEmpty) return;
    List<String> nombresEspecialidades = [];
    for (var esp in psicologo.especialidades) {
      if (_especialidadesMap.containsKey(esp.toString())) {
        nombresEspecialidades.add(_especialidadesMap[esp.toString()]!);
      } else {
        nombresEspecialidades.add(esp.toString());
      }
    }
    psicologo.especialidades.clear();
    psicologo.especialidades.addAll(nombresEspecialidades);
  }

  Future<void> _cargarMatches() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) return;

    try {
      final psicologos = await ApiService.buscarPsicologos(token: token);

      // Convertir especialidades a nombres
      for (var p in psicologos) {
        _convertirEspecialidadesANombres(p);
      }

      // Filtrar por el área de apoyo seleccionada
      var filtered = psicologos.where((p) {
        if (widget.areaApoyo == 'Otros' ||
            widget.areaApoyo == 'Psicología General') {
          return true;
        }
        return p.especialidades.any(
            (e) => e.toLowerCase().contains(widget.areaApoyo.toLowerCase()));
      }).toList();

      // Si no hay resultados exactos, mostrar los mejores valorados como sugerencia
      if (filtered.isEmpty) {
        filtered = List.from(psicologos);
      }

      // Ordenar por valoración
      filtered.sort(
          (a, b) => (b.valoracionMedia ?? 0).compareTo(a.valoracionMedia ?? 0));

      if (mounted) {
        setState(() {
          _matches = filtered.take(3).toList(); // Mostrar los 3 mejores
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final errStr = e.toString();
        String errorMsg = errStr;
        if (errStr.contains('SocketException') ||
            errStr.contains('ClientException') ||
            errStr.contains('Failed host lookup')) {
          errorMsg =
              'No se pudo conectar con el servidor. Por favor, comprueba tu conexión a internet.';
        }

        UIUtils.showCustomError(context, errorMsg);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon:
              Icon(Icons.close, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Tus Matches Ideales',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '¡Buenas noticias!',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hemos encontrado ${_matches.length} psicólogos que encajan perfectamente con lo que buscas en el área de ${widget.areaApoyo}.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 32),
                      ..._matches.map((p) => _buildMatchCard(p)),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFF1E5EFF)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          child: const Text('Ver todos los psicólogos'),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildMatchCard(Psicologo p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: const Color(0xFF1E5EFF).withOpacity(0.2), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E5EFF).withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundImage: ImageHelper.getImageProvider(p.fotoPerfil),
                child: p.fotoPerfil == null ? Text(p.nombreCompleto[0]) : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.nombreCompleto,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.especialidades.take(2).join(', '),
                      style: const TextStyle(
                          color: Color(0xFF1E5EFF),
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        StarRating(rating: p.valoracionMedia ?? 0, size: 16),
                        const SizedBox(width: 4),
                        Text(p.valoracionMedia?.toStringAsFixed(1) ?? '0.0',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            p.bio ?? 'Psicólogo experto en terapia personalizada...',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey[600], height: 1.5),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        PsychologistDetailScreen(psicologo: p)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E5EFF),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Ver Perfil Completo',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
