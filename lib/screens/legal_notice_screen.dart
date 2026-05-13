import 'package:flutter/material.dart';

class LegalNoticeScreen extends StatelessWidget {
  const LegalNoticeScreen({super.key});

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
          'Aviso Legal',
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
              'Aviso Legal',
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
              '1. Datos Identificativos',
              'Denominación: Mind Connect\nEmail de contacto: info@mindconnect.es\n\nEsta aplicación es un proyecto en desarrollo. Los datos identificativos definitivos serán actualizados una vez se constituya la entidad legal correspondiente.',
            ),
            _buildSection(
              context,
              '2. Objeto',
              'Mind Connect es una aplicación móvil cuyo objeto es facilitar la conexión entre pacientes y psicólogos colegiados para la prestación de servicios de atención psicológica mediante videollamada.',
            ),
            _buildSection(
              context,
              '3. Condiciones de Acceso y Uso',
              'El acceso y uso de esta aplicación implica la aceptación de las presentes condiciones. El usuario se compromete a:\n\n• Hacer un uso adecuado de la aplicación\n• No utilizar la aplicación con fines ilícitos\n• No causar daños a la aplicación o terceros\n• Proporcionar información veraz y actualizada',
            ),
            _buildSection(
              context,
              '4. Propiedad Intelectual',
              'Todos los contenidos de esta aplicación (textos, imágenes, diseño, logotipos, código fuente) están protegidos por derechos de propiedad intelectual e industrial de Psicología App, S.L.\n\nQueda prohibida la reproducción, distribución o modificación sin autorización expresa.',
            ),
            _buildSection(
              context,
              '5. Servicios Sanitarios',
              'Esta aplicación facilita servicios de atención psicológica prestados por profesionales colegiados. Los servicios están sujetos a:\n\n• Normativa sanitaria española vigente\n• Código deontológico del psicólogo\n• Ley de Ordenación de las Profesiones Sanitarias\n• Ley General de Sanidad',
            ),
            _buildSection(
              context,
              '6. Responsabilidad',
              'Mind Connect actúa como plataforma intermediaria y no se responsabiliza de:\n\n• Diagnósticos o tratamientos proporcionados por psicólogos\n• Resultados específicos de las terapias\n• Contenido de las sesiones terapéuticas\n• Decisiones profesionales de los psicólogos',
            ),
            _buildSection(
              context,
              '7. Verificación de Profesionales',
              'Todos los psicólogos en la plataforma han sido verificados y cumplen con:\n\n• Colegiación vigente en Colegio Oficial de Psicólogos\n• Seguro de responsabilidad civil profesional\n• Formación académica acreditada\n• Cumplimiento del código deontológico',
            ),
            _buildSection(
              context,
              '8. Protección de Datos',
              'El tratamiento de datos personales se rige por nuestra Política de Privacidad, conforme al RGPD (UE) 2016/679 y la LOPDGDD.',
            ),
            _buildSection(
              context,
              '9. Legislación Aplicable',
              'Las presentes condiciones se rigen por la legislación española. Para cualquier controversia, las partes se someten a los Juzgados y Tribunales de Madrid.',
            ),
            _buildSection(
              context,
              '10. Modificaciones',
              'Mind Connect se reserva el derecho de modificar el presente Aviso Legal. Los cambios serán notificados a través de la aplicación.',
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.light
                    ? const Color(0xFFFEF3C7)
                    : Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: Colors.amber.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                    children: [
                      Icon(Icons.medical_services_outlined,
                          color: Theme.of(context).brightness == Brightness.light
                              ? const Color(0xFFD97706)
                              : Colors.amber),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Servicio Sanitario Regulado',
                          style: TextStyle(
                            fontSize: 15,
                            color: Theme.of(context).brightness == Brightness.light
                                ? const Color(0xFF92400E)
                                : Colors.amber[200],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Esta aplicación facilita servicios sanitarios regulados por la normativa española. Todos los profesionales están debidamente colegiados y verificados.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).brightness == Brightness.light
                          ? const Color(0xFF92400E)
                          : Colors.amber[100],
                      height: 1.5,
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
