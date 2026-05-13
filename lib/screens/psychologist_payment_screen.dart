import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';

class PsychologistPaymentScreen extends StatefulWidget {
  final Map<String, dynamic> registrationData;

  const PsychologistPaymentScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<PsychologistPaymentScreen> createState() =>
      _PsychologistPaymentScreenState();
}

class _PsychologistPaymentScreenState extends State<PsychologistPaymentScreen> {
  String _paymentType = 'card'; // 'card' or 'bank'
  final _cardNumberController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountHolderController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // DO NOT initialize Stripe here - wait for user to select payment type
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountHolderController.dispose();
    super.dispose();
  }

  Future<void> _onComplete() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final data = widget.registrationData;

    String? numeroCuenta;
    String? banco;
    String? titular;

    if (_paymentType == 'card') {
      numeroCuenta = _cardNumberController.text.trim();
      if (numeroCuenta.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Por favor, completa los datos de la tarjeta')),
        );
        return;
      }

      // Simple validation - basic card number check
      if (numeroCuenta.length < 13) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Número de tarjeta inválido')),
        );
        return;
      }
    } else {
      numeroCuenta = _accountNumberController.text.trim();
      banco = _bankNameController.text.trim();
      titular = _accountHolderController.text.trim();
    }

    if (!mounted) return;

    final success = await authProvider.registrarPsicologo(
      nombre: data['nombre'] ?? '',
      apellido: data['apellido'] ?? '',
      email: data['email'] ?? '',
      password: data['password'] ?? '',
      numeroLicencia: data['numero_licencia'] ?? '',
      institucion: data['institucion'] ?? '',
      especialidades: (data['especialidades'] as List<dynamic>?)?.cast<int>() ??
          [], // Convertir a List<int>
      telefono: data['telefono'],
      documentoBase64: data['documento_acreditacion'],
      fotoPerfilBase64: data['foto_perfil'],
      precioOnline: (data['precio_online'] as num?)?.toDouble() ?? 0.0,
      numeroCuenta: numeroCuenta,
      banco: banco,
      titularCuenta: titular,
      bio: data['bio'],
      aniosExperiencia: data['anios_experiencia'] as int?,
      verificado: data['verificado'] as int?,
    );

    if (!mounted) return;

    if (success) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/psychologist-onboarding',
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.error ?? 'Error al completar el registro'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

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
                _buildStep(1, 'Tarifas', true, isDone: true),
                Container(
                  width: 60,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                _buildStep(2, 'Pago', true),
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
                      child: Icon(
                        Icons.credit_card,
                        color: Color(0xFF9333EA),
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Método de Cobro',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Indica cómo deseas recibir tus pagos',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color:
                          isDark ? Colors.grey[400] : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 32),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Selecciona el tipo',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card Payment Option
                  _buildPaymentOption(
                    id: 'card',
                    title: 'Tarjeta de Crédito/Débito',
                    subtitle: 'Recibe pagos en tu tarjeta',
                    icon: Icons.credit_card,
                  ),
                  const SizedBox(height: 12),

                  // Bank Account Option
                  _buildPaymentOption(
                    id: 'bank',
                    title: 'Cuenta Bancaria',
                    subtitle: 'Transferencia directa a tu cuenta',
                    icon: Icons.account_balance,
                  ),
                  const SizedBox(height: 32),

                  if (_paymentType == 'card') ...[
                    _buildTextField(
                      label: 'Número de Tarjeta',
                      hint: '1234 5678 9012 3456',
                      controller: _cardNumberController,
                      keyboardType: TextInputType.number,
                      helperText: 'Ingresa los 16 dígitos de tu tarjeta',
                    ),
                  ] else ...[
                    _buildTextField(
                      label: 'Nombre del Banco',
                      hint: 'Ej: Santander',
                      controller: _bankNameController,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Número de Cuenta (IBAN)',
                      hint: 'ES00 0000 0000 0000 0000 0000',
                      controller: _accountNumberController,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      label: 'Titular de la Cuenta',
                      hint: 'Nombre completo',
                      controller: _accountHolderController,
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Info box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFFB45309).withOpacity(0.2)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isDark
                              ? const Color(0xFFD97706).withOpacity(0.5)
                              : const Color(0xFFFEF3C7)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lock,
                            color: Color(0xFFD97706), size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tu información de pago está protegida y encriptada. Solo se utilizará para procesar tus cobros.',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? Colors.amber[200]
                                  : const Color(0xFF92400E),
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

            // Buttons
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        'Atrás',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _onComplete,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF9333EA),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: authProvider.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Completar Configuración',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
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

  Widget _buildPaymentOption({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _paymentType == id;
    return GestureDetector(
      onTap: () => setState(() => _paymentType = id),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF9333EA)
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF9333EA).withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF9333EA)
                      : const Color(0xFFCBD5E1),
                  width: isSelected ? 6 : 2,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Icon(icon,
                color: isSelected
                    ? const Color(0xFF9333EA)
                    : const Color(0xFF64748B),
                size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? (isDark ? Colors.white : const Color(0xFF1E293B))
                          : (isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: isSelected
                          ? const Color(0xFF64748B)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    String? helperText,
    TextInputType? keyboardType,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                color: isDark ? Colors.grey[600] : const Color(0xFF94A3B8),
                fontSize: 15),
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
        if (helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            helperText,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ],
    );
  }
}
