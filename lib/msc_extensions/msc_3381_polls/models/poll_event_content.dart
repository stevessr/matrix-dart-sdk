// SPDX-FileCopyrightText: 2019-Present Famedly GmbH
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';

import '../../../matrix_api_lite/utils/try_get_map_extension.dart';

class PollEventContent {
  final String mText;
  final PollStartContent pollStartContent;

  const PollEventContent({required this.mText, required this.pollStartContent});
  static const String mTextJsonKey = 'm.text';
  static const String unstableMTextJsonKey = 'org.matrix.msc1767.text';
  static const String startType = 'm.poll.start';
  static const String unstableStartType = 'org.matrix.msc3381.poll.start';
  static const String responseType = 'm.poll.response';
  static const String unstableResponseType = 'org.matrix.msc3381.poll.response';
  static const String endType = 'm.poll.end';
  static const String unstableEndType = 'org.matrix.msc3381.poll.end';
  static const String startContentKey = 'm.poll';
  static const String selectionsKey = 'm.selections';
  static const String resultsKey = 'm.poll.results';

  static bool isPollStartType(String type) =>
      type == startType || type == unstableStartType;

  static bool isPollResponseType(String type) =>
      type == responseType || type == unstableResponseType;

  static bool isPollEndType(String type) =>
      type == endType || type == unstableEndType;

  /// Reads a stable `m.text` block (list of `{body: ...}`) or the legacy
  /// MSC1767 string form.
  static String? readMText(Map<String, Object?> json) {
    final stable = json[mTextJsonKey];
    if (stable is List && stable.isNotEmpty) {
      final first = stable.first;
      if (first is Map && first['body'] is String) {
        return first['body'] as String;
      }
    }
    return json.tryGet<String>(unstableMTextJsonKey) ??
        json.tryGet<String>('body');
  }

  factory PollEventContent.fromJson(Map<String, Object?> json) =>
      PollEventContent(
        mText: readMText(json) ?? '',
        pollStartContent: PollStartContent.fromJson(
          json.tryGetMap<String, Object?>(startContentKey) ??
              json.tryGetMap<String, Object?>(unstableStartType) ??
              const {},
        ),
      );

  Map<String, dynamic> toJson() => {
    mTextJsonKey: [
      {'body': mText, 'mimetype': 'text/plain'},
    ],
    startContentKey: pollStartContent.toJson(),
  };
}

class PollStartContent {
  final PollKind? kind;
  final int maxSelections;
  final PollQuestion question;
  final List<PollAnswer> answers;

  const PollStartContent({
    this.kind,
    required this.maxSelections,
    required this.question,
    required this.answers,
  });

  factory PollStartContent.fromJson(Map<String, Object?> json) =>
      PollStartContent(
        kind: PollKind.tryFromJson(json['kind']),
        maxSelections: json.tryGet<int>('max_selections') ?? 1,
        question: PollQuestion.fromJson(
          json.tryGetMap<String, Object?>('question') ?? const {},
        ),
        answers: (json.tryGetList<Map<String, Object?>>('answers') ?? const [])
            .map(PollAnswer.fromJson)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
    if (kind != null) 'kind': kind?.name,
    'max_selections': maxSelections,
    'question': question.toJson(),
    'answers': answers.map((i) => i.toJson()).toList(),
  };
}

class PollQuestion {
  final String mText;

  const PollQuestion({required this.mText});

  factory PollQuestion.fromJson(Map<String, Object?> json) =>
      PollQuestion(mText: PollEventContent.readMText(json) ?? '');

  Map<String, dynamic> toJson() => {
    PollEventContent.mTextJsonKey: [
      {'body': mText, 'mimetype': 'text/plain'},
    ],
  };
}

class PollAnswer {
  final String id;
  final String mText;

  const PollAnswer({required this.id, required this.mText});

  factory PollAnswer.fromJson(Map<String, Object?> json) => PollAnswer(
    id: json.tryGet<String>('m.id') ?? json.tryGet<String>('id') ?? '',
    mText: PollEventContent.readMText(json) ?? '',
  );

  Map<String, Object?> toJson() => {
    'm.id': id,
    PollEventContent.mTextJsonKey: [
      {'body': mText, 'mimetype': 'text/plain'},
    ],
  };
}

enum PollKind {
  disclosed('m.disclosed'),
  undisclosed('m.undisclosed');

  const PollKind(this.name);

  final String name;

  static const Map<String, PollKind> _unstableNames = {
    'org.matrix.msc3381.poll.disclosed': PollKind.disclosed,
    'org.matrix.msc3381.poll.undisclosed': PollKind.undisclosed,
  };

  static PollKind? tryFromJson(Object? value) =>
      _unstableNames[value] ??
      PollKind.values.singleWhereOrNull((k) => k.name == value);
}
