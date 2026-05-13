import 'dart:convert';
import 'package:flutter/material.dart';

class ImageHelper {
  /// Obtiene un ImageProvider a partir de una cadena que puede ser URL o Base64
  static ImageProvider? getImageProvider(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return null;
    }

    if (imagePath.startsWith('http')) {
      return NetworkImage(imagePath);
    }

    try {
      String base64String = imagePath.trim();

      // Si contiene el prefijo data:image/...;base64, lo eliminamos
      if (base64String.contains(',')) {
        base64String = base64String.split(',').last;
      }

      // Convertir Base64URL a Base64 estándar primero (sustituir - y _)
      base64String = base64String.replaceAll('-', '+').replaceAll('_', '/');

      // Eliminar cualquier carácter que no sea del alfabeto Base64 (A-Z, a-z, 0-9, +, /, =)
      // Esto elimina saltos de línea, espacios y caracteres corruptos.
      base64String = base64String.replaceAll(RegExp(r'[^A-Za-z0-9+/=]'), '');

      if (base64String.isEmpty) return null;

      // Normalizar el padding (debe ser múltiplo de 4)
      base64String = base64String.replaceAll('=', '');
      int remainder = base64String.length % 4;
      if (remainder > 0) {
        base64String += '=' * (4 - remainder);
      }

      final bytes = base64.decode(base64String);

      // Verificación mínima: un archivo de imagen real suele tener al menos unos cientos de bytes
      if (bytes.length < 100) {
        debugPrint(
            'Aviso: Los datos de imagen son muy cortos (${bytes.length} bytes). Podrían estar truncados.');
      }

      return MemoryImage(bytes);
    } catch (e) {
      debugPrint(
          'Error decodificando imagen base64 (longitud: ${imagePath.length}): $e');
      return null;
    }
  }
}
