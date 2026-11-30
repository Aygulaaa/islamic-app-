import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/circle_icon_button.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/qibla_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_style.dart';
import 'package:islamic_app/features/qada/presentation/widgets/qada_prayer_style.dart';

const _figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

/// The Kaaba's own colours, the same in both themes: the black kiswa and its
/// gold band.
const _kiswa = Color(0xFF111214);
const _kiswaGold = Color(0xFFD9B45A);

/// A compass that turns with the phone and marks the Kaaba on its rim:
/// turn until the Kaaba sits under the pointer at the top.
class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key});

  static void open(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(builder: (_) => const QiblaPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = context.read<PrayerTimesCubit>().state.location;

    return BlocProvider(
      create: (_) {
        final cubit = sl<QiblaCubit>();
        if (location != null) cubit.start(location);
        return cubit;
      },
      child: MultiBlocListener(
        listeners: [
          // Once a place is known (or it changes), point from there.
          BlocListener<PrayerTimesCubit, PrayerTimesState>(
            listenWhen: (a, b) => a.location != b.location && b.location != null,
            listener: (context, state) => context.read<QiblaCubit>().start(state.location!),
          ),
          BlocListener<QiblaCubit, QiblaState>(
            listenWhen: (a, b) => !a.facing && b.facing,
            listener: (_, _) => HapticFeedback.heavyImpact(),
          ),
        ],
        child: const _QiblaView(),
      ),
    );
  }
}

class _QiblaView extends StatelessWidget {
  const _QiblaView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prayer = context.watch<PrayerTimesCubit>().state;
    final state = context.watch<QiblaCubit>().state;
    final qibla = state.qibla;

    return CupertinoPageScaffold(
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 32.h + MediaQuery.paddingOf(context).bottom),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: CircleIconButton(
                  icon: CupertinoIcons.chevron_back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(height: 14.h),
              FadeIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DIRECTION OF THE KAABA', style: context.text.label),
                    SizedBox(height: 6.h),
                    Text('Qibla', style: context.text.display),
                    SizedBox(height: 8.h),
                    Text(
                      'Hold your phone flat and turn until the Kaaba sits under '
                      'the pointer at the top.',
                      style: context.text.caption.copyWith(fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 28.h),
              if (qibla == null)
                FadeIn(index: 1, child: _NoLocation(state: prayer))
              else ...[
                FadeIn(index: 1, child: Center(child: _Compass(state: state))),
                SizedBox(height: 18.h),
                FadeIn(index: 2, child: _Status(state: state)),
                SizedBox(height: 24.h),
                FadeIn(
                  index: 3,
                  child: Row(
                    children: [
                      Expanded(
                        child: _Fact(
                          label: 'QIBLA',
                          value: '${qibla.bearing.round()}°',
                          caption: 'clockwise from north',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _Fact(
                          label: 'MAKKAH',
                          value: '${formatCount(qibla.distanceKm.round())} km',
                          caption: 'from where you are',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Metal, magnets and phone cases can pull the compass off. '
                  'If it seems wrong, step away from them.',
                  textAlign: TextAlign.center,
                  style: context.text.caption.copyWith(fontSize: 12.sp, color: colors.inkSoft),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The dial, turned so north on it points to real north, under a fixed
/// pointer that shows where the phone faces.
class _Compass extends StatelessWidget {
  final QiblaState state;

  const _Compass({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = 300.r;
    final turn = state.turn;
    final facing = state.facing;
    // Without a compass the dial stays north-up, as a map.
    final heading = state.heading ?? 0;

    final Widget centre;
    if (state.status == CompassStatus.waiting) {
      centre = CupertinoActivityIndicator(color: colors.accent);
    } else if (turn == null) {
      centre = Text('N ${state.qibla!.bearing.round()}°', style: context.text.title.copyWith(fontFeatures: _figures));
    } else if (facing) {
      centre = Icon(CupertinoIcons.checkmark_alt, size: 34.r, color: colors.onAccent);
    } else {
      centre = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${turn.abs().round()}°',
            style: context.text.display.copyWith(fontSize: 32.sp, fontFeatures: _figures),
          ),
          Text(turn > 0 ? 'turn right' : 'turn left', style: context.text.caption),
        ],
      );
    }

    return Semantics(
      label: turn == null
          ? 'Qibla is ${state.qibla!.bearing.round()} degrees from north'
          : facing
          ? 'You are facing the Qibla'
          : 'Turn ${turn > 0 ? 'right' : 'left'} ${turn.abs().round()} degrees',
      child: SizedBox(
        width: size,
        height: size + 18.r,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: Transform.rotate(
                angle: -heading * math.pi / 180,
                child: CustomPaint(
                  painter: _DialPainter(
                    colors: colors,
                    letters: context.text.label,
                    bearing: state.qibla!.bearing,
                    facing: facing,
                  ),
                ),
              ),
            ),
            // The phone's own direction: always straight up.
            Positioned(
              top: 0,
              child: CustomPaint(
                size: Size(22.r, 16.r),
                painter: _PointerPainter(facing ? colors.accent : colors.ink),
              ),
            ),
            Positioned(
              top: 18.r + size / 2 - 58.r,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 116.r,
                height: 116.r,
                decoration: BoxDecoration(
                  color: facing ? colors.accent : colors.surface,
                  shape: BoxShape.circle,
                ),
                child: EightPointStar(
                  size: 116.r,
                  strokeWidth: 1.4,
                  color: (facing ? colors.onAccent : colors.accent).withValues(alpha: 0.45),
                  child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: centre),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final AppColors colors;
  final TextStyle letters;
  final double bearing;
  final bool facing;

  _DialPainter({required this.colors, required this.letters, required this.bearing, required this.facing});

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2;

    canvas.drawCircle(centre, radius, Paint()..color = facing ? colors.sage : colors.surface);
    canvas.drawCircle(
      centre,
      radius - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = facing ? 2 : 1.5
        ..color = facing ? colors.accent : colors.line,
    );

    // Ticks every 5°, longer every 30°.
    for (var degrees = 0; degrees < 360; degrees += 5) {
      final major = degrees % 30 == 0;
      final direction = _direction(degrees.toDouble());
      canvas.drawLine(
        centre + direction * (radius - 8),
        centre + direction * (radius - (major ? 20 : 14)),
        Paint()
          ..strokeWidth = major ? 1.6 : 1
          ..strokeCap = StrokeCap.round
          ..color = colors.ink.withValues(alpha: major ? 0.45 : 0.2),
      );
    }

    for (final (degrees, letter) in [(0, 'N'), (90, 'E'), (180, 'S'), (270, 'W')]) {
      final painter = TextPainter(
        text: TextSpan(
          text: letter,
          style: letters.copyWith(
            fontSize: radius * 0.1,
            letterSpacing: 0,
            color: degrees == 0 ? colors.rose : colors.inkSoft,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Drawn facing outwards, like a compass bezel: the letter at the top
      // always reads upright.
      final at = centre + _direction(degrees.toDouble()) * (radius - 36);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(degrees * math.pi / 180);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }

    // The way to the Kaaba: a line from the centre to the marker on the rim.
    final towards = _direction(bearing);
    canvas.drawLine(
      centre + towards * (radius * 0.4),
      centre + towards * (radius * 0.66),
      Paint()
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = colors.accent,
    );
    _paintKaaba(canvas, centre + towards * (radius * 0.79), radius * 0.15);
  }

  /// A small Kaaba: a dark cube with its gold band, upright to its
  /// direction so it reads the same wherever it sits on the rim.
  void _paintKaaba(Canvas canvas, Offset at, double side) {
    if (facing) {
      canvas.drawCircle(at, side * 1.05, Paint()..color = colors.accent.withValues(alpha: 0.22));
    }
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(bearing * math.pi / 180);
    final body = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(side * 0.12)),
      Paint()..color = _kiswa,
    );
    canvas.drawRect(
      Rect.fromLTWH(body.left, body.top + side * 0.22, side, side * 0.14),
      Paint()..color = _kiswaGold,
    );
    if (colors.isDark) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(side * 0.12)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = colors.ink.withValues(alpha: 0.35),
      );
    }
    canvas.restore();
  }

  /// Unit vector for a compass bearing: 0° up, clockwise.
  static Offset _direction(double degrees) {
    final radians = degrees * math.pi / 180;
    return Offset(math.sin(radians), -math.cos(radians));
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.colors != colors || old.bearing != bearing || old.facing != facing || old.letters != letters;
}

class _PointerPainter extends CustomPainter {
  final Color color;

  _PointerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}

/// One line under the dial: facing, calibrating, or no compass.
class _Status extends StatelessWidget {
  final QiblaState state;

  const _Status({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (text, color) = switch (state) {
      QiblaState(status: CompassStatus.unavailable) => (
        "This phone's compass isn't responding. Face ${state.qibla!.bearing.round()}° "
            'clockwise from north.',
        colors.rose,
      ),
      QiblaState(facing: true) => ('You are facing the Qibla', colors.accent),
      QiblaState(needsCalibration: true) => (
        'The compass is unsure. Move your phone in a figure-eight to calibrate it.',
        colors.rose,
      ),
      QiblaState(status: CompassStatus.waiting) => ('Reading the compass…', colors.inkSoft),
      _ => ('Turn slowly until the Kaaba is at the top', colors.inkSoft),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: context.text.body.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final String label;
  final String value;
  final String caption;

  const _Fact({required this.label, required this.value, required this.caption});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.label.copyWith(color: colors.accent)),
          SizedBox(height: 4.h),
          Text(value, style: context.text.title.copyWith(fontFeatures: _figures)),
          Text(caption, style: context.text.caption),
        ],
      ),
    );
  }
}

/// Before any place is known: why it's needed, and a way to give it.
class _NoLocation extends StatelessWidget {
  final PrayerTimesState state;

  const _NoLocation({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.all(22.r),
      decoration: BoxDecoration(
        color: colors.butter,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Icon(CupertinoIcons.location, size: 28.r, color: colors.accent),
          SizedBox(height: 10.h),
          Text('Where are you?', style: context.text.title),
          SizedBox(height: 6.h),
          Text(
            state.problem == null
                ? 'The Qibla depends on where you are. Allow location to find it.'
                : locationProblemText(state.problem!),
            textAlign: TextAlign.center,
            style: context.text.caption,
          ),
          SizedBox(height: 16.h),
          AppButton(
            label: 'Use my location',
            icon: CupertinoIcons.location_fill,
            loading: state.locating,
            onPressed: context.read<PrayerTimesCubit>().askForLocation,
          ),
        ],
      ),
    );
  }
}
