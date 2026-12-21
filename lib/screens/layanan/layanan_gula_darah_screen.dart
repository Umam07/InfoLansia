import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme.dart';
import '../pasien/detail_pasien_screen.dart';
import '../../widgets/app_pull_to_refresh.dart';
import '../../widgets/layanan_detail_components.dart';
import '../../constants/medical_guidelines.dart';

class LayananGulaDarahScreen extends StatefulWidget {
  final int? initialMonth;
  final int? initialYear;

  const LayananGulaDarahScreen({
    super.key,
    this.initialMonth,
    this.initialYear,
  });

  @override
  State<LayananGulaDarahScreen> createState() => _LayananGulaDarahScreenState();
}

class _LayananGulaDarahScreenState extends State<LayananGulaDarahScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  late int _selectedMonth;
  late int _selectedYear;

  static const List<String> _filters = [
    'Semua',
    'Normal',
    'Prediabetes',
    'Diabetes',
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
    _fetchGulaRecords();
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
    _fetchGulaRecords();
  }

  Future<void> _fetchGulaRecords() async {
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
          .not('blood_sugar', 'is', null)
          .gte('date', range.start)
          .lte('date', range.end)
          .order('date', ascending: false);

      final data = List<Map<String, dynamic>>.from(response);
      final records = <Map<String, dynamic>>[];

      for (final item in data) {
        final patientMap = item['patients'] as Map<String, dynamic>?;
        if (patientMap == null) continue;

        final sugarVal = item['blood_sugar'] != null
            ? num.tryParse(item['blood_sugar'].toString())?.round()
            : null;
        if (sugarVal == null) continue;

        final eval = MedicalGuidelines.evaluateBloodSugar(sugarVal);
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
          'glucose': sugarVal,
          'sugarStatus': eval.shortLabel,
          'sugarLabel': eval.label,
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
            content: Text('Gagal memuat data gula darah: $e'),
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
          _selectedFilter == 'Semua' || p['sugarStatus'] == _selectedFilter;
      return nameMatches && filterMatches;
    }).toList();
  }

  int _countForStatus(String status) {
    if (status == 'Semua') return _allRecords.length;
    return _allRecords.where((p) => p['sugarStatus'] == status).length;
  }

  int get _uniquePatientsCount =>
      _allRecords.map((p) => p['id']).toSet().length;

  int get _normalCount => _countForStatus('Normal');
  int get _preCount => _countForStatus('Prediabetes');
  int get _highCount => _countForStatus('Diabetes');

  int get _avgSugar {
    if (_allRecords.isEmpty) return 0;
    final sum = _allRecords.fold<int>(0, (acc, p) => acc + (p['glucose'] as int));
    return (sum / _allRecords.length).round();
  }

  int get _coveragePct => _totalPatientsCount > 0
      ? (_uniquePatientsCount / _totalPatientsCount * 100).clamp(0, 100).round()
      : 0;

  int get _riskRate => _allRecords.isEmpty
      ? 0
      : ((_highCount + _preCount) / _allRecords.length * 100).round();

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
            title: 'Cek Gula Darah',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: AppPullToRefresh(
              onRefresh: _fetchGulaRecords,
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
                      subtitleLabel: 'Pemeriksaan gula darah pada $periodName',
                      avgLabel: 'Rata-rata Glukosa',
                      avgValue: total > 0 ? '$_avgSugar' : '-',
                      avgUnit: 'mg/dL',
                      riskLabel: 'Laju Risiko',
                      riskValue: '$_riskRate%',
                      riskSuffix: (_highCount + _preCount) > 0
                          ? '${_highCount + _preCount} data'
                          : 'Aman',
                      riskColor: _riskRate > 20
                          ? AppColors.error
                          : (_riskRate > 0 ? AppColors.statusWarning : AppColors.primary),
                    ),
                    const SizedBox(height: 14.0),
                    LayananDistributionCard(
                      title: 'Distribusi Gula Darah',
                      subtitle: 'Proporsi hasil pemeriksaan bulan $periodName',
                      totalCount: total,
                      segments: [
                        LayananDistributionSegment(
                          label: 'Normal',
                          rangeHint: '<140 mg/dL',
                          count: _normalCount,
                          fraction: total > 0 ? _normalCount / total : 0,
                          color: AppColors.primary,
                        ),
                        LayananDistributionSegment(
                          label: 'Prediabetes',
                          rangeHint: '140-199 mg/dL',
                          count: _preCount,
                          fraction: total > 0 ? _preCount / total : 0,
                          color: AppColors.statusWarning,
                        ),
                        LayananDistributionSegment(
                          label: 'Diabetes',
                          rangeHint: '≥200 mg/dL',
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
                        if (filter == 'Prediabetes') dotColor = AppColors.statusWarning;
                        if (filter == 'Diabetes') dotColor = AppColors.error;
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
            ? 'Belum ada pemeriksaan gula darah tercatat pada $periodName.'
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
        final bDate = p['birthDate'] as DateTime;

        return LayananPatientCard(
          name: name,
          age: p['age'] as String,
          checkDate: p['checkDate'] as String,
          statusLabel: p['sugarStatus'] as String,
          statusColor: p['statusColor'] as Color,
          valueText: '${p['glucose']}',
          unitText: 'mg/dL',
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
                  healthStatus: p['sugarStatus'] == 'Normal'
                      ? 'Kesehatan Stabil'
                      : p['sugarStatus'] == 'Diabetes'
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
