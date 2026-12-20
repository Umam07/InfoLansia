import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:drift/drift.dart' as drift;

import '../../theme.dart';
import '../../widgets/app_toast.dart';
import '../../database/app_database.dart';
import '../../services/sync_service.dart';
import '../../utils/uuid_generator.dart';
import 'import_pasien_screen.dart';
import 'detail_pasien_screen.dart';

class TambahLansiaScreen extends StatefulWidget {

  const TambahLansiaScreen({super.key});

  @override
  State<TambahLansiaScreen> createState() => _TambahLansiaScreenState();
}

class _TambahLansiaScreenState extends State<TambahLansiaScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Selected State
  String _selectedGender = 'L'; // 'L' = Laki-laki, 'P' = Perempuan
  DateTime? _selectedDate;

  // Submit Button State
  bool _isLoading = false;
  bool _isSuccess = false;

  @override
  void dispose() {
    _nameController.dispose();
    _dateController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // Indonesian Date Formatter
  String _formatDate(DateTime date) {
    final List<String> months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Calculate age from selected birth date
  int? get _calculatedAge {
    if (_selectedDate == null) return null;
    final now = DateTime.now();
    int age = now.year - _selectedDate!.year;
    if (now.month < _selectedDate!.month ||
        (now.month == _selectedDate!.month && now.day < _selectedDate!.day)) {
      age--;
    }
    return age;
  }

  // Date Picker Handler
  Future<void> _selectDate(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime(1955, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = _formatDate(picked);
      });
    }
  }

  // Form Submission
  void _handleSubmit() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (_formKey.currentState!.validate()) {
      if (_selectedDate == null) {
        AppToast.show(
          context: context,
          message: 'Tanggal lahir wajib dipilih',
          type: AppToastType.warning,
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final birthDateStr = _selectedDate!.toIso8601String().split('T').first;
        final genderStr = _selectedGender == 'L' ? 'Laki-laki' : 'Perempuan';
        final nameStr = _nameController.text.trim();
        final addressStr = _addressController.text.trim();

        // Cek duplikasi: hanya jika Nama + Tanggal Lahir + Jenis Kelamin sama persis
        final duplicate = await AppDatabase.instance.findDuplicatePatient(
          name: nameStr,
          birthDate: birthDateStr,
          gender: genderStr,
        );

        if (duplicate != null) {
          setState(() {
            _isLoading = false;
          });
          if (mounted) {
            _showDuplicateWarningDialog(duplicate);
          }
          return;
        }

        final newId = UuidGenerator.generate();
        final now = DateTime.now();

        // 1. Simpan ke database lokal Drift (Offline-First)
        await AppDatabase.instance.upsertPatient(
          LocalPatientsCompanion(
            id: drift.Value(newId),
            name: drift.Value(nameStr),
            gender: drift.Value(genderStr),
            birthDate: drift.Value(birthDateStr),
            address: drift.Value(addressStr),
            category: const drift.Value('Rutin'),
            isSynced: const drift.Value(false),
            syncAction: const drift.Value('insert'),
            updatedAt: drift.Value(now),
            createdAt: drift.Value(now),
          ),
        );

        // 2. Memicu sinkronisasi di latar belakang jika ada internet
        SyncService.instance.syncAll();

        setState(() {
          _isLoading = false;
          _isSuccess = true;
        });

        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showSuccessDialog();
          }
        });
      } catch (e) {
        debugPrint('[TambahLansia] Gagal menyimpan data lansia: $e');
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          AppToast.show(
            context: context,
            message: 'Gagal menyimpan data lansia. Silakan coba lagi atau hubungi petugas teknis.',
            type: AppToastType.error,
          );
        }
      }
    }
  }

  // Dialog Peringatan Duplikasi Data Lansia
  void _showDuplicateWarningDialog(LocalPatient existing) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(24.0),
                border: Border.all(
                  color: AppColors.borderSubtle,
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFD97706),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Center(
                    child: Text(
                      'Data Lansia Sudah Terdaftar',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Warga lansia dengan kombinasi Nama, Tanggal Lahir, dan Jenis Kelamin berikut sudah tersimpan di sistem:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: AppColors.borderSubtle.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDuplicateInfoRow(Icons.person_outline_rounded, 'Nama:', existing.name),
                        const SizedBox(height: 6.0),
                        _buildDuplicateInfoRow(Icons.cake_outlined, 'Tgl Lahir:', existing.birthDate),
                        const SizedBox(height: 6.0),
                        _buildDuplicateInfoRow(Icons.wc_outlined, 'Kelamin:', existing.gender),
                        const SizedBox(height: 6.0),
                        _buildDuplicateInfoRow(Icons.location_on_outlined, 'Alamat:', existing.address),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  Text(
                    'Untuk mencegah data ganda, pendaftaran baru dengan identitas identik tidak dapat diproses.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailPasienScreen(
                              id: existing.id,
                              name: existing.name,
                              gender: existing.gender,
                              birthDate: existing.birthDate,
                              address: existing.address,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Lihat Profil Lansia Terdaftar',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(
                        'Tutup & Periksa Kembali',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDuplicateInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }


  // Clean Success Dialog
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(24.0),
                border: Border.all(
                  color: AppColors.borderSubtle,
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 18.0),
                  Text(
                    'Pendaftaran Berhasil!',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Data lansia baru atas nama "${_nameController.text.trim()}" telah berhasil disimpan ke database Posyandu.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24.0),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext); // Close dialog
                        Navigator.pop(context, {'success': true}); // Pop screen back to PasienScreen
                      },
                      child: Text(
                        'Kembali ke Menu Pasien',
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      },
      child: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Scaffold(
          backgroundColor: AppColors.backgroundAlt,
          appBar: _buildAppBar(context),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(
                left: 20.0,
                right: 20.0,
                top: 16.0,
                bottom: 32.0 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Subtle Excel Import Shortcut
                  _buildExcelImportRow(context),
                  const SizedBox(height: 16.0),

                  // Unified Clean Form Card
                  _buildFormCard(context),
                  const SizedBox(height: 16.0),

                  // Minimalist Helper Note
                  _buildInfoNote(),
                  const SizedBox(height: 24.0),

                  // Primary CTA Submit Button
                  _buildSubmitButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Clean Minimalist AppBar
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.backgroundAlt,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      leadingWidth: 56,
      leading: IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(
          Icons.arrow_back_rounded,
          color: AppColors.textPrimary,
          size: 22.0,
        ),
        tooltip: 'Kembali',
      ),
      title: Text(
        'Tambah Lansia Baru',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  // Understated Excel Import Shortcut
  Widget _buildExcelImportRow(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(14.0),
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push<int>(
            context,
            MaterialPageRoute(
              builder: (context) => const ImportPasienScreen(),
            ),
          );
          if (result != null && result > 0 && context.mounted) {
            Navigator.pop(context, {'success': true});
          }
        },
        borderRadius: BorderRadius.circular(14.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: AppColors.borderSubtle.withValues(alpha: 0.8),
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.table_chart_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Impor banyak data dari Excel (.xlsx)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Unified Clean Form Card (Flat, Bordered, Zero Shadow)
  Widget _buildFormCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.8),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Nama Lengkap
          _buildFieldLabel('Nama Lengkap'),
          const SizedBox(height: 8.0),
          _buildNameField(),
          const SizedBox(height: 20.0),

          // 2. Jenis Kelamin
          _buildFieldLabel('Jenis Kelamin'),
          const SizedBox(height: 8.0),
          _buildGenderSelector(),
          const SizedBox(height: 20.0),

          // 3. Tanggal Lahir
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFieldLabel('Tanggal Lahir'),
              if (_calculatedAge != null)
                Text(
                  '$_calculatedAge Tahun',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          _buildDateField(context),
          const SizedBox(height: 20.0),

          // 4. Alamat Domisili
          _buildFieldLabel('Alamat Domisili'),
          const SizedBox(height: 8.0),
          _buildAddressField(),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }

  // Nama Lengkap Field
  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      decoration: _buildInputDecoration(
        hint: 'Nama sesuai KTP, mis. Siti Aminah',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Nama lengkap wajib diisi';
        }
        if (value.trim().length < 3) {
          return 'Nama minimal 3 karakter';
        }
        return null;
      },
    );
  }

  // Clean Unified Segmented Gender Selector
  Widget _buildGenderSelector() {
    final isMale = _selectedGender == 'L';

    return Container(
      height: 46.0,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          _buildGenderOption(
            label: 'Laki-laki',
            icon: Icons.male_rounded,
            isSelected: isMale,
            activeColor: AppColors.primary,
            onTap: () => setState(() => _selectedGender = 'L'),
          ),
          const SizedBox(width: 4.0),
          _buildGenderOption(
            label: 'Perempuan',
            icon: Icons.female_rounded,
            isSelected: !isMale,
            activeColor: AppColors.tertiary,
            onTap: () => setState(() => _selectedGender = 'P'),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderOption({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(9.0),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tanggal Lahir Field
  Widget _buildDateField(BuildContext context) {
    return InkWell(
      onTap: () => _selectDate(context),
      borderRadius: BorderRadius.circular(12.0),
      child: TextFormField(
        controller: _dateController,
        enabled: false,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        decoration: _buildInputDecoration(
          hint: 'Pilih tanggal lahir',
          suffixIcon: Icons.calendar_today_outlined,
        ),
        validator: (value) {
          if (_selectedDate == null) {
            return 'Tanggal lahir wajib dipilih';
          }
          return null;
        },
      ),
    );
  }

  // Alamat Lengkap Field
  Widget _buildAddressField() {
    return TextFormField(
      controller: _addressController,
      maxLines: 3,
      minLines: 2,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 1.45,
      ),
      decoration: _buildInputDecoration(
        hint: 'Contoh: Jl. Mawar No. 12, RT 04/RW 06',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Alamat lengkap wajib diisi';
        }
        return null;
      },
    );
  }

  // Minimalist Helper Note
  Widget _buildInfoNote() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1.5),
            child: Icon(
              Icons.info_outline_rounded,
              color: AppColors.textTertiary,
              size: 16.0,
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Pastikan data sesuai KTP untuk memudahkan pencatatan riwayat skrining Posyandu.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.0,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Primary CTA Button (Strict Squircle, height: 52, zero glow, zero gradient)
  Widget _buildSubmitButton() {
    return SizedBox(
      height: 52.0,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading || _isSuccess ? null : _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22.0,
                height: 22.0,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.4,
                ),
              )
            : Text(
                _isSuccess ? 'Data Tersimpan' : 'Simpan Data Lansia',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  // Clean Minimalist Input Decoration
  InputDecoration _buildInputDecoration({
    required String hint,
    IconData? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.plusJakartaSans(
        color: AppColors.textTertiary,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
      ),
      suffixIcon: suffixIcon != null
          ? Icon(
              suffixIcon,
              color: AppColors.textTertiary,
              size: 18.0,
            )
          : null,
      filled: true,
      fillColor: AppColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 13.0),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: AppColors.borderSubtle.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 1.4,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: AppColors.borderSubtle.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
    );
  }
}
