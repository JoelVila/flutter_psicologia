import 'package:flutter/material.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'dart:io';

class BiometricVerificationScreen extends StatefulWidget {
  final Map<String, dynamic> registrationData;

  const BiometricVerificationScreen({
    super.key,
    required this.registrationData,
  });

  @override
  State<BiometricVerificationScreen> createState() =>
      _BiometricVerificationScreenState();
}

class _BiometricVerificationScreenState
    extends State<BiometricVerificationScreen> {
  bool _isVerifying = false;
  bool? _isVerified;
  String? _errorMessage;
  double _confidence = 0.0;

  @override
  void initState() {
    super.initState();
    _startVerification();
  }

  Future<void> _startVerification() async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final dniPath = widget.registrationData['dni_path'] as String?;
      final selfiePath = widget.registrationData['selfie_path'] as String?;

      if (dniPath == null || selfiePath == null) {
        throw Exception('Faltan imágenes para la verificación');
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        throw Exception('Usuario no autenticado');
      }

      final result = await ApiService.verificarIdentidadBiometrica(
        token: token,
        dniImagePath: dniPath,
        selfieImagePath: selfiePath,
      );

      setState(() {
        _isVerified = result['verified'] ?? false;
        // El backend ya devuelve el valor entre 0 y 100
        _confidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
        _isVerifying = false;
        if (!(_isVerified ?? false)) {
          _errorMessage = result['msg'] ?? 'La verificación ha fallado';
        }
      });
    } catch (e) {
      setState(() {
        _isVerifying = false;
        _isVerified = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _onContinue() {
    if (_isVerified == true) {
      if (widget.registrationData['from_profile'] == true) {
        Navigator.pop(context, true);
      } else {
        Navigator.pushNamed(
          context,
          '/psychologist-rates',
          arguments: widget.registrationData,
        );
      }
    } else {
      Navigator.pop(context); // Volver para reintentar fotos
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Verificación de Identidad',
          style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Comparativa de imágenes
            Row(
              children: [
                Expanded(
                  child: _buildImagePreview(
                    'DNI',
                    widget.registrationData['dni_path'],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildImagePreview(
                    'Selfie',
                    widget.registrationData['selfie_path'],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // Estado de la verificación
            if (_isVerifying) ...[
              const CircularProgressIndicator(color: Color(0xFF1E5EFF)),
              const SizedBox(height: 24),
              const Text(
                'Analizando rasgos faciales...',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Esto puede tardar unos segundos',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ] else if (_isVerified == true) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 24),
              const Text(
                '¡Identidad Verificada!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Confianza: ${_confidence.toStringAsFixed(1)}%',
                style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ] else ...[
              const Icon(Icons.error, color: Colors.red, size: 80),
              const SizedBox(height: 24),
              const Text(
                'Verificación Fallida',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage ?? 'Las fotos no coinciden suficientemente.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],

            const Spacer(),

            // Botón de acción
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isVerifying ? null : _onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isVerified == true ? const Color(0xFF1E5EFF) : Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isVerified == true ? 'Continuar' : 'Reintentar Captura',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(String label, String? path) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            image: path != null
                ? DecorationImage(
                    image: FileImage(File(path)),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: path == null ? const Icon(Icons.image_not_supported) : null,
        ),
      ],
    );
  }
}
