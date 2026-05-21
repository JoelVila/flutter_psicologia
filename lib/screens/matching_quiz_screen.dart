import 'package:flutter/material.dart';
import 'package:psicologia_app/screens/quiz_results_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MatchingQuizScreen extends StatefulWidget {
  const MatchingQuizScreen({super.key});

  @override
  State<MatchingQuizScreen> createState() => _MatchingQuizScreenState();
}

class _MatchingQuizScreenState extends State<MatchingQuizScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 4;

  // Respuestas
  final TextEditingController _preocupacionController = TextEditingController();
  final Map<String, bool> _expectativas = {
    'Escucha': false,
    'Profundiza en mi pasado': false,
    'Me enseña nuevas habilidades': false,
    'Desafía mis creencias': false,
    'Me asigna tareas para casa': false,
    'Me guía para establecer objetivos': false,
    'Se comunica conmigo de forma proactiva': false,
    'Otros': false,
  };
  String _areaApoyo = '';
  String _preferenciaGenero = 'Sin preferencia';

  @override
  void dispose() {
    _pageController.dispose();
    _preocupacionController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _finishQuiz();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _finishQuiz() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _buildMatchingDialog(),
    );

    // Guardar que el test ha sido completado
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('quiz_completed', true);

    // Simular procesamiento
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      Navigator.pop(context); // Cerrar diálogo
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultsScreen(
            areaApoyo: _areaApoyo == 'Otros' || _areaApoyo.isEmpty
                ? 'Psicología General'
                : _areaApoyo,
          ),
        ),
      );
    }
  }

  Widget _buildMatchingDialog() {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E5EFF)),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Encontrando tu match perfecto...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Estamos analizando tus respuestas para mostrarte los psicólogos que mejor se adaptan a ti.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentPage > 0
            ? IconButton(
                icon: Icon(Icons.arrow_back,
                    color: Theme.of(context).colorScheme.onSurface),
                onPressed: _previousPage,
              )
            : null,
        title: _buildProgressBar(),
        centerTitle: true,
      ),
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (page) => setState(() => _currentPage = page),
          children: [
            _buildTextQuestion(),
            _buildExpectationsQuestion(),
            _buildAreaQuestion(),
            _buildGenderQuestion(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      width: 200,
      height: 6,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(3),
      ),
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 200 * ((_currentPage + 1) / _totalPages),
            height: 6,
            decoration: BoxDecoration(
              color: const Color(0xFF1E5EFF),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextQuestion() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿Qué te trae por aquí?',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Color(0xFF2E7D32), size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Responde a esta pregunta y únete a las miles de personas que empezaron terapia esta semana.',
                    style: TextStyle(color: Colors.green[900], fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _preocupacionController,
            maxLines: 8,
            decoration: InputDecoration(
              hintText: 'Cuéntale a tu terapeuta lo que te preocupa...',
              filled: true,
              fillColor: Theme.of(context).cardTheme.color,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Responder a esta pregunta ayudará a tu psicólogo a saber por dónde empezar.',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 100), // Espacio extra para scroll
        ],
      ),
    );
  }

  Widget _buildExpectationsQuestion() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ayúdanos a encontrar el psicólogo adecuado para ti',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            '¿Qué expectativas tienes respecto a tu futuro psicólogo? Es un profesional que...',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: _expectativas.keys.map((String key) {
                return CheckboxListTile(
                  title: Text(key),
                  value: _expectativas[key],
                  activeColor: const Color(0xFF1E5EFF),
                  onChanged: (bool? value) {
                    setState(() {
                      _expectativas[key] = value!;
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAreaQuestion() {
    final areas = [
      {'label': 'Ansiedad', 'icon': Icons.psychology_outlined},
      {'label': 'Depresión', 'icon': Icons.mood_bad_outlined},
      {'label': 'Relaciones', 'icon': Icons.favorite_border_outlined},
      {'label': 'Autoestima', 'icon': Icons.self_improvement_outlined},
      {'label': 'Estrés laboral', 'icon': Icons.work_outline},
      {'label': 'Otros', 'icon': Icons.more_horiz_outlined},
    ];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿En qué área necesitas más apoyo?',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.3,
              ),
              itemCount: areas.length,
              itemBuilder: (context, index) {
                final area = areas[index];
                final isSelected = _areaApoyo == area['label'];
                return InkWell(
                  onTap: () =>
                      setState(() => _areaApoyo = area['label'] as String),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF1E5EFF)
                          : Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1E5EFF)
                            : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          area['icon'] as IconData,
                          size: 32,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF1E5EFF),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          area['label'] as String,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderQuestion() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferencia de género del psicólogo',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 32),
          _buildGenderOption('Mujer', Icons.woman_outlined),
          const SizedBox(height: 16),
          _buildGenderOption('Hombre', Icons.man_outlined),
          const SizedBox(height: 16),
          _buildGenderOption('Sin preferencia', Icons.wc_outlined),
        ],
      ),
    );
  }

  Widget _buildGenderOption(String label, IconData icon) {
    final isSelected = _preferenciaGenero == label;
    return InkWell(
      onTap: () => setState(() => _preferenciaGenero = label),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1E5EFF)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF1E5EFF) : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey[600]),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ElevatedButton(
        onPressed: _nextPage,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E5EFF),
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(
          _currentPage == _totalPages - 1 ? 'Finalizar' : 'Siguiente',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
