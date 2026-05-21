import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/theme_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/image_helper.dart';
import 'package:psicologia_app/screens/terms_conditions_screen.dart';
import 'package:psicologia_app/screens/privacy_policy_screen.dart';
import 'package:psicologia_app/screens/legal_notice_screen.dart';
import 'package:psicologia_app/screens/psychologist_onboarding_screen.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:psicologia_app/utils/ui_utils.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  bool _isUploadingPhoto = false;
  Map<String, dynamic>? _perfilData;
  String? _fotoPerfilUrl;
  bool _isOcrProcessing = false;
  final ImagePicker _picker = ImagePicker();
  bool _stripeCompletado = true;

  // Controllers para los campos editables
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _emailController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _fechaNacimientoController = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _linkedinController = TextEditingController();
  bool _ofreceIntro = false;
  final _introPriceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _fechaNacimientoController.dispose();
    _videoUrlController.dispose();
    _linkedinController.dispose();
    _introPriceController.dispose();
    super.dispose();
  }

  Future<void> _subirFoto() async {
    if (_isUploadingPhoto) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final userType = authProvider.user?.userType ?? 'paciente';

    if (token == null) {
      _mostrarError('No autenticado');
      return;
    }

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() => _isUploadingPhoto = true);

      String url;
      final imageBytes = await image.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      if (userType == 'psicologo') {
        url = await ApiService.subirFotoPsicologo(
          token: token,
          filePath: image.path,
        );
      } else {
        url = await ApiService.subirFotoPaciente(
          token: token,
          fotoBase64: base64Image,
        );
      }

      setState(() {
        _fotoPerfilUrl = url;
        _isUploadingPhoto = false;
      });

      await _cargarPerfil();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto actualizada correctamente'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      setState(() => _isUploadingPhoto = false);
      _mostrarError(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _cargarPerfil() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      final perfil = await authProvider.obtenerPerfil();
      if (mounted) {
        setState(() {
          _perfilData = perfil ?? authProvider.perfil;
          _inicializarControllers();
          _isLoading = false;
        });
        _checkStripeStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _perfilData = authProvider.perfil;
          _inicializarControllers();
          _isLoading = false;
        });
        _checkStripeStatus();
      }
    }
  }

  Future<void> _checkStripeStatus() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null || authProvider.user?.userType != 'psicologo') return;

    try {
      final completed =
          await ApiService.getStripeOnboardingStatus(token: token);
      if (mounted) {
        setState(() {
          _stripeCompletado = completed;
        });
      }
    } catch (e) {
      debugPrint('Error checking Stripe status: $e');
    }
  }

  Future<void> _configurarStripe() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token == null) return;

    try {
      final url = await ApiService.getStripeOnboardingUrl(token: token);
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'No se pudo abrir el enlace de Stripe';
      }
    } catch (e) {
      _mostrarError(e.toString());
    }
  }

  void _inicializarControllers() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    final perfil = _perfilData;

    _nombreController.text = perfil?['nombre'] ?? user?.nombre ?? '';
    _apellidoController.text = perfil?['apellido'] ?? '';
    _emailController.text = perfil?['email'] ?? user?.email ?? '';
    _telefonoController.text = perfil?['telefono'] ?? '';
    _fechaNacimientoController.text = perfil?['fecha_nacimiento'] ?? '';
    _videoUrlController.text = perfil?['video_presentacion_url'] ?? '';
    _linkedinController.text = perfil?['linkedin_url'] ?? '';
    final ofreceIntroRaw = perfil?['ofrece_sesion_intro'];
    _ofreceIntro = ofreceIntroRaw == true || ofreceIntroRaw == 1;
    _introPriceController.text =
        (perfil?['precio_sesion_intro'] ?? 0.0).toString();
  }

  Future<void> _guardarPerfil() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      _mostrarError('No autenticado');
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (authProvider.user?.userType == 'psicologo') {
        await ApiService.actualizarPerfilPsicologo(
          token: token,
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          telefono: _telefonoController.text.trim(),
          bio: _perfilData?['bio'],
          aniosExperiencia: _perfilData?['anios_experiencia'],
          precioOnline: _perfilData?['precio_online'],
          videoPresentacionUrl: _videoUrlController.text.trim(),
          linkedinUrl: _linkedinController.text.trim(),
          ofreceSesionIntro: _ofreceIntro,
          precioSesionIntro: 0.0,
        );
      } else {
        await ApiService.actualizarPerfilPaciente(
          token: token,
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          telefono: _telefonoController.text.trim(),
          fechaNacimiento: _fechaNacimientoController.text.trim(),
        );
      }

      await authProvider.obtenerPerfil();

      setState(() {
        _isEditing = false;
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado correctamente'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _mostrarError(e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  Future<void> _verificarConOCR() async {
    if (_isOcrProcessing) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Subir desde Galería (Recomendado)'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Tomar Foto'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image == null) return;

      if (!mounted) return;

      final success = await Navigator.pushNamed(
        context,
        '/ocr-verification',
        arguments: {'document_path': image.path},
      );

      if (success == true) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.obtenerPerfil();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Acreditación verificada con éxito'),
                backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      _mostrarError('Error procesando OCR: $e');
    }
  }

  Future<void> _verificarBiometria() async {
    try {
      if (!mounted) return;
      await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('Paso 1: Foto del DNI'),
                content: const Text(
                    'Por favor, sube una foto clara de tu DNI por la cara frontal desde tu galería. Esta imagen se comparará con tu selfie.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Subir desde Galería',
                          style: TextStyle(fontWeight: FontWeight.bold)))
                ],
              ));

      final XFile? dniImage = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85);
      if (dniImage == null) return;

      if (!mounted) return;
      await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('Paso 2: Selfie'),
                content: const Text(
                    'Ahora, toma un selfie de tu rostro bien iluminado para compararlo con el DNI.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tomar Selfie',
                          style: TextStyle(fontWeight: FontWeight.bold)))
                ],
              ));

      final XFile? selfieImage = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85);
      if (selfieImage == null) return;

      if (!mounted) return;
      final success = await Navigator.pushNamed(
          context, '/biometric-verification',
          arguments: {
            'dni_path': dniImage.path,
            'selfie_path': selfieImage.path,
            'from_profile': true,
          });

      if (success == true) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.obtenerPerfil();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Biometría verificada'),
              backgroundColor: Colors.green));
        }
      }
    } catch (e) {
      _mostrarError('Error biométrico: $e');
    }
  }

  void _mostrarError(String mensaje) {
    if (mounted) {
      UIUtils.showCustomError(context, mensaje);
    }
  }

  void _toggleEditing() {
    if (_isEditing) {
      _inicializarControllers();
    }
    setState(() => _isEditing = !_isEditing);
  }

  Future<void> _toggleOfreceIntroDirectamente(bool value) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) return;

    setState(() => _ofreceIntro = value);

    try {
      await ApiService.actualizarPerfilPsicologo(
        token: token,
        ofreceSesionIntro: value,
      );
      await authProvider.obtenerPerfil();
    } catch (e) {
      setState(() => _ofreceIntro = !value);
      _mostrarError('Error al actualizar: $e');
    }
  }

  ImageProvider? _getProfileImage(Map<String, dynamic>? perfil) {
    if (_fotoPerfilUrl != null && _fotoPerfilUrl!.isNotEmpty) {
      return ImageHelper.getImageProvider(_fotoPerfilUrl);
    }

    final fotoPerfil = perfil?['foto_perfil'];
    return ImageHelper.getImageProvider(fotoPerfil?.toString());
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final perfil = _perfilData ?? authProvider.perfil;

    String nombreCompleto = '';
    if (_isEditing) {
      nombreCompleto =
          '${_nombreController.text} ${_apellidoController.text}'.trim();
    } else if (perfil != null) {
      final nombre = perfil['nombre'] ?? '';
      final apellido = perfil['apellido'] ?? '';
      nombreCompleto = '$nombre $apellido'.trim();
    }
    if (nombreCompleto.isEmpty) {
      nombreCompleto =
          user?.nombre ?? user?.email.split('@').first ?? 'Usuario';
    }

    final userType = user?.userType ?? 'paciente';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mi Perfil',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: _toggleEditing,
              child: Text(
                'Cancelar',
                style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6)),
              ),
            )
          else
            IconButton(
              icon: Icon(Icons.edit_outlined,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
              onPressed: _toggleEditing,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Banner Unificado: Verificación de Identidad (Biometría y OCR)
                  if (userType == 'psicologo' &&
                      (perfil?['verificado'] == 0 ||
                          perfil?['verificado'] == false ||
                          perfil?['verificado'] == null))
                    Builder(builder: (context) {
                      final bool bioVerificado =
                          perfil?['biometrico_verificado'] == 1 ||
                              perfil?['biometrico_verificado'] == true;
                      
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF92400E).withOpacity(0.2)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? const Color(0xFFF59E0B).withOpacity(0.5)
                                  : const Color(0xFFF59E0B)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                    !bioVerificado
                                        ? Icons.face_retouching_natural
                                        : Icons.verified_user_outlined,
                                    color: const Color(0xFFD97706)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    !bioVerificado
                                        ? 'Identidad no verificada. Por favor, realiza el escaneo de tu DNI y tu Selfie.'
                                        : 'Biometría completada. Ahora verifica tu acreditación profesional (Título/Colegiado) para activar tu perfil.',
                                    style: TextStyle(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.amber[200]
                                          : const Color(0xFF92400E),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: !bioVerificado
                                    ? _verificarBiometria
                                    : _verificarConOCR,
                                icon: Icon(
                                    !bioVerificado
                                        ? Icons.camera_front_outlined
                                        : Icons.document_scanner_outlined,
                                    size: 18),
                                label: Text(!bioVerificado
                                    ? 'Verificar Identidad (DNI + Selfie)'
                                    : 'Verificar Acreditación (OCR)'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFD97706),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  // Banner: 100% Verificado
                  if (userType == 'psicologo' &&
                      (perfil?['verificado'] == 1 ||
                          perfil?['verificado'] == true))
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF065F46).withOpacity(0.2)
                            : const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.verified,
                              color: Color(0xFF059669), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Identidad y Acreditación Verificadas',
                            style: TextStyle(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.green[200]
                                  : const Color(0xFF065F46),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Header con foto y nombre
                  Container(
                    width: double.infinity,
                    color: Theme.of(context).colorScheme.surface,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingPhoto ? null : _subirFoto,
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    width: 3,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 50,
                                  backgroundColor: const Color(0xFF64748B),
                                  backgroundImage: _getProfileImage(perfil),
                                  child: _getProfileImage(perfil) == null
                                      ? Text(
                                          nombreCompleto.isNotEmpty
                                              ? nombreCompleto[0].toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: _isUploadingPhoto
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.camera_alt,
                                          color: Colors.white, size: 16),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          nombreCompleto,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          userType == 'paciente' ? 'Paciente' : 'Psicólogo',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tarjeta de Información Personal
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                              Theme.of(context).brightness == Brightness.dark
                                  ? 0.2
                                  : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Información Personal',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildEditableField(
                          label: 'Nombre',
                          controller: _nombreController,
                          icon: Icons.person_outline,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 16),
                        _buildEditableField(
                          label: 'Apellido',
                          controller: _apellidoController,
                          icon: Icons.person_outline,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 16),
                        _buildEditableField(
                          label: 'Correo electrónico',
                          controller: _emailController,
                          icon: Icons.email_outlined,
                          enabled: false,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        _buildPhoneEditableField(),
                        const SizedBox(height: 16),
                        _buildEditableField(
                          label: 'Fecha de nacimiento',
                          controller: _fechaNacimientoController,
                          icon: Icons.calendar_today_outlined,
                          enabled: _isEditing,
                          hint: 'dd/mm/aaaa',
                        ),
                        if (userType == 'psicologo') ...[
                          const SizedBox(height: 16),
                          _buildEditableField(
                            label: 'Video de Presentación (URL YouTube)',
                            controller: _videoUrlController,
                            icon: Icons.video_collection_outlined,
                            enabled: _isEditing,
                            hint: 'https://www.youtube.com/watch?v=...',
                          ),
                          const SizedBox(height: 16),
                          _buildEditableField(
                            label: 'LinkedIn (URL)',
                            controller: _linkedinController,
                            icon: Icons.link,
                            enabled: _isEditing,
                            hint: 'https://linkedin.com/in/tu-perfil',
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (_isEditing) ...[
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _guardarPerfil,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E5EFF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25)),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Text('Guardar Cambios',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16)),
                        ),
                      ),
                    ),
                  ],

                  if (userType == 'psicologo') _buildStripeSection(),

                  if (userType == 'paciente') ...[
                    const SizedBox(height: 16),
                    _buildRecommendationsCard(),
                  ],

                  const SizedBox(height: 16),

                  // Tarjeta Legal
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                              Theme.of(context).brightness == Brightness.dark
                                  ? 0.2
                                  : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Legal',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildLegalItem('Términos y Condiciones'),
                        const SizedBox(height: 12),
                        _buildLegalItem('Política de Privacidad'),
                        const SizedBox(height: 12),
                        _buildLegalItem('Aviso Legal'),
                        const SizedBox(height: 12),
                        _buildLegalItem('Soporte Técnico'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tarjeta de Configuración
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                              Theme.of(context).brightness == Brightness.dark
                                  ? 0.2
                                  : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Configuración',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (userType == 'psicologo') ...[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.schedule,
                                color: Color(0xFF1E5EFF)),
                            title: Text(
                              'Configurar Disponibilidad',
                              style: TextStyle(
                                fontSize: 15,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              'Horario y máximo de pacientes',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.5),
                              ),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                size: 16, color: Color(0xFF94A3B8)),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PsychologistOnboardingScreen(
                                          isEditing: true),
                                ),
                              );
                            },
                          ),
                          Divider(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withOpacity(0.5)),
                          SwitchListTile(
                            title: Text(
                              'Ofrecer Sesión Informativa (30 min)',
                              style: TextStyle(
                                fontSize: 15,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              'Permite a nuevos pacientes agendar una primera charla',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.5),
                              ),
                            ),
                            secondary: const Icon(Icons.info_outline,
                                color: Color(0xFF1E5EFF)),
                            value: _ofreceIntro,
                            onChanged: (value) {
                              if (_isEditing) {
                                setState(() => _ofreceIntro = value);
                              } else {
                                _toggleOfreceIntroDirectamente(value);
                              }
                            },
                            activeThumbColor: const Color(0xFF1E5EFF),
                            contentPadding: EdgeInsets.zero,
                          ),
                          Divider(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withOpacity(0.5)),
                        ],
                        Consumer<ThemeProvider>(
                          builder: (context, themeProvider, child) {
                            return SwitchListTile(
                              title: Text(
                                'Modo Oscuro',
                                style: TextStyle(
                                  fontSize: 15,
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              secondary: Icon(
                                themeProvider.isDarkMode
                                    ? Icons.dark_mode
                                    : Icons.light_mode,
                                color: const Color(0xFF1E5EFF),
                              ),
                              value: themeProvider.isDarkMode,
                              onChanged: (value) {
                                themeProvider.toggleTheme(value);
                              },
                              activeThumbColor: const Color(0xFF1E5EFF),
                              contentPadding: EdgeInsets.zero,
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final authProvider =
                              Provider.of<AuthProvider>(context, listen: false);
                          await authProvider.logout();
                          if (mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                                context, '/', (route) => false);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side:
                              BorderSide(color: Theme.of(context).dividerColor),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25)),
                        ),
                        icon:
                            const Icon(Icons.logout, color: Color(0xFFEF4444)),
                        label: const Text('Cerrar Sesión',
                            style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildStripeSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ??
            (Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1E293B)
                : Colors.white),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pagos y Cuenta Bancaria',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _stripeCompletado
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_rounded,
                color: _stripeCompletado ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _stripeCompletado
                      ? 'Tu cuenta de Stripe está vinculada y activa.'
                      : 'Falta configurar tu cuenta de Stripe para recibir pagos.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _configurarStripe,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(_stripeCompletado
                  ? 'Gestionar cuenta en Stripe'
                  : 'Vincular cuenta de Stripe'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneEditableField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!_isEditing) {
      return _buildEditableField(
        label: 'Teléfono',
        controller: _telefonoController,
        icon: Icons.phone_outlined,
        enabled: false,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Teléfono',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        IntlPhoneField(
          controller: _telefonoController,
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.phone_outlined,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
            hintText: 'Número de teléfono',
            filled: true,
            fillColor:
                isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          initialCountryCode: 'ES',
          languageCode: 'es',
          dropdownTextStyle:
              TextStyle(color: isDark ? Colors.white : Colors.black),
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          pickerDialogStyle: PickerDialogStyle(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            countryCodeStyle:
                TextStyle(color: isDark ? Colors.white : Colors.black),
            countryNameStyle:
                TextStyle(color: isDark ? Colors.white : Colors.black),
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool enabled,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF94A3B8)),
            const SizedBox(width: 12),
            Expanded(
              child: enabled
                  ? TextFormField(
                      controller: controller,
                      keyboardType: keyboardType,
                      style: TextStyle(
                        fontSize: 15,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 0),
                        border: UnderlineInputBorder(
                            borderSide: BorderSide(
                                color: const Color(0xFF1E5EFF)
                                    .withValues(alpha: 0.3))),
                        focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary)),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                                color: const Color(0xFFE2E8F0)
                                    .withValues(alpha: 0.5))),
                      ),
                    )
                  : Text(
                      controller.text.isNotEmpty
                          ? controller.text
                          : hint ?? '-',
                      style: TextStyle(
                        fontSize: 15,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.7),
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegalItem(String text) {
    return InkWell(
      onTap: () {
        if (text == 'Términos y Condiciones') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const TermsConditionsScreen(),
            ),
          );
        } else if (text == 'Política de Privacidad') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PrivacyPolicyScreen(),
            ),
          );
        } else if (text == 'Aviso Legal') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LegalNoticeScreen(),
            ),
          );
        } else if (text == 'Soporte Técnico') {
          Navigator.pushNamed(context, '/support-tickets');
        }
      },
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Color(0xFF1E5EFF)),
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: Color(0xFF94A3B8),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Personalización',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E5EFF).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.psychology, color: Color(0xFF1E5EFF)),
            ),
            title: Text(
              'Repetir Test de Emparejamiento',
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              'Actualiza tus preferencias para encontrar psicólogos',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
            onTap: () => Navigator.pushNamed(context, '/matching-quiz'),
          ),
        ],
      ),
    );
  }
}
