import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import '../services/network_connectivity_service.dart';
import '../services/sync_service.dart';

class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NetworkConnectivityService.instance.isOnline,
      builder: (context, isOnline, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: SyncService.instance.isSyncing,
          builder: (context, isSyncing, _) {
            return ValueListenableBuilder<int>(
              valueListenable: SyncService.instance.unsyncedCount,
              builder: (context, unsyncedCount, _) {
                Widget child;

                if (!isOnline) {
                  // 1. Offline: slim, non-technical status strip
                  child = Container(
                    key: const ValueKey('offline'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 6.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusWarning.withValues(alpha: 0.1),
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.statusWarning.withValues(alpha: 0.25),
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 14.0,
                          color: AppColors.statusWarning,
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            'Sedang offline • Data tersimpan di perangkat',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (unsyncedCount > 0) ...[
                          const SizedBox(width: 8.0),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7.0,
                              vertical: 2.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.statusWarning,
                              borderRadius: BorderRadius.circular(6.0),
                            ),
                            child: Text(
                              '$unsyncedCount menunggu',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.0,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                } else if (isSyncing) {
                  // 2. Syncing/refreshing: subtle 2px progress line (no jargon, no layout jump)
                  child = SizedBox(
                    key: const ValueKey('syncing'),
                    width: double.infinity,
                    height: 2.0,
                    child: LinearProgressIndicator(
                      minHeight: 2.0,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  );
                } else if (unsyncedCount > 0) {
                  // 3. Online with pending local records
                  child = Container(
                    key: const ValueKey('pending'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 6.0,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.borderSubtle,
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_upload_outlined,
                          size: 15.0,
                          color: AppColors.statusWarning,
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            '$unsyncedCount catatan belum terkirim',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        GestureDetector(
                          onTap: () => SyncService.instance.syncAll(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 4.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Text(
                              'Kirim',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                } else {
                  child = const SizedBox.shrink(key: ValueKey('idle'));
                }

                return AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: child,
                );
              },
            );
          },
        );
      },
    );
  }
}
