import 'package:flutter/cupertino.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart';
import 'package:lottie/lottie.dart';

/// The loading spinner: a turning Rub el Hizb with a chasing ring and gold
/// sparkles (`assets/lottie/star_loader.json`), recoloured to the theme.
///
/// A chapter may bring its own Lottie ([remotePath], from the asset bucket);
/// it shows once downloaded, with the star in its place until then or if it
/// fails.
class StarLoader extends StatelessWidget {
  final double size;
  final String? remotePath;

  const StarLoader({super.key, required this.size, this.remotePath});

  static const _asset = 'assets/lottie/star_loader.json';

  @override
  Widget build(BuildContext context) {
    final star = _ThemedStar(size: size);
    final path = remotePath;
    if (path == null) return star;

    return FutureBuilder<Uri?>(
      future: sl<ResolveAssetUrl>()(path),
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (url == null) return star;
        return Lottie.network(
          url.toString(),
          width: size,
          height: size,
          animate: !MediaQuery.disableAnimationsOf(context),
          frameBuilder: (context, child, composition) => composition == null ? star : child,
          errorBuilder: (_, _, _) => star,
        );
      },
    );
  }
}

class _ThemedStar extends StatelessWidget {
  final double size;

  const _ThemedStar({required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // The same gold as the twinkling stars of the dawn sky; softer at night.
    final gold = colors.isDark ? const Color(0xFFE6C47A) : const Color(0xFFC08A2E);

    return Lottie.asset(
      StarLoader._asset,
      width: size,
      height: size,
      animate: !MediaQuery.disableAnimationsOf(context),
      delegates: LottieDelegates(
        values: [
          ValueDelegate.strokeColor(const ['star', '**'], value: colors.accent),
          ValueDelegate.strokeColor(const ['ring', '**'], value: colors.accent),
          ValueDelegate.color(const ['glow', '**'], value: colors.accent),
          ValueDelegate.color(const ['sparkles', '**'], value: gold),
        ],
      ),
    );
  }
}
