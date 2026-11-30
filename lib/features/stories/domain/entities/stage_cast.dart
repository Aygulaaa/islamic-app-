import 'package:equatable/equatable.dart';

enum StageSide { left, right }

/// Who stands on the stage and where. The main character always stands on
/// the left; whoever she talks with stands on the right. Without her, the
/// first speaker takes the left and the one who answers the right. A third
/// speaker takes the place of whoever spoke less recently.
///
/// The cast is remembered through narration (the figures step back while
/// the narrator speaks) and cleared when the place changes.
class StageCast extends Equatable {
  final String? left;
  final String? right;

  /// Who is talking or thinking now; null while the narrator speaks.
  final String? speaker;

  /// The last expression each figure on stage showed, so a listener keeps
  /// the face they had while speaking.
  final Map<String, String?> expressions;

  const StageCast({this.left, this.right, this.speaker, this.expressions = const {}});

  static const empty = StageCast();

  bool get isEmpty => left == null && right == null;

  StageSide? sideOf(String? figure) => figure == null
      ? null
      : figure == left
      ? StageSide.left
      : figure == right
      ? StageSide.right
      : null;

  /// [figure] speaks (or thinks) with [expression]; [protagonist] is the
  /// main character, who keeps to the left.
  StageCast speak(String figure, {String? expression, String? protagonist}) {
    final looks = {...expressions, figure: expression};
    StageCast cast(String? left, String? right) => StageCast(
      left: left,
      right: right,
      speaker: figure,
      expressions: {
        for (final MapEntry(:key, :value) in looks.entries)
          if (key == left || key == right) key: value,
      },
    );

    if (figure == left || figure == right) return cast(left, right);
    if (figure == protagonist) {
      // She takes the left; of the others, the latest speaker stays.
      final stays = speaker != null && speaker != protagonist ? speaker : right ?? left;
      return cast(figure, stays);
    }
    if (left != null && left == protagonist) return cast(left, figure);
    if (left == null) return cast(figure, right);
    if (right == null) return cast(left, figure);
    return speaker == left ? cast(left, figure) : cast(figure, right);
  }

  /// The narrator speaks: everyone stays, nobody is talking.
  StageCast hush() => StageCast(left: left, right: right, expressions: expressions);

  @override
  List<Object?> get props => [left, right, speaker, expressions];
}
