import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import 'dashboard_screen.dart';
import 'welcome_screen.dart';

/// Splash screen intro dengan animasi premium bergaya X (Twitter):
/// logo muncul dengan spring, riak halus menyebar, kilau lembut melintas,
/// lalu mengecil sejenak (antisipasi) dan zoom-out mulus membuka layar utama.
class SplashScreen extends StatefulWidget {
  final bool showDashboard;

  const SplashScreen({super.key, required this.showDashboard});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Fase 1 (0.00 - 0.34): Logo masuk dengan spring + teks stagger dari bawah
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoIntroScale;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _titleSlideY;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _subtitleSlideY;

  // Efek riak (halo) saat logo mendarat (0.12 - 0.56)
  late final Animation<double> _rippleProgress;

  // Efek kilau diagonal melintas di ikon (0.30 - 0.56)
  late final Animation<double> _shimmerProgress;

  // Fase 2 (0.54 - 0.70): Antisipasi mengecil sedikit
  late final Animation<double> _anticipateScale;

  // Fase 3 (0.70 - 1.00): Zoom-in besar + fade-out ala X
  late final Animation<double> _exitScale;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _textExitOpacity;
  late final Animation<double> _shadowOpacity;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
    );

    _logoIntroScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.28, curve: Curves.easeOutBack),
      ),
    );

    _rippleProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.56, curve: Curves.easeOutCubic),
    );

    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.14, 0.34, curve: Curves.easeOut),
    );

    _titleSlideY = Tween<double>(begin: 12.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.14, 0.36, curve: Curves.easeOutCubic),
      ),
    );

    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.20, 0.40, curve: Curves.easeOut),
    );

    _subtitleSlideY = Tween<double>(begin: 10.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.42, curve: Curves.easeOutCubic),
      ),
    );

    _shimmerProgress = Tween<double>(begin: -1.4, end: 1.4).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.56, curve: Curves.easeInOut),
      ),
    );

    _anticipateScale = Tween<double>(begin: 1.0, end: 0.84).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.54, 0.70, curve: Curves.easeInOutCubic),
      ),
    );

    _exitScale = Tween<double>(begin: 1.0, end: 10.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.70, 1.0, curve: Curves.easeInExpo),
      ),
    );

    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.78, 1.0, curve: Curves.easeOut),
      ),
    );

    _textExitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.56, 0.74, curve: Curves.easeOut),
      ),
    );

    _shadowOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.66, 0.78, curve: Curves.easeOut),
      ),
    );

    _controller.addListener(_handleProgress);
    _controller.forward();
  }

  void _handleProgress() {
    if (!_navigated && _controller.value >= 0.83) {
      _navigated = true;
      _navigateToHome();
    }
  }

  void _navigateToHome() {
    if (!mounted) return;
    final Widget destination = widget.showDashboard
        ? const DashboardScreen()
        : const WelcomeScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_handleProgress);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double logoScale =
                _logoIntroScale.value * _anticipateScale.value * _exitScale.value;
            final double logoOpacity =
                (_logoOpacity.value * _exitOpacity.value).clamp(0.0, 1.0);
            final double titleAlpha =
                (_titleOpacity.value * _textExitOpacity.value).clamp(0.0, 1.0);
            final double subtitleAlpha =
                (_subtitleOpacity.value * _textExitOpacity.value).clamp(0.0, 1.0);
            final double shadowAlpha =
                (_logoOpacity.value * _shadowOpacity.value).clamp(0.0, 1.0);

            return Stack(
              alignment: Alignment.center,
              children: [
                // Riak halus di belakang ikon saat mendarat
                if (_rippleProgress.value > 0 && _rippleProgress.value < 1)
                  Transform.translate(
                    offset: const Offset(0, -34),
                    child: CustomPaint(
                      size: const Size(240, 240),
                      painter: _PulseRingPainter(
                        progress: _rippleProgress.value,
                        color: AppColors.primary,
                      ),
                    ),
                  ),

                // Konten utama tengah (Ikon + Judul)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: logoOpacity,
                        child: Transform.scale(
                          scale: logoScale,
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.16 * shadowAlpha),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    'assets/icons/ikon_infolansia.png',
                                    fit: BoxFit.cover,
                                  ),
                                  // Kilau lembut melintas diagonal
                                  if (_shimmerProgress.value > -1.3 &&
                                      _shimmerProgress.value < 1.3)
                                    Transform.translate(
                                      offset: Offset(
                                        _shimmerProgress.value * 96,
                                        0,
                                      ),
                                      child: Transform.rotate(
                                        angle: 0.45,
                                        child: Container(
                                          width: 36,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.white.withValues(alpha: 0.0),
                                                Colors.white.withValues(alpha: 0.28),
                                                Colors.white.withValues(alpha: 0.0),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Opacity(
                        opacity: titleAlpha,
                        child: Transform.translate(
                          offset: Offset(0, _titleSlideY.value),
                          child: Text(
                            'Info Lansia',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Opacity(
                        opacity: subtitleAlpha,
                        child: Transform.translate(
                          offset: Offset(0, _subtitleSlideY.value),
                          child: Text(
                            'Layanan Lansia RW 06',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Footer afiliasi di bawah
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  child: Opacity(
                    opacity: subtitleAlpha,
                    child: Text(
                      'Khusus Kader & Tenaga Kesehatan Posyandu Sakura RW 06',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _PulseRingPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Dua cincin riak lembut yang menyebar bergantian
    _drawRing(canvas, center, size.width * 0.5, progress, 1.0);
    if (progress > 0.18) {
      final second = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
      _drawRing(canvas, center, size.width * 0.42, second, 0.65);
    }
  }

  void _drawRing(
    Canvas canvas,
    Offset center,
    double maxRadius,
    double t,
    double alphaScale,
  ) {
    final radius = 44 + (maxRadius - 44) * t;
    final opacity = ((1.0 - t) * 0.22 * alphaScale).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * (1.0 - t * 0.5);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_PulseRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
