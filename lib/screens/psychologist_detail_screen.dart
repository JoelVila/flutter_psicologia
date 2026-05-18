import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/psicologo.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/screens/book_appointment_screen.dart';
import 'package:psicologia_app/screens/psychologist_reviews_screen.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/widgets/star_rating.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class PsychologistDetailScreen extends StatefulWidget {
  final Psicologo psicologo;

  const PsychologistDetailScreen({super.key, required this.psicologo});

  @override
  State<PsychologistDetailScreen> createState() => _PsychologistDetailScreenState();
}

class _PsychologistDetailScreenState extends State<PsychologistDetailScreen> {
  YoutubePlayerController? _videoController;
  late Psicologo _psicologoLocal;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _psicologoLocal = widget.psicologo;
    _initVideo();
    // Refrescar al entrar por si acaso
    _refrescarDatos();
  }

  void _initVideo() {
    if (_psicologoLocal.videoPresentacionUrl != null &&
        _psicologoLocal.videoPresentacionUrl!.isNotEmpty) {
      final videoId = YoutubePlayer.convertUrlToId(_psicologoLocal.videoPresentacionUrl!);
      if (videoId != null) {
        _videoController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(
            autoPlay: false,
            mute: false,
          ),
        );
      }
    }
  }

  Future<void> _refrescarDatos() async {
    if (_isLoading) return;
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    
    setState(() => _isLoading = true);
    try {
      final nuevoPsicologo = await ApiService.obtenerDetallePsicologo(
        idPsicologo: int.parse(_psicologoLocal.id!),
        token: token,
      );
      
      if (mounted) {
        setState(() {
          _psicologoLocal = nuevoPsicologo;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error al refrescar datos: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final psicologo = _psicologoLocal;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(psicologo, theme),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(psicologo, theme),
                  _buildSectionTitle('Sobre mí', theme),
                  const SizedBox(height: 12),
                  Text(
                    psicologo.bio ?? 'Sin biografía disponible.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.6,
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildInfoCards(psicologo, theme),
                  const SizedBox(height: 24),
                  _buildSpecialties(psicologo, theme),
                  const SizedBox(height: 24),
                  if (_videoController != null) ...[
                    _buildSectionTitle('Video de Presentación', theme),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: YoutubePlayer(
                        controller: _videoController!,
                        showVideoProgressIndicator: true,
                        progressIndicatorColor: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  if (psicologo.linkedinUrl != null && psicologo.linkedinUrl!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _buildLinkedinButton(psicologo, theme),
                  ],
                  if (psicologo.ofreceSesionIntro == true) ...[
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BookAppointmentScreen(
                              psicologo: psicologo,
                              isIntroSession: true,
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        side: BorderSide(color: theme.colorScheme.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        'Sesión Informativa (30 min) - ${psicologo.precioSesionIntro == 0 ? "GRATIS" : "€${psicologo.precioSesionIntro?.toStringAsFixed(0)}"}',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 100), // Espacio para el botón inferior
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomAction(context, psicologo, theme),
    );
  }

  Widget _buildSliverAppBar(Psicologo psicologo, ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: theme.colorScheme.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (psicologo.fotoPerfil != null)
              Image(
                image: ImageHelper.getImageProvider(psicologo.fotoPerfil)!,
                fit: BoxFit.cover,
              )
            else
              Container(
                color: theme.colorScheme.primary.withOpacity(0.2),
                child: Icon(Icons.person, size: 100, color: theme.colorScheme.primary),
              ),
            // Gradiente para asegurar visibilidad del botón atrás
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black54, Colors.transparent, Colors.transparent, Colors.black54],
                  stops: [0.0, 0.3, 0.7, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Psicologo psicologo, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                psicologo.nombreCompleto,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (psicologo.verificado == true)
              const Icon(Icons.verified, color: Color(0xFF1E5EFF), size: 24),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          psicologo.especialidades.join(' • '),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            StarRating(
              rating: psicologo.valoracionMedia ?? 0.0,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              psicologo.valoracionMedia?.toStringAsFixed(1) ?? '0.0',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        PsychologistReviewsScreen(psicologo: psicologo),
                  ),
                );
                
                // Si el resultado es true, significa que se añadió una reseña
                if (result == true) {
                  _refrescarDatos();
                }
              },
              child: Text(
                '(${psicologo.totalResenas ?? 0} opiniones)',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                  fontSize: 14,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildInfoCards(Psicologo psicologo, ThemeData theme) {
    return Row(
      children: [
        _buildInfoCard(
          Icons.work_history_outlined,
          'Experiencia',
          '${psicologo.aniosExperiencia ?? 0} años',
          theme,
        ),
        const SizedBox(width: 12),
        _buildInfoCard(
          Icons.payments_outlined,
          'Sesión',
          '€${psicologo.precioVideollamada?.toStringAsFixed(0) ?? "80"}',
          theme,
        ),
      ],
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value, ThemeData theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 24),
            const SizedBox(height: 8),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkedinButton(Psicologo psicologo, ThemeData theme) {
    return GestureDetector(
      onTap: () async {
        final uri = Uri.tryParse(psicologo.linkedinUrl!);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0077B5), Color(0xFF005885)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0077B5).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo LinkedIn (cuadrado azul con 'in')
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Center(
                child: Text(
                  'in',
                  style: TextStyle(
                    color: Color(0xFF0077B5),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Ver perfil en LinkedIn',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.open_in_new, color: Colors.white70, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialties(Psicologo psicologo, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Especialidades', theme),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: psicologo.especialidades.map((e) {
            return Chip(
              label: Text(e),
              backgroundColor: theme.colorScheme.primary.withOpacity(0.05),
              side: BorderSide.none,
              labelStyle: TextStyle(color: theme.colorScheme.primary, fontSize: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBottomAction(BuildContext context, Psicologo psicologo, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookAppointmentScreen(psicologo: psicologo),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: const Text(
                'Agendar Cita Completa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
