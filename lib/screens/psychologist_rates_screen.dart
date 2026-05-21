import 'package:flutter/material.dart';

class PsychologistRatesScreen extends StatefulWidget {
  final Map<String, dynamic> registrationData;

  const PsychologistRatesScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<PsychologistRatesScreen> createState() =>
      _PsychologistRatesScreenState();
}

class _PsychologistRatesScreenState extends State<PsychologistRatesScreen> {
  final _videoRateController = TextEditingController(text: '60');
  bool _ofreceIntro = false;
  final _introRateController = TextEditingController(text: '0');

  @override
  void dispose() {
    _videoRateController.dispose();
    _introRateController.dispose();
    super.dispose();
  }

  void _onContinue() {
    final updatedData = Map<String, dynamic>.from(widget.registrationData);
    updatedData['precio_online'] =
        double.tryParse(_videoRateController.text) ?? 60.0;
    updatedData['ofrece_sesion_intro'] = _ofreceIntro;
    updatedData['precio_sesion_intro'] =
        double.tryParse(_introRateController.text) ?? 0.0;

    // Mantener campos para compatibilidad
    updatedData['precio_llamada'] = 0.0;
    updatedData['precio_chat'] = 0.0;
    updatedData['precio_chat'] = 0.0;
    updatedData['precio_telefono'] = 0.0;
    updatedData['precio_presencial'] = 0.0; // No se usa

    Navigator.pushNamed(
      context,
      '/psychologist-payment',
      arguments: updatedData,
    );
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
        toolbarHeight: 80,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF4C1D95).withOpacity(0.3)
                    : const Color(0xFFF3E8FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Color(0xFF9333EA),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Configuración Inicial',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Completa tu perfil profesional',
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Progress Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStep(1, 'Tarifas', true),
                Container(
                  width: 60,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF9333EA),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                _buildStep(2, 'Pago', false),
              ],
            ),
            const SizedBox(height: 40),

            // Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark
                    ? Theme.of(context).colorScheme.surface
                    : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0).withOpacity(0.5)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF4C1D95).withOpacity(0.3)
                          : const Color(0xFFF3E8FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        '€',
                        style: TextStyle(
                          fontSize: 32,
                          color: Color(0xFF9333EA),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Define tus Tarifas',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Establece cuánto cobrarás por sesión de 1 hora',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color:
                          isDark ? Colors.grey[400] : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Videollamada
                  _buildRateField(
                    label: 'Videollamada',
                    icon: Icons.videocam_outlined,
                    iconColor: const Color(0xFF9333EA),
                    controller: _videoRateController,
                  ),
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 24),

                  // Sesión Informativa
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 22, color: Color(0xFF1E5EFF)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sesión Informativa (30 min)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Switch(
                        value: _ofreceIntro,
                        onChanged: (val) => setState(() => _ofreceIntro = val),
                        activeThumbColor: const Color(0xFF1E5EFF),
                      ),
                    ],
                  ),
                  if (_ofreceIntro) ...[
                    const SizedBox(height: 16),
                    _buildRateField(
                      label: 'Precio Sesión Informativa',
                      icon: Icons.monetization_on_outlined,
                      iconColor: const Color(0xFF1E5EFF),
                      controller: _introRateController,
                      helperText: 'Establece 0 para que sea gratuita',
                    ),
                  ],
                  const SizedBox(height: 24),

                  const SizedBox(height: 32),

                  // Note box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E3A8A).withOpacity(0.2)
                          : const Color(0xFFF0F7FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isDark
                              ? const Color(0xFF1E40AF).withOpacity(0.5)
                              : const Color(0xFFD1E9FF)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.access_time,
                            color: Color(0xFF3B82F6), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Todas las sesiones tienen una duración estándar de 1 hora. Podrás modificar estas tarifas más adelante en la configuración.',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? Colors.blue[200]
                                  : const Color(0xFF1E40AF),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Continue Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9333EA),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Continuar',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(int number, String label, bool active,
      {bool isDone = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isDone
                ? const Color(0xFF10B981)
                : (active
                    ? const Color(0xFF9333EA)
                    : (isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9))),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : Text(
                    number.toString(),
                    style: TextStyle(
                      fontSize: 14,
                      color: active ? Colors.white : const Color(0xFF94A3B8),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            color: active || isDone
                ? (isDark ? Colors.white : const Color(0xFF1E293B))
                : const Color(0xFF94A3B8),
            fontWeight: active || isDone ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildRateField({
    required String label,
    required IconData icon,
    required Color iconColor,
    required TextEditingController controller,
    String? helperText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '€',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            filled: true,
            fillColor:
                isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          helperText ?? 'Por sesión de 1 hora',
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}
