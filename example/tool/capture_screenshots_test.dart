// Generates the README / pub.dev screenshots and the demo GIF frames.
//
// Run from the example directory (it is not part of the normal `flutter test` run):
//
//   cd example && flutter test tool/capture_screenshots_test.dart
//
// PNGs go to ../doc/screenshots; GIF frames go to $CAPTURE_FRAMES_DIR (default
// build/capture_frames), and tool/make_gif.sh assembles them into demo.gif.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:chat_toolkit/chat_toolkit.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:example/site/site_theme.dart';

const _outDir = '../doc/screenshots';
final _framesDir = Platform.environment['CAPTURE_FRAMES_DIR'] ?? 'build/capture_frames';
const _size = Size(390, 844);

class _Text extends MessageElement {
  const _Text(this.text);
  final String text;

  @override
  Widget toWidget(BuildContext context) => SearchHighlightedText(text);

  @override
  MessageElement copyWith() => _Text(text);
}

Future<void> _loadFonts() async {
  Future<ByteData> bytes(String path) async => ByteData.sublistView(await File(path).readAsBytes());

  for (final (family, files) in [
    ('NotoSans', ['400', '500', '600', '700']),
    ('NotoSansKR', ['400']),
  ]) {
    final loader = FontLoader(family);
    for (final w in files) {
      loader.addFont(bytes('assets/fonts/${family == 'NotoSans' ? 'NotoSans' : family}-$w.ttf'));
    }
    await loader.load();
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Widget _avatar(String name, Color color) => CircleAvatar(
  radius: 16,
  backgroundColor: color,
  child: Text(
    name[0],
    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
  ),
);

ChatConfiguration _configuration({
  BubbleMenuConfiguration? menu,
  Duration? appear,
}) {
  return ChatConfiguration(
    messageAppearAnimationDuration: appear,
    dateSeparatorStyle: const TextStyle(fontSize: 12, color: SiteColors.grey500),
    bubbleConfiguration: BubbleConfiguration(
      menuConfiguration: menu,
      timeBuilder: (context, timestamp) {
        final t = DateTime.parse(timestamp);
        final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
        final label = '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
        return Text(label, style: const TextStyle(fontSize: 11, color: SiteColors.grey500));
      },
      receiverProfileBuilder: (context, name) => _avatar(name, SiteColors.blue),
      senderProfileBuilder: (context, name) => const SizedBox.shrink(),
      senderBubbleBuilder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: SiteColors.blue,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
        ),
      ),
      receiverBubbleBuilder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: SiteColors.grey100,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: child,
        ),
      ),
    ),
  );
}

Widget _scene(
  GlobalKey boundary,
  ChatController controller, {
  ChatConfiguration? configuration,
  ChatSearchController? search,
  Widget Function(BuildContext, ChatController)? input,
}) {
  return RepaintBoundary(
    key: boundary,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildSiteTheme().copyWith(scaffoldBackgroundColor: Colors.white),
      home: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              _avatar('Mina', SiteColors.blue),
              const SizedBox(width: 10),
              const Text('Mina'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => search?.open(),
            ),
          ],
        ),
        body: Chat(
          chatController: controller,
          searchController: search,
          configuration: configuration ?? _configuration(),
          customInputField:
              input ??
              (context, c) => ChatInputField(
                hintText: 'Message',
                onSend: (text) {},
              ),
        ),
      ),
    ),
  );
}

ReceiverMessage _in(String id, String text, DateTime t) => ReceiverMessage(
  id: id,
  name: 'Mina',
  timestamp: t.toIso8601String(),
  elements: [_Text(text)],
);

SenderMessage _out(String id, String text, DateTime t, {bool isLoading = false, bool isFailed = false}) =>
    SenderMessage(
      id: id,
      name: 'Me',
      timestamp: t.toIso8601String(),
      isLoading: isLoading,
      isFailed: isFailed,
      elements: [_Text(text)],
    );

List<Message> _conversation() {
  final d = DateTime(2026, 3, 12, 9, 41);
  DateTime at(int m) => d.add(Duration(minutes: m));
  return [
    _in('a1', 'Morning! Did you get a chance to look at the design draft?', DateTime(2026, 3, 11, 17, 5)),
    _out('a2', 'Not yet, opening it now.', DateTime(2026, 3, 11, 17, 8)),
    _in('b1', 'Hey, are we still on for lunch today?', at(0)),
    _in('b2', 'I found a new ramen place near the office.', at(0)),
    _out('b3', 'Yes! 12:30 works for me.', at(2)),
    _out('b4', 'Send me the address and I will meet you there.', at(2)),
    _in('b5', 'Perfect, see you then.', at(4)),
  ];
}

Future<void> _save(WidgetTester tester, GlobalKey key, String path, {double ratio = 2}) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
  });

  Future<void> setUpView(WidgetTester tester) async {
    // Tests draw elevation shadows as solid black by default.
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = _size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('conversation', (tester) async {
    await setUpView(tester);
    final key = GlobalKey();
    final controller = ChatController()..setMessages(_conversation());
    addTearDown(controller.dispose);
    await tester.pumpWidget(_scene(key, controller));
    await tester.pumpAndSettle();
    await _save(tester, key, '$_outDir/conversation.png');
  });

  testWidgets('send states', (tester) async {
    await setUpView(tester);
    final key = GlobalKey();
    final controller = ChatController()..setMessages(_conversation().sublist(2));
    addTearDown(controller.dispose);
    final t = DateTime(2026, 3, 12, 9, 50);
    final never = Completer<Message?>();
    unawaited(
      controller.dispatchMessage(_out('c1', 'Running a few minutes late, sorry!', t), onDispatch: (m) => never.future),
    );
    unawaited(
      controller.dispatchMessage(
        _out('c2', 'Order the ramen for me?', t.add(const Duration(minutes: 1))),
        onDispatch: (m) async => null,
      ),
    );
    await tester.pumpWidget(_scene(key, controller));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    await _save(tester, key, '$_outDir/send_states.png');
  });

  testWidgets('context menu', (tester) async {
    await setUpView(tester);
    final key = GlobalKey();
    final controller = ChatController()..setMessages(_conversation());
    addTearDown(controller.dispose);
    final menu = BubbleMenuConfiguration(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      senderItemsBuilder: (context, request) => const [
        BubbleMenuItem(label: 'Copy', icon: Icon(Icons.copy_rounded, size: 20)),
        BubbleMenuItem(label: 'Reply', icon: Icon(Icons.reply_rounded, size: 20)),
        BubbleMenuItem(label: 'Delete', icon: Icon(Icons.delete_outline_rounded, size: 20)),
      ],
    );
    await tester.pumpWidget(_scene(key, controller, configuration: _configuration(menu: menu)));
    await tester.pumpAndSettle();
    final bubble = tester.getRect(find.text('Yes! 12:30 works for me.'));
    await tester.longPressAt(Offset(bubble.right - 20, bubble.center.dy));
    await tester.pumpAndSettle();
    await _save(tester, key, '$_outDir/context_menu.png');
  });

  testWidgets('search', (tester) async {
    await setUpView(tester);
    final key = GlobalKey();
    final controller = ChatController()..setMessages(_conversation());
    addTearDown(controller.dispose);
    final search = ChatSearchController(
      chatController: controller,
      onSearch: (query) async => [
        for (final m in _conversation().reversed)
          if ((m.elements.single as _Text).text.toLowerCase().contains(query.toLowerCase())) m.id,
      ],
      onLoadAround: (id) async {},
    );
    addTearDown(search.dispose);
    await tester.pumpWidget(_scene(key, controller, search: search));
    await tester.pumpAndSettle();
    search.open();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'lunch');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await _save(tester, key, '$_outDir/search.png');
  });

  testWidgets('demo gif frames', (tester) async {
    await setUpView(tester);
    final key = GlobalKey();
    final controller = ChatController()..setMessages(_conversation().sublist(2));
    addTearDown(controller.dispose);
    final reply = Completer<void>();
    final sent = Completer<Message?>();
    await tester.pumpWidget(
      _scene(
        key,
        controller,
        configuration: _configuration(appear: const Duration(milliseconds: 400)),
        input: (context, c) => ChatInputField(
          hintText: 'Message',
          onSend: (text) {
            unawaited(
              c.dispatchMessage(
                _out('g1', text, DateTime(2026, 3, 12, 9, 52)),
                onDispatch: (m) async {
                  await sent.future;
                  return m.copyWith(isLoading: false, isFailed: false);
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dir = Directory(_framesDir);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    var n = 0;
    const step = Duration(milliseconds: 67); // ~15 fps
    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        await _save(tester, key, '${dir.path}/f${(n++).toString().padLeft(4, '0')}.png', ratio: 1);
        await tester.pump(step);
      }
    }

    await frames(8);
    const text = 'Great, see you there!';
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(find.byType(TextField), text.substring(0, i));
      await frames(i % 3 == 0 ? 1 : 0);
    }
    await frames(6);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await frames(14); // loading
    sent.complete();
    await tester.pump();
    await frames(10); // sent
    unawaited(
      Future(() {
        controller.addMessage(_in('g2', 'Awesome, I will save you a seat.', DateTime(2026, 3, 12, 9, 52)));
        reply.complete();
      }),
    );
    await tester.pump();
    await frames(20);
    await reply.future;
    await frames(10);
  });
}
