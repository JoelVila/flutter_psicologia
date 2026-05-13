import 'package:flutter/material.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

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
          'Términos y Condiciones',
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
              'Términos y Condiciones de Uso',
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
              '1. Aceptación de los Términos',
              'Al acceder y utilizar Mind Connect, usted acepta estar sujeto a estos Términos y Condiciones. Si no está de acuerdo con alguna parte de estos términos, no debe utilizar nuestra aplicación.',
            ),
            _buildSection(
              context,
              '2. Descripción del Servicio',
              'Mind Connect conecta a pacientes con psicólogos colegiados verificados para sesiones de terapia online. Los servicios incluyen:\n\n• Videollamadas seguras\n• Gestión de citas y pagos\n• Informes psicológicos\n• Comunicación directa con el profesional',
            ),
            _buildSection(
              context,
              '3. Registro y Cuenta de Usuario',
              'Para utilizar nuestros servicios, debe:\n\n• Proporcionar información veraz y actualizada\n• Mantener la confidencialidad de su contraseña\n• Ser mayor de 18 años o contar con autorización parental\n• Notificar inmediatamente cualquier uso no autorizado de su cuenta',
            ),
            _buildSection(
              context,
              '4. Verificación de Psicólogos',
              'Todos los psicólogos en nuestra plataforma:\n\n• Están colegiados y verificados\n• Cumplen con la normativa española vigente\n• Mantienen su número de colegiado actualizado\n• Se comprometen a seguir el código deontológico profesional',
            ),
            _buildSection(
              context,
              '5. Pagos y Cancelaciones',
              'Los pagos se procesan de forma segura a través de nuestra plataforma. Las políticas de cancelación son:\n\n• Cancelación gratuita hasta 24 horas antes de la cita\n• Cancelaciones con menos de 24 horas: cargo del 50%\n• No presentarse a la cita: cargo del 100%',
            ),
            _buildSection(
              context,
              '6. Confidencialidad Médica',
              'Todas las sesiones están protegidas por el secreto profesional. La información compartida entre paciente y psicólogo es estrictamente confidencial, excepto en casos legalmente establecidos.',
            ),
            _buildSection(
              context,
              '7. Limitación de Responsabilidad',
              'Mind Connect actúa como intermediario entre pacientes y psicólogos. No somos responsables de:\n\n• El contenido de las sesiones terapéuticas\n• Diagnósticos o tratamientos proporcionados\n• Resultados específicos de la terapia',
            ),
            _buildSection(
              context,
              '8. Modificaciones',
              'Nos reservamos el derecho de modificar estos términos en cualquier momento. Los cambios serán notificados a través de la aplicación.',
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
                  Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Para cualquier consulta sobre estos términos, contacte con soporte@mindconnect.es',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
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
