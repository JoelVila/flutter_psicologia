import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';

class PaymentSuccessScreen extends StatefulWidget {
  final String sessionId;

  const PaymentSuccessScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> {
  bool _isCreatingAppointment = true;
  bool _success = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _createAppointmentFromPayment();
  }

  Future<void> _createAppointmentFromPayment() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        setState(() {
          _isCreatingAppointment = false;
          _success = false;
          _errorMessage = 'No se encontró token de autenticación';
        });
        return;
      }

      // Call backend to verify payment and create appointment
      await ApiService.verificarPagoYCrearCita(
        token: token,
        sessionId: widget.sessionId,
      );

      setState(() {
        _isCreatingAppointment = false;
        _success = true;
      });

      // Wait 2 seconds then navigate to home
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/patient_home',
          (route) => false,
        );
      }
    } catch (e) {
      String friendlyMsg = e.toString();
      // Extract meaningful message from exception
      if (friendlyMsg.contains('Pago no completado')) {
        friendlyMsg =
            'El pago no se ha completado aún. Vuelve a intentarlo después de pagar.';
      } else if (friendlyMsg.contains('Error de conexión')) {
        friendlyMsg =
            'No se pudo conectar con el servidor. Comprueba tu conexión.';
      } else if (friendlyMsg.contains('Cita ya creada')) {
        // Actually success - appointment already exists
        setState(() {
          _isCreatingAppointment = false;
          _success = true;
        });
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/patient_home', (route) => false);
        }
        return;
      } else {
        friendlyMsg =
            'Error al confirmar la cita. El pago fue procesado correctamente.';
      }
      setState(() {
        _isCreatingAppointment = false;
        _success = false;
        _errorMessage = friendlyMsg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isCreatingAppointment) ...[
                  const CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFF1E5EFF)),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Procesando pago...',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Estamos creando tu cita',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.grey[400] : Colors.grey,
                    ),
                  ),
                ] else if (_success) ...[
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 60,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '¡Pago exitoso!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tu cita ha sido confirmada',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.grey[400] : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Redirigiendo...',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[500] : Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ] else ...[
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error,
                      color: Colors.red,
                      size: 60,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Error al procesar',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/patient_home',
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E5EFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Volver al inicio'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
