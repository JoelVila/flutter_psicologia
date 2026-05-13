import 'package:flutter/material.dart';
import 'package:psicologia_app/models/psicologo.dart';
import 'package:psicologia_app/models/resena.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/widgets/star_rating.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PsychologistReviewsScreen extends StatefulWidget {
  final Psicologo psicologo;

  const PsychologistReviewsScreen({super.key, required this.psicologo});

  @override
  State<PsychologistReviewsScreen> createState() => _PsychologistReviewsScreenState();
}

class _PsychologistReviewsScreenState extends State<PsychologistReviewsScreen> {
  bool _isLoading = true;
  List<Resena> _resenas = [];
  Map<String, dynamic> _stats = {};
  String _sortBy = 'newest';
  bool _haCambiado = false;

  @override
  void initState() {
    super.initState();
    _cargarResenas();
  }

  Future<void> _cargarResenas() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.obtenerResenasPsicologo(
        idPsicologo: int.parse(widget.psicologo.id!),
        sortBy: _sortBy,
      );
      if (mounted) {
        setState(() {
          _resenas = (data['resenas'] as List).map((j) => Resena.fromJson(j)).toList();
          _stats = data['estadisticas'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final errorMsg = e.toString().replaceFirst('Exception: ', '').replaceFirst('Error: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $errorMsg')),
        );
      }
    }
  }

  void _mostrarAvisoElegibilidad(String mensaje) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            const Text('Aviso'),
          ],
        ),
        content: Text(
          mensaje,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _mostrarDialogoValoracion() {
    int localRating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Valorar Psicólogo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Qué te ha parecido el profesional?'),
              const SizedBox(height: 16),
              StarRating(
                rating: localRating.toDouble(),
                size: 40,
                onRatingChanged: (rating) {
                  setDialogState(() => localRating = rating);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Escribe un comentario (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                final token = authProvider.token;
                if (token == null) return;

                try {
                  await ApiService.enviarResena(
                    token: token,
                    idPsicologo: int.parse(widget.psicologo.id!),
                    puntuacion: localRating,
                    comentario: commentController.text,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('¡Gracias por tu valoración!')),
                    );
                    setState(() => _haCambiado = true);
                    _cargarResenas();
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context); // Cerrar diálogo de valoración
                    final errorMsg = e.toString().replaceFirst('Exception: ', '').replaceFirst('Error: ', '');
                    _mostrarAvisoElegibilidad(errorMsg);
                  }
                }
              },
              child: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authProvider = Provider.of<AuthProvider>(context);
    final isPaciente = authProvider.user?.userType == 'paciente';

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Valoraciones'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _haCambiado),
          ),
          actions: [
            if (isPaciente)
              TextButton.icon(
                onPressed: _mostrarDialogoValoracion,
                icon: const Icon(Icons.star, color: Colors.amber, size: 20),
                label: const Text('Valorar', style: TextStyle(color: Colors.amber)),
              ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.sort_rounded),
              onSelected: (val) {
                setState(() => _sortBy = val);
                _cargarResenas();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'newest', child: Text('Más recientes')),
                const PopupMenuItem(value: 'rating_desc', child: Text('Mejor valoradas')),
                const PopupMenuItem(value: 'rating_asc', child: Text('Peor valoradas')),
              ],
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _cargarResenas,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHeader(isDark),
                    ),
                    if (_resenas.isEmpty)
                      const SliverFillRemaining(
                        child: Center(
                          child: Text('Aún no hay valoraciones para este psicólogo.'),
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildResenaCard(_resenas[index], isDark),
                          childCount: _resenas.length,
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    final media = _stats['puntuacion_media'] ?? 0.0;
    final total = _stats['total_resenas'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                media.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StarRating(rating: media, size: 24),
                  const SizedBox(height: 4),
                  Text(
                    '$total opiniones',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResenaCard(Resena resena, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                resena.pacienteNombre,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(
                DateFormat('dd MMM yyyy').format(resena.fecha),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StarRating(rating: resena.puntuacion.toDouble(), size: 16),
          if (resena.comentario.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              resena.comentario,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: isDark ? Colors.grey[300] : Colors.grey[800],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
