import 'package:material_ui/material_ui.dart';

import 'message_element.dart';

/// A plain text [MessageElement], the content of most chat messages.
///
/// ```dart
/// chatController.addMessage(
///   SenderMessage(
///     name: 'Me',
///     timestamp: DateTime.now().toIso8601String(),
///     elements: [const TextMessageElement('Hello!')],
///   ),
/// );
/// ```
///
/// The text is drawn with [defaultStyle] (16 px, dark gray, readable on the
/// default light bubbles), merged with [style]. For other content, such as
/// images or files, extend [MessageElement].
class TextMessageElement extends MessageElement {
  /// Creates a text element showing [text].
  const TextMessageElement(this.text, {this.style});

  /// The text shown in the bubble.
  final String text;

  /// Style merged over [defaultStyle], e.g. to change the color on a dark
  /// bubble.
  final TextStyle? style;

  /// The base style of the text: 16 px, dark gray.
  static const TextStyle defaultStyle = TextStyle(fontSize: 16, color: Color(0xDD000000));

  @override
  String get previewText => text;

  @override
  Widget toWidget(BuildContext context) => Text(text, style: defaultStyle.merge(style));

  @override
  TextMessageElement copyWith({String? text, TextStyle? style}) =>
      TextMessageElement(text ?? this.text, style: style ?? this.style);
}
