import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:psicologia_app/widgets/star_rating.dart';
import 'package:image_picker/image_picker.dart';
import 'package:psicologia_app/screens/stripe_webview_screen.dart';
import 'dart:io';
import 'package:psicologia_app/utils/ui_utils.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  final Cita cita;

  const AppointmentDetailsScreen({super.key, required this.cita});

  @override
  State<AppointmentDetailsScreen> createState() =>
      _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  bool _isCancelling = false;
  bool _isProcessingPayment = false;
  String? _enlaceMeet;

  @override
  void initState() {
    super.initState();
    _enlaceMeet = widget.cita.enlaceMeet;
  }

  ImageProvider? _getProfileImage(String? foto) {
    return ImageHelper.getImageProvider(foto);
  }

  String _getMonthName(int month) {
    const months = [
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
    return months[month - 1];
  }

  String _getDayName(int weekday) {
    const days = [
      'lunes',
      'martes',
      'miércoles',
      'jueves',
      'viernes',
      'sábado',
      'domingo'
    ];
    return days[weekday - 1];
  }

  Future<void> _cancelarCita() async {
    String? motivoSeleccionado;
    final detallesController = TextEditingController();
    String? documentoBase64;
    String? documentoNombre;

    final confirm = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40, height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.cancel_outlined, color: Color(0xFFEF4444), size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Cancelar Cita',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Banner de política de reembolso
                    Builder(builder: (context) {
                      DateTime momentoCita = widget.cita.fecha;
                      try {
                        final partes = widget.cita.hora.split(':');
                        momentoCita = DateTime(
                          widget.cita.fecha.year,
                          widget.cita.fecha.month,
                          widget.cita.fecha.day,
                          int.parse(partes[0]),
                          int.parse(partes[1]),
                        );
                      } catch (_) {}

                      final ahora = DateTime.now();
                      final diferencia = momentoCita.difference(ahora);
                      final tienePenalizacion = diferencia.inHours < 24;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tienePenalizacion
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: tienePenalizacion
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFF86EFAC),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              tienePenalizacion ? Icons.warning_amber_rounded : Icons.info_outline,
                              color: tienePenalizacion ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tienePenalizacion ? 'Penalización del 30%' : 'Reembolso del 100%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: tienePenalizacion ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                                    ),
                                  ),
                                  Text(
                                    tienePenalizacion
                                        ? 'Al cancelar con menos de 24h, se te devolverá el 70% (${(widget.cita.precio * 0.7).toStringAsFixed(2)}€).'
                                        : 'Se te devolverá el importe íntegro (${widget.cita.precio.toStringAsFixed(2)}€).',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: tienePenalizacion ? const Color(0xFF7F1D1D) : const Color(0xFF14532D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                    Text(
                      'Motivo de cancelación *',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF262640) : const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: DropdownButton<String>(
                        value: motivoSeleccionado,
                        isExpanded: true,
                        underline: const SizedBox(),
                        hint: Text('Selecciona un motivo',
                            style: TextStyle(color: Colors.grey[500])),
                        dropdownColor: isDark ? const Color(0xFF262640) : Colors.white,
                        items: const [
                          DropdownMenuItem(value: 'Motivo personal', child: Text('Motivo personal')),
                          DropdownMenuItem(value: 'Problema de salud', child: Text('Problema de salud')),
                          DropdownMenuItem(value: 'Conflicto de horario', child: Text('Conflicto de horario')),
                          DropdownMenuItem(value: 'Emergencia', child: Text('Emergencia')),
                          DropdownMenuItem(value: 'Otro', child: Text('Otro')),
                        ],
                        onChanged: (v) => setModalState(() => motivoSeleccionado = v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Detalles adicionales (opcional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: detallesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Escribe aquí si deseas dar más información...',
                        hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF262640) : const Color(0xFFF8F9FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Adjuntar documentación (opcional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ej: justificante médico, documento acreditativo...',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1200,
                          maxHeight: 1200,
                          imageQuality: 80,
                        );
                        if (image != null) {
                          final bytes = await File(image.path).readAsBytes();
                          setModalState(() {
                            documentoBase64 = base64Encode(bytes);
                            documentoNombre = image.name;
                          });
                        }
                      },
                      icon: Icon(
                        documentoNombre != null ? Icons.check_circle : Icons.attach_file,
                        color: documentoNombre != null ? const Color(0xFF10B981) : const Color(0xFF1E5EFF),
                      ),
                      label: Text(
                        documentoNombre ?? 'Seleccionar archivo',
                        style: TextStyle(
                          color: documentoNombre != null
                              ? const Color(0xFF10B981)
                              : const Color(0xFF1E5EFF),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: documentoNombre != null
                              ? const Color(0xFF10B981)
                              : Theme.of(context).dividerColor,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    if (documentoNombre != null) ...[
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => setModalState(() {
                          documentoBase64 = null;
                          documentoNombre = null;
                        }),
                        child: Text('Eliminar archivo',
                            style: TextStyle(fontSize: 12, color: Colors.red[400])),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: Theme.of(context).dividerColor),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text('Volver',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: motivoSeleccionado == null
                                ? null
                                : () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                              disabledBackgroundColor: Colors.grey[300],
                            ),
                            child: const Text('Cancelar Cita',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirm != true) return;

    String motivoFinal = motivoSeleccionado ?? '';
    if (detallesController.text.trim().isNotEmpty) {
      motivoFinal += ': ${detallesController.text.trim()}';
    }

    setState(() => _isCancelling = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) throw Exception('No autenticado');

      await ApiService.actualizarCita(
        token: token,
        idCita: widget.cita.id,
        estado: 'cancelada',
        motivoCancelacion: motivoFinal,
        documentacionCancelacion: documentoBase64,
      );

      if (mounted) {
        UIUtils.showCustomError(context, 'Cita cancelada correctamente');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        UIUtils.showCustomError(context, 'Error: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  Future<void> _editarEnlaceMeet() async {
    final controller =
        TextEditingController(text: _enlaceMeet ?? widget.cita.enlaceMeet);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Enlace Videollamada'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Enlace de la reunión',
            hintText: 'https://meet.jit.si/...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final token = authProvider.token;
        if (token == null) throw Exception('No autenticado');

        await ApiService.actualizarCita(
          token: token,
          idCita: widget.cita.id,
          enlaceMeet: controller.text,
        );

        if (mounted) {
          setState(() {
            _enlaceMeet = controller.text;
          });
          UIUtils.showCustomError(context, 'Enlace actualizado correctamente');
        }
      } catch (e) {
        if (mounted) {
          UIUtils.showCustomError(context, 'Error: $e');
        }
      }
    }
  }

  Future<void> _pagarCita() async {
    setState(() => _isProcessingPayment = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('No autenticado');

      final result = await ApiService.reintentarPagoCita(
        token: token,
        idCita: widget.cita.id,
      );

      final checkoutUrl = result['checkout_url'];
      final sessionId = result['session_id'];

      if (mounted) {
        final paymentResult = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StripeWebViewScreen(
              checkoutUrl: checkoutUrl,
              sessionId: sessionId,
            ),
          ),
        );

        if (paymentResult != null && paymentResult is Map ? paymentResult['success'] == true : paymentResult == true) {
          if (mounted) {
            _showPaymentVerificationDialog(sessionId, token);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        UIUtils.showCustomError(context, 'Error al procesar el pago: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingPayment = false);
      }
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
                          // El pago y la cita se han confirmado. Volvemos al home refrescando
                          Navigator.pop(context, true);
                        }
                      } catch (e) {
                        final errStr = e.toString();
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
                              Navigator.pop(context, true);
                            }
                            return;
                          } catch (_) {}
                        }
                        setDialogState(() => isVerifying = false);
                        if (mounted) {
                          UIUtils.showCustomError(
                            context,
                            'No se pudo verificar el pago: $e'
                                .replaceAll('Exception: ', ''),
                          );
                        }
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

  @override
  Widget build(BuildContext context) {
    final cita = widget.cita;
    final authProvider = Provider.of<AuthProvider>(context);

    final isPsicologo = authProvider.user?.userType == 'psicologo';
    final isPaciente = authProvider.user?.userType == 'paciente';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fotoMostrar = isPsicologo
        ? _getProfileImage(cita.pacienteFoto)
        : _getProfileImage(cita.psicologoFoto);
    final nombreMostrar =
        isPsicologo ? cita.pacienteNombre : cita.psicologoNombre;
    final inicialMostrar =
        nombreMostrar.isNotEmpty ? nombreMostrar[0].toUpperCase() : 'U';

    final fechaFormateada =
        '${_getDayName(cita.fecha.weekday)}, ${cita.fecha.day} de ${_getMonthName(cita.fecha.month)} de ${cita.fecha.year}';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Detalles de la Cita',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            Divider(height: 1, color: Theme.of(context).dividerColor),
            const SizedBox(height: 24),

            _buildCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: const Color(0xFFE0E7FF),
                    backgroundImage: fotoMostrar,
                    child: fotoMostrar == null
                        ? Text(
                            inicialMostrar,
                            style: TextStyle(
                                fontSize: 24,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                nombreMostrar,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!isPsicologo) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.check_circle,
                                  color: Color(0xFF1E5EFF), size: 18),
                            ],
                          ],
                        ),
                        if (!isPsicologo) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              StarRating(
                                rating: cita.valoracionMedia ?? 0.0,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                cita.valoracionMedia?.toStringAsFixed(1) ??
                                    '0.0',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface),
                              ),
                              Text(
                                ' (${cita.totalResenas ?? 0} opiniones)',
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[500]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildTag('Ansiedad'),
                              const SizedBox(width: 8),
                              _buildTag('Depresión'),
                            ],
                          ),
                        ] else ...[
                          const SizedBox(height: 4),
                          Text(
                            'Información del Paciente',
                            style: TextStyle(
                              color:
                                  isDark ? Colors.grey[400] : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Información de la Cita
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Información de la Cita',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildInfoRow(Icons.calendar_today_outlined, fechaFormateada),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.access_time, cita.hora),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                    Icons.videocam_outlined,
                    'Videollamada',
                    color: const Color(0xFF9333EA),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.euro_symbol, '${cita.precio.toInt()}'),
                  const SizedBox(height: 20),
                  Divider(color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  _buildStatusBadge(cita.estado),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Motivo Orientativo (si es primera vez)
            if (cita.motivoConsulta != null && cita.motivoConsulta!.isNotEmpty) ...[
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: Color(0xFF1E5EFF), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Motivo de Consulta',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cita.motivoConsulta!,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.grey[400] : Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Notas
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.cita.motivo.isNotEmpty
                        ? widget.cita.motivo
                        : 'No hay notas para esta cita.',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            // Info de cancelación (si aplica)
            if (cita.estado.toLowerCase() == 'cancelada' &&
                cita.motivoCancelacion != null &&
                cita.motivoCancelacion!.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cancel_outlined,
                            color: Color(0xFFEF4444), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Motivo de Cancelación',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cita.motivoCancelacion!,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.grey[400] : Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                    if (cita.documentacionCancelacion != null &&
                        cita.documentacionCancelacion!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Divider(color: Theme.of(context).dividerColor),
                      const SizedBox(height: 12),
                      const Text(
                        'Documentación adjunta',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          // Mostrar imagen a pantalla completa
                          showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              backgroundColor: Colors.transparent,
                              insetPadding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Align(
                                    alignment: Alignment.topRight,
                                    child: IconButton(
                                      onPressed: () => Navigator.pop(context),
                                      icon: const Icon(Icons.close,
                                          color: Colors.white, size: 30),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.memory(
                                      base64Decode(
                                          cita.documentacionCancelacion!),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Container(
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: Theme.of(context).dividerColor),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.memory(
                                  base64Decode(cita.documentacionCancelacion!),
                                  fit: BoxFit.cover,
                                ),
                                Container(
                                  color: Colors.black.withOpacity(0.3),
                                  child: const Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.zoom_in,
                                            color: Colors.white, size: 20),
                                        SizedBox(width: 6),
                                        Text(
                                          'Pulsa para ampliar',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            if (isPsicologo && widget.cita.tipo == 'videollamada') ...[
              const SizedBox(height: 20),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Enlace de Videollamada',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        IconButton(
                          onPressed: _editarEnlaceMeet,
                          icon: const Icon(Icons.edit,
                              size: 20, color: Color(0xFF1E5EFF)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _enlaceMeet != null && _enlaceMeet!.isNotEmpty
                          ? _enlaceMeet!
                          : 'No asignado. Pulsa el lápiz para añadir un enlace.',
                      style: TextStyle(
                        fontSize: 14,
                        color: _enlaceMeet != null && _enlaceMeet!.isNotEmpty
                            ? const Color(0xFF1E5EFF)
                            : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        decoration:
                            _enlaceMeet != null && _enlaceMeet!.isNotEmpty
                                ? TextDecoration.underline
                                : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Advertencia
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.light
                    ? const Color(0xFFEFF6FF)
                    : Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Recuerda que esta plataforma no es un servicio de emergencia. En caso de crisis, contacta los servicios de emergencia locales.',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.7),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: Container(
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cita.estado.toLowerCase().trim() != 'cancelada' && 
                cita.estado.toLowerCase().trim() != 'completada' &&
                cita.estado.toLowerCase().trim() != 'pendiente_pago' &&
                cita.estado.toLowerCase().trim() != 'pendiente')
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    String finalUrl = _enlaceMeet ?? '';

                    if (finalUrl.isEmpty) {
                      finalUrl =
                          'https://meet.jit.si/MindConnect_Appt_${cita.id}';
                    }

                    if (finalUrl.isNotEmpty) {
                      final url = Uri.parse(finalUrl);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url,
                            mode: LaunchMode.externalApplication);
                      } else {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'No se puede abrir el enlace de la videollamada')),
                          );
                        }
                      }
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'El enlace de la videollamada aún no está disponible')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E5EFF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.videocam),
                  label: const Text(
                    'Iniciar Videollamada',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (isPsicologo && cita.estado.toLowerCase().trim() == 'confirmada') ...[
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isCancelling
                      ? null
                      : () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Finalizar Sesión'),
                              content: const Text(
                                  '¿Estás seguro de que quieres marcar esta sesión como completada?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('No'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Sí, finalizar'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            setState(() => _isCancelling = true);
                            try {
                              final token =
                                  Provider.of<AuthProvider>(context, listen: false)
                                      .token;
                              await ApiService.actualizarCita(
                                token: token!,
                                idCita: widget.cita.id,
                                estado: 'completada',
                              );
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Sesión finalizada con éxito')),
                                );
                                Navigator.pop(context, true);
                              }
                            } catch (e) {
                              if (mounted) {
                                UIUtils.showCustomError(context, 'Error: $e');
                              }
                            } finally {
                              if (mounted) setState(() => _isCancelling = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Finalizar Sesión',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.cita.estado == 'completada' && isPaciente)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _mostrarDialogoValoracion,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.star),
                    label: const Text(
                      'Valorar Sesión',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ),
            if (widget.cita.estado == 'pendiente_pago' && isPaciente)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessingPayment ? null : _pagarCita,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    icon: _isProcessingPayment
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.payment),
                    label: const Text(
                      'Pagar Sesión',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ),
            if (cita.estado.toLowerCase().trim() != 'cancelada' && 
                cita.estado.toLowerCase().trim() != 'completada')
              SizedBox(
                width: double.infinity,
                height: 52,
                child: TextButton(
                  onPressed: _isCancelling ? null : _cancelarCita,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                  child: _isCancelling
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.red))
                      : const Text(
                          'Cancelar Cita',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                ),
              ),
          ],
        ),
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
          title: const Text('Valorar Sesión'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Qué te ha parecido la sesión?'),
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
                    idPsicologo: int.parse(widget.cita.psicologoId),
                    puntuacion: localRating,
                    comentario: commentController.text,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    UIUtils.showCustomError(context, '¡Gracias por tu valoración!');
                    Navigator.pop(context, true);
                  }
                } catch (e) {
                  if (mounted) {
                    UIUtils.showCustomError(context, 'Error: $e');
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

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, {Color? color}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon,
            size: 22,
            color:
                color ?? (isDark ? Colors.grey[400] : const Color(0xFF64748B))),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              color: color ?? Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String estado) {
    final color = _getStatusColor(estado);
    final text = _getStatusText(estado);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String estado) {
    switch (estado.toLowerCase().trim()) {
      case 'confirmada':
        return const Color(0xFF10B981);
      case 'pendiente':
      case 'pendiente_pago':
        return const Color(0xFFF59E0B);
      case 'cancelada':
        return const Color(0xFFEF4444);
      case 'completada':
        return const Color(0xFF1E5EFF);
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String estado) {
    switch (estado.toLowerCase().trim()) {
      case 'confirmada':
        return 'Confirmada';
      case 'pendiente':
        return 'Pendiente';
      case 'pendiente_pago':
        return 'Pendiente de Pago';
      case 'cancelada':
        return 'Cancelada';
      case 'completada':
        return 'Completada';
      default:
        return estado;
    }
  }
}
