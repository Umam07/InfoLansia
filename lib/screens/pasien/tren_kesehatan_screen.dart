import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme.dart';

class MonthlyHealthData {
  final String monthName;
  final DateTime date;
  final double systolic;
  final double diastolic;
  final double bloodSugar;
  final double cholesterol;
  final double uricAcid;
  final double weight;
  final String updateDate;

  MonthlyHealthData({
    required this.monthName,
    required this.date,
    required this.systolic,
    required this.diastolic,
    required this.bloodSugar,
    required this.cholesterol,
    required this.uricAcid,
    required this.weight,
    required this.updateDate,
  });
}

class TrenKesehatanScreen extends StatefulWidget {
  final String patientId;
  final String name;
  final String age;
  final String gender;

  const TrenKesehatanScreen({
    super.key,
    required this.patientId,
    required this.name,
    required this.age,
    required this.gender,
  });

  @override
  State<TrenKesehatanScreen> createState() => _TrenKesehatanScreenState();
}

class _TrenKesehatanScreenState extends State<TrenKesehatanScreen> {
  // All monthly data (populated dynamically)
  final List<MonthlyHealthData> _allMonthlyData = [];
  bool _isLoading = true;

  // Dynamic filter state (Indices of selected range)
  late int _startMonthIndex;
  late int _endMonthIndex;
  late List<MonthlyHealthData> _filteredData;

  @override
  void initState() {
    super.initState();
    _startMonthIndex = 0;
    _endMonthIndex = 0;
    _filteredData = [];
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Supabase.instance.client
          .from('screenings')
          .select()
          .eq('patient_id', widget.patientId)
          .order('date', ascending: true);

      final List<Map<String, dynamic>> data = List<Map<String, dynamic>>.from(response);

      final months = [
        'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];

      final List<MonthlyHealthData> parsedScreenings = data.map((item) {
        final dateStr = item['date'] as String;
        final date = DateTime.parse(dateStr);
        final bp = _parseBloodPressure(item['blood_pressure'] as String?);
        final monthName = months[date.month - 1];

        return MonthlyHealthData(
          monthName: monthName,
          date: date,
          systolic: bp['systolic']!,
          diastolic: bp['diastolic']!,
          bloodSugar: _parseDouble(item['blood_sugar'], 100.0),
          cholesterol: _parseDouble(item['cholesterol'], 180.0),
          uricAcid: _parseDouble(item['uric_acid'], 5.0),
          weight: _parseDouble(item['weight'], 60.0),
          updateDate: '${date.day} ${monthName.substring(0, 3)}',
        );
      }).toList();

      final List<MonthlyHealthData> monthlyList = [];

      // Group by year and month to only include real checkups that occurred
      final Map<String, MonthlyHealthData> monthMap = {};
      for (final s in parsedScreenings) {
        final key = '${s.date.year}-${s.date.month}';
        monthMap[key] = s; // Keep the latest screening in that month
      }
      monthlyList.addAll(monthMap.values);
      monthlyList.sort((a, b) => a.date.compareTo(b.date));

      setState(() {
        _allMonthlyData.clear();
        _allMonthlyData.addAll(monthlyList);
        if (_allMonthlyData.isNotEmpty) {
          _startMonthIndex = 0;
          _endMonthIndex = _allMonthlyData.length - 1;
          _filteredData = _allMonthlyData.sublist(_startMonthIndex, _endMonthIndex + 1);
        } else {
          _startMonthIndex = 0;
          _endMonthIndex = 0;
          _filteredData = [];
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _allMonthlyData.clear();
        _filteredData = [];
        _isLoading = false;
      });
    }
  }

  static Map<String, double> _parseBloodPressure(String? bp) {
    double systolic = 120.0;
    double diastolic = 80.0;
    if (bp != null && bp.contains('/')) {
      final parts = bp.split('/');
      if (parts.length == 2) {
        systolic = double.tryParse(parts[0].trim()) ?? 120.0;
        diastolic = double.tryParse(parts[1].trim()) ?? 80.0;
      }
    }
    return {'systolic': systolic, 'diastolic': diastolic};
  }

  static double _parseDouble(dynamic val, double fallback) {
    if (val == null) return fallback;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? fallback;
  }

  void _applyFilter() {
    if (_allMonthlyData.isEmpty) {
      setState(() {
        _filteredData = [];
      });
      return;
    }
    setState(() {
      _filteredData = _allMonthlyData.sublist(_startMonthIndex, _endMonthIndex + 1);
    });
  }

  String _getPeriodDisplayString() {
    if (_allMonthlyData.isEmpty) return '-';
    final start = _allMonthlyData[_startMonthIndex];
    final end = _allMonthlyData[_endMonthIndex];
    if (_startMonthIndex == _endMonthIndex) {
      return '${start.monthName} ${start.date.year}';
    }
    if (start.date.year == end.date.year) {
      return '${start.monthName} – ${end.monthName} ${start.date.year}';
    }
    return '${start.monthName} ${start.date.year} – ${end.monthName} ${end.date.year}';
  }

  // Calculate averages for statistics
  double _calculateAverageSystolic() {
    if (_filteredData.isEmpty) return 0;
    final total = _filteredData.fold<double>(0, (sum, item) => sum + item.systolic);
    return total / _filteredData.length;
  }

  double _calculateAverageDiastolic() {
    if (_filteredData.isEmpty) return 0;
    final total = _filteredData.fold<double>(0, (sum, item) => sum + item.diastolic);
    return total / _filteredData.length;
  }

  double _calculateAverageUricAcid() {
    if (_filteredData.isEmpty) return 0.0;
    final total = _filteredData.fold<double>(0, (sum, item) => sum + item.uricAcid);
    return total / _filteredData.length;
  }

  double _calculateWeightChange() {
    if (_filteredData.length < 2) return 0.0;
    final first = _filteredData.first.weight;
    final last = _filteredData.last.weight;
    return last - first;
  }

  // Ubah Periode Bottom Sheet Modal (Clean Minimalist Selection, Zero Glow)
  void _showPeriodBottomSheet() {
    int tempStart = _startMonthIndex;
    int tempEnd = _endMonthIndex;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
                border: Border(
                  top: BorderSide(
                    color: AppColors.borderSubtle,
                    width: 1.0,
                  ),
                ),
              ),
              padding: EdgeInsets.only(
                top: 12.0,
                left: 20.0,
                right: 20.0,
                bottom: 24.0 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clean pull handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20.0),
                      decoration: BoxDecoration(
                        color: AppColors.borderSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),

                  // Header (Clean, no redundant close button)
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: const Icon(
                          Icons.date_range_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih Periode Analisis',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              'Tentukan rentang bulan pemeriksaan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24.0),

                  // Month ranges
                  Text(
                    'Bulan Mulai',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: List.generate(_allMonthlyData.length, (index) {
                      final item = _allMonthlyData[index];
                      final isSelected = tempStart == index;
                      final isPastEnd = index > tempEnd;

                      return ChoiceChip(
                        label: Text(
                          item.monthName,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        disabledColor: AppColors.surfaceContainerLow,
                        backgroundColor: AppColors.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          side: BorderSide(
                            color: isSelected ? AppColors.primary : AppColors.borderSubtle,
                            width: 1.0,
                          ),
                        ),
                        showCheckmark: false,
                        onSelected: isPastEnd
                            ? null
                            : (selected) {
                                if (selected) {
                                  setModalState(() {
                                    tempStart = index;
                                  });
                                }
                              },
                      );
                    }),
                  ),
                  const SizedBox(height: 20.0),

                  Text(
                    'Bulan Selesai',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: List.generate(_allMonthlyData.length, (index) {
                      final item = _allMonthlyData[index];
                      final isSelected = tempEnd == index;
                      final isBeforeStart = index < tempStart;

                      return ChoiceChip(
                        label: Text(
                          item.monthName,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceContainerLow,
                        disabledColor: AppColors.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          side: BorderSide(
                            color: isSelected ? AppColors.primary : AppColors.borderSubtle,
                            width: 1.0,
                          ),
                        ),
                        showCheckmark: false,
                        onSelected: isBeforeStart
                            ? null
                            : (selected) {
                                if (selected) {
                                  setModalState(() {
                                    tempEnd = index;
                                  });
                                }
                              },
                      );
                    }),
                  ),
                  const SizedBox(height: 28.0),

                  // Actions (Squircle, Zero Glow)
                  Row(
                    children: [
                      Expanded(
                        child: _SpringButton(
                          onTap: () {
                            setModalState(() {
                              tempStart = 0;
                              tempEnd = _allMonthlyData.length - 1;
                            });
                          },
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16.0),
                              border: Border.all(
                                color: AppColors.borderSubtle,
                                width: 1.0,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Semua Bulan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _startMonthIndex = tempStart;
                                _endMonthIndex = tempEnd;
                                _applyFilter();
                              });
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16.0),
                              ),
                            ),
                            child: Text(
                              'Terapkan Periode',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64.0),
        child: _buildAppBar(context),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.5,
              ),
            )
          : _filteredData.isEmpty
              ? _buildEmptyState()
              : SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: 16.0,
                    left: 20.0,
                    right: 20.0,
                    bottom: 32.0 + MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPatientProfileCard(),
                      const SizedBox(height: 12.0),
                      _buildFilterIndicatorRow(),
                      const SizedBox(height: 16.0),
                      _buildBloodPressureCard(),
                      const SizedBox(height: 14.0),
                      _buildBloodSugarCholesterolCard(),
                      const SizedBox(height: 14.0),
                      _buildUricAcidCard(),
                      const SizedBox(height: 14.0),
                      _buildWeightTrendCard(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: AppColors.borderSubtle.withValues(alpha: 0.85),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: const Icon(
                  Icons.show_chart_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Belum Ada Data Tren',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                'Belum ada catatan pemeriksaan yang tersedia untuk pasien ini.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24.0),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                  ),
                  child: Text(
                    'Kembali',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: AppColors.borderSubtle.withValues(alpha: 0.6),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 64.0,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                  size: 22.0,
                ),
                tooltip: 'Kembali',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'Tren Kesehatan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterIndicatorRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11.0),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              color: AppColors.primary,
              size: 16.0,
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Periode Analisis',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.0,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1.0),
                Text(
                  _getPeriodDisplayString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.1,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          _SpringButton(
            onTap: _showPeriodBottomSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    color: AppColors.primary,
                    size: 14.0,
                  ),
                  const SizedBox(width: 5.0),
                  Text(
                    'Ubah',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientProfileCard() {
    final bool isMale = widget.gender == 'Laki-laki';
    final Color accentColor = isMale ? AppColors.tertiary : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.85),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15.0),
              color: accentColor.withValues(alpha: 0.09),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.16),
                width: 1.0,
              ),
            ),
            child: _buildInitialsAvatar(),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 3.0),
                Text(
                  '${widget.age} Tahun • ${widget.gender}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10.0),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Text(
              '${_filteredData.length} bln',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsAvatar() {
    final initials = widget.name.isNotEmpty
        ? widget.name
            .split(' ')
            .where((e) => e.isNotEmpty)
            .map((e) => e[0])
            .take(2)
            .join('')
            .toUpperCase()
        : 'P';
    return Center(
      child: Text(
        initials,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: widget.gender == 'Laki-laki'
              ? AppColors.tertiary
              : AppColors.primary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  // Blood Pressure Trend Card (Zero Glow, Zero Gradient)
  Widget _buildBloodPressureCard() {
    final systolicPoints = _filteredData.map((e) => e.systolic).toList();
    final diastolicPoints = _filteredData.map((e) => e.diastolic).toList();
    final monthLabels = _filteredData.map((e) => e.monthName.substring(0, 3)).toList();

    final avgSys = _calculateAverageSystolic().toStringAsFixed(0);
    final avgDia = _calculateAverageDiastolic().toStringAsFixed(0);

    double minY = 60.0;
    double maxY = 150.0;
    if (systolicPoints.isNotEmpty) {
      final minSys = systolicPoints.reduce((a, b) => a < b ? a : b);
      final maxSys = systolicPoints.reduce((a, b) => a > b ? a : b);
      final minDia = diastolicPoints.reduce((a, b) => a < b ? a : b);
      final maxDia = diastolicPoints.reduce((a, b) => a > b ? a : b);
      final overallMin = minSys < minDia ? minSys : minDia;
      final overallMax = maxSys > maxDia ? maxSys : maxDia;
      minY = (overallMin - 15.0).clamp(30.0, 100.0);
      maxY = (overallMax + 15.0).clamp(130.0, 220.0);
    }
    if (maxY == minY) {
      maxY += 20;
      minY -= 20;
    }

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11.0),
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: AppColors.primary,
                      size: 18.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tekanan Darah',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        'Satuan mmHg',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  _buildLegendItem(AppColors.tertiary, 'Sistolik'),
                  const SizedBox(width: 10.0),
                  _buildLegendItem(AppColors.primary, 'Diastolik'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          SizedBox(
            height: 160,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_filteredData),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, animValue, child) {
                return CustomPaint(
                  painter: CurveChartPainter(
                    systolicPoints: systolicPoints,
                    diastolicPoints: diastolicPoints,
                    monthLabels: monthLabels,
                    minY: minY,
                    maxY: maxY,
                    animProgress: animValue,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16.0),
          Divider(
            color: AppColors.borderSubtle.withValues(alpha: 0.7),
            height: 1.0,
          ),
          const SizedBox(height: 14.0),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rata-rata Sistolik',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            avgSys,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            'mmHg',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                VerticalDivider(
                  color: AppColors.borderSubtle.withValues(alpha: 0.8),
                  width: 24.0,
                  thickness: 1.0,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rata-rata Diastolik',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            avgDia,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            'mmHg',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5.0),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // Blood Sugar & Cholesterol Progress Bar Indicator Card (Zero Glow)
  Widget _buildBloodSugarCholesterolCard() {
    final latestRecord = _filteredData.last;

    final sugarPercentage = (latestRecord.bloodSugar / 200.0).clamp(0.0, 1.0);
    final cholPercentage = (latestRecord.cholesterol / 300.0).clamp(0.0, 1.0);

    final sugarStatus = latestRecord.bloodSugar < 140 ? 'Stabil' : 'Tinggi';
    final sugarColor = latestRecord.bloodSugar < 140 ? AppColors.primary : AppColors.statusWarning;
    final cholStatus = latestRecord.cholesterol < 200 ? 'Normal' : 'Waspada';
    final cholColor = latestRecord.cholesterol < 200 ? AppColors.primary : AppColors.statusWarning;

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
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11.0),
                ),
                child: const Icon(
                  Icons.bloodtype_outlined,
                  color: AppColors.primary,
                  size: 18.0,
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gula Darah & Kolesterol',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                      'Pemeriksaan terakhir ${latestRecord.updateDate}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          _buildMetricProgressRow(
            label: 'Gula Darah Sewaktu',
            valueText: '${latestRecord.bloodSugar.toStringAsFixed(0)} mg/dL',
            statusText: sugarStatus,
            normalRangeText: 'Normal < 140 mg/dL',
            percentage: sugarPercentage,
            color: sugarColor,
          ),
          const SizedBox(height: 16.0),
          Divider(
            color: AppColors.borderSubtle.withValues(alpha: 0.7),
            height: 1.0,
          ),
          const SizedBox(height: 16.0),
          _buildMetricProgressRow(
            label: 'Kolesterol Total',
            valueText: '${latestRecord.cholesterol.toStringAsFixed(0)} mg/dL',
            statusText: cholStatus,
            normalRangeText: 'Normal < 200 mg/dL',
            percentage: cholPercentage,
            color: cholColor,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricProgressRow({
    required String label,
    required String valueText,
    required String statusText,
    required String normalRangeText,
    required double percentage,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              valueText,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9.0),
        TweenAnimationBuilder<double>(
          key: ValueKey('$label-$percentage'),
          tween: Tween<double>(begin: 0.0, end: percentage),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          builder: (context, val, child) {
            return Container(
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: val,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 7.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(5.0),
              ),
              child: Text(
                statusText,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            Text(
              normalRangeText,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Uric Acid Line Curve Card (Zero Glow, Zero Gradient)
  Widget _buildUricAcidCard() {
    final uricAcidPoints = _filteredData.map((e) => e.uricAcid).toList();
    final monthLabels = _filteredData.map((e) => e.monthName.substring(0, 3)).toList();
    final avgUric = _calculateAverageUricAcid().toStringAsFixed(1);

    double minY = 4.0;
    double maxY = 8.0;
    if (uricAcidPoints.isNotEmpty) {
      final minUric = uricAcidPoints.reduce((a, b) => a < b ? a : b);
      final maxUric = uricAcidPoints.reduce((a, b) => a > b ? a : b);
      minY = (minUric - 1.0).clamp(1.0, 6.0);
      maxY = (maxUric + 1.0).clamp(7.0, 15.0);
    }
    if (maxY == minY) {
      maxY += 2.0;
      minY -= 2.0;
    }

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11.0),
                    ),
                    child: const Icon(
                      Icons.science_outlined,
                      color: AppColors.primary,
                      size: 18.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tren Asam Urat',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        'Satuan mg/dL',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _buildLegendItem(AppColors.primary, 'Asam Urat'),
            ],
          ),
          const SizedBox(height: 20.0),
          SizedBox(
            height: 160,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_filteredData),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, animValue, child) {
                return CustomPaint(
                  painter: CurveChartPainter(
                    systolicPoints: uricAcidPoints,
                    monthLabels: monthLabels,
                    minY: minY,
                    maxY: maxY,
                    animProgress: animValue,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16.0),
          Divider(
            color: AppColors.borderSubtle.withValues(alpha: 0.7),
            height: 1.0,
          ),
          const SizedBox(height: 14.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rata-rata Asam Urat',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    avgUric,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Text(
                    'mg/dL',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Weight Trend Vertical Bar Chart Card (Zero Glow)
  Widget _buildWeightTrendCard() {
    final latestWeight = _filteredData.last.weight;
    final changeVal = _calculateWeightChange();
    final isDown = changeVal <= 0;

    double minWeight = 40.0;
    double maxWeight = 80.0;
    if (_filteredData.isNotEmpty) {
      final minW = _filteredData.map((e) => e.weight).reduce((a, b) => a < b ? a : b);
      final maxW = _filteredData.map((e) => e.weight).reduce((a, b) => a > b ? a : b);
      minWeight = (minW - 5.0).clamp(30.0, 120.0);
      maxWeight = (maxW + 5.0).clamp(50.0, 180.0);
    }
    if (maxWeight == minWeight) {
      maxWeight += 10;
      minWeight -= 10;
    }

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11.0),
                    ),
                    child: const Icon(
                      Icons.monitor_weight_outlined,
                      color: AppColors.primary,
                      size: 18.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tren Berat Badan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        'Satuan kg',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 5.0),
                decoration: BoxDecoration(
                  color: (isDown ? AppColors.primary : AppColors.statusWarning)
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDown ? Icons.trending_down_rounded : Icons.trending_up_rounded,
                      size: 13.5,
                      color: isDown ? AppColors.primary : AppColors.statusWarning,
                    ),
                    const SizedBox(width: 4.0),
                    Text(
                      _filteredData.length < 2
                          ? 'Awal'
                          : '${changeVal >= 0 ? "+" : ""}${changeVal.toStringAsFixed(1)} kg',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDown ? AppColors.primary : AppColors.statusWarning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22.0),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_filteredData.length, (index) {
                final item = _filteredData[index];
                final percentHeight = ((item.weight - minWeight) / (maxWeight - minWeight)).clamp(0.15, 1.0);
                final isLast = index == _filteredData.length - 1;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(_filteredData),
                            tween: Tween<double>(begin: 0.0, end: percentHeight),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (context, scale, child) {
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    item.weight.toStringAsFixed(1),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: isLast ? FontWeight.w800 : FontWeight.w600,
                                      color: isLast ? AppColors.primary : AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 5.0),
                                  Container(
                                    height: 68 * scale,
                                    width: 18,
                                    decoration: BoxDecoration(
                                      color: isLast
                                          ? AppColors.primary
                                          : AppColors.primary.withValues(alpha: 0.18),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(5.0),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                      Container(
                        height: 1.0,
                        color: AppColors.borderSubtle.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        item.monthName.substring(0, 3),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          color: isLast ? AppColors.textPrimary : AppColors.textSecondary,
                          fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16.0),
          Divider(
            color: AppColors.borderSubtle.withValues(alpha: 0.7),
            height: 1.0,
          ),
          const SizedBox(height: 14.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Berat Terakhir Tercatat',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    latestWeight.toStringAsFixed(1),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Text(
                    'kg',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Reusable spring animation button
class _SpringButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _SpringButton({
    required this.child,
    required this.onTap,
  });

  @override
  State<_SpringButton> createState() => _SpringButtonState();
}

class _SpringButtonState extends State<_SpringButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.96,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.reverse(),
      onTapUp: (_) {
        _controller.forward();
        widget.onTap();
      },
      onTapCancel: () => _controller.forward(),
      child: ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

// Custom Painter for Clean Minimalist Curved Line Chart (Strictly ZERO GLOW, ZERO GRADIENT)
class CurveChartPainter extends CustomPainter {
  final List<double> systolicPoints;
  final List<double>? diastolicPoints;
  final List<String> monthLabels;
  final double minY;
  final double maxY;
  final double animProgress;

  CurveChartPainter({
    required this.systolicPoints,
    this.diastolicPoints,
    required this.monthLabels,
    required this.minY,
    required this.maxY,
    required this.animProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPadding = 36.0;
    const double rightPadding = 16.0;
    const double topPadding = 20.0;
    const double bottomPadding = 24.0;

    final double chartWidth = size.width - leftPadding - rightPadding;
    final double chartHeight = size.height - topPadding - bottomPadding;

    // Draw Grid Lines and Y Axis Labels
    final gridPaint = Paint()
      ..color = AppColors.borderSubtle.withValues(alpha: 0.55)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    const int gridCount = 4;
    for (int i = 0; i < gridCount; i++) {
      final double fraction = i / (gridCount - 1);
      final double value = minY + fraction * (maxY - minY);
      final double y = topPadding + chartHeight - (fraction * chartHeight);

      // Draw grid line
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(leftPadding + chartWidth, y),
        gridPaint,
      );

      // Draw Y-axis label text on the left
      final bool isLargeScale = maxY > 20;
      final String formattedTick = isLargeScale
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
      final yLabelPainter = TextPainter(
        text: TextSpan(
          text: formattedTick,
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
        Offset(leftPadding - yLabelPainter.width - 8, y - yLabelPainter.height / 2),
      );
    }

    if (systolicPoints.isEmpty) return;

    // Calculate dynamic screen coordinates for points
    double getX(int index, int total) {
      if (total <= 1) return leftPadding + chartWidth / 2;
      return leftPadding + index * chartWidth / (total - 1);
    }

    double getY(double val) {
      if (maxY == minY) return topPadding + chartHeight / 2;
      final double normalizedY = (val - minY) / (maxY - minY);
      return topPadding + chartHeight - (normalizedY * chartHeight * animProgress);
    }

    List<Offset> getScreenCoords(List<double> data) {
      final coords = <Offset>[];
      for (int i = 0; i < data.length; i++) {
        coords.add(Offset(getX(i, data.length), getY(data[i])));
      }
      return coords;
    }

    final sysCoords = getScreenCoords(systolicPoints);
    final diaCoords = diastolicPoints != null ? getScreenCoords(diastolicPoints!) : null;

    // Helper to paint line curve and subtle flat solid fill (NO GRADIENT)
    void paintLineCurve(List<Offset> coords, List<double> originalData, Color color, {bool isDiastolic = false}) {
      if (coords.isEmpty) return;

      if (coords.length > 1) {
        final curvePath = Path();
        curvePath.moveTo(coords.first.dx, coords.first.dy);

        // Generate smooth cubic bezier curves
        for (int i = 0; i < coords.length - 1; i++) {
          final p0 = coords[i];
          final p1 = coords[i + 1];
          final controlX = p0.dx + (p1.dx - p0.dx) / 2;
          curvePath.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
        }

        // Draw subtle flat solid fill beneath curve (ZERO GRADIENT)
        final fillPath = Path.from(curvePath);
        fillPath.lineTo(coords.last.dx, topPadding + chartHeight);
        fillPath.lineTo(coords.first.dx, topPadding + chartHeight);
        fillPath.close();

        final fillPaint = Paint()
          ..color = color.withValues(alpha: 0.05)
          ..style = PaintingStyle.fill;

        canvas.drawPath(fillPath, fillPaint);

        // Draw Main Stroke Path
        final strokePaint = Paint()
          ..color = color
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;

        canvas.drawPath(curvePath, strokePaint);
      }

      // Draw solid vertex points (no glow)
      final dotInnerPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;

      final dotOuterPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      for (int i = 0; i < coords.length; i++) {
        final pt = coords[i];
        final val = originalData[i];

        canvas.drawCircle(pt, 4.0, dotOuterPaint);
        canvas.drawCircle(pt, 1.8, dotInnerPaint);

        // Draw value label text
        final textPainter = TextPainter(
          text: TextSpan(
            text: val.toStringAsFixed(val % 1 == 0 ? 0 : 1),
            style: GoogleFonts.plusJakartaSans(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();

        final double yOffset = isDiastolic ? 8.0 : -18.0;
        textPainter.paint(
          canvas,
          Offset(pt.dx - textPainter.width / 2, pt.dy + yOffset),
        );
      }
    }

    // Paint Diastolic (drawn below Systolic)
    if (diaCoords != null && diastolicPoints != null) {
      paintLineCurve(diaCoords, diastolicPoints!, AppColors.primary, isDiastolic: true);
    }

    // Paint Systolic or single Asam Urat curve
    paintLineCurve(sysCoords, systolicPoints, diastolicPoints != null ? AppColors.tertiary : AppColors.primary);

    // Draw Month Labels at the bottom of the chart
    for (int i = 0; i < monthLabels.length; i++) {
      final double x = getX(i, monthLabels.length);
      final double y = size.height - 12.0;

      final labelPainter = TextPainter(
        text: TextSpan(
          text: monthLabels[i],
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.textSecondary,
            fontSize: 10,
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
  bool shouldRepaint(covariant CurveChartPainter oldDelegate) {
    return oldDelegate.animProgress != animProgress ||
        oldDelegate.systolicPoints != systolicPoints ||
        oldDelegate.diastolicPoints != diastolicPoints ||
        oldDelegate.monthLabels != monthLabels ||
        oldDelegate.minY != minY ||
        oldDelegate.maxY != maxY;
  }
}
