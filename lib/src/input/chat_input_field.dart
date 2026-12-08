import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A ready-made message input: a text field and a send button.
///
/// Return it from [Chat.customInputField]. [onSend] receives the trimmed text
/// when the send button or Enter is pressed; empty text is not sent. The field
/// is cleared and keeps focus, so the next message can be typed right away.
///
/// ```dart
/// Chat(
///   chatController: chatController,
///   customInputField: (context, controller) => ChatInputField(
///     onSend: (text) => controller.addMessage(
///       SenderMessage(
///         name: 'Me',
///         timestamp: DateTime.now().toIso8601String(),
///         elements: [TextMessageElement(text)],
///       ),
///     ),
///   ),
/// )
/// ```
///
/// For a fully custom look, build your own widget instead and send with
/// [ChatController.addMessage] or [ChatController.dispatchMessage].
class ChatInputField extends StatefulWidget {
  /// Creates a message input that calls [onSend] with the typed text.
  const ChatInputField({
    super.key,
    required this.onSend,
    this.hintText = 'Message',
    this.sendTooltip = 'Send',
    this.sendIcon = const Icon(Icons.send_rounded),
    this.decoration,
    this.style,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.maxLines = 1,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 8),
  });

  /// Called with the trimmed text when the user sends a message.
  ///
  /// The field is cleared before this is called, so it may be async (for
  /// example [ChatController.dispatchMessage]) without blocking the input.
  final FutureOr<void> Function(String text) onSend;

  /// Hint shown while the field is empty. Ignored when [decoration] is set.
  final String hintText;

  /// Tooltip of the send button.
  final String sendTooltip;

  /// Icon of the send button.
  final Widget sendIcon;

  /// Decoration of the text field. Defaults to a rounded outline with
  /// [hintText].
  final InputDecoration? decoration;

  /// Style of the typed text.
  final TextStyle? style;

  /// Controls the text being edited. When `null`, an internal controller is
  /// used.
  final TextEditingController? controller;

  /// Focus node of the text field. When `null`, an internal node is used.
  final FocusNode? focusNode;

  /// Whether the field and the send button accept input.
  final bool enabled;

  /// The field grows up to this many lines, then scrolls. Defaults to 1.
  ///
  /// With more than one line, whether a hardware Enter key sends or inserts
  /// a new line depends on the platform's text input.
  final int maxLines;

  /// Space around the field and the button. The bottom safe area (e.g. the
  /// home indicator) is added to it.
  final EdgeInsetsGeometry padding;

  @override
  State<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends State<ChatInputField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (!widget.enabled || text.isEmpty) return;
    _controller.clear();
    _focusNode.requestFocus();
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: widget.padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                style: widget.style,
                minLines: 1,
                maxLines: widget.maxLines,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.send,
                // With onEditingComplete set, Enter does not unfocus the field.
                onEditingComplete: _send,
                decoration:
                    widget.decoration ??
                    InputDecoration(
                      isDense: true,
                      hintText: widget.hintText,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => IconButton.filled(
                tooltip: widget.sendTooltip,
                onPressed: widget.enabled && value.text.trim().isNotEmpty ? _send : null,
                icon: widget.sendIcon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
