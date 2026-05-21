import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:psicologia_app/utils/ui_utils.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _edadController = TextEditingController();
  final _dniNifController = TextEditingController();
  final _fechaNacimientoController = TextEditingController();

  // Campos específicos para psicólogo
  final _licenciaController = TextEditingController();
  final _institucionController = TextEditingController();
  final _experienciaController = TextEditingController();
  final _bioController = TextEditingController();
  final _especialidadSearchController = TextEditingController();
  final _linkedinController = TextEditingController();
  final String _especialidadSearchQuery = '';

  // Lista de especialidades (se cargan desde el backend)
  List<Map<String, dynamic>> _especialidadesDisponibles = [];
  bool _loadingEspecialidades = true;
  final Map<int, String> _especialidadesSeleccionadas = {};

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _userType = 'paciente';
  bool _isOcrProcessing = false;
  bool _isRegistering = false;
  String? _ocrDniResult;
  bool _isVerified = false;
  File? _documentFile;
  String? _documentBase64;
  File? _dniFile;
  String? _dniBase64;
  File? _selfieFile;
  String? _selfieBase64;
  File? _profileImageFile;
  String? _profileImageBase64;

  @override
  void initState() {
    super.initState();
    _cargarEspecialidades();
  }

  Future<void> _cargarEspecialidades() async {
    try {
      final especialidades = await ApiService.getEspecialidades();
      if (!mounted) return;
      setState(() {
        _especialidadesDisponibles = especialidades;
        _loadingEspecialidades = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingEspecialidades = false;
      });
      debugPrint('Error cargando especialidades: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args['userType'] != null) {
      _userType = args['userType'];
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _telefonoController.dispose();
    _edadController.dispose();
    _licenciaController.dispose();
    _institucionController.dispose();
    _experienciaController.dispose();
    _bioController.dispose();
    _especialidadSearchController.dispose();
    _linkedinController.dispose();
    _dniNifController.dispose();
    _fechaNacimientoController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E5EFF),
              brightness: Theme.of(context).brightness,
              primary: const Color(0xFF1E5EFF),
              onPrimary: Colors.white,
              onSurface: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _fechaNacimientoController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _pickDniImage() async {
    try {
      // Usar ImagePicker para imágenes con compresión
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        final file = File(image.path);
        final bytes = await file.readAsBytes();
        final base64String = base64Encode(bytes);
        final extension = image.path.split('.').last;

        setState(() {
          _dniFile = file;
          _dniBase64 = 'data:image/$extension;base64,$base64String';
        });

        _processOCR(file, forDni: true);
      }
    } catch (e) {
      if (!mounted) return;
      UIUtils.showCustomError(context, 'Error al seleccionar DNI: $e');
    }
  }

  Future<void> _pickDocument() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        final bytes = await file.readAsBytes();
        final base64String = base64Encode(bytes);

        setState(() {
          _documentFile = file;
          _documentBase64 =
              'data:${result.files.single.extension == 'pdf' ? 'application/pdf' : 'image/${result.files.single.extension}'};base64,$base64String';
        });

        if (['jpg', 'jpeg', 'png']
            .contains(result.files.single.extension?.toLowerCase())) {
          _processOCR(file);
        }
      }
    } catch (e) {
      if (!mounted) return;
      UIUtils.showCustomError(context, 'Error al seleccionar archivo: $e');
    }
  }

  Future<void> _processOCR(File imageFile, {bool forDni = false}) async {
    setState(() => _isOcrProcessing = true);
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final textRecognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);
      String fullText = recognizedText.text.toUpperCase();

      if (forDni) {
        // Buscar DNI (8 dígitos + letra) o NIE (Letra + 7 dígitos + letra)
        final RegExp dniRegExp = RegExp(r'\b(\d{8}[A-Z]|[XYZ]\d{7}[A-Z])\b');
        final match = dniRegExp.firstMatch(fullText);

        if (match != null) {
          String foundDni = match.group(0)!;
          setState(() {
            _ocrDniResult = foundDni;
            _dniNifController.text = foundDni;
          });
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('DNI detectado: $foundDni'),
                backgroundColor: Colors.green),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('No se pudo leer el DNI/NIF. Por favor, sube una foto más clara.'),
                backgroundColor: Colors.orange),
          );
        }
      } else {
        // Lógica original para licencia de psicólogo
        final RegExp regExp = RegExp(r'\b\d{4,6}\b');
        final match = regExp.firstMatch(fullText);
        if (match != null) {
          String foundLicense = match.group(0)!;
          setState(() {
            _licenciaController.text = foundLicense;
            _isVerified = true;
          });
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text('Licencia verificada automáticamente: $foundLicense'),
                backgroundColor: Colors.green),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'No se pudo detectar el número de licencia. Ingrésalo manualmente.'),
                backgroundColor: Colors.orange),
          );
        }
      }
      await textRecognizer.close();
    } catch (e) {
      debugPrint('Error en OCR: $e');
    } finally {
      if (mounted) {
        setState(() => _isOcrProcessing = false);
      }
    }
  }

  Future<void> _pickSelfie() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85);
      if (image != null) {
        final file = File(image.path);
        final bytes = await file.readAsBytes();
        final base64String = base64Encode(bytes);
        final extension = image.path.split('.').last;
        setState(() {
          _selfieFile = file;
          _selfieBase64 = 'data:image/$extension;base64,$base64String';
        });
      }
    } catch (e) {
      if (!mounted) return;
      UIUtils.showCustomError(context, 'Error al capturar selfie: $e');
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 80);
      if (image != null) {
        final file = File(image.path);
        final bytes = await file.readAsBytes();
        final base64String = base64Encode(bytes);
        final extension = image.path.split('.').last;
        setState(() {
          _profileImageFile = file;
          _profileImageBase64 = 'data:image/$extension;base64,$base64String';
        });
      }
    } catch (e) {
      if (!mounted) return;
      UIUtils.showCustomError(context, 'Error al seleccionar imagen: $e');
    }
  }

  Future<void> _handleRegister() async {
    debugPrint('DEBUG: _handleRegister clickado');
    if (!_formKey.currentState!.validate()) {
      debugPrint('DEBUG: Formulario inválido');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor, corrige los errores en el formulario'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    debugPrint('DEBUG: Formulario válido. UserType: $_userType');

    if (_userType == 'paciente') {
      if (_profileImageFile == null) {
        debugPrint('DEBUG: Falta foto de perfil');
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('La foto de perfil es obligatoria'),
            backgroundColor: Colors.red));
        return;
      }
      if (_dniFile == null) {
        debugPrint('DEBUG: Falta foto de DNI');
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('La foto del DNI es obligatoria'),
            backgroundColor: Colors.red));
        return;
      }
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      debugPrint('DEBUG: Contraseñas no coinciden');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Las contraseñas no coinciden'),
          backgroundColor: Colors.red));
      return;
    }

    setState(() => _isRegistering = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Verificación lógica DNI vs OCR para Pacientes (el error se muestra en el campo)
      if (_userType == 'paciente') {
        String enteredDni = _dniNifController.text.trim().toUpperCase();
        if (_ocrDniResult == null ||
            enteredDni != _ocrDniResult?.trim().toUpperCase()) {
          debugPrint('DEBUG: Registro bloqueado - DNI no verificado');
          return;
        }
        debugPrint('DEBUG: DNI verificado correctamente con OCR: $enteredDni');
      }

      bool success;

      debugPrint(
          'DEBUG: Preparado para enviar datos a AuthProvider. Email: ${_emailController.text}');

      if (_userType == 'psicologo') {
        if (_especialidadesSeleccionadas.isEmpty) {
          debugPrint('DEBUG: Falta especialidad para psicólogo');
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Selecciona al menos una especialidad'),
              backgroundColor: Colors.red));
          return;
        }

        final registrationData = {
          'nombre': _nombreController.text.trim(),
          'apellido': _apellidoController.text.trim(),
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'numero_licencia': _licenciaController.text.trim(),
          'institucion': _institucionController.text.trim(),
          'anios_experiencia': int.tryParse(_experienciaController.text) ?? 0,
          'bio': _bioController.text.trim(),
          'especialidades': _especialidadesSeleccionadas.keys.toList(),
          'telefono': _telefonoController.text.trim(),
          'documento_acreditacion': _documentBase64,
          'selfie_acreditacion': _selfieBase64,
          'selfie_path': _selfieFile?.path,
          'dni_path': _dniFile?.path,
          'foto_perfil': _profileImageBase64,
          'verificado': _isVerified ? 1 : 0,
          'linkedin_url': _linkedinController.text.trim(),
        };

        debugPrint('DEBUG: Navegando a verificación biométrica para psicólogo');
        if (!mounted) return;
        Navigator.pushNamed(context, '/biometric-verification',
            arguments: registrationData);
        return;
      } else {
        debugPrint('DEBUG: Llamando a authProvider.registrarPaciente...');
        success = await authProvider.registrarPaciente(
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          telefono: _telefonoController.text.trim(),
          dniNif: _dniNifController.text.trim(),
          fechaNacimiento: _fechaNacimientoController.text.trim(),
          fotoPerfilBase64: _profileImageBase64,
          fotoDniBase64: _dniBase64,
        );
      }

      debugPrint('DEBUG: Registro finalizado. Éxito: $success');

      if (!mounted) return;
      if (success) {
        Navigator.pushNamedAndRemoveUntil(
            context,
            _userType == 'psicologo' ? '/psychologist-home' : '/matching-quiz',
            (route) => false);
      } else {
        UIUtils.showCustomError(
            context, authProvider.error ?? 'Error en el registro');
      }
    } catch (e) {
      debugPrint('DEBUG: Error en _handleRegister: $e');
      if (mounted) {
        UIUtils.showCustomError(context, 'Error inesperado: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isRegistering = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String userTypeLabel =
        _userType == 'psicologo' ? 'Psicólogo' : 'Paciente';
    final authProvider = Provider.of<AuthProvider>(context);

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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      Text('Crear Cuenta',
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface)),
                      const SizedBox(height: 8),
                      Text('Como $userTypeLabel',
                          style:
                              TextStyle(fontSize: 16, color: Colors.grey[620])),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                _buildProfileImagePicker(),
                const SizedBox(height: 32),
                _buildTextField(
                    label: 'Nombre',
                    controller: _nombreController,
                    hint: 'Tu nombre',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'El nombre es obligatorio'
                        : null),
                const SizedBox(height: 16),
                _buildTextField(
                    label: 'Apellido',
                    controller: _apellidoController,
                    hint: 'Tu apellido',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'El apellido es obligatorio'
                        : null),
                const SizedBox(height: 16),
                _buildTextField(
                    label: 'Email',
                    controller: _emailController,
                    hint: 'tu@email.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'El email es obligatorio';
                      }
                      if (!v.contains('@')) return 'Email inválido';
                      return null;
                    }),
                const SizedBox(height: 16),
                _buildPhoneField(),
                const SizedBox(height: 16),
                if (_userType == 'paciente') ...[
                  _buildTextField(
                    label: 'DNI / NIF',
                    controller: _dniNifController,
                    hint: '12345678X',
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'El DNI/NIF es obligatorio';
                      }
                      if (_userType == 'paciente') {
                        if (_ocrDniResult == null) {
                          return 'Sube una foto clara del DNI para verificar';
                        }
                        if (v.trim().toUpperCase() !=
                            _ocrDniResult?.trim().toUpperCase()) {
                          return 'No coincide con la foto ($_ocrDniResult)';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildImageSelector(
                      label: 'Foto del DNI (Cara frontal)',
                      file: _dniFile,
                      onTap: _pickDniImage,
                      icon: Icons.badge_outlined),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: AbsorbPointer(
                      child: _buildTextField(
                          label: 'Fecha de Nacimiento',
                          controller: _fechaNacimientoController,
                          hint: 'AAAA-MM-DD',
                          suffixIcon: const Icon(Icons.calendar_today),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'La fecha de nacimiento es obligatoria';
                            }
                            return null;
                          }),
                    ),
                  ),
                ],
                if (_userType == 'psicologo') ...[
                  _buildTextField(
                      label: 'Nº Colegiado',
                      controller: _licenciaController,
                      hint: '12345',
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null),
                  const SizedBox(height: 16),
                  _buildTextField(
                      label: 'Institución',
                      controller: _institucionController,
                      hint: 'COP Madrid'),
                  const SizedBox(height: 16),
                  _buildTextField(
                      label: 'Años de Experiencia',
                      controller: _experienciaController,
                      hint: '5',
                      keyboardType: TextInputType.number),
                  const SizedBox(height: 16),
                  _buildTextField(
                      label: 'Biografía Profesional',
                      controller: _bioController,
                      hint: 'Cuéntanos sobre ti...',
                      maxLines: 3),
                  const SizedBox(height: 24),
                  const Text('Especialidades',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _buildEspecialidadesSelect(),
                  const SizedBox(height: 16),
                  _buildTextField(
                      label: 'LinkedIn (opcional)',
                      controller: _linkedinController,
                      hint: 'https://linkedin.com/in/tu-perfil'),
                  const SizedBox(height: 24),
                  _buildImageSelector(
                      label: 'Foto del DNI (Cara frontal)',
                      file: _dniFile,
                      onTap: _pickDniImage,
                      icon: Icons.badge_outlined),
                  const SizedBox(height: 16),
                  _buildImageSelector(
                      label: 'Selfie de Verificación',
                      file: _selfieFile,
                      onTap: _pickSelfie,
                      icon: Icons.face_outlined),
                  const SizedBox(height: 16),
                  _buildImageSelector(
                      label: 'Título / Acreditación',
                      file: _documentFile,
                      onTap: _pickDocument,
                      icon: Icons.description_outlined,
                      isProcessing: _isOcrProcessing),
                ],
                const SizedBox(height: 24),
                _buildTextField(
                    label: 'Contraseña',
                    controller: _passwordController,
                    hint: '••••••••',
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword)),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'La contraseña es obligatoria';
                      }
                      if (v.length < 8) return 'Mínimo 8 caracteres';

                      // Regex para complejidad: Mayúscula, Número y Símbolo
                      final regex =
                          RegExp(r'^(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&/.,#_])');
                      if (!regex.hasMatch(v)) {
                        return 'Debe incluir Mayúscula, Número y Símbolo (@\$!%*?&/.,#_)';
                      }
                      return null;
                    }),
                const SizedBox(height: 16),
                _buildTextField(
                    label: 'Confirmar Contraseña',
                    controller: _confirmPasswordController,
                    hint: '••••••••',
                    obscureText: _obscureConfirmPassword,
                    suffixIcon: IconButton(
                        icon: Icon(_obscureConfirmPassword
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () => setState(() =>
                            _obscureConfirmPassword =
                                !_obscureConfirmPassword)),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Confirma tu contraseña';
                      }
                      if (v != _passwordController.text) {
                        return 'Las contraseñas no coinciden';
                      }
                      return null;
                    }),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: (authProvider.isLoading ||
                          _isOcrProcessing ||
                          _isRegistering)
                      ? null
                      : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E5EFF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: (authProvider.isLoading || _isRegistering)
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(_isOcrProcessing ? 'Procesando...' : 'Registrarse',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickProfileImage,
            child: CircleAvatar(
              radius: 50,
              backgroundColor: const Color(0xFFE0E7FF),
              backgroundImage: _profileImageFile != null
                  ? FileImage(_profileImageFile!)
                  : null,
              child: _profileImageFile == null
                  ? const Icon(Icons.camera_alt,
                      size: 40, color: Color(0xFF1E5EFF))
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Text('Foto de perfil (obligatoria)',
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Teléfono',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1E293B))),
        const SizedBox(height: 8),
        IntlPhoneField(
          controller: _telefonoController,
          decoration: InputDecoration(
            hintText: 'Número de teléfono',
            hintStyle: TextStyle(color: Colors.grey[500]),
            filled: true,
            fillColor:
                isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).dividerColor)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
            searchFieldInputDecoration: InputDecoration(
              hintText: 'Buscar país',
              hintStyle: TextStyle(color: Colors.grey[500]),
            ),
          ),
          onChanged: (phone) {
            // El controlador se actualiza automáticamente, pero si necesitamos el número completo con prefijo:
            // debugPrint(phone.completeNumber);
          },
        ),
      ],
    );
  }

  Widget _buildTextField(
      {required String label,
      required TextEditingController controller,
      required String hint,
      TextInputType? keyboardType,
      bool obscureText = false,
      Widget? suffixIcon,
      String? Function(String?)? validator,
      int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : const Color(0xFF1E293B))),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[500]),
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1E293B)
                : const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).dividerColor)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: suffixIcon,
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildEspecialidadesSelect() {
    if (_loadingEspecialidades) {
      return const Center(child: CircularProgressIndicator());
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _especialidadesDisponibles.map((e) {
        final id = e['id'] as int;
        final nombre = e['nombre'] as String;
        final isSelected = _especialidadesSeleccionadas.containsKey(id);
        return FilterChip(
          label: Text(nombre),
          selected: isSelected,
          onSelected: (val) {
            setState(() {
              if (val) {
                _especialidadesSeleccionadas[id] = nombre;
              } else {
                _especialidadesSeleccionadas.remove(id);
              }
            });
          },
          selectedColor: const Color(0xFF1E5EFF).withOpacity(0.2),
          checkmarkColor: const Color(0xFF1E5EFF),
        );
      }).toList(),
    );
  }

  Widget _buildImageSelector(
      {required String label,
      required File? file,
      required VoidCallback onTap,
      required IconData icon,
      bool isProcessing = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        InkWell(
          onTap: isProcessing ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: file != null
                        ? Colors.green
                        : Theme.of(context).dividerColor)),
            child: isProcessing
                ? const Center(child: CircularProgressIndicator())
                : (file != null
                    ? const Center(
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            SizedBox(width: 8),
                            Text('Archivo seleccionado',
                                style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold))
                          ]))
                    : Center(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Icon(icon, color: Colors.grey),
                            const SizedBox(height: 4),
                            Text('Seleccionar archivo',
                                style: TextStyle(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    fontSize: 13))
                          ]))),
          ),
        ),
      ],
    );
  }
}
