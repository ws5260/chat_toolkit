import 'package:chat_toolkit/chat_toolkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('TextMessageElement', () {
    testWidgets('shows its text with the default style merged with style', (tester) async {
      const element = TextMessageElement('Hello', style: TextStyle(fontWeight: FontWeight.bold));
      await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: Builder(builder: element.toWidget)));

      final text = tester.widget<Text>(find.text('Hello'));
      expect(text.style!.fontSize, 16);
      expect(text.style!.color, TextMessageElement.defaultStyle.color);
      expect(text.style!.fontWeight, FontWeight.bold);
    });

    test('previewText and copyWith', () {
      const element = TextMessageElement('Hi');
      expect(element.previewText, 'Hi');
      expect(element.copyWith(text: 'Bye').text, 'Bye');
      expect(
        SenderMessage(name: 'Me', timestamp: '2026-01-01T00:00:00', elements: [element]).previewText,
        'Hi',
      );
    });
  });

  group('ChatInputField', () {
    Future<(ChatController, List<String>)> pumpChat(WidgetTester tester) async {
      final controller = ChatController();
      addTearDown(controller.dispose);
      final sent = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Chat(
              chatController: controller,
              customInputField: (context, controller) => ChatInputField(
                onSend: (text) {
                  sent.add(text);
                  controller.addMessage(
                    SenderMessage(
                      name: 'Me',
                      timestamp: DateTime(2026, 1, 1).toIso8601String(),
                      elements: [TextMessageElement(text)],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      return (controller, sent);
    }

    IconButton sendButton(WidgetTester tester) => tester.widget<IconButton>(find.byType(IconButton));

    testWidgets('the send button sends the trimmed text, clears the field and keeps focus', (tester) async {
      final (controller, sent) = await pumpChat(tester);
      expect(sendButton(tester).onPressed, isNull, reason: 'disabled while empty');

      await tester.enterText(find.byType(TextField), '  Hello  ');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();

      expect(sent, ['Hello']);
      expect(find.text('Hello'), findsOneWidget, reason: 'the bubble is shown');
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
      expect(controller.messageGroups.single.messages.single.previewText, 'Hello');
    });

    testWidgets('Enter sends; blank text is not sent', (tester) async {
      final (_, sent) = await pumpChat(tester);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(sent, isEmpty);

      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(sent, ['Hi']);
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    });
  });
}
