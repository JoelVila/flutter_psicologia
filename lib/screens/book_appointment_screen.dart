import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/psicologo.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/stripe_webview_screen.dart';
import 'package:psicologia_app/screens/consent_screen.dart';
import 'package:psicologia_app/utils/ui_utils.dart';

class BookAppointmentScreen extends StatefulWidget {
  final Psicologo psicologo;
  final bool isIntroSession;

  const BookAppointmentScreen({
    super.key,
    required this.psicologo,
    this.isIntroSession = false,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen>
    with WidgetsBindingObserver {
  int _currentStep = 0;
  String? _lastSessionId;
  String? _lastToken;
  bool _expectingPaymentReturn = false;
  DateTime? _selectedDate;
  String? _selectedTime;
  late String? _selectedSessionType;
  String? _selectedPaymentMethod = 'tarjeta';
  final TextEditingController _motivoController = TextEditingController();
  bool _isFirstTime = true;

  // State for loading availability from API
  bool _isLoadingSlots = false;
  List<String> _availableSlotsFromApi = [];
  Set<String> _bookedSlots = {};
  bool _isDayFull = false;

  // Calendar state
  late DateTime _calendarMonth;
  Set<int> _diasLaborables = {
    1,
    2,
    3,
    4,
    5
  }; // Default Mon-Fri, updated from API
  bool _loadingDiasLaborables = true;

  // Default time slots if not provided by backend
  static const List<String> _defaultTimeSlots = [
    '09:00',
    '10:00',
    '11:00',
    '14:00',
    '15:00',
    '16:00'
  ];

  // Get available time slots - filters out booked slots
  List<String> get _availableTimeSlots {
    final baseSlots = _availableSlotsFromApi.isNotEmpty
        ? _availableSlotsFromApi
        : (widget.psicologo.horariosDisponibles ?? _defaultTimeSlots);

    return baseSlots.where((slot) => !_bookedSlots.contains(slot)).toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedSessionType =
        widget.isIntroSession ? 'intro_30min' : 'videollamada';
    _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
    WidgetsBinding.instance.addObserver(this);
    // Verificar consentimiento y cargar horario del psicólogo
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConsent();
      _loadDiasLaborables();
    });
  }

  /// Carga los días laborables del psicólogo consultando la disponibilidad
  Future<void> _loadDiasLaborables() async {
    try {
      final psicologoId = widget.psicologo.id;
      if (psicologoId == null || psicologoId.isEmpty || psicologoId == '0') {
        setState(() => _loadingDiasLaborables = false);
        return;
      }

      // Consultar cada día de la semana próxima para saber cuáles son laborables
      final now = DateTime.now();
      // Buscar el próximo lunes
      final nextMonday = now.add(Duration(days: (8 - now.weekday) % 7));
      Set<int> activos = {};

      for (int i = 0; i < 5; i++) {
        final testDate = nextMonday.add(Duration(days: i));
        final dateStr =
            '${testDate.year}-${testDate.month.toString().padLeft(2, '0')}-${testDate.day.toString().padLeft(2, '0')}';
        try {
          final result = await ApiService.obtenerDisponibilidad(
            idPsicologo: int.parse(psicologoId),
            fecha: dateStr,
          );
          if (result['dia_laborable'] == true) {
            activos.add(testDate.weekday);
          }
        } catch (_) {
          // Si falla, asumir que sí es laborable
          activos.add(testDate.weekday);
        }
      }

      if (mounted) {
        setState(() {
          _diasLaborables = activos;
          _loadingDiasLaborables = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dias laborables: $e');
      if (mounted) setState(() => _loadingDiasLaborables = false);
    }
  }

  Future<void> _checkConsent() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      final result = await ApiService.checkConsentimiento(
        token: token,
        idPsicologo: int.parse(widget.psicologo.id ?? '0'),
      );

      if (result['tiene_consentimiento'] != true && mounted) {
        final accepted = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ConsentScreen(psicologo: widget.psicologo),
          ),
        );

        if (accepted != true && mounted) {
          // El usuario no aceptó, volver atrás
          Navigator.pop(context);
        }
      }
    } catch (e) {
      // Si falla la verificación, continuar sin bloquear (safety net)
      debugPrint('Error verificando consentimiento: $e');
    }
  }

  @override
  void dispose() {
    _motivoController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _expectingPaymentReturn) {
      _expectingPaymentReturn = false;
      if (_lastSessionId != null && _lastToken != null) {
        _showPaymentVerificationDialog(_lastSessionId, _lastToken!);
      }
    }
  }

  // Load availability from API when date is selected
  Future<void> _loadAvailabilityForDate(DateTime date) async {
    setState(() {
      _isLoadingSlots = true;
      _selectedTime = null;
    });

    try {
      final psicologoId = widget.psicologo.id;
      if (psicologoId == null || psicologoId == '0' || psicologoId.isEmpty) {
        setState(() {
          _availableSlotsFromApi = _defaultTimeSlots;
          _bookedSlots = {};
          _isLoadingSlots = false;
        });
        return;
      }

      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      final result = await ApiService.obtenerDisponibilidad(
        idPsicologo: int.parse(psicologoId),
        fecha: dateStr,
      );

      final bool diaLaborable = result['dia_laborable'] ?? false;
      final List<dynamic> slots = result['slots'] ?? [];
      final List<dynamic> horasOcupadas = result['horas_ocupadas'] ?? [];

      if (!diaLaborable || slots.isEmpty) {
        final bool dayFull = diaLaborable &&
            slots.isEmpty &&
            (result['total_citas_dia'] ?? 0) >=
                (result['max_pacientes_dia'] ?? 99);
        setState(() {
          _availableSlotsFromApi = [];
          _bookedSlots = {};
          _isDayFull = dayFull;
          _isLoadingSlots = false;
        });
        return;
      }

      setState(() {
        _availableSlotsFromApi = slots.map((s) => s.toString()).toList();
        _bookedSlots = horasOcupadas.map((s) => s.toString()).toSet();
        _isDayFull = false;
        _isLoadingSlots = false;
      });
    } catch (e) {
      print('Error loading availability: $e');
      setState(() {
        _availableSlotsFromApi = _defaultTimeSlots;
        _bookedSlots = {};
        _isLoadingSlots = false;
      });
    }
  }

  double get _videollamadaPrice => widget.psicologo.precioVideollamada ?? 60.0;
  double get _introPrice => widget.psicologo.precioSesionIntro ?? 0.0;
  double get _totalPrice =>
      widget.isIntroSession ? _introPrice : _videollamadaPrice;

  bool get _canContinue {
    switch (_currentStep) {
      case 0:
        return _selectedDate != null;
      case 1:
        return _selectedTime != null;
      case 2:
        return _selectedSessionType != null;
      case 3:
        return _selectedPaymentMethod != null;
      default:
        return false;
    }
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() => _currentStep++);
    } else {
      _confirmBooking();
    }
  }

  Future<void> _confirmBooking() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final userId = authProvider.user?.id;

    if (token == null || userId == null || _selectedDate == null) {
      UIUtils.showCustomError(context, 'Error: Datos incompletos');
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF1E5EFF)),
        ),
      );

      if (_totalPrice == 0 || _selectedPaymentMethod != 'tarjeta') {
        // Cita gratuita o método no tarjeta (aunque de momento solo hay tarjeta)
        try {
          final response = await ApiService.agendarCita(
            token: token,
            fecha:
                '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}',
            hora: _selectedTime!,
            idPsicologo: int.parse(widget.psicologo.id ?? '0'),
            tipoCita: _selectedSessionType!,
            precioCita: _totalPrice,
            idEspecialidad: widget.psicologo.especialidadId,
            motivoConsulta: _isFirstTime ? _motivoController.text : null,
          );

          if (mounted) {
            Navigator.pop(context); // Cerrar loading
            _showSuccessDialog();
          }
          return;
        } catch (agendarError) {
          _handleError(agendarError);
          return;
        }
      }

      if (_selectedPaymentMethod == 'tarjeta') {
        try {
          final checkoutResponse = await ApiService.crearCheckoutPago(
            token: token,
            fecha:
                '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}',
            hora: _selectedTime!,
            idPsicologo: int.parse(widget.psicologo.id ?? '0'),
            tipoCita: _selectedSessionType!,
            precioCita: _totalPrice,
            idEspecialidad: widget.psicologo.especialidadId,
            motivoConsulta: _isFirstTime ? _motivoController.text : null,
          );

          if (mounted) {
            Navigator.pop(context);
          }

          final checkoutUrl = checkoutResponse['checkout_url'];
          final sessionId = checkoutResponse['session_id'];
          if (checkoutUrl != null && mounted) {
            // SOLUCIÓN DEFINITIVA: abrir Stripe en WebView DENTRO de la app.
            // Esto evita completamente que Android mate el proceso Flutter
            // al ir al navegador externo.
            final result =
                await Navigator.of(context).push<Map<String, dynamic>>(
              MaterialPageRoute(
                builder: (_) => StripeWebViewScreen(
                  checkoutUrl: checkoutUrl,
                  sessionId: sessionId ?? '',
                ),
              ),
            );

            // El usuario volvió del WebView
            if (!mounted) return;

            if (result != null && result['success'] == true) {
              // Pago exitoso detectado por el WebView
              final returnedSessionId =
                  result['session_id'] as String? ?? sessionId;
              _lastSessionId = returnedSessionId;
              _lastToken = token;
              _showPaymentVerificationDialog(returnedSessionId, token);
            } else if (result != null && result['cancelled'] == true) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pago cancelado. Puedes intentarlo de nuevo.'),
                  backgroundColor: Colors.orange,
                ),
              );
            } else {
              // El usuario cerró el WebView sin completar
              // Guardamos la sesión por si la completó antes de cerrar
              if (sessionId != null) {
                _lastSessionId = sessionId;
                _lastToken = token;
                _showPaymentVerificationDialog(sessionId, token);
              }
            }
          }
        } catch (checkoutError) {
          _handleError(checkoutError);
        }
      }
    } catch (e) {
      _handleError(e);
    }
  }

  void _handleError(dynamic error) {
    if (!mounted) return;

    // Close loading dialog safely
    try {
      Navigator.of(context).pop();
    } catch (_) {}

    String errStr = error.toString();
    // Debug: ver el string real del error
    print('🔴 _handleError raw: $errStr');

    // Limpiar prefijos de Exception anidados
    while (errStr.contains('Exception: ')) {
      errStr = errStr.replaceFirst('Exception: ', '');
    }

    String cleanError = errStr
        .replaceAll('Error al crear checkout de pago: ', '')
        .replaceAll('Error al verificar pago: ', '')
        .replaceAll('Error: ', '');

    print('🔴 _handleError clean: $cleanError');

    if (cleanError.contains('semana')) {
      _showSessionLimitDialog(cleanError);
    } else {
      if (cleanError.contains('SocketException') ||
          cleanError.contains('ClientException') ||
          cleanError.contains('Failed host lookup')) {
        cleanError = 'Error de conexión. Verifica tu internet y vuelve a intentarlo.';
      }
      UIUtils.showCustomError(context, cleanError);
    }
  }

  void _showPaymentVerificationDialog(String? sessionId, String token) {
    bool isVerifying = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.payment, color: Color(0xFF1E5EFF)),
              SizedBox(width: 8),
              Expanded(
                  child:
                      Text('Verificar Pago', style: TextStyle(fontSize: 18))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isVerifying) ...[
                const SizedBox(height: 8),
                const CircularProgressIndicator(color: Color(0xFF1E5EFF)),
                const SizedBox(height: 16),
                const Text('Verificando tu pago...'),
              ] else ...[
                const Icon(Icons.check_circle_outline,
                    color: Color(0xFF10B981), size: 48),
                const SizedBox(height: 16),
                const Text(
                  '¿Has completado el pago en Stripe?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pulsa "Verificar" para confirmar tu cita.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[400]
                          : Colors.grey[600]),
                ),
              ],
            ],
          ),
          actions: isVerifying
              ? []
              : [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancelar',
                        style: TextStyle(color: Colors.grey)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (sessionId == null) return;
                      setDialogState(() => isVerifying = true);

                      try {
                        await ApiService.verificarPagoYCrearCita(
                          token: token,
                          sessionId: sessionId,
                        );
                        if (mounted) {
                          Navigator.pop(dialogContext);
                          _showSuccessDialog();
                        }
                      } catch (e) {
                        final errStr = e.toString();
                        // Retry once on connection errors (ADB tunnel may need a moment)
                        if (errStr.contains('SocketException') ||
                            errStr.contains('Connection refused') ||
                            errStr.contains('Failed host lookup')) {
                          await Future.delayed(const Duration(seconds: 2));
                          try {
                            await ApiService.verificarPagoYCrearCita(
                              token: token,
                              sessionId: sessionId,
                            );
                            if (mounted) {
                              Navigator.pop(dialogContext);
                              _showSuccessDialog();
                            }
                            return;
                          } catch (_) {}
                        }
                        setDialogState(() => isVerifying = false);
                        _handleError(e);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E5EFF),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Verificar',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
        ),
      ),
    );
  }

  void _showSessionLimitDialog(String serverMessage) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.event_busy_rounded,
                  color: Colors.orange,
                  size: 44,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Límite semanal alcanzado',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Solo puedes tener una sesión por semana. '
                'Ya tienes una cita programada para esta semana.',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFF1E5EFF), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Podrás agendar tu próxima sesión la siguiente semana.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E5EFF),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Entendido',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Color(0xFF10B981),
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '¡Cita reservada!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tu cita ha sido confirmada para el ${_formatFullDate(_selectedDate!)} a las $_selectedTime',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[400]
                    : Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E5EFF),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Aceptar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFullDate(DateTime date) {
    const monthNames = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre'
    ];
    return '${date.day} de ${monthNames[date.month - 1]} de ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardTheme.color,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          'Agendar Cita',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildPsychologistHeader(),
          _buildStepIndicator(),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _buildCurrentStep(),
              ),
            ),
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }

  Widget _buildPsychologistHeader() {
    return Container(
      color: Theme.of(context).cardTheme.color,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          _buildProfileAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.psicologo.nombreCompleto,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.psicologo.verificado == true) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified,
                        color: Color(0xFF1E5EFF),
                        size: 18,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Color(0xFFFBBF24), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.psicologo.valoracionMedia?.toStringAsFixed(1) ?? "0.0"} (${widget.psicologo.totalResenas ?? 0} opiniones)',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[400]
                            : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: widget.psicologo.especialidades
                      .take(3)
                      .map((e) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              e,
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar() {
    final backgroundImage =
        ImageHelper.getImageProvider(widget.psicologo.fotoPerfil);

    return CircleAvatar(
      radius: 28,
      backgroundColor:
          Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5),
      backgroundImage: backgroundImage,
      child: backgroundImage == null
          ? Text(
              widget.psicologo.nombreCompleto.isNotEmpty
                  ? widget.psicologo.nombreCompleto[0].toUpperCase()
                  : 'P',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      color: Theme.of(context).cardTheme.color,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          for (int i = 0; i < 3; i++) ...[
            _buildStepDot(i),
            if (i < 2) _buildStepLine(i),
          ],
        ],
      ),
    );
  }

  Widget _buildStepDot(int step) {
    final isActive = step <= _currentStep;

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: isActive
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).cardTheme.color,
        shape: BoxShape.circle,
        border: Border.all(
          color: isActive
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor,
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          '${step + 1}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

  Widget _buildStepLine(int step) {
    final isActive = step < _currentStep;
    return Expanded(
      child: Container(
        height: 2,
        color: isActive
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).dividerColor,
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildDateStep();
      case 1:
        return _buildTimeStep();
      case 2:
        return _buildSummaryStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildDateStep() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selecciona una fecha',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildCalendar(),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    if (_loadingDiasLaborables) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: Color(0xFF1E5EFF)),
        ),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = now.add(const Duration(days: 90));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Nombres en español
    const diasSemana = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    const mesesEsp = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre'
    ];

    // Calcular días del mes
    final firstDayOfMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final lastDayOfMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0);
    // weekday: 1=lunes ... 7=domingo. Offset para grid (lunes=0)
    final startWeekday = (firstDayOfMonth.weekday - 1) % 7;

    return Column(
      children: [
        // Navegación de mes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left,
                  color: Theme.of(context).colorScheme.onSurface),
              onPressed: () {
                final prevMonth =
                    DateTime(_calendarMonth.year, _calendarMonth.month - 1);
                final minMonth = DateTime(now.year, now.month);
                if (!prevMonth.isBefore(minMonth)) {
                  setState(() => _calendarMonth = prevMonth);
                }
              },
            ),
            Text(
              '${mesesEsp[_calendarMonth.month - 1]} ${_calendarMonth.year}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            IconButton(
              icon: Icon(Icons.chevron_right,
                  color: Theme.of(context).colorScheme.onSurface),
              onPressed: () {
                final nextMonth =
                    DateTime(_calendarMonth.year, _calendarMonth.month + 1);
                final maxMonth = DateTime(lastDate.year, lastDate.month);
                if (!nextMonth.isAfter(maxMonth)) {
                  setState(() => _calendarMonth = nextMonth);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Cabecera días de la semana
        Row(
          children: diasSemana.map((d) {
            final idx = diasSemana.indexOf(d);
            final weekday = idx + 1; // 1=lunes...7=domingo
            final isWeekend = weekday >= 6;
            final isNoLaborable =
                !isWeekend && !_diasLaborables.contains(weekday);
            return Expanded(
              child: Center(
                child: Text(
                  d,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: (isWeekend || isNoLaborable)
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: (isWeekend || isNoLaborable)
                        ? (isDark ? Colors.grey[600] : Colors.grey[400])
                        : (isDark ? Colors.grey[400] : Colors.grey[600]),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),

        // Grid de días
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1,
          ),
          itemCount: startWeekday + lastDayOfMonth.day,
          itemBuilder: (context, index) {
            if (index < startWeekday) return const SizedBox();

            final day = index - startWeekday + 1;
            final date =
                DateTime(_calendarMonth.year, _calendarMonth.month, day);
            final isWeekend = date.weekday >= 6;
            final isNoLaborable =
                !isWeekend && !_diasLaborables.contains(date.weekday);
            final isPast = date.isBefore(today);
            final isBeyondLimit = date.isAfter(lastDate);
            final isDisabled =
                isWeekend || isNoLaborable || isPast || isBeyondLimit;
            final isSelected = _selectedDate != null &&
                _selectedDate!.year == date.year &&
                _selectedDate!.month == date.month &&
                _selectedDate!.day == date.day;
            final isToday = date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;

            return GestureDetector(
              onTap: isDisabled
                  ? null
                  : () {
                      setState(() => _selectedDate = date);
                      _loadAvailabilityForDate(date);
                    },
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E5EFF)
                      : isToday
                          ? const Color(0xFF1E5EFF).withOpacity(0.1)
                          : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: (isWeekend || isNoLaborable)
                          ? FontWeight.w800
                          : isSelected
                              ? FontWeight.w700
                              : FontWeight.w400,
                      color: isSelected
                          ? Colors.white
                          : isDisabled
                              ? (isDark ? Colors.grey[700] : Colors.grey[350])
                              : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTimeStep() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selecciona una hora',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoadingSlots)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: Color(0xFF1E5EFF)),
              ),
            )
          else if (_availableTimeSlots.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      _isDayFull ? Icons.person_off : Icons.event_busy,
                      size: 48,
                      color: _isDayFull ? Colors.orange[400] : Colors.grey[400],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isDayFull
                          ? 'El profesional tiene el día completo'
                          : 'No hay horarios disponibles para esta fecha',
                      style: TextStyle(
                        color:
                            _isDayFull ? Colors.orange[700] : Colors.grey[600],
                        fontSize: 14,
                        fontWeight:
                            _isDayFull ? FontWeight.w600 : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_isDayFull) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Ha alcanzado el máximo de pacientes para este día. Por favor, selecciona otra fecha.',
                        style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _availableTimeSlots
                  .map((time) => _buildTimeChip(time))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeChip(String time) {
    final isSelected = _selectedTime == time;
    return GestureDetector(
      onTap: () => setState(() => _selectedTime = time),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.access_time,
              size: 16,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Text(
              time,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionTypeStep() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tipo de sesión',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildSessionTypeCard(
            type: 'videollamada',
            icon: Icons.videocam_outlined,
            title: 'Videollamada',
            subtitle: 'Sesión en vivo por video',
            price: _videollamadaPrice,
            iconColor: const Color(0xFF1E5EFF),
          ),
          const SizedBox(height: 24),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.2)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Importante: ',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                        TextSpan(
                          text:
                              'Esta plataforma NO es un servicio de emergencia.\nSi estás en crisis o peligro inmediato, por favor contacta los servicios de emergencia locales (112) o acude al centro de salud más cercano.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ],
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

  Widget _buildSessionTypeCard({
    required String type,
    required IconData icon,
    required String title,
    required String subtitle,
    required double price,
    required Color iconColor,
  }) {
    final isSelected = _selectedSessionType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedSessionType = type),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (isSelected)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E5EFF),
                  shape: BoxShape.circle,
                ),
              ),
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '€${price.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E5EFF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStep() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color ?? Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resumen de la cita',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildSummaryRow('Fecha:', _formatFullDate(_selectedDate!)),
              _buildSummaryRow('Hora:', _selectedTime!),
              _buildSummaryRow(
                  'Tiempo:', widget.isIntroSession ? '30 min' : '1h'),
              _buildSummaryRow(
                'Modalidad:',
                widget.isIntroSession ? 'Sesión Informativa' : 'Videollamada',
              ),
              const Divider(height: 24),
              _buildSummaryRow(
                'Total:',
                '€${_totalPrice.toStringAsFixed(0)}',
                isBold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color ?? Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Método de pago',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildPaymentOption(
                  'tarjeta', Icons.credit_card, 'Tarjeta de crédito/débito'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // SECCIÓN DE MOTIVO DE CONSULTA (Solo si es primera vez)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color ?? Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '¿Es tu primera cita?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Switch(
                    value: _isFirstTime,
                    onChanged: (val) => setState(() => _isFirstTime = val),
                    activeThumbColor: const Color(0xFF1E5EFF),
                  ),
                ],
              ),
              if (_isFirstTime) ...[
                const SizedBox(height: 12),
                Text(
                  'Motivo de la consulta (Orientativo)',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _motivoController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Cuéntanos brevemente qué te trae por aquí...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                    filled: true,
                    fillColor: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1E5EFF)),
                    ),
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  'Esta información ayudará al profesional a prepararse para tu sesión.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: isBold
                    ? const Color(0xFF1E5EFF)
                    : Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String type, IconData icon, String title) {
    final isSelected = _selectedPaymentMethod == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = type),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (isSelected)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E5EFF),
                  shape: BoxShape.circle,
                ),
              ),
            Icon(icon, color: const Color(0xFF64748B), size: 22),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    final buttonText = _currentStep == 2 ? 'Confirmar y Pagar' : 'Continuar';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _canContinue ? _nextStep : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1E5EFF),
            disabledBackgroundColor: Theme.of(context).dividerColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            buttonText,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _canContinue ? Colors.white : const Color(0xFF94A3B8),
            ),
          ),
        ),
      ),
    );
  }
}
