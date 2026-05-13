import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthAndRedirect();
  }

  void _checkAuthAndRedirect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated) {
        final userType = authProvider.user?.userType;
        if (userType == 'psicologo') {
          Navigator.pushNamedAndRemoveUntil(
              context, '/psychologist-home', (route) => false);
        } else if (userType == 'paciente') {
          Navigator.pushNamedAndRemoveUntil(
              context, '/patient_home', (route) => false);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E5EFF),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E5EFF).withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.psychology,
                            size: 60, color: Colors.white),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'MindConnect',
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E5EFF)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Conecta con profesionales de la salud mental de\nforma segura y eficiente',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 48),
                      _buildFeature(
                        icon: Icons.verified_user,
                        iconColor: const Color(0xFF3B82F6),
                        iconBgColor: isDark
                            ? const Color(0xFF3B82F6).withOpacity(0.2)
                            : const Color(0xFFDBEAFE),
                        title: 'Profesionales Verificados',
                        subtitle:
                            'Todos nuestros psicólogos están acreditados\ny verificados',
                      ),
                      const SizedBox(height: 20),
                      _buildFeature(
                        icon: Icons.calendar_month,
                        iconColor: const Color(0xFF10B981),
                        iconBgColor: isDark
                            ? const Color(0xFF10B981).withOpacity(0.2)
                            : const Color(0xFFD1FAE5),
                        title: 'Agenda Flexible',
                        subtitle: 'Reserva citas según tu disponibilidad',
                      ),
                      const SizedBox(height: 20),
                      _buildFeature(
                        icon: Icons.videocam_outlined,
                        iconColor: const Color(0xFF8B5CF6),
                        iconBgColor: isDark
                            ? const Color(0xFF8B5CF6).withOpacity(0.2)
                            : const Color(0xFFEDE9FE),
                        title: 'Videollamada',
                        subtitle: 'Sesiones online desde cualquier lugar',
                      ),
                      const SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/account-type'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E5EFF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              elevation: 0),
                          child: const Text('Comenzar',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFeature(
      {required IconData icon,
      required Color iconColor,
      required Color iconBgColor,
      required String title,
      required String subtitle}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
              color: iconBgColor, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: iconColor, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface)),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey[600])),
            ],
          ),
        ),
      ],
    );
  }
}
