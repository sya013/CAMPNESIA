import 'package:flutter/material.dart';

import '../constants.dart';

class PriceText extends Text {
  PriceText(String text,
      {super.key, super.style, super.textAlign, super.maxLines, super.overflow})
      : super.rich(TextSpan(children: _spans(text)));

  static List<InlineSpan> _spans(String text) {
    final spans = <InlineSpan>[];
    var position = 0;
    for (final match in RegExp(r'Rp\d[\d.]*').allMatches(text)) {
      spans.add(TextSpan(text: text.substring(position, match.start)));
      spans.add(TextSpan(
          text: match.group(0),
          style: const TextStyle(fontFamily: CampnesiaTypography.price)));
      position = match.end;
    }
    spans.add(TextSpan(text: text.substring(position)));
    return spans;
  }
}
