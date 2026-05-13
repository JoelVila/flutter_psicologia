import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PsychologistBillingScreen extends StatefulWidget {
  const PsychologistBillingScreen({super.key});

  @override
  State<PsychologistBillingScreen> createState() =>
      _PsychologistBillingScreenState();
}

class _PsychologistBillingScreenState extends State<PsychologistBillingScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<Cita> _todasLasCitas = [];
  List<Cita> _citasFiltradas = [];
  String _selectedFilter = 'Todas';
  double _monthlyGoal = 1000.0;
  bool _showDailyView = false;

  final List<String> _filterOptions = [
    'Todas',
    'Pagadas',
    'Pendientes',
    'Canceladas'
  ];

  @override
  void initState() {
    super.initState();
    _loadGoal();
    _cargarDatos();
    _searchController.addListener(_filtrarFacturas);
  }

  Future<void> _loadGoal() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _monthlyGoal = prefs.getDouble('monthly_goal') ?? 1000.0;
    });
  }

  Future<void> _saveGoal(double newGoal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('monthly_goal', newGoal);
    setState(() {
      _monthlyGoal = newGoal;
    });
  }

  void _showEditGoalDialog() {
    final controller =
        TextEditingController(text: _monthlyGoal.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Objetivo Mensual'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Objetivo (€)',
            suffixText: '€',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final newGoal = double.tryParse(controller.text);
              if (newGoal != null && newGoal > 0) {
                _saveGoal(newGoal);
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E5EFF),
              foregroundColor: Colors.white,
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      setState(() {
        _isLoading = false;
        _error = 'No autenticado';
      });
      return;
    }

    try {
      final citas =
          await ApiService.obtenerCitasPsicologo(token: token, estado: 'all');
      setState(() {
        _todasLasCitas = citas;
        _citasFiltradas = citas;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filtrarFacturas() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _citasFiltradas = _todasLasCitas.where((cita) {
        // Filtrar por búsqueda
        final matchesSearch = query.isEmpty ||
            cita.pacienteNombre.toLowerCase().contains(query) ||
            _getInvoiceNumber(cita).toLowerCase().contains(query);

        // Filtrar por estado
        final matchesFilter = _selectedFilter == 'Todas' ||
            (_selectedFilter == 'Pagadas' && cita.estado == 'completada') ||
            (_selectedFilter == 'Pendientes' && cita.estado == 'programada') ||
            (_selectedFilter == 'Canceladas' && cita.estado == 'cancelada');

        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  void _selectFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _filtrarFacturas();
  }

  String _getInvoiceNumber(Cita cita) {
    return 'INV-${cita.fecha.year}-${cita.id.padLeft(3, '0')}';
  }

  // Calcular ingresos totales (citas completadas)
  double get _ingresosTotales {
    return _todasLasCitas
        .where((c) => c.estado == 'completada')
        .fold(0, (sum, cita) => sum + cita.precio);
  }

  // Calcular pendientes (citas programadas)
  double get _pendientes {
    return _todasLasCitas
        .where((c) => c.estado == 'programada')
        .fold(0, (sum, cita) => sum + cita.precio);
  }

  // PREPARAR DATOS PARA LA GRÁFICA
  List<FlSpot> _getChartData() {
    // Agrupar ingresos por los últimos 7 días
    final Map<DateTime, double> ingresosPorDia = {};
    final now = DateTime.now();

    // Inicializar últimos 7 días con 0
    for (int i = 6; i >= 0; i--) {
      final date =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      ingresosPorDia[date] = 0;
    }

    // Llenar con datos reales
    for (final cita in _todasLasCitas) {
      if (cita.estado != 'completada') continue;

      final citaDate =
          DateTime(cita.fecha.year, cita.fecha.month, cita.fecha.day);
      if (ingresosPorDia.containsKey(citaDate)) {
        ingresosPorDia[citaDate] = ingresosPorDia[citaDate]! + cita.precio;
      }
    }

    // Convertir a FlSpot
    final List<FlSpot> spots = [];
    final sortedDates = ingresosPorDia.keys.toList()..sort();

    for (int i = 0; i < sortedDates.length; i++) {
      spots.add(FlSpot(i.toDouble(), ingresosPorDia[sortedDates[i]]!));
    }

    return spots;
  }

  double get _maxIncome {
    final data = _showDailyView ? _getDailyChartData() : _getChartData();
    if (data.isEmpty) return 100;
    final max = data.fold<double>(
        0, (prev, element) => element.y > prev ? element.y : prev);
    return max == 0 ? 100 : max * 1.2;
  }

  // PREPARAR DATOS PARA LA GRÁFICA DIARIA
  List<FlSpot> _getDailyChartData() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    // Horas laborables: 8:00 a 20:00 (13 slots)
    final Map<int, double> ingresosPorHora = {};
    for (int h = 8; h <= 20; h++) {
      ingresosPorHora[h] = 0;
    }

    for (final cita in _todasLasCitas) {
      if (cita.estado != 'completada') continue;
      final citaDate = DateTime(cita.fecha.year, cita.fecha.month, cita.fecha.day);
      if (citaDate != todayStart) continue;

      // Parsear hora de la cita
      try {
        final parts = cita.hora.split(':');
        final hour = int.parse(parts[0]);
        if (ingresosPorHora.containsKey(hour)) {
          ingresosPorHora[hour] = ingresosPorHora[hour]! + cita.precio;
        }
      } catch (_) {}
    }

    final List<FlSpot> spots = [];
    final sortedHours = ingresosPorHora.keys.toList()..sort();
    for (int i = 0; i < sortedHours.length; i++) {
      spots.add(FlSpot(i.toDouble(), ingresosPorHora[sortedHours[i]]!));
    }
    return spots;
  }

  double get _dailyTotal {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _todasLasCitas
        .where((c) =>
            c.estado == 'completada' &&
            DateTime(c.fecha.year, c.fecha.month, c.fecha.day) == todayStart)
        .fold(0.0, (sum, cita) => sum + cita.precio);
  }

  // ==================== MONTHLY CHART ====================

  // Datos agrupados por semana del mes actual
  List<FlSpot> _getMonthlyChartData() {
    final now = DateTime.now();
    final Map<int, double> ingresosPorSemana = {0: 0, 1: 0, 2: 0, 3: 0};

    // Últimos 28 días divididos en 4 semanas
    for (final cita in _todasLasCitas) {
      if (cita.estado != 'completada') continue;
      final citaDate = DateTime(cita.fecha.year, cita.fecha.month, cita.fecha.day);
      final todayStart = DateTime(now.year, now.month, now.day);
      final diff = todayStart.difference(citaDate).inDays;

      if (diff >= 0 && diff < 7) {
        ingresosPorSemana[3] = ingresosPorSemana[3]! + cita.precio;
      } else if (diff >= 7 && diff < 14) {
        ingresosPorSemana[2] = ingresosPorSemana[2]! + cita.precio;
      } else if (diff >= 14 && diff < 21) {
        ingresosPorSemana[1] = ingresosPorSemana[1]! + cita.precio;
      } else if (diff >= 21 && diff < 28) {
        ingresosPorSemana[0] = ingresosPorSemana[0]! + cita.precio;
      }
    }

    return [
      FlSpot(0, ingresosPorSemana[0]!),
      FlSpot(1, ingresosPorSemana[1]!),
      FlSpot(2, ingresosPorSemana[2]!),
      FlSpot(3, ingresosPorSemana[3]!),
    ];
  }

  double get _maxMonthlyIncome {
    final data = _getMonthlyChartData();
    if (data.isEmpty) return 100;
    final max = data.fold<double>(
        0, (prev, element) => element.y > prev ? element.y : prev);
    return max == 0 ? 100 : max * 1.3;
  }

  double get _monthlyTotal {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _todasLasCitas
        .where((c) =>
            c.estado == 'completada' &&
            todayStart.difference(DateTime(c.fecha.year, c.fecha.month, c.fecha.day)).inDays < 28)
        .fold(0.0, (sum, cita) => sum + cita.precio);
  }

  String get _monthlyChangeLabel {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    double thisMonth = 0;
    double lastMonth = 0;

    for (final cita in _todasLasCitas) {
      if (cita.estado != 'completada') continue;
      final diff = todayStart.difference(DateTime(cita.fecha.year, cita.fecha.month, cita.fecha.day)).inDays;
      if (diff >= 0 && diff < 28) {
        thisMonth += cita.precio;
      } else if (diff >= 28 && diff < 56) {
        lastMonth += cita.precio;
      }
    }

    if (lastMonth == 0) return thisMonth > 0 ? 'Nuevo' : '--';
    final change = ((thisMonth - lastMonth) / lastMonth * 100).round();
    return change >= 0 ? '+$change%' : '$change%';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Facturación',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1E5EFF)),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Error al cargar datos',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
            TextButton(
              onPressed: _cargarDatos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildChartHeader(),
              const SizedBox(height: 20),
              _buildMonthlyChartHeader(),
              const SizedBox(height: 24),
              _buildSummaryCards(),
              const SizedBox(height: 28),
              _buildInvoicesHeader(),
              const SizedBox(height: 16),
              _buildSearchBar(),
              const SizedBox(height: 16),
              _buildFilterChips(),
              const SizedBox(height: 20),
              _buildInvoiceList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                icon: Icons.account_balance_wallet_outlined,
                iconColor: const Color(0xFF1E5EFF),
                iconBgColor: const Color(0xFFE0E7FF),
                title: 'Saldo Disponible',
                value: '€${_ingresosTotales.toStringAsFixed(2)}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                icon: Icons.pending_actions_outlined,
                iconColor: const Color(0xFFF59E0B),
                iconBgColor: const Color(0xFFFEF3C7),
                title: 'Próximos Cobros',
                value: '€${_pendientes.toStringAsFixed(2)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildSimplifiedProgressBar(),
      ],
    );
  }

  Widget _buildSimplifiedProgressBar() {
    final double progress = (_ingresosTotales / _monthlyGoal).clamp(0.0, 1.0);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Objetivo Mensual',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.grey[400]
                            : const Color(0xFF64748B)),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: _showEditGoalDialog,
                    child: const Icon(Icons.edit_outlined,
                        size: 14, color: Color(0xFF1E5EFF)),
                  ),
                ],
              ),
              Text(
                '${(progress * 100).toInt()}% de €${_monthlyGoal.toInt()}',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E5EFF)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor:
                  isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF1E5EFF)),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _showDailyView ? 'Rendimiento Diario' : 'Rendimiento Semanal',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            _showDailyView ? 'Ingresos por hora (hoy)' : 'Ingresos por d\u00EDa',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_showDailyView)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF10B981).withOpacity(0.2)
                              : const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '\u20AC${_dailyTotal.toStringAsFixed(0)} hoy',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.green[300] : const Color(0xFF059669),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E5EFF).withOpacity(0.2)
                              : const Color(0xFFE0E7FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+12% vs ayer',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.blue[300] : const Color(0xFF1E5EFF),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // Toggle Semanal / Diario
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _showDailyView = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: !_showDailyView
                                  ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: !_showDailyView
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                'Semanal',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: !_showDailyView
                                      ? const Color(0xFF1E5EFF)
                                      : (isDark ? Colors.grey[500] : Colors.grey[500]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _showDailyView = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _showDailyView
                                  ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: _showDailyView
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                'Diario',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _showDailyView
                                      ? const Color(0xFF1E5EFF)
                                      : (isDark ? Colors.grey[500] : Colors.grey[500]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: Padding(
              padding: const EdgeInsets.only(right: 24, left: 24),
              child: _showDailyView
                  ? LineChart(_dailyLineChartData())
                  : LineChart(_mainChartData()),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  LineChartData _mainChartData() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spots = _getChartData();
    // Safety check for fl_chart assertion
    if (spots.length < 2) {
      spots.clear();
      spots.add(const FlSpot(0, 0));
      spots.add(const FlSpot(1, 0));
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: _maxIncome > 0 ? _maxIncome / 5 : 20,
        getDrawingHorizontalLine: (value) => FlLine(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF334155)
              : const Color(0xFFF1F5F9),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
              final now = DateTime.now();
              final date = DateTime(now.year, now.month, now.day)
                  .subtract(Duration(days: 6 - value.toInt()));
              final dayLabel =
                  DateFormat('EE', 'es_ES').format(date)[0].toUpperCase();

              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(
                  dayLabel,
                  style: TextStyle(
                    color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              );
            },
          ),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: 6,
      minY: 0,
      maxY: _maxIncome,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          gradient: const LinearGradient(
            colors: [Color(0xFF1E5EFF), Color(0xFF8B5CF6)],
          ),
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                const Color(0xFF1E5EFF).withOpacity(0.15),
                const Color(0xFF8B5CF6).withOpacity(0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  LineChartData _dailyLineChartData() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spots = _getDailyChartData();

    // Prevent fl_chart assertion if not enough spots
    if (spots.length < 2) {
      if (spots.isEmpty) {
        spots.add(const FlSpot(0, 0));
        spots.add(const FlSpot(1, 0));
      } else {
        spots.add(FlSpot(spots.first.x + 1, spots.first.y));
      }
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: _maxIncome > 0 ? _maxIncome / 5 : 20,
        getDrawingHorizontalLine: (value) => FlLine(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final hour = value.toInt();
              if (hour % 2 != 0) return const SizedBox(); // Mostrar solo horas pares
              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(
                  hour < 10 ? '0$hour:00' : '$hour:00',
                  style: TextStyle(
                    color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      minX: spots.first.x,
      maxX: spots.last.x,
      minY: 0,
      maxY: _maxIncome,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          gradient: const LinearGradient(
            colors: [Color(0xFF1E5EFF), Color(0xFF8B5CF6)],
          ),
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                const Color(0xFF1E5EFF).withOpacity(0.15),
                const Color(0xFF8B5CF6).withOpacity(0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  // ==================== MONTHLY CHART WIDGET ====================

  Widget _buildMonthlyChartHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rendimiento Mensual',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Ingresos por semana',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF10B981).withOpacity(0.2)
                        : const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$_monthlyChangeLabel vs mes ant.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.green[300] : const Color(0xFF059669),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              'Total: \u20AC${_monthlyTotal.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: Padding(
              padding: const EdgeInsets.only(right: 24, left: 24, bottom: 4),
              child: LineChart(_monthlyLineChartData()),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  LineChartData _monthlyLineChartData() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spots = _getMonthlyChartData();

    // Prevent fl_chart assertion if not enough spots
    if (spots.length < 2) {
      if (spots.isEmpty) {
        spots.add(const FlSpot(0, 0));
        spots.add(const FlSpot(1, 0));
      } else {
        spots.add(FlSpot(spots.first.x + 1, spots.first.y));
      }
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: _maxMonthlyIncome > 0 ? _maxMonthlyIncome / 4 : 25,
        getDrawingHorizontalLine: (value) => FlLine(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final weekLabels = ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4'];
              final idx = value.toInt();
              if (idx < 0 || idx >= weekLabels.length) return const SizedBox();
              return SideTitleWidget(
                axisSide: meta.axisSide,
                child: Text(
                  weekLabels[idx],
                  style: TextStyle(
                    color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: 3,
      minY: 0,
      maxY: _maxMonthlyIncome,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          gradient: const LinearGradient(
            colors: [Color(0xFF1E5EFF), Color(0xFF8B5CF6)],
          ),
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                const Color(0xFF1E5EFF).withOpacity(0.15),
                const Color(0xFF8B5CF6).withOpacity(0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoicesHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detalle de Facturas',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        Text(
          'Historial completo de transacciones',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Buscar por paciente o número de factura...',
          hintStyle: TextStyle(
            color: Colors.grey[500],
            fontSize: 14,
          ),
          prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filterOptions.map((filter) {
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _selectFilter(filter),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? Colors.white : const Color(0xFF1E293B))
                      : (isDark ? const Color(0xFF1E293B) : Colors.white),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? (isDark ? Colors.white : const Color(0xFF1E293B))
                        : (isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0)),
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                        : (isDark ? Colors.grey[400] : const Color(0xFF64748B)),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInvoiceList() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_citasFiltradas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ??
              (Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF1E293B)
                  : Colors.white),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 48, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text(
                'No hay facturas',
                style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[500],
                    fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _citasFiltradas.map((cita) => _buildInvoiceCard(cita)).toList(),
    );
  }

  Widget _buildInvoiceCard(Cita cita) {
    final invoiceNumber = _getInvoiceNumber(cita);
    final status = cita.estado == 'completada'
        ? 'Pagada'
        : cita.estado == 'cancelada'
            ? 'Cancelada'
            : 'Pendiente';
    final statusColor = cita.estado == 'completada'
        ? const Color(0xFF10B981)
        : cita.estado == 'cancelada'
            ? const Color(0xFFEF4444)
            : const Color(0xFFF59E0B);
    final statusBgColor = cita.estado == 'completada'
        ? const Color(0xFFD1FAE5)
        : cita.estado == 'cancelada'
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFFEF3C7);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? const Color(0xFF1E293B) : Colors.white);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Icon(Icons.receipt_outlined,
                  size: 18,
                  color: isDark ? Colors.grey[400] : Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                invoiceNumber,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Patient name
          Text(
            cita.pacienteNombre.isNotEmpty ? cita.pacienteNombre : 'Paciente',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),

          const SizedBox(height: 8),

          // Date and type row
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 14, color: Colors.grey[500]),
              const SizedBox(width: 6),
              Text(
                '${cita.fecha.day.toString().padLeft(2, '0')}/${cita.fecha.month.toString().padLeft(2, '0')}/${cita.fecha.year}',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(width: 16),
              Icon(
                cita.tipo == 'videollamada'
                    ? Icons.videocam_outlined
                    : Icons.phone_outlined,
                size: 14,
                color: Colors.grey[500],
              ),
              const SizedBox(width: 6),
              Text(
                cita.tipo == 'videollamada' ? 'Videollamada' : 'Llamada',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Total and download button
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                  Text(
                    '€${cita.precio.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E5EFF),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () {
                  // Connect to real download functionality
                  ApiService.descargarFacturaPdf(int.parse(cita.id));
                },
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Descargar PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1E5EFF),
                  side: const BorderSide(color: Color(0xFF1E5EFF)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
