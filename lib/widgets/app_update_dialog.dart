import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';

import '../services/app_update_service.dart';
import '../theme.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo updateInfo;

  const AppUpdateDialog({
    super.key,
    required this.updateInfo,
  });

  static Future<void> show(BuildContext context, AppUpdateInfo updateInfo) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => AppUpdateDialog(updateInfo: updateInfo),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _errorMessage;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _startUpdate() async {
    final cancelToken = CancelToken();
    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _errorMessage = null;
      _cancelToken = cancelToken;
    });

    try {
      final filePath = await AppUpdateService.instance.downloadApk(
        url: widget.updateInfo.apkDownloadUrl,
        fileName: widget.updateInfo.apkFileName,
        cancelToken: cancelToken,
        onProgress: (value) {
          if (mounted) {
            setState(() => _progress = value);
          }
        },
      );

      if (!mounted) return;
      final result = await AppUpdateService.instance.installApk(filePath);

      if (!mounted) return;
      if (result.type == ResultType.done) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _isDownloading = false;
          _errorMessage =
              'Gagal membuka installer (${result.message}). Pastikan izin pasang aplikasi diaktifkan.';
        });
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        if (mounted) {
          setState(() {
            _isDownloading = false;
            _progress = 0.0;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _errorMessage = 'Gagal mengunduh pembaruan. Periksa koneksi internet Anda.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _errorMessage = 'Terjadi kesalahan saat memproses pembaruan.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.updateInfo;
    final percent = (_progress * 100).round();
    final screenHeight = MediaQuery.sizeOf(context).height;
    final changelogMaxHeight = (screenHeight * 0.36).clamp(180.0, 300.0);

    return PopScope(
      canPop: !_isDownloading,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(22.0, 22.0, 22.0, 16.0),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: AppColors.primary,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pembaruan Tersedia',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _VersionTransitionBadge(
                            currentVersion: info.currentVersion,
                            latestVersion: info.latestVersion,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18.0),
                Row(
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Catatan Pembaruan',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8.0),
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(maxHeight: changelogMaxHeight),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(
                      color: AppColors.borderSubtle.withValues(alpha: 0.8),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15.0),
                    child: Scrollbar(
                      radius: const Radius.circular(8),
                      thickness: 3.5,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
                        child: _ChangelogContent(rawNotes: info.releaseNotes),
                      ),
                    ),
                  ),
                ),
                if (_isDownloading) ...[
                  const SizedBox(height: 16.0),
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Mengunduh pembaruan...',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '$percent%',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6.0),
                          child: LinearProgressIndicator(
                            value: _progress > 0 ? _progress : null,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceContainerLowest,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12.0),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                    decoration: BoxDecoration(
                      color: AppColors.errorContainer.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1.0),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20.0),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor:
                          AppColors.primary.withValues(alpha: 0.6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                    ),
                    onPressed: _isDownloading ? null : _startUpdate,
                    child: Text(
                      _isDownloading
                          ? 'Sedang Mengunduh...'
                          : (_errorMessage != null
                              ? 'Coba Lagi'
                              : 'Update Sekarang'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6.0),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    onPressed: () {
                      if (_isDownloading) {
                        _cancelToken?.cancel();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Text(
                      _isDownloading ? 'Batalkan Unduhan' : 'Nanti Saja',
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
      ),
    );
  }
}

class _VersionTransitionBadge extends StatelessWidget {
  final String currentVersion;
  final String latestVersion;

  const _VersionTransitionBadge({
    required this.currentVersion,
    required this.latestVersion,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.borderSubtle,
              width: 0.8,
            ),
          ),
          child: Text(
            'v$currentVersion',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const Icon(
          Icons.arrow_forward_rounded,
          size: 13,
          color: AppColors.textTertiary,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'v$latestVersion',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChangelogContent extends StatelessWidget {
  final String rawNotes;

  const _ChangelogContent({required this.rawNotes});

  @override
  Widget build(BuildContext context) {
    final blocks = _parseChangelogBlocks(rawNotes);
    if (blocks.isEmpty) {
      return Text(
        'Pembaruan performa dan perbaikan bug.',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          color: AppColors.textSecondary,
          height: 1.5,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < blocks.length; i++)
          _buildBlock(blocks[i], isFirst: i == 0),
      ],
    );
  }

  Widget _buildBlock(_ChangelogBlock block, {required bool isFirst}) {
    final baseStyle = GoogleFonts.plusJakartaSans(
      fontSize: 12.8,
      color: AppColors.textSecondary,
      height: 1.52,
    );

    switch (block.type) {
      case _ChangelogBlockType.heading:
        final isMajor = block.level <= 2;
        return Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : (isMajor ? 14 : 10), bottom: 4),
          child: Row(
            children: [
              if (!isMajor) ...[
                Container(
                  width: 4,
                  height: 14,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(
                      block.text,
                      baseStyle: GoogleFonts.plusJakartaSans(
                        fontSize: isMajor ? 14 : 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: isMajor ? -0.2 : -0.1,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

      case _ChangelogBlockType.bullet:
        final indent = block.indentLevel * 14.0;
        final isNested = block.indentLevel > 0;
        return Padding(
          padding: EdgeInsets.only(left: indent, top: isFirst ? 0 : 4, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: isNested ? 5 : 6,
                height: isNested ? 5 : 6,
                margin: const EdgeInsets.only(top: 7.5, right: 9),
                decoration: BoxDecoration(
                  color: isNested ? Colors.transparent : AppColors.primary,
                  shape: BoxShape.circle,
                  border: isNested
                      ? Border.all(color: AppColors.textTertiary, width: 1.2)
                      : null,
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(block.text, baseStyle: baseStyle),
                  ),
                ),
              ),
            ],
          ),
        );

      case _ChangelogBlockType.numbered:
        return Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : 4, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  '${block.orderLabel}.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.8,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.52,
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInlineSpans(block.text, baseStyle: baseStyle),
                  ),
                ),
              ),
            ],
          ),
        );

      case _ChangelogBlockType.quote:
        return Container(
          width: double.infinity,
          margin: EdgeInsets.only(top: isFirst ? 0 : 8, bottom: 4),
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(8),
            border: const Border(
              left: BorderSide(color: AppColors.primary, width: 3),
            ),
          ),
          child: Text.rich(
            TextSpan(
              children: _parseInlineSpans(
                block.text,
                baseStyle: baseStyle.copyWith(fontSize: 12.3),
              ),
            ),
          ),
        );

      case _ChangelogBlockType.divider:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderSubtle.withValues(alpha: 0.9),
          ),
        );

      case _ChangelogBlockType.paragraph:
        return Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : 6, bottom: 2),
          child: Text.rich(
            TextSpan(
              children: _parseInlineSpans(block.text, baseStyle: baseStyle),
            ),
          ),
        );
    }
  }
}

enum _ChangelogBlockType {
  heading,
  bullet,
  numbered,
  quote,
  divider,
  paragraph,
}

class _ChangelogBlock {
  final _ChangelogBlockType type;
  final String text;
  final int level;
  final int indentLevel;
  final String orderLabel;

  const _ChangelogBlock({
    required this.type,
    required this.text,
    this.level = 0,
    this.indentLevel = 0,
    this.orderLabel = '',
  });
}

List<_ChangelogBlock> _parseChangelogBlocks(String raw) {
  final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
  if (normalized.isEmpty) return const [];

  final lines = normalized.split('\n');
  final blocks = <_ChangelogBlock>[];
  final headingPattern = RegExp(r'^(#{1,4})\s+(.+)$');
  final bulletPattern = RegExp(r'^(\s*)[-*•]\s+(.+)$');
  final numberedPattern = RegExp(r'^(\s*)(\d+)[.)]\s+(.+)$');
  final dividerPattern = RegExp(r'^([-*_])\1{2,}$');
  final quotePattern = RegExp(r'^>\s*(.+)$');

  for (final rawLine in lines) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) continue;

    if (dividerPattern.hasMatch(trimmed)) {
      blocks.add(
        const _ChangelogBlock(type: _ChangelogBlockType.divider, text: ''),
      );
      continue;
    }

    final headingMatch = headingPattern.firstMatch(trimmed);
    if (headingMatch != null) {
      blocks.add(
        _ChangelogBlock(
          type: _ChangelogBlockType.heading,
          level: headingMatch.group(1)!.length,
          text: headingMatch.group(2)!.trim(),
        ),
      );
      continue;
    }

    final bulletMatch = bulletPattern.firstMatch(rawLine);
    if (bulletMatch != null) {
      final leadingSpaces = bulletMatch.group(1)!.replaceAll('\t', '  ').length;
      blocks.add(
        _ChangelogBlock(
          type: _ChangelogBlockType.bullet,
          indentLevel: (leadingSpaces ~/ 2).clamp(0, 2),
          text: bulletMatch.group(2)!.trim(),
        ),
      );
      continue;
    }

    final numberedMatch = numberedPattern.firstMatch(rawLine);
    if (numberedMatch != null) {
      blocks.add(
        _ChangelogBlock(
          type: _ChangelogBlockType.numbered,
          orderLabel: numberedMatch.group(2)!,
          text: numberedMatch.group(3)!.trim(),
        ),
      );
      continue;
    }

    final quoteMatch = quotePattern.firstMatch(trimmed);
    if (quoteMatch != null) {
      blocks.add(
        _ChangelogBlock(
          type: _ChangelogBlockType.quote,
          text: quoteMatch.group(1)!.trim(),
        ),
      );
      continue;
    }

    blocks.add(
      _ChangelogBlock(type: _ChangelogBlockType.paragraph, text: trimmed),
    );
  }

  return blocks;
}

List<InlineSpan> _parseInlineSpans(
  String input, {
  required TextStyle baseStyle,
}) {
  final pattern = RegExp(
    r'(\*\*[^*]+\*\*|`[^`]+`|\[[^\]]+\]\([^)]+\)|(?<!\*)\*[^*\n]+\*(?!\*))',
  );

  final spans = <InlineSpan>[];
  int lastIndex = 0;

  for (final match in pattern.allMatches(input)) {
    if (match.start > lastIndex) {
      spans.add(
        TextSpan(
          text: input.substring(lastIndex, match.start),
          style: baseStyle,
        ),
      );
    }

    final token = match.group(0)!;
    if (token.startsWith('**') && token.endsWith('**')) {
      spans.add(
        TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      );
    } else if (token.startsWith('`') && token.endsWith('`')) {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              token.substring(1, token.length - 1),
              style: baseStyle.copyWith(
                fontSize: (baseStyle.fontSize ?? 12.8) - 1.0,
                fontWeight: FontWeight.w600,
                color: AppColors.onPrimaryFixedVariant,
                height: 1.2,
              ),
            ),
          ),
        ),
      );
    } else if (token.startsWith('[')) {
      final linkMatch = RegExp(r'^\[([^\]]+)\]\([^)]+\)$').firstMatch(token);
      spans.add(
        TextSpan(
          text: linkMatch?.group(1) ?? token,
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      );
    } else if (token.startsWith('*') && token.endsWith('*')) {
      spans.add(
        TextSpan(
          text: token.substring(1, token.length - 1),
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    }

    lastIndex = match.end;
  }

  if (lastIndex < input.length) {
    spans.add(
      TextSpan(
        text: input.substring(lastIndex),
        style: baseStyle,
      ),
    );
  }

  return spans;
}
