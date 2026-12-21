import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme.dart';
import '../pasien/detail_pasien_screen.dart';
import '../../widgets/app_pull_to_refresh.dart';
import '../../widgets/layanan_detail_components.dart';
import '../../constants/medical_guidelines.dart';

class LayananTensiScreen extends StatefulWidget {
  final int? initialMonth;
  final int? initialYear;

  const LayananTensiScreen({
    super.key,
    this.initialMonth,
    this.initialYear,
  });

  @override
  State<LayananTensiScreen> createState() => _LayananTensiScreenState();
}

class _LayananTensiScreenState extends State<LayananTensiScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  late int _selectedMonth;
  late int _selectedYear;

  static const List<String> _filters = [
    'Semua',
    'Normal',
    'Waspada',
    'Hipertensi 1',
    'Hipertensi 2',
    'Rendah',
  ];

  List<Map<String, dynamic>> _allRecords = [];
  int _totalPatientsCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = widget.initialMonth ?? now.month;
    _selectedYear = widget.initialYear ?? now.year;
    _fetchTensiRecords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _stepMonth(int delta) {
    final next = DateTime(_selectedYear, _selectedMonth + delta, 1);
    setState(() {
      _selectedMonth = next.month;
      _selectedYear = next.year;
    });
    _fetchTensiRecords();
  }

  Future<void> _fetchTensiRecords() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final range = layananMonthDateRange(_selectedMonth, _selectedYear);
      final patientsResponse = await Supabase.instance.client
          .from('patients')
          .select('id');
      final totalPatients = patientsResponse.length;

      final response = await Supabase.instance.client
          .from('screenings')
          .select('*, patients(*)')
          .not('blood_pressure', 'is', null)
          .gte('date', range.start)
          .lte('date', range.end)
          .order('date', ascending: false);

      final data = List<Map<String, dynamic>>.from(response);
      final records = <Map<String, dynamic>>[];

      for (final item in data) {
        final patientMap = item['patients'] as Map<String, dynamic>?;
        if (patientMap == null) continue;

        final bp = item['blood_pressure'] as String;
        final parts = bp.split('/');
        if (parts.length != 2) continue;

        final sys = int.tryParse(parts[0].trim());
        final dia = int.tryParse(parts[1].trim());
        if (sys == null || dia == null) continue;

        final eval = MedicalGuidelines.evaluateBloodPressure(sys, dia);
        final birthDate = DateTime.parse(patientMap['birth_date'] as String);
        final age = (DateTime.now().difference(birthDate).inDays / 365).floor().toString();
        final gender = patientMap['gender'] as String? ?? 'Laki-laki';
        final date = DateTime.parse(item['date'] as String);

        records.add({
          'id': patientMap['id'],
          'name': patientMap['name'],
          'age': age,
          'address': patientMap['address'] ?? '-',
          'gender': gender,
          'birthDate': birthDate,
          'systolic': sys,
          'diastolic': dia,
          'bpStatus': eval.label,
          'bpShortStatus': eval.shortLabel,
          'statusColor': eval.color,
          'checkDate': layananFormatIndonesianDate(date),
          'avatarBg': gender == 'Laki-laki'
              ? const Color(0xFFE8EEF5)
              : AppColors.secondaryContainer,
          'avatarColor': gender == 'Laki-laki'
              ? const Color(0xFF2B5B84)
              : AppColors.primary,
        });
      }

      if (mounted) {
        setState(() {
          _totalPatientsCount = totalPatients;
          _allRecords = records;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data tensi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredRecords {
    final query = _searchQuery.trim().toLowerCase();
    return _allRecords.where((p) {
      final nameMatches = query.isEmpty ||
          p['name'].toString().toLowerCase().contains(query);
      final filterMatches =
          _selectedFilter == 'Semua' || p['bpShortStatus'] == _selectedFilter;
      return nameMatches && filterMatches;
    }).toList();
  }

  int _countForStatus(String shortStatus) {
    if (shortStatus == 'Semua') return _allRecords.length;
    return _allRecords.where((p) => p['bpShortStatus'] == shortStatus).length;
  }

  int get _uniquePatientsCount =>
      _allRecords.map((p) => p['id']).toSet().length;

  int get _normalCount => _countForStatus('Normal');
  int get _warningCount =>
      _countForStatus('Waspada') +
      _countForStatus('Hipertensi 1') +
      _countForStatus('Rendah');
  int get _highCount => _countForStatus('Hipertensi 2');

  int get _avgSys {
    if (_allRecords.isEmpty) return 0;
    final sum = _allRecords.fold<int>(0, (acc, p) => acc + (p['systolic'] as int));
    return (sum / _allRecords.length).round();
  }

  int get _avgDia {
    if (_allRecords.isEmpty) return 0;
    final sum = _allRecords.fold<int>(0, (acc, p) => acc + (p['diastolic'] as int));
    return (sum / _allRecords.length).round();
  }

  int get _coveragePct => _totalPatientsCount > 0
      ? (_uniquePatientsCount / _totalPatientsCount * 100).clamp(0, 100).round()
      : 0;

  int get _hipertensionRate => _allRecords.isEmpty
      ? 0
      : (_highCount / _allRecords.length * 100).round();

  @override
  Widget build(BuildContext context) {
    final total = _allRecords.length;
    final filtered = _filteredRecords;
    final periodName = '${layananMonthNames[_selectedMonth - 1]} $_selectedYear';

    return Scaffold(
      backgroundColor: AppColors.backgroundAlt,
      body: Column(
        children: [
          LayananDetailAppBar(
            title: 'Pemeriksaan Tensi',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: AppPullToRefresh(
              onRefresh: _fetchTensiRecords,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.only(
                  top: 16.0,
                  left: 20.0,
                  right: 20.0,
                  bottom: 32.0 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayananMonthBar(
                      month: _selectedMonth,
                      year: _selectedYear,
                      onPrevious: () => _stepMonth(-1),
                      onNext: () => _stepMonth(1),
                    ),
                    const SizedBox(height: 14.0),
                    LayananStatsCard(
                      totalChecks: total,
                      uniquePatients: _uniquePatientsCount,
                      totalPatients: _totalPatientsCount,
                      coveragePct: _coveragePct,
                      subtitleLabel: 'Pemeriksaan tensi pada $periodName',
                      avgLabel: 'Rata-rata Tekanan',
                      avgValue: total > 0 ? '$_avgSys/$_avgDia' : '-',
                      avgUnit: 'mmHg',
                      riskLabel: 'Hipertensi Tahap 2',
                      riskValue: '$_hipertensionRate%',
                      riskSuffix: _highCount > 0 ? '$_highCount data' : 'Aman',
                      riskColor: _highCount > 0 ? AppColors.error : AppColors.primary,
                    ),
                    const SizedBox(height: 14.0),
                    LayananDistributionCard(
                      title: 'Distribusi Tekanan Darah',
                      subtitle: 'Proporsi hasil pemeriksaan bulan $periodName',
                      totalCount: total,
                      segments: [
                        LayananDistributionSegment(
                          label: 'Normal',
                          rangeHint: '<120/80 mmHg',
                          count: _normalCount,
                          fraction: total > 0 ? _normalCount / total : 0,
                          color: AppColors.primary,
                        ),
                        LayananDistributionSegment(
                          label: 'Waspada',
                          rangeHint: 'Pra / HT1 / Rendah',
                          count: _warningCount,
                          fraction: total > 0 ? _warningCount / total : 0,
                          color: AppColors.statusWarning,
                        ),
                        LayananDistributionSegment(
                          label: 'Hipertensi 2',
                          rangeHint: '≥140/90 mmHg',
                          count: _highCount,
                          fraction: total > 0 ? _highCount / total : 0,
                          color: AppColors.error,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22.0),
                    LayananSectionHeader(
                      title: 'Daftar Hasil Pemeriksaan',
                      count: filtered.length,
                    ),
                    const SizedBox(height: 12.0),
                    LayananSearchField(
                      controller: _searchController,
                      query: _searchQuery,
                      hintText: 'Cari nama lansia...',
                      onChanged: (val) => setState(() => _searchQuery = val),
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                    const SizedBox(height: 10.0),
                    LayananFilterBar(
                      selected: _selectedFilter,
                      onSelected: (filter) => setState(() => _selectedFilter = filter),
                      options: _filters.map((filter) {
                        Color? dotColor;
                        if (filter == 'Normal') dotColor = AppColors.primary;
                        if (filter == 'Hipertensi 2') dotColor = AppColors.error;
                        if (filter == 'Waspada' ||
                            filter == 'Hipertensi 1' ||
                            filter == 'Rendah') {
                          dotColor = AppColors.statusWarning;
                        }
                        return LayananFilterOption(
                          label: filter,
                          count: _countForStatus(filter),
                          dotColor: dotColor,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14.0),
                    _buildList(filtered, periodName),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> list, String periodName) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40.0),
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      );
    }

    if (list.isEmpty) {
      return LayananEmptyState(
        title: _allRecords.isEmpty
            ? 'Belum Ada Pemeriksaan'
            : 'Data Tidak Ditemukan',
        message: _allRecords.isEmpty
            ? 'Belum ada pemeriksaan tensi tercatat pada $periodName.'
            : 'Coba ubah kata kunci pencarian atau pilih filter status lain.',
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10.0),
      itemBuilder: (context, index) {
        final p = list[index];
        final name = p['name'] as String;
        final status = p['bpStatus'] as String;
        final bDate = p['birthDate'] as DateTime;

        return LayananPatientCard(
          name: name,
          age: p['age'] as String,
          checkDate: p['checkDate'] as String,
          statusLabel: status,
          statusColor: p['statusColor'] as Color,
          valueText: '${p['systolic']}/${p['diastolic']}',
          unitText: 'mmHg',
          avatarBg: p['avatarBg'] as Color,
          avatarColor: p['avatarColor'] as Color,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailPasienScreen(
                  id: p['id'] as String?,
                  name: name,
                  age: p['age'] as String,
                  gender: p['gender'] as String,
                  address: p['address'] as String,
                  birthDate: layananFormatIndonesianDate(bDate),
                  birthDateTime: bDate,
                  healthStatus: p['bpShortStatus'] == 'Normal'
                      ? 'Kesehatan Stabil'
                      : p['bpShortStatus'] == 'Hipertensi 2'
                          ? 'Perlu Perhatian'
                          : 'Pantauan Sedang',
                  avatarBg: p['avatarBg'] as Color?,
                  avatarColor: p['avatarColor'] as Color?,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
