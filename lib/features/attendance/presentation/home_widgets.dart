import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../constant/theme/app_color.dart';
import '../../../constant/theme/app_text.dart';

/// Satu menu layanan di Home.
class HomeService {
  final IconData icon;
  final String title;
  final String subtitle;

  /// Warna aksen dan latar ikonnya, diambil dari palet aktif supaya tetap
  /// terbaca di mode gelap.
  final Color accent;
  final Color accentSurface;

  /// Angka kecil di pojok kartu, mis. pengajuan yang menunggu. 0 = tidak tampil.
  final int badge;
  final VoidCallback onTap;

  const HomeService({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.accentSurface,
    required this.onTap,
    this.badge = 0,
  });
}

/// Kartu menu layanan: dua kolom, dan kartu terakhir melebar kalau jumlahnya ganjil.
///
/// Muncul bergantian (fade + geser) saat layar pertama dibuka, dan mengecil
/// sedikit saat ditekan supaya terasa merespons sentuhan.
class HomeServiceGrid extends StatelessWidget {
  final List<HomeService> services;

  const HomeServiceGrid({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var index = 0;
    for (var i = 0; i < services.length; i += 2) {
      final left = services[i];
      final right = i + 1 < services.length ? services[i + 1] : null;
      final leftIndex = index++;
      final rightIndex = index++;

      rows.add(
        right == null
            ? FadeSlideIn(
                delay: Duration(milliseconds: 60 * leftIndex),
                child: _ServiceCard(service: left, wide: true),
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 60 * leftIndex),
                        child: _ServiceCard(service: left),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 60 * rightIndex),
                        child: _ServiceCard(service: right),
                      ),
                    ),
                  ],
                ),
              ),
      );
      if (i + 2 < services.length) rows.add(const SizedBox(height: 12));
    }

    return Column(children: rows);
  }
}

class _ServiceCard extends StatefulWidget {
  final HomeService service;
  final bool wide;

  const _ServiceCard({required this.service, this.wide = false});

  @override
  State<_ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<_ServiceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.service;

    final icon = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: s.accentSurface,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(s.icon, size: 22, color: s.accent),
    );

    final badge = s.badge > 0
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: s.accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              s.badge > 99 ? '99+' : '${s.badge}',
              style: AppText.label.copyWith(color: Colors.white, letterSpacing: 0),
            ),
          )
        : Icon(Icons.arrow_outward_rounded, size: 18, color: AppColor.textDisabled);

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onHighlightChanged: (v) => setState(() => _pressed = v),
          onTap: () {
            HapticFeedback.selectionClick();
            s.onTap();
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColor.border),
            ),
            padding: const EdgeInsets.all(14),
            child: widget.wide
                ? Row(
                    children: [
                      icon,
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: AppText.bodyStrong),
                            const SizedBox(height: 2),
                            Text(s.subtitle, style: AppText.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      badge,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [icon, badge],
                      ),
                      const SizedBox(height: 14),
                      Text(s.title, style: AppText.bodyStrong),
                      const SizedBox(height: 2),
                      Text(s.subtitle, style: AppText.caption),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Muncul pelan dari bawah, dengan jeda [delay]. Hanya sekali, saat pertama dibangun.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(curve),
        child: widget.child,
      ),
    );
  }
}

/// Kartu yang bisa diketuk (ringkasan bulan, banner pengajuan) dengan efek tekan yang sama.
class TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double radius;

  const TapScale({super.key, required this.child, required this.onTap, this.radius = 14});

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: const Duration(milliseconds: 120),
      child: InkWell(
        borderRadius: BorderRadius.circular(widget.radius),
        onHighlightChanged: (v) => setState(() => _pressed = v),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: widget.child,
      ),
    );
  }
}

/// Kemajuan shift yang sedang berjalan (bar animasi + sisa waktu), atau hitung
/// mundur menuju dibukanya clock in.
class ShiftProgress extends StatelessWidget {
  final DateTime start;
  final DateTime end;
  final DateTime now;

  const ShiftProgress({super.key, required this.start, required this.end, required this.now});

  static String _dur(Duration d) {
    final m = d.inMinutes;
    if (m < 1) return 'kurang dari semenit';
    if (m < 60) return '$m menit';
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0 ? '$h jam' : '$h jam $r menit';
  }

  @override
  Widget build(BuildContext context) {
    final total = end.difference(start).inSeconds;
    final elapsed = now.difference(start).inSeconds;
    final fraction = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    final left = end.difference(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('PROGRES SHIFT', style: AppText.label),
            const Spacer(),
            Text(
              left.isNegative ? 'Jam shift berakhir' : 'Sisa ${_dur(left)}',
              style: AppText.caption.copyWith(color: AppColor.primary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: fraction),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: AppColor.primarySurface,
              color: AppColor.primary,
            ),
          ),
        ),
      ],
    );
  }
}
