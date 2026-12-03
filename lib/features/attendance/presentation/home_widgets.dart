import 'dart:async';
import 'dart:math' as math;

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

  /// Mode ringkas: tiga kolom, hanya ikon dan judul, supaya semua menu muat
  /// tanpa menggulir.
  final bool compact;

  const HomeServiceGrid({
    super.key,
    required this.services,
    this.compact = false,
  });

  Widget _buildCompact() {
    final rows = <Widget>[];
    for (var i = 0; i < services.length; i += 3) {
      final cells = <Widget>[];
      for (var j = 0; j < 3; j++) {
        final k = i + j;
        if (j > 0) cells.add(const SizedBox(width: 10));
        cells.add(
          Expanded(
            child: k < services.length
                ? FadeSlideIn(
                    delay: Duration(milliseconds: 50 * k),
                    child: _CompactTile(service: services[k]),
                  )
                : const SizedBox.shrink(),
          ),
        );
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
      if (i + 3 < services.length) rows.add(const SizedBox(height: 10));
    }
    return Column(children: rows);
  }

  @override
  Widget build(BuildContext context) {
    if (compact) return _buildCompact();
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
              style: AppText.label.copyWith(
                color: Colors.white,
                letterSpacing: 0,
              ),
            ),
          )
        : Icon(
            Icons.arrow_outward_rounded,
            size: 18,
            color: AppColor.textDisabled,
          );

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

class _CompactTile extends StatefulWidget {
  final HomeService service;

  const _CompactTile({required this.service});

  @override
  State<_CompactTile> createState() => _CompactTileState();
}

class _CompactTileState extends State<_CompactTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    return AnimatedScale(
      scale: _pressed ? 0.95 : 1,
      duration: const Duration(milliseconds: 120),
      child: Material(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onHighlightChanged: (v) => setState(() => _pressed = v),
          onTap: () {
            HapticFeedback.selectionClick();
            s.onTap();
          },
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColor.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: s.accentSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(s.icon, size: 22, color: s.accent),
                    ),
                    if (s.badge > 0)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: s.accent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s.badge > 99 ? '99+' : '${s.badge}',
                            style: AppText.label.copyWith(
                              color: Colors.white,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.title,
                  style: AppText.caption.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pemilih tab bergaya segmen: pil penanda bergeser ke tab terpilih.
class HomeSegmented extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Titik kecil di tab yang punya hal belum dilihat (mis. pengajuan menunggu).
  final Set<int> dots;

  const HomeSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.dots = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: w * selected,
                width: w,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColor.primarySurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i != selected) HapticFeedback.selectionClick();
                          onChanged(i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                labels[i],
                                style: AppText.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: i == selected
                                      ? AppColor.primary
                                      : AppColor.textSecondary,
                                ),
                              ),
                              if (dots.contains(i)) ...[
                                const SizedBox(width: 5),
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: AppColor.warning,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Muncul pelan dari bawah, dengan jeda [delay]. Hanya sekali, saat pertama dibangun.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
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

  const TapScale({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 14,
  });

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

  const ShiftProgress({
    super.key,
    required this.start,
    required this.end,
    required this.now,
  });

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

/// Satu irisan grafik donat.
class DonutSlice {
  final String label;
  final int value;
  final Color color;

  const DonutSlice(this.label, this.value, this.color);
}

/// Grafik donat kehadiran bulan ini: irisan tumbuh berurutan saat muncul,
/// angka persen di tengah, legenda di sisi kanan. Sisa hari terjadwal yang
/// belum berlalu tampil sebagai jalur kosong.
class AttendanceDonut extends StatelessWidget {
  final List<DonutSlice> slices;

  /// Total hari terjadwal bulan ini (basis lingkaran penuh).
  final int total;
  final String centerValue;
  final String centerLabel;

  const AttendanceDonut({
    super.key,
    required this.slices,
    required this.total,
    required this.centerValue,
    required this.centerLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 132,
          height: 132,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, t, _) => CustomPaint(
              painter: _DonutPainter(
                slices: slices,
                total: total,
                progress: t,
                track: AppColor.border,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      centerValue,
                      style: AppText.bodyStrong.copyWith(fontSize: 24),
                    ),
                    Text(centerLabel, style: AppText.caption),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (final sl in slices)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: sl.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(sl.label, style: AppText.caption)),
                      Text('${sl.value}', style: AppText.bodyStrong),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final int total;
  final double progress;
  final Color track;

  _DonutPainter({
    required this.slices,
    required this.total,
    required this.progress,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);

    final sum = slices.fold<int>(0, (a, b) => a + b.value);
    final whole = math.max(total, sum);
    if (whole <= 0) return;

    var start = -math.pi / 2;
    final sweepAll = math.pi * 2 * progress;
    var drawn = 0.0;
    const gap = 0.04;
    for (final sl in slices) {
      if (sl.value <= 0) continue;
      final full = math.pi * 2 * sl.value / whole;
      final room = math.max(0.0, sweepAll - drawn);
      final sweep = math.min(full, room);
      drawn += full;
      if (sweep <= 0) break;
      final visible = sweep > gap * 2 ? sweep - gap : sweep;
      canvas.drawArc(
        rect,
        start + gap / 2,
        visible,
        false,
        base..color = sl.color,
      );
      start += full;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      old.total != total ||
      old.slices != slices ||
      old.track != track;
}
