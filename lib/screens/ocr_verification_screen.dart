import 'package:flutter/material.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'dart:io';

class OcrVerificationScreen extends StatefulWidget {
  final Map<String, dynamic> arguments;

  const OcrVerificationScreen({
    super.key,
    required this.arguments,
  });

  @override
  State<OcrVerificationScreen> createState() => _OcrVerificationScreenState();
}

class _OcrVerificationScreenState extends State<OcrVerificationScreen> {
  bool _isVerifying = false;
  bool? _isVerified;
  String? _errorMessage;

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
      final documentPath = widget.arguments['document_path'] as String?;

      if (documentPath == null) {
        throw Exception('Falta la imagen del documento');
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        throw Exception('No hay token de sesión');
      }

      final result = await ApiService.analizarDocumento(
        token: token,
        filePath: documentPath,
      );

      setState(() {
        _isVerified = result['verified'] == true;
        _isVerifying = false;
        if (_isVerified != true) {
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
      Navigator.pop(context, true); // Devuelve true indicando éxito
    } else {
      Navigator.pop(context, false); // Volver para reintentar
    }
  }

  @override
  Widget build(BuildContext context) {
    final documentPath = widget.arguments['document_path'] as String?;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Verificación de Acreditación',
          style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Vista previa de la imagen
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                image: documentPath != null
                    ? DecorationImage(
                        image: FileImage(File(documentPath)),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: documentPath == null ? const Icon(Icons.image_not_supported, size: 50, color: Colors.grey) : null,
            ),
            const SizedBox(height: 40),

            // Estado de la verificación
            if (_isVerifying) ...[
              const CircularProgressIndicator(color: Color(0xFF1E5EFF)),
              const SizedBox(height: 24),
              const Text(
                'Analizando documento...',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Extrayendo datos con OCR. Esto puede tardar.',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ] else if (_isVerified == true) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 24),
              const Text(
                '¡Acreditación Verificada!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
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
                _errorMessage ?? 'No se pudo verificar el documento.',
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
}
