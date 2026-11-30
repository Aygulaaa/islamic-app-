import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:islamic_app/core/di/injection_container.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/arch_card.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/features/stories/domain/entities/story.dart';
import 'package:islamic_app/features/stories/domain/entities/story_asset.dart';
import 'package:islamic_app/features/stories/domain/entities/wardrobe.dart';
import 'package:islamic_app/features/stories/domain/repositories/story_asset_repository.dart';
import 'package:islamic_app/features/stories/domain/usecases/story_assets.dart';
import 'package:islamic_app/features/stories/presentation/providers/wardrobe_cubit.dart';
import 'package:islamic_app/features/stories/presentation/widgets/hanger_icon.dart';
import 'package:islamic_app/features/stories/presentation/widgets/star_loader.dart';
import 'package:islamic_app/features/stories/presentation/widgets/story_art.dart';

/// The main character's wardrobe: every outfit side by side, swiped
/// through, one tap to wear it. Opened before the first chapter (then the
/// button begins the story) and from the hanger button at any time.
class OutfitPickerPage extends StatefulWidget {
  final Story story;

  /// Where the button leads once an outfit is picked: the first chapter,
  /// when the picker opens before the story. Null closes the picker.
  final Route<void> Function()? then;

  const OutfitPickerPage({super.key, required this.story, this.then});

  static void open(BuildContext context, Story story, {Route<void> Function()? then}) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => OutfitPickerPage(story: story, then: then),
      ),
    );
  }

  @override
  State<OutfitPickerPage> createState() => _OutfitPickerPageState();
}

class _OutfitPickerPageState extends State<OutfitPickerPage> {
  late final Wardrobe _wardrobe = widget.story.wardrobe!;
  late final String _worn = context.read<WardrobeCubit>().outfitFor(widget.story)!.id;
  late int _index = _wardrobe.outfits.indexWhere((o) => o.id == _worn);
  late final _pages = PageController(viewportFraction: 0.66, initialPage: _index);

  /// Null until the downloads finish; then outfit art by remote path.
  Map<String, ArtSource>? _art;
  StreamSubscription<AssetFetchProgress>? _download;

  @override
  void initState() {
    super.initState();
    _download = sl<FetchOutfitArt>()(widget.story).listen((progress) {
      final art = progress.art;
      if (art != null && mounted) setState(() => _art = art);
    });
  }

  @override
  void dispose() {
    _download?.cancel();
    _pages.dispose();
    super.dispose();
  }

  bool get _beforeStory => widget.then != null;

  void _wear() {
    context.read<WardrobeCubit>().choose(widget.story, _wardrobe.outfits[_index]);
    final then = widget.then;
    final navigator = Navigator.of(context);
    then == null ? navigator.pop() : navigator.pushReplacement(then());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = _wardrobe.characterName;
    final focused = _wardrobe.outfits[_index];
    final label = _beforeStory
        ? 'Begin the story'
        : focused.id == _worn
        ? 'Keep this outfit'
        : 'Wear this';

    return CupertinoPageScaffold(
      child: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 0),
                child: Row(
                  children: [
                    HangerIcon(size: 22.r, color: colors.accent),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        widget.story.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.label.copyWith(color: colors.accent),
                      ),
                    ),
                    _CloseButton(onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
              SizedBox(height: 10.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 28.w),
                child: Column(
                  children: [
                    Text(
                      _beforeStory ? 'Dress $name' : '$name’s wardrobe',
                      textAlign: TextAlign.center,
                      style: context.text.display,
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      _beforeStory
                          ? 'Choose what $name wears. She keeps it on in every '
                                'episode, and the hanger lets you change it '
                                'whenever you like.'
                          : 'Swipe through the looks. $name changes right away.',
                      textAlign: TextAlign.center,
                      style: context.text.caption,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _wardrobe.outfits.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final outfit = _wardrobe.outfits[index];
                    return _OutfitCard(
                      pages: _pages,
                      index: index,
                      outfit: outfit,
                      tint: colors.pastels[index % colors.pastels.length],
                      loading: _art == null,
                      source: _art?[outfit.remotePath],
                      worn: !_beforeStory && outfit.id == _worn,
                      onTap: () => _pages.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 14.h),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  focused.name,
                  key: ValueKey(focused.id),
                  style: context.text.title,
                ),
              ),
              SizedBox(height: 8.h),
              _PageDots(count: _wardrobe.outfits.length, index: _index),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 12.h),
                child: SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: label,
                    icon: _beforeStory ? CupertinoIcons.arrow_right : CupertinoIcons.checkmark_alt,
                    onPressed: _wear,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One outfit: the full figure standing in a pastel mihrab arch, her head
/// rising just above it. Cards beside the focused one shrink and fade.
class _OutfitCard extends StatelessWidget {
  final PageController pages;
  final int index;
  final Outfit outfit;
  final Color tint;

  /// True while the outfits download.
  final bool loading;
  final ArtSource? source;
  final bool worn;
  final VoidCallback onTap;

  const _OutfitCard({
    required this.pages,
    required this.index,
    required this.outfit,
    required this.tint,
    required this.loading,
    required this.source,
    required this.worn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Widget figure = loading
        ? Center(child: StarLoader(size: 84.r))
        : StoryArtImage(
            source: source,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
            fallback: _MissingOutfit(name: outfit.name),
          );

    return AnimatedBuilder(
      animation: pages,
      builder: (context, child) {
        final page = pages.hasClients && pages.position.haveDimensions
            ? pages.page!
            : pages.initialPage.toDouble();
        final distance = (page - index).abs().clamp(0.0, 1.0);
        return Opacity(
          opacity: 1 - 0.45 * distance,
          child: Transform.scale(scale: 1 - 0.12 * distance, child: child),
        );
      },
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                top: 56.h,
                child: ArchCard(color: tint, child: const SizedBox.expand()),
              ),
              Positioned.fill(
                bottom: 14.h,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: KeyedSubtree(key: ValueKey(loading), child: figure),
                ),
              ),
              if (worn)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 22.h,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: colors.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.checkmark_alt, size: 13.r, color: colors.accent),
                          SizedBox(width: 4.w),
                          Text(
                            'Wearing',
                            style: context.text.caption.copyWith(
                              color: colors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In place of an outfit whose picture couldn't be downloaded.
class _MissingOutfit extends StatelessWidget {
  final String name;

  const _MissingOutfit({required this.name});

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.ink;
    return Center(
      child: EightPointStar(
        size: 120.r,
        strokeWidth: 1.5,
        color: ink.withValues(alpha: 0.25),
        child: Icon(CupertinoIcons.wifi_slash, size: 26.r, color: ink.withValues(alpha: 0.4)),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  final int index;

  const _PageDots({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: EdgeInsets.symmetric(horizontal: 3.w),
            width: i == index ? 18.w : 6.w,
            height: 6.w,
            decoration: BoxDecoration(
              color: i == index ? colors.accent : colors.line,
              borderRadius: BorderRadius.circular(3.w),
            ),
          ),
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.line),
        ),
        child: Icon(CupertinoIcons.xmark, size: 17.r, color: colors.ink),
      ),
    );
  }
}
