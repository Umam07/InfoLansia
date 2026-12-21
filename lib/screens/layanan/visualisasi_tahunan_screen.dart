import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme.dart';
import '../../widgets/layanan_detail_components.dart';

class CommunityMonthlyData {
  final String monthName;
  final double sys;
  final double dia;
  final double sugar;
  final double cholesterol;
  final double uricAcid;

  CommunityMonthlyData({
    required this.monthName,
    required this.sys,
    required this.dia,
    required this.sugar,
    required this.cholesterol,
    required this.uricAcid,
  });
}

class VisualisasiTahunanScreen extends StatefulWidget {
  const VisualisasiTahunanScreen({super.key});

  @override
  State<VisualisasiTahunanScreen> createState() =>
      _VisualisasiTahunanScreenState();
}

class _VisualisasiTahunanScreenState extends State<VisualisasiTahunanScreen> {
  static const List<String> _tabs = [
    'Tensi',
    'Gula Darah',
    'Kolesterol',
    'Asam Urat',
  ];

  String _activeTab = 'Tensi';

  // Rata-rata komunitas Jan - Jun 2026
  final List<CommunityMonthlyData> _monthlyDataList = [
    CommunityMonthlyData(
      monthName: 'Jan',
      sys: 126,
      dia: 82,
      sugar: 118,
      cholesterol: 198,
      uricAcid: 6.2,
    ),
    CommunityMonthlyData(
      monthName: 'Feb',
      sys: 128,
      dia: 83,
      sugar: 122,
      cholesterol: 204,
      uricAcid: 6.5,
    ),
    CommunityMonthlyData(
      monthName: 'Mar',
      sys: 124,
      dia: 81,
      sugar: 115,
      cholesterol: 195,
      uricAcid: 6.1,
    ),
    CommunityMonthlyData(
      monthName: 'Apr',
      sys: 122,
      dia: 80,
      sugar: 110,
      cholesterol: 190,
      uricAcid: 5.8,
    ),
    CommunityMonthlyData(
      monthName: 'Mei',
      sys: 123,
      dia: 80,
      sugar: 112,
      cholesterol: 192,
      uricAcid: 5.9,
    ),
    CommunityMonthlyData(
      monthName: 'Jun',
      sys: 121,
      dia: 79,
      sugar: 108,
      cholesterol: 188,
      uricAcid: 5.7,
    ),
  ];

  List<double> get _primaryPoints {
    switch (_activeTab) {
      case 'Tensi':
        return _monthlyDataList.map((e) => e.sys).toList();
      case 'Gula Darah':
        return _monthlyDataList.map((e) => e.sugar).toList();
      case 'Kolesterol':
        return _monthlyDataList.map((e) => e.cholesterol).toList();
      case 'Asam Urat':
        return _monthlyDataList.map((e) => e.uricAcid).toList();
      default:
        return [];
    }
  }

  List<double>? get _secondaryPoints {
    if (_activeTab == 'Tensi') {
      return _monthlyDataList.map((e) => e.dia).toList();
    }
    return null;
  }

  String get _unit => _activeTab == 'Tensi' ? 'mmHg' : 'mg/dL';

  Color get _primaryColor {
    switch (_activeTab) {
      case 'Tensi':
        return AppColors.tertiary;
      case 'Gula Darah':
        return AppColors.primary;
      case 'Kolesterol':
        return AppColors.statusWarning;
      case 'Asam Urat':
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }

  String get _referenceRange {
    switch (_activeTab) {
      case 'Tensi':
        return 'Ideal <120/80 mmHg';
      case 'Gula Darah':
        return 'Normal <140 mg/dL';
      case 'Kolesterol':
        return 'Normal <200 mg/dL';
      case 'Asam Urat':
        return 'P 3.4–7.0 · W 2.4–6.0';
      default:
        return '';
    }
  }

  String get _referenceSource {
    switch (_activeTab) {
      case 'Tensi':
        return 'AHA/ACC Guideline 2025';
      case 'Gula Darah':
        return 'Kemenkes RI & PERKENI 2024 (GDS)';
      case 'Kolesterol':
        return 'Kemenkes RI (P2PTM) & AHA';
      case 'Asam Urat':
        return 'WHO Reference Range';
      default:
        return '';
    }
  }

  bool get _isDecimal => _activeTab == 'Asam Urat';

  String _formatVal(double value) =>
      _isDecimal ? value.toStringAsFixed(1) : value.toStringAsFixed(0);

  double _calculateAverage(List<double> points) {
    if (points.isEmpty) return 0;
    return points.reduce((a, b) => a + b) / points.length;
  }

  double _calculateMax(List<double> points) {
    if (points.isEmpty) return 0;
    return points.reduce((a, b) => a > b ? a : b);
  }

  double _calculateMin(List<double> points) {
    if (points.isEmpty) return 0;
    return points.reduce((a, b) => a < b ? a : b);
  }

  ({double minY, double maxY}) _chartBounds() {
    final primary = _primaryPoints;
    final secondary = _secondaryPoints;
    if (primary.isEmpty) return (minY: 60.0, maxY: 150.0);

    double minVal = _calculateMin(primary);
    double maxVal = _calculateMax(primary);
    if (secondary != null && secondary.isNotEmpty) {
      final secMin = _calculateMin(secondary);
      final secMax = _calculateMax(secondary);
      if (secMin < minVal) minVal = secMin;
      if (secMax > maxVal) maxVal = secMax;
    }

    double minY;
    double maxY;
    switch (_activeTab) {
      case 'Tensi':
        minY = (minVal - 15.0).clamp(30.0, 100.0);
        maxY = (maxVal + 15.0).clamp(130.0, 220.0);
        break;
      case 'Gula Darah':
        minY = (minVal - 12.0).clamp(30.0, 120.0);
        maxY = (maxVal + 15.0).clamp(100.0, 300.0);
        break;
      case 'Kolesterol':
        minY = (minVal - 15.0).clamp(50.0, 200.0);
        maxY = (maxVal + 18.0).clamp(180.0, 400.0);
        break;
      case 'Asam Urat':
        minY = (minVal - 0.8).clamp(1.0, 6.0);
        maxY = (maxVal + 0.8).clamp(7.0, 15.0);
        break;
      default:
        minY = minVal - 10.0;
        maxY = maxVal + 10.0;
    }
    if (maxY <= minY) {
      maxY = minY + 10.0;
    }
    return (minY: minY, maxY: maxY);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64.0),
        child: LayananDetailAppBar(
          title: 'Visualisasi Data Tahunan',
          onBack: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          top: 16.0,
          left: 20.0,
          right: 20.0,
          bottom: 28.0 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodRow(),
            const SizedBox(height: 16.0),
            _buildSegmentedTabs(),
            const SizedBox(height: 16.0),
            _buildChartCard(),
            const SizedBox(height: 14.0),
            _buildSummaryStripCard(),
            const SizedBox(height: 14.0),
            _buildMonthlyBreakdownCard(),
            const SizedBox(height: 12.0),
            Text(
              'Sumber ambang batas: $_referenceSource',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodRow() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Rata-rata Komunitas RW 06',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8.0),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(9.0),
            border: Border.all(
              color: AppColors.borderSubtle.withValues(alpha: 0.85),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 12.0,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6.0),
              Text(
                'Jan – Jun 2026',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentedTabs() {
    return Container(
      height: 44.0,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.7),
          width: 1.0,
        ),
      ),
      child: Row(
        children: _tabs.map((tab) {
          final isSelected = _activeTab == tab;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _activeTab = tab),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.surfaceContainerLowest
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9.5),
                  border: isSelected
                      ? Border.all(
                          color: AppColors.borderSubtle.withValues(alpha: 0.8),
                          width: 1.0,
                        )
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab,
                    maxLines: 1,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.0,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChartCard() {
    final monthLabels = _monthlyDataList.map((e) => e.monthName).toList();
    final bounds = _chartBounds();

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tren $_activeTab',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'Rata-rata bulanan ($_unit)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              _buildLegends(),
            ],
          ),
          const SizedBox(height: 20.0),
          SizedBox(
            height: 196.0,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_activeTab),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, val, child) {
                return CustomPaint(
                  painter: _CommunityLinePainter(
                    primaryPoints: _primaryPoints,
                    secondaryPoints: _secondaryPoints,
                    monthLabels: monthLabels,
                    minY: bounds.minY,
                    maxY: bounds.maxY,
                    animVal: val,
                    primaryColor: _primaryColor,
                    secondaryColor:
                        _activeTab == 'Tensi' ? AppColors.primary : null,
                    isDecimal: _isDecimal,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegends() {
    if (_activeTab == 'Tensi') {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _LegendItem(color: AppColors.tertiary, label: 'Sistolik'),
          SizedBox(height: 4.0),
          _LegendItem(color: AppColors.primary, label: 'Diastolik'),
        ],
      );
    }
    return _LegendItem(color: _primaryColor, label: _activeTab);
  }

  Widget _buildSummaryStripCard() {
    final primary = _primaryPoints;
    final secondary = _secondaryPoints;

    final avgText = _activeTab == 'Tensi' && secondary != null
        ? '${_formatVal(_calculateAverage(primary))}/${_formatVal(_calculateAverage(secondary))}'
        : _formatVal(_calculateAverage(primary));

    final maxText = _formatVal(_calculateMax(primary));
    final minText = _formatVal(_calculateMin(primary));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                label: 'Rata-rata',
                value: avgText,
                unit: _unit,
                valueColor: AppColors.textPrimary,
              ),
            ),
            VerticalDivider(
              color: AppColors.borderSubtle.withValues(alpha: 0.8),
              width: 20.0,
              thickness: 1.0,
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Tertinggi',
                value: maxText,
                unit: _unit,
                valueColor: AppColors.textPrimary,
              ),
            ),
            VerticalDivider(
              color: AppColors.borderSubtle.withValues(alpha: 0.8),
              width: 20.0,
              thickness: 1.0,
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Terendah',
                value: minText,
                unit: _unit,
                valueColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyBreakdownCard() {
    final primary = _primaryPoints;
    final secondary = _secondaryPoints;

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rincian Bulanan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.5,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(7.0),
                ),
                child: Text(
                  _referenceRange,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          ...List.generate(_monthlyDataList.length, (i) {
            final month = _monthlyDataList[i].monthName;
            final value = primary[i];
            final prev = i > 0 ? primary[i - 1] : null;
            final delta = prev != null ? value - prev : null;

            final displayValue = _activeTab == 'Tensi' && secondary != null
                ? '${_formatVal(value)}/${_formatVal(secondary[i])}'
                : _formatVal(value);

            final isLast = i == _monthlyDataList.length - 1;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44.0,
                        child: Text(
                          month,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              displayValue,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(width: 4.0),
                            Text(
                              _unit,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _DeltaBadge(delta: delta, isDecimal: _isDecimal),
                    ],
                  ),
                ),
                if (!isLast)
                  Divider(
                    color: AppColors.borderSubtle.withValues(alpha: 0.65),
                    height: 1.0,
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5.0),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color valueColor;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.0,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4.0),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 19.0,
              fontWeight: FontWeight.w800,
              color: valueColor,
              letterSpacing: -0.4,
            ),
          ),
        ),
        const SizedBox(height: 1.0),
        Text(
          unit,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10.0,
            fontWeight: FontWeight.w500,
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  final double? delta;
  final bool isDecimal;

  const _DeltaBadge({required this.delta, required this.isDecimal});

  @override
  Widget build(BuildContext context) {
    if (delta == null) {
      return Text(
        'Awal',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11.0,
          fontWeight: FontWeight.w500,
          color: AppColors.textTertiary,
        ),
      );
    }

    final d = delta!;
    final isZero = d.abs() < 0.001;
    final isDown = d < 0;

    final color = isZero
        ? AppColors.textTertiary
        : isDown
            ? AppColors.primary
            : AppColors.statusWarning;

    final bgColor = isZero
        ? AppColors.surfaceContainerLow
        : color.withValues(alpha: 0.09);

    final formatted = isZero
        ? 'Tetap'
        : '${isDown ? '−' : '+'}${isDecimal ? d.abs().toStringAsFixed(1) : d.abs().toStringAsFixed(0)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7.0),
      ),
      child: Text(
        formatted,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11.0,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _CommunityLinePainter extends CustomPainter {
  final List<double> primaryPoints;
  final List<double>? secondaryPoints;
  final List<String> monthLabels;
  final double minY;
  final double maxY;
  final double animVal;
  final Color primaryColor;
  final Color? secondaryColor;
  final bool isDecimal;

  _CommunityLinePainter({
    required this.primaryPoints,
    this.secondaryPoints,
    required this.monthLabels,
    required this.minY,
    required this.maxY,
    required this.animVal,
    required this.primaryColor,
    this.secondaryColor,
    required this.isDecimal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPadding = 34.0;
    const double rightPadding = 14.0;
    const double topPadding = 22.0;
    const double bottomPadding = 26.0;

    final double chartWidth = size.width - leftPadding - rightPadding;
    final double chartHeight = size.height - topPadding - bottomPadding;

    final gridPaint = Paint()
      ..color = AppColors.onSurface.withValues(alpha: 0.06)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const int gridCount = 4;
    for (int i = 0; i < gridCount; i++) {
      final double fraction = i / (gridCount - 1);
      final double value = minY + fraction * (maxY - minY);
      final double y = topPadding + chartHeight - (fraction * chartHeight);

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(leftPadding + chartWidth, y),
        gridPaint,
      );

      final yLabelPainter = TextPainter(
        text: TextSpan(
          text: isDecimal ? value.toStringAsFixed(1) : value.toStringAsFixed(0),
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.textTertiary,
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      yLabelPainter.layout();
      yLabelPainter.paint(
        canvas,
        Offset(
          leftPadding - yLabelPainter.width - 8,
          y - yLabelPainter.height / 2,
        ),
      );
    }

    if (primaryPoints.isEmpty) return;

    double getX(int index, int total) {
      if (total <= 1) return leftPadding + chartWidth / 2;
      return leftPadding + index * chartWidth / (total - 1);
    }

    double getY(double val) {
      if (maxY == minY) return topPadding + chartHeight / 2;
      final double normalizedY = (val - minY) / (maxY - minY);
      return topPadding + chartHeight - (normalizedY * chartHeight * animVal);
    }

    List<Offset> getScreenCoords(List<double> data) {
      return List.generate(
        data.length,
        (i) => Offset(getX(i, data.length), getY(data[i])),
      );
    }

    void drawCurve(
      List<Offset> coords,
      List<double> originalData,
      Color color, {
      bool isDiastolic = false,
    }) {
      if (coords.isEmpty) return;

      final path = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (int i = 0; i < coords.length - 1; i++) {
        final p0 = coords[i];
        final p1 = coords[i + 1];
        final ctrlX = p0.dx + (p1.dx - p0.dx) / 2;
        path.cubicTo(ctrlX, p0.dy, ctrlX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(path)
        ..lineTo(coords.last.dx, topPadding + chartHeight)
        ..lineTo(coords.first.dx, topPadding + chartHeight)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.10),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight),
        )
        ..style = PaintingStyle.fill;

      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(path, strokePaint);

      final dotInner = Paint()
        ..color = AppColors.surfaceContainerLowest
        ..style = PaintingStyle.fill;
      final dotOuter = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      for (int i = 0; i < coords.length; i++) {
        final pt = coords[i];
        final val = originalData[i];

        canvas.drawCircle(pt, 4.0, dotOuter);
        canvas.drawCircle(pt, 2.0, dotInner);

        final textPainter = TextPainter(
          text: TextSpan(
            text: isDecimal ? val.toStringAsFixed(1) : val.toStringAsFixed(0),
            style: GoogleFonts.plusJakartaSans(
              color: color,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();

        final double rawY = isDiastolic ? pt.dy + 7.0 : pt.dy - 17.5;
        final double clampedY = rawY.clamp(
          2.0,
          topPadding + chartHeight - textPainter.height,
        );

        textPainter.paint(
          canvas,
          Offset(pt.dx - textPainter.width / 2, clampedY),
        );
      }
    }

    if (secondaryPoints != null &&
        secondaryPoints!.isNotEmpty &&
        secondaryColor != null) {
      drawCurve(
        getScreenCoords(secondaryPoints!),
        secondaryPoints!,
        secondaryColor!,
        isDiastolic: true,
      );
    }
    drawCurve(getScreenCoords(primaryPoints), primaryPoints, primaryColor);

    for (int i = 0; i < monthLabels.length; i++) {
      final double x = getX(i, monthLabels.length);
      final double y = size.height - 10.0;

      final labelPainter = TextPainter(
        text: TextSpan(
          text: monthLabels[i],
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.textSecondary,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      labelPainter.layout();
      labelPainter.paint(
        canvas,
        Offset(x - labelPainter.width / 2, y - labelPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CommunityLinePainter oldDelegate) {
    return oldDelegate.animVal != animVal ||
        oldDelegate.primaryPoints != primaryPoints ||
        oldDelegate.secondaryPoints != secondaryPoints ||
        oldDelegate.monthLabels != monthLabels ||
        oldDelegate.minY != minY ||
        oldDelegate.maxY != maxY ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.isDecimal != isDecimal;
  }
}
