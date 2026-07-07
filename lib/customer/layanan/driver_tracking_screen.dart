import 'dart:async';
import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';

// ──────────────────────────────────────────────────────────────────
//  Driver Tracking Screen
// ──────────────────────────────────────────────────────────────────

class DriverTrackingScreen extends StatefulWidget {
  final String petName;
  final String petEmoji;
  final String pickupAddress;
  final String serviceTitle;

  const DriverTrackingScreen({
    super.key,
    required this.petName,
    required this.petEmoji,
    required this.pickupAddress,
    required this.serviceTitle,
  });

  @override
  State<DriverTrackingScreen> createState() => _DriverTrackingScreenState();
}

class _DriverTrackingScreenState extends State<DriverTrackingScreen>
    with TickerProviderStateMixin {
  // ── Timeline statuses ──
  static const List<Map<String, dynamic>> _statuses = [
    {
      'label': 'Mencari Driver',
      'sublabel': 'Mempertemukan Anda dengan driver terdekat',
      'icon': Icons.search_rounded,
    },
    {
      'label': 'Driver Menuju Lokasi',
      'sublabel': 'Driver sedang dalam perjalanan ke lokasi Anda',
      'icon': Icons.motorcycle_rounded,
    },
    {
      'label': 'Menjemput Anabul',
      'sublabel': 'Driver tiba — sedang mengurus keberangkatan',
      'icon': Icons.pets_rounded,
    },
    {
      'label': 'Dalam Perjalanan ke Klinik',
      'sublabel': 'Hewan Anda sedang diantar ke klinik PetCare',
      'icon': Icons.local_shipping_rounded,
    },
    {
      'label': 'Tiba di Klinik',
      'sublabel': 'Hewan Anda telah sampai di klinik PetCare! 🎉',
      'icon': Icons.home_work_rounded,
    },
  ];

  int _currentStatus = 0;
  double _carProgress = 0.0; // 0.0 → 1.0 along the route
  Timer? _statusTimer;
  late AnimationController _pulseController;
  late AnimationController _carController;
  late Animation<double> _pulseAnim;
  late Animation<double> _carAnim;

  @override
  void initState() {
    super.initState();

    // Pulse animation for the driver car dot
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.35).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Car movement animation between statuses
    _carController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _carAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _carController, curve: Curves.easeInOut));
    _carAnim.addListener(() {
      setState(() {
        _carProgress =
            _currentStatus / (_statuses.length - 1) +
            _carAnim.value / (_statuses.length - 1);
        _carProgress = _carProgress.clamp(0.0, 1.0);
      });
    });

    // Auto-advance status every 5 seconds
    _statusTimer = Timer.periodic(const Duration(seconds: 5), (t) {
      if (_currentStatus < _statuses.length - 1) {
        _carController.forward(from: 0);
        setState(() => _currentStatus++);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _pulseController.dispose();
    _carController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final cardBg = isDark ? const Color(0xFF24243C) : Colors.white;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final bool isArrived = _currentStatus == _statuses.length - 1;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // ─── AppBar ───
            _buildAppBar(isDark, cardBg, textPrim, textSec),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // ─── Animated Map ───
                    _buildAnimatedMap(isDark, cardBg),
                    const SizedBox(height: 16),

                    // ─── Status Badge ───
                    _buildStatusBadge(isDark),
                    const SizedBox(height: 16),

                    // ─── Driver Card ───
                    _buildDriverCard(isDark, cardBg, textPrim, textSec),
                    const SizedBox(height: 16),

                    // ─── Timeline ───
                    _buildTimeline(isDark, cardBg, textPrim, textSec),
                    const SizedBox(height: 16),

                    // ─── Pet Info Card ───
                    _buildPetInfoCard(isDark, cardBg, textPrim, textSec),
                    const SizedBox(height: 20),

                    // ─── Arrived CTA ───
                    if (isArrived) _buildArrivedButton(context),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(
    bool isDark,
    Color cardBg,
    Color textPrim,
    Color textSec,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: cardBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: textPrim,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lacak Pengantaran',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: textPrim,
                  ),
                ),
                Text(
                  widget.serviceTitle,
                  style: TextStyle(fontSize: 12, color: textSec),
                ),
              ],
            ),
          ),
          // Live badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, _) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedMap(bool isDark, Color cardBg) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: DriverRoutePainter(progress: _carProgress, isDark: isDark),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF24243C).withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primaryPurple,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          widget.pickupAddress,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isDark) {
    final status = _statuses[_currentStatus];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Container(
        key: ValueKey(_currentStatus),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryPurple.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                status['icon'] as IconData,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status['label']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    status['sublabel']!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverCard(
    bool isDark,
    Color cardBg,
    Color textPrim,
    Color textSec,
  ) {
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Row(
        children: [
          // Driver avatar
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: AppColors.orangeGradient,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🧑‍✈️', style: TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Budi Santoso',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: textPrim,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFF59E0B),
                      size: 15,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '4.9',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrim,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: textMut,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'B 4821 SX',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: textSec,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Honda BeAT • Hitam',
                  style: TextStyle(fontSize: 12, color: textMut),
                ),
              ],
            ),
          ),
          // Action buttons
          Column(
            children: [
              _buildDriverAction(
                icon: Icons.phone_rounded,
                gradient: AppColors.greenGradient,
                onTap: () =>
                    _showSimulationSnackBar(context, 'Menelepon driver...'),
              ),
              const SizedBox(height: 8),
              _buildDriverAction(
                icon: Icons.chat_bubble_rounded,
                gradient: AppColors.primaryGradient,
                onTap: () =>
                    _showSimulationSnackBar(context, 'Membuka chat driver...'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDriverAction({
    required IconData icon,
    required LinearGradient gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _buildTimeline(
    bool isDark,
    Color cardBg,
    Color textPrim,
    Color textSec,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Pengantaran',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: textPrim,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(_statuses.length, (i) {
            final isCompleted = i < _currentStatus;
            final isCurrent = i == _currentStatus;
            final isPending = i > _currentStatus;
            final isLast = i == _statuses.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column: dot + line
                Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: isCompleted || isCurrent
                            ? AppColors.primaryGradient
                            : null,
                        color: isPending
                            ? (isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : AppColors.divider)
                            : null,
                        shape: BoxShape.circle,
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: AppColors.primaryPurple.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        isCompleted
                            ? Icons.check_rounded
                            : _statuses[i]['icon'] as IconData,
                        size: 14,
                        color: isPending
                            ? (isDark ? Colors.white24 : AppColors.textMuted)
                            : Colors.white,
                      ),
                    ),
                    if (!isLast)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: 2,
                        height: 36,
                        color: isCompleted
                            ? AppColors.primaryPurple
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : AppColors.divider),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                // Right: label + sublabel
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _statuses[i]['label']!,
                          style: TextStyle(
                            fontWeight: isCurrent
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 14,
                            color: isPending
                                ? (isDark
                                      ? Colors.white38
                                      : AppColors.textMuted)
                                : textPrim,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 3),
                          Text(
                            _statuses[i]['sublabel']!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryPurple,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPetInfoCard(
    bool isDark,
    Color cardBg,
    Color textPrim,
    Color textSec,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.primaryPurple.withValues(alpha: 0.15)
                  : AppColors.primaryUltraLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                widget.petEmoji,
                style: const TextStyle(fontSize: 26),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.petName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: textPrim,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Sedang dalam pengawasan driver',
                  style: TextStyle(fontSize: 12, color: textSec),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: const Text(
              'Aman',
              style: TextStyle(
                color: AppColors.success,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArrivedButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: AppColors.greenGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: null,
          ),
          child: const Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.home_work_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text(
                  'Kembali ke Beranda',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSimulationSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────
//  Driver Route CustomPainter
// ──────────────────────────────────────────────────────────────────

class DriverRoutePainter extends CustomPainter {
  final double progress; // 0.0 – 1.0
  final bool isDark;

  DriverRoutePainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── Background ──
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF1E2A3A) : const Color(0xFFDCEEF5);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // ── Grid lines (street simulation) ──
    _drawGrid(canvas, size);

    // ── Route path ──
    final routePoints = _getRoutePoints(size);
    _drawRouteShadow(canvas, routePoints);
    _drawRoute(canvas, routePoints);

    // ── Pickup pin (origin) ──
    _drawPin(
      canvas,
      routePoints.first,
      color: AppColors.emeraldGreen,
      icon: '📍',
    );

    // ── Klinik pin (destination) ──
    _drawClinicPin(canvas, routePoints.last);

    // ── Car at progress position ──
    final carPos = _getPositionAlongRoute(routePoints, progress);
    _drawCar(canvas, carPos);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.04)
          : Colors.blueGrey.withValues(alpha: 0.08)
      ..strokeWidth = 1;

    // Horizontal
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Vertical
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  List<Offset> _getRoutePoints(Size size) {
    final w = size.width;
    final h = size.height;
    // A curved route from bottom-left (pickup) to top-right (klinik)
    return [
      Offset(w * 0.12, h * 0.78), // start: pickup
      Offset(w * 0.25, h * 0.65),
      Offset(w * 0.35, h * 0.55),
      Offset(w * 0.45, h * 0.52),
      Offset(w * 0.56, h * 0.42),
      Offset(w * 0.68, h * 0.32),
      Offset(w * 0.78, h * 0.25),
      Offset(w * 0.88, h * 0.18), // end: klinik
    ];
  }

  void _drawRouteShadow(Canvas canvas, List<Offset> points) {
    final paint = Paint()
      ..color = AppColors.primaryPurple.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  void _drawRoute(Canvas canvas, List<Offset> points) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.emeraldGreen, AppColors.primaryPurple],
      ).createShader(Rect.fromPoints(points.first, points.last))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);

    // Dashed overlay for flair
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    _drawDashedPath(canvas, path, dashPaint, 8, 6);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double dash,
    double gap,
  ) {
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double dist = 0;
      while (dist < metric.length) {
        final start = dist;
        final end = (dist + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(start, end), paint);
        dist += dash + gap;
      }
    }
  }

  void _drawPin(
    Canvas canvas,
    Offset pos, {
    required Color color,
    required String icon,
  }) {
    // Glow circle
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 22, glowPaint);

    // Pin circle
    final pinPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 12, pinPaint);

    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 5, innerPaint);
  }

  void _drawClinicPin(Canvas canvas, Offset pos) {
    // Glow
    final glowPaint = Paint()
      ..color = AppColors.primaryPurple.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 26, glowPaint);

    // Outer ring
    final ringPaint = Paint()
      ..color = AppColors.primaryPurple
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 16, ringPaint);

    // White inner
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 8, innerPaint);

    // Cross
    final crossPaint = Paint()
      ..color = AppColors.primaryPurple
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(pos.dx, pos.dy - 4),
      Offset(pos.dx, pos.dy + 4),
      crossPaint,
    );
    canvas.drawLine(
      Offset(pos.dx - 4, pos.dy),
      Offset(pos.dx + 4, pos.dy),
      crossPaint,
    );
  }

  void _drawCar(Canvas canvas, Offset pos) {
    // Outer glow
    final glowPaint = Paint()
      ..color = const Color(0xFF1DA462).withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 20, glowPaint);

    // Car body circle
    final bodyPaint = Paint()
      ..color = const Color(0xFF1DA462)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 13, bodyPaint);

    // White border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(pos, 13, borderPaint);

    // Motorcycle icon (simplified: small white dot)
    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pos, 4, dotPaint);
  }

  Offset _getPositionAlongRoute(List<Offset> points, double t) {
    if (points.isEmpty) return Offset.zero;
    if (t <= 0) return points.first;
    if (t >= 1) return points.last;

    // Total length
    double totalLen = 0;
    final List<double> lens = [];
    for (int i = 0; i < points.length - 1; i++) {
      final d = (points[i + 1] - points[i]).distance;
      lens.add(d);
      totalLen += d;
    }

    double target = t * totalLen;
    double accumulated = 0;
    for (int i = 0; i < lens.length; i++) {
      if (accumulated + lens[i] >= target) {
        final segT = (target - accumulated) / lens[i];
        return Offset.lerp(points[i], points[i + 1], segT)!;
      }
      accumulated += lens[i];
    }
    return points.last;
  }

  @override
  bool shouldRepaint(DriverRoutePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
