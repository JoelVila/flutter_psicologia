import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardTheme.color,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Política de Privacidad',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Política de Privacidad',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Última actualización: Febrero 2026',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _buildSection(
              context,
              '1. Responsable del Tratamiento',
              'El responsable del tratamiento de sus datos personales es Mind Connect, comprometida con la protección de datos conforme al RGPD y la LOPDGDD.',
            ),
            _buildSection(
              context,
              '2. Datos que Recopilamos',
              'Recopilamos los siguientes tipos de datos:\n\n• Datos de identificación: nombre, apellidos, DNI/NIF, email\n• Datos de contacto: teléfono, dirección\n• Datos de salud: información compartida en sesiones terapéuticas\n• Datos de pago: información bancaria para procesamiento de pagos\n• Datos de uso: interacciones con la aplicación',
            ),
            _buildSection(
              context,
              '3. Finalidad del Tratamiento',
              'Utilizamos sus datos para:\n\n• Gestionar su cuenta de usuario\n• Facilitar la conexión con psicólogos\n• Procesar pagos y emitir facturas\n• Enviar notificaciones sobre citas\n• Mejorar nuestros servicios\n• Cumplir con obligaciones legales',
            ),
            _buildSection(
              context,
              '4. Base Legal',
              'El tratamiento de sus datos se basa en:\n\n• Ejecución del contrato de servicios\n• Consentimiento explícito para datos de salud\n• Cumplimiento de obligaciones legales\n• Interés legítimo en mejorar nuestros servicios',
            ),
            _buildSection(
              context,
              '5. Datos de Salud',
              'Los datos de salud compartidos en sesiones terapéuticas:\n\n• Están protegidos por el secreto profesional\n• Se almacenan con cifrado de extremo a extremo\n• Solo son accesibles por el psicólogo asignado\n• Se conservan según normativa sanitaria vigente',
            ),
            _buildSection(
              context,
              '6. Compartir Datos',
              'Sus datos pueden ser compartidos con:\n\n• Psicólogos colegiados para prestación del servicio\n• Procesadores de pago (Stripe) para transacciones\n• Autoridades sanitarias cuando sea legalmente requerido\n\nNunca vendemos sus datos a terceros.',
            ),
            _buildSection(
              context,
              '7. Seguridad',
              'Implementamos medidas de seguridad técnicas y organizativas:\n\n• Cifrado SSL/TLS en todas las comunicaciones\n• Almacenamiento seguro en servidores europeos\n• Acceso restringido a datos personales\n• Auditorías de seguridad periódicas',
            ),
            _buildSection(
              context,
              '8. Sus Derechos',
              'Usted tiene derecho a:\n\n• Acceder a sus datos personales\n• Rectificar datos inexactos\n• Suprimir sus datos (derecho al olvido)\n• Limitar el tratamiento\n• Portabilidad de datos\n• Oponerse al tratamiento\n• Revocar el consentimiento',
            ),
            _buildSection(
              context,
              '9. Conservación de Datos',
              'Conservamos sus datos:\n\n• Datos de cuenta: mientras mantenga la cuenta activa\n• Datos de salud: 5 años desde última sesión (normativa sanitaria)\n• Datos de facturación: 6 años (obligación fiscal)',
            ),
            _buildSection(
              context,
              '10. Contacto',
              'Para ejercer sus derechos o consultas sobre privacidad:\n\nEmail: privacidad@mindconnect.es',
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sus datos están protegidos conforme al RGPD (UE) 2016/679 y la LOPDGDD',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
