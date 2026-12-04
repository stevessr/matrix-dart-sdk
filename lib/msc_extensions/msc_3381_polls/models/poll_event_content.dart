// SPDX-FileCopyrightText: 2019-Present Famedly GmbH
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:collection/collection.dart';

import '../../../matrix_api_lite/utils/try_get_map_extension.dart';

class PollEventContent {
  final String mText;
  final PollStartContent pollStartContent;

  const PollEventContent({required this.mText, required this.pollStartContent});
  static const String mTextJsonKey = 'org.matrix.msc1767.text';
  static const String startType = 'org.matrix.msc3381.poll.start';
  static const String responseType = 'org.matrix.msc3381.poll.response';
  static const String endType = 'org.matrix.msc3381.poll.end';

  factory PollEventContent.fromJson(Map<String, Object?> json) =>
      PollEventContent(
        mText:
            json.tryGet<String>(mTextJsonKey) ??
            json.tryGet<String>('body') ??
            '',
        pollStartContent: PollStartContent.fromJson(
          json.tryGetMap<String, Object?>(startType) ?? const {},
        ),
      );

  Map<String, dynamic> toJson() => {
    mTextJsonKey: mText,
    startType: pollStartContent.toJson(),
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
        kind: PollKind.values.singleWhereOrNull(
          (kind) => kind.name == json['kind'],
        ),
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

  factory PollQuestion.fromJson(Map<String, Object?> json) => PollQuestion(
    mText:
        json.tryGet<String>(PollEventContent.mTextJsonKey) ??
        json.tryGet<String>('body') ??
        '',
  );

  Map<String, dynamic> toJson() => {
    PollEventContent.mTextJsonKey: mText,
    // Compatible with older Element versions
    'msgtype': 'm.text',
    'body': mText,
  };
}

class PollAnswer {
  final String id;
  final String mText;

  const PollAnswer({required this.id, required this.mText});

  factory PollAnswer.fromJson(Map<String, Object?> json) => PollAnswer(
    id: json.tryGet<String>('id') ?? '',
    mText:
        json.tryGet<String>(PollEventContent.mTextJsonKey) ??
        json.tryGet<String>('body') ??
        '',
  );

  Map<String, Object?> toJson() => {
    'id': id,
    PollEventContent.mTextJsonKey: mText,
  };
}

enum PollKind {
  disclosed('org.matrix.msc3381.poll.disclosed'),
  undisclosed('org.matrix.msc3381.poll.undisclosed');

  const PollKind(this.name);

  final String name;
}
