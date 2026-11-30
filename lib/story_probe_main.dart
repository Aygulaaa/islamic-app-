// TEMPORARY simulator probe: opens The River Remembers chapter 1 and taps
// through it on a timer. Delete after checking.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:islamic_app/features/stories/presentation/widgets/living_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/features/stories/presentation/pages/chapter_loading_page.dart';
import 'package:islamic_app/features/stories/presentation/providers/chapter_session_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/stories_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/story_progress_cubit.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_frame.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _chapter = int.fromEnvironment('PROBE_CHAPTER');
const _tapEvery = Duration(milliseconds: int.fromEnvironment('PROBE_TAP_MS', defaultValue: 2600));

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(url: dotenv.env['SUPABASE_URL'] ?? '', anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '');
  await configureDependencies();
  sl<StoriesCubit>().load();
  SchedulerBinding.instance.addPersistentFrameCallback((_) => _watchBackground());
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<StoriesCubit>()),
        BlocProvider.value(value: sl<StoryProgressCubit>()),
        BlocProvider.value(value: sl<ChapterSessionCubit>()),
        BlocProvider.value(value: sl<WardrobeCubit>()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) {
          final theme = AppThemeData.dark();
          return AppTheme(
            data: theme,
            child: CupertinoApp(debugShowCheckedModeBanner: false, theme: theme.cupertino, home: const _Probe()),
          );
        },
      ),
    ),
  );
}

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  Timer? _taps;
  bool _opened = false;

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  void _open(StoriesState state) {
    if (_opened) return;
    final story = state.stories.where((s) => s.id == 'the_river_remembers').firstOrNull;
    if (story == null) return;
    _opened = true;
    debugPrint('PROBE: opening chapter $_chapter');
    ChapterLoadingPage.open(context, story, _chapter);
    _taps = Timer.periodic(_tapEvery, (_) => _tap());
  }

  /// The first choice when one is up, else the upper middle of the screen.
  void _tap() {
    Offset? at;
    void visit(Element element) {
      if (at != null) return;
      if (element.widget is StoryChoiceBanner) {
        final box = element.renderObject as RenderBox?;
        if (box != null && box.attached) at = box.localToGlobal(box.size.center(Offset.zero));
        return;
      }
      element.visitChildElements(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildElements(visit);
    final size = MediaQuery.sizeOf(context);
    final point = at ?? Offset(size.width / 2, size.height * 0.4);
    debugPrint('PROBE: tap ${at == null ? 'line' : 'choice'}');
    final binding = GestureBinding.instance;
    binding.handlePointerEvent(PointerDownEvent(position: point, pointer: 900));
    binding.handlePointerEvent(PointerUpEvent(position: point, pointer: 900));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StoriesCubit, StoriesState>(
      listener: (_, state) => _open(state),
      builder: (context, state) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _open(state));
        return const CupertinoPageScaffold(child: Center(child: CupertinoActivityIndicator()));
      },
    );
  }
}

/// Image identity -> where it was drawn last frame (left, top, width).
var _last = <int, (double, double, double)>{};
int _frame = 0;

/// Logs any background picture that moves or resizes by more than the slow
/// camera drift between two frames, and pictures appearing or going blank.
void _watchBackground() {
  _frame++;
  Element? background;
  void find(Element e) {
    if (background != null) return;
    if (e.widget is LivingBackground) {
      background = e;
      return;
    }
    e.visitChildElements(find);
  }

  WidgetsBinding.instance.rootElement?.visitChildElements(find);
  final now = <int, (double, double, double)>{};
  void collect(RenderObject o) {
    if (o is RenderImage && o.attached && o.hasSize) {
      final m = o.getTransformTo(null);
      final rect = MatrixUtils.transformRect(m, Offset.zero & o.size);
      final id = o.image == null ? -1 : identityHashCode(o.image);
      now[id] = (rect.left, rect.top, rect.width);
      final before = _last[id];
      if (o.image == null) debugPrint('JUMP? frame $_frame: blank background image');
      if (before != null) {
        final d = (rect.left - before.$1).abs() + (rect.top - before.$2).abs() + (rect.width - before.$3).abs();
        if (d > 1.5) debugPrint('JUMP frame $_frame: image $id moved ${d.toStringAsFixed(1)}px  $before -> ${(rect.left, rect.top, rect.width)}  box ${o.size}');
      }
    }
    o.visitChildren(collect);
  }

  final root = background?.renderObject;
  if (root != null) collect(root);
  final added = now.keys.toSet().difference(_last.keys.toSet());
  final gone = _last.keys.toSet().difference(now.keys.toSet());
  if (_last.isNotEmpty && (added.isNotEmpty || gone.isNotEmpty)) {
    debugPrint('BG frame $_frame: images +$added -$gone now ${now.map((k, v) => MapEntry(k, v.$3.round()))}');
  }
  _last = now;
}
