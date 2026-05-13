import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/models/psicologo.dart';
import 'package:url_launcher/url_launcher.dart';

class ConsentScreen extends StatefulWidget {
  final Psicologo psicologo;

  const ConsentScreen({super.key, required this.psicologo});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _accepted = false;
  bool _isLoading = false;
  bool _isSigned = false;

  Future<void> _acceptConsent() async {
    if (!_accepted) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;

      await ApiService.aceptarConsentimiento(
        token: token,
        idPsicologo: int.parse(widget.psicologo.id ?? '0'),
      );

      if (mounted) {
        setState(() {
          _isSigned = true;
          _isLoading = false;
        });

        // Esperar un momento para mostrar el éxito y luego volver
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) {
          Navigator.pop(context, true); // true = consentimiento aceptado
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _downloadPdf() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    final url = Uri.parse(ApiService.getConsentimientoPdfUrl(
      int.parse(widget.psicologo.id ?? '0'),
    ));

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Text(
          'Consentimiento Informado',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // Header con info del psicólogo
          Container(
            color: isDark ? const Color(0xFF1E1E2C) : const Color(0xFFF0F4FF),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E5EFF).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shield_outlined, color: Color(0xFF1E5EFF), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Protección de Datos — RGPD',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Para ${widget.psicologo.nombreCompleto}',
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

          // Cuerpo scrollable con las cláusulas
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildClausulaCard(
                    '1. Finalidad del tratamiento',
                    'Los datos personales y de salud proporcionados serán tratados exclusivamente con la finalidad de prestar servicios de atención psicológica.',
                    Icons.medical_services_outlined,
                  ),
                  _buildClausulaCard(
                    '2. Base jurídica',
                    'El tratamiento se basa en el consentimiento explícito del paciente (Art. 6.1.a y Art. 9.2.a del RGPD) y en la necesidad de prestar asistencia sanitaria (Art. 9.2.h del RGPD).',
                    Icons.gavel_outlined,
                  ),
                  _buildClausulaCard(
                    '3. Confidencialidad',
                    'Toda la información compartida durante las sesiones es estrictamente confidencial, sujeta al secreto profesional regulado por el Código Deontológico del Psicólogo.',
                    Icons.lock_outline,
                  ),
                  _buildClausulaCard(
                    '4. Conservación de datos',
                    'Los datos serán conservados durante el período necesario para cumplir con la finalidad para la que fueron recogidos y, como mínimo, durante los plazos legales establecidos.',
                    Icons.storage_outlined,
                  ),
                  _buildClausulaCard(
                    '5. Derechos del paciente',
                    'Puede ejercer sus derechos de acceso, rectificación, supresión, portabilidad, limitación y oposición contactando al profesional.',
                    Icons.person_outline,
                  ),
                  _buildClausulaCard(
                    '6. Revocación',
                    'Puede revocar este consentimiento en cualquier momento, sin que ello afecte a la licitud del tratamiento previo a la revocación.',
                    Icons.undo_outlined,
                  ),
                  _buildClausulaCard(
                    '7. Menores de edad',
                    'En caso de pacientes menores de edad, el consentimiento deberá ser otorgado por sus representantes legales.',
                    Icons.child_care_outlined,
                  ),
                  _buildClausulaCard(
                    '8. Comunicación a terceros',
                    'Los datos no serán cedidos a terceros salvo obligación legal o consentimiento expreso del paciente.',
                    Icons.share_outlined,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Footer con checkbox y botón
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
            child: Column(
              children: [
                // Checkbox
                GestureDetector(
                  onTap: () => setState(() => _accepted = !_accepted),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _accepted ? const Color(0xFF1E5EFF) : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: _accepted ? const Color(0xFF1E5EFF) : Colors.grey,
                            width: 2,
                          ),
                        ),
                        child: _accepted
                            ? const Icon(Icons.check, color: Colors.white, size: 16)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'He leído y acepto las cláusulas del consentimiento informado sobre protección de datos.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Botón
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _accepted && !_isLoading ? _acceptConsent : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isSigned
                          ? const Color(0xFF10B981)
                          : const Color(0xFF1E5EFF),
                      disabledBackgroundColor: isDark
                          ? Colors.grey[800]
                          : Colors.grey[300],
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
                        : _isSigned
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Consentimiento Registrado',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                'Aceptar y Continuar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClausulaCard(String title, String body, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262640) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E5EFF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFF1E5EFF), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
