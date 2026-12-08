<p align="center">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/logo.png" alt="Chat Toolkit logo" width="128" height="128">
</p>

<h1 align="center">Chat Toolkit</h1>

<p align="center">
  <strong>Drop-in chat UI for Flutter.</strong><br>
  Grouped bubbles, async sending with retry, and smooth scrolling through long histories.
</p>

<p align="center">
  <a href="https://pub.dev/packages/chat_toolkit"><img src="https://img.shields.io/pub/v/chat_toolkit.svg" alt="pub version"></a>
  <a href="https://ws5260.github.io/chat_toolkit/"><img src="https://img.shields.io/badge/demo-live-3182F6.svg" alt="live demo"></a>
</p>

<p align="center">
  <a href="https://ws5260.github.io/chat_toolkit/"><b>Live demo</b></a> ·
  <a href="https://github.com/ws5260/chat_toolkit/tree/master/example">Example app</a> ·
  <a href="#quick-start">Quick start</a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/screenshots/demo.gif" alt="Typing and sending a message, then a reply arriving" width="240">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/screenshots/conversation.png" alt="Grouped bubbles, avatars, timestamps and date separators" width="240">
</p>
<p align="center">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/screenshots/send_states.png" alt="A message being sent and a failed message with retry and delete buttons" width="240">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/screenshots/context_menu.png" alt="Long-press menu on a bubble" width="240">
  <img src="https://raw.githubusercontent.com/ws5260/chat_toolkit/master/doc/screenshots/search.png" alt="In-chat search with a highlighted match" width="240">
</p>

A customizable chat widget toolkit for Flutter. It gives you a ready-to-use chat UI with message grouping, async sending with retry, and an optimized scrolling list.

Try every option in the [live demo](https://ws5260.github.io/chat_toolkit/): change the settings and the chat updates right away, with simulated messages, no backend needed. The demo is the [example app](example/) built for the web.

## Contents

- [Features](#features)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Usage](#usage)
- [Customization](#customization)
- [API reference](#api-reference)
- [Requirements](#requirements)

## Features

| Area | What you get |
| --- | --- |
| **UI** | Chat widget with message list, built-in text input (`ChatInputField`) and text messages (`TextMessageElement`), profiles, timestamps, read-only mode |
| **Messages** | Sender/receiver messages, custom content (images, files, ...) via `MessageElement`, loading / failed / success states |
| **Sending** | Async dispatch with result stream, retry for failed messages, blocked-message handling |
| **Context menu** | Long press menu on bubbles, configured separately for sender and receiver |
| **Grouping & sorting** | Automatic message grouping (customizable), tie-breaker sorting for identical timestamps |
| **Scrolling** | New-message notification, load older messages, only visible groups are built, optional entrance animation |

## Installation

```bash
flutter pub add chat_toolkit
```

Requires Flutter 3.47 or later (see [Requirements](#requirements)).

## Quick start

A complete chat screen. Type a message and press Enter or the send button:

```dart
import 'package:chat_toolkit/chat_toolkit.dart';
import 'package:flutter/material.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final chatController = ChatController();

  @override
  void initState() {
    super.initState();
    chatController.addMessage(
      ReceiverMessage(
        id: 'welcome',
        name: 'Bot',
        timestamp: DateTime.now().toIso8601String(),
        elements: const [TextMessageElement('Hi! Say something.')],
      ),
    );
  }

  @override
  void dispose() {
    chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Chat(
        chatController: chatController,
        customInputField: (context, controller) => ChatInputField(
          onSend: (text) => controller.addMessage(
            SenderMessage(
              name: 'Me',
              timestamp: DateTime.now().toIso8601String(),
              elements: [TextMessageElement(text)],
            ),
          ),
        ),
      ),
    );
  }
}
```

- `TextMessageElement` is the built-in text content. For images, files and other content, write your own [`MessageElement`](#custom-message-elements).
- `ChatInputField` is a ready-made input. Pass your own widget to `customInputField` for a different look.
- To send to a server, show a loading state and retry on failure, use [`dispatchMessage`](#send-asynchronously) instead of `addMessage`.

## Usage

### Add a message

```dart
chatController.addMessage(
  SenderMessage(
    name: 'You',
    timestamp: DateTime.now().toIso8601String(),
    elements: [TextMessageElement('Hello!')],
  ),
);
```

### Message types

```dart
// Outgoing
SenderMessage(
  name: 'User Name',
  timestamp: DateTime.now().toIso8601String(),
  elements: [TextMessageElement('Hello world!')],
);

// Incoming
ReceiverMessage(
  id: 'unique_id',
  name: 'Other User',
  timestamp: DateTime.now().toIso8601String(),
  elements: [TextMessageElement('Hi there!')],
);
```

### Send asynchronously

```dart
ChatInputField(
  onSend: (text) => chatController.dispatchMessage(
    SenderMessage(
      name: 'Me',
      timestamp: DateTime.now().toIso8601String(),
      elements: [TextMessageElement(text)],
    ),
    onDispatch: (message) async {
      final ok = await yourApiCall(message);
      // The message to show (copyWith(isLoading: false) on success), or null if it failed.
      return ok ? message.copyWith(isLoading: false) : null;
    },
  ),
)
```

While sending, the bubble shows a loading state. On failure it shows retry / delete buttons.

### Handle blocked messages and failed bubbles

```dart
// Throw from onDispatch when the server blocks the message.
// The bubble is removed and no retry entry is created.
onDispatch: (message) async {
  final response = await yourApiCall(message);
  if (response.isBlocked) {
    throw MessageBlockedException(code: response.code, message: response.text);
  }
  return response.message;
},
```

```dart
// Delete button on a failed bubble.
// The message is removed only if this returns true.
Chat(
  chatController: chatController,
  onDeleteFailedMessage: (message) async => await yourDeleteApi(message),
)
```

```dart
// Make a failed message loaded from history retryable.
chatController.registerFailedMessage(messageId, onDispatch);
```

### Load older messages

```dart
Chat(
  chatController: chatController,
  onScrollToTop: () async {
    final olderMessages = await fetchOlderMessages();
    chatController.appendMessages(olderMessages);
  },
)
```

### Listen to events

```dart
chatController.dispatchResultStream.listen((result) {
  if (result.isSuccess) {
    print('Message sent');
  } else {
    print('Failed: ${result.exception}');
  }
});

chatController.newReceiveMessageStream.listen((message) {
  print('New message: ${message.id}');
});
```

## Customization

### Appearance

```dart
Chat(
  chatController: chatController,
  configuration: ChatConfiguration(
    senderAlignment: ChatAlignment.end,
    bubbleConfiguration: BubbleConfiguration(
      maxWidth: 280,
      receiverProfileBuilder: (context, name) => CustomProfile(name),
      senderBubbleBuilder: (context, child) => CustomBubble(child),
    ),
  ),
)
```

### Bubble context menu

Long pressing a bubble opens a context menu — a held touch, or a held mouse button on desktop and web. Sender and receiver menus are configured separately, so each side can offer different entries.

```dart
Chat(
  chatController: chatController,
  configuration: ChatConfiguration(
    bubbleConfiguration: BubbleConfiguration(
      menuConfiguration: BubbleMenuConfiguration(
        senderItemsBuilder: (context, request) => [
          BubbleMenuItem(
            label: 'Copy',
            icon: const Icon(Icons.copy, size: 18),
            onSelected: (context, request) => copy(request.message),
          ),
          BubbleMenuItem(
            label: 'Resend',
            enabled: request.message.isFailed,
            onSelected: (context, request) =>
                chatController.retryMessage(request.message),
          ),
          BubbleMenuItem(
            label: 'Delete',
            textStyle: const TextStyle(color: Colors.red),
            onSelected: (context, request) =>
                chatController.removeMessageEverywhere(request.message),
          ),
        ],
        receiverItemsBuilder: (context, request) => [
          BubbleMenuItem(label: 'Reply', onSelected: reply),
          BubbleMenuItem(label: 'Report', onSelected: report),
        ],
      ),
    ),
  ),
)
```

A side without an items builder has no menu, and returning an empty list suppresses the menu for that message (useful while it is still sending).

`request` is a `BubbleMenuRequest` carrying the `message`, `isSender`, the pointer's `globalPosition`, and the bubble's `bubbleRect` in global coordinates.

#### Animation

The default menu uses Material's popup transition (fade + vertical expand). `animationStyle` retimes it:

```dart
BubbleMenuConfiguration(
  animationStyle: const AnimationStyle(
    duration: Duration(milliseconds: 150),
    curve: Curves.easeOutCubic,
    reverseDuration: Duration(milliseconds: 100),
  ),
  // or AnimationStyle.noAnimation to show it instantly
)
```

For a different *kind* of transition (scale out of the bubble, blurred backdrop, spring), present your own menu with a handler — see below. `request.bubbleRect` and `request.globalPosition` give you the anchor.

#### Custom menu UI

For a bottom sheet, dialog, or your own overlay, use a handler instead of items. It replaces the default popup menu for that side.

```dart
BubbleMenuConfiguration(
  receiverMenuHandler: (context, request) async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => MyMenuSheet(message: request.message),
    );
  },
)
```

#### Options

| Option | Description |
| --- | --- |
| `senderItemsBuilder` / `receiverItemsBuilder` | Entries of the default menu, per side |
| `senderMenuHandler` / `receiverMenuHandler` | Custom menu presentation, per side (takes precedence over items) |
| `enableLongPress` | Open on long press (default: `true`) |
| `enableHapticFeedback` | Vibrate when the menu opens (default: `true`) |
| `color`, `surfaceTintColor`, `shape`, `elevation`, `constraints` | Styling of the default popup menu |
| `animationStyle` | Duration / curve of the default menu's transition (`AnimationStyle.noAnimation` to disable) |

> Right click is deliberately not a trigger: on Flutter web it would open the browser's own context menu at the same time. A held mouse button works as a long press, so desktop and web users still get the menu.

### Custom message elements

Text is built in (`TextMessageElement`). For other content, extend `MessageElement`:

```dart
class ImageElement extends MessageElement {
  final String url;
  const ImageElement({required this.url});

  @override
  Widget toWidget(BuildContext context) => Image.network(url);

  @override
  MessageElement copyWith() => ImageElement(url: url);
}
```

### Sorting messages with identical timestamps

```dart
final controller = ChatController(
  customSortCallback: (a, b) => a.id.compareTo(b.id),
);
```

### Message grouping

By default, consecutive messages are grouped when they have the same sender, the same name, and the same minute. Add your own condition on top of that:

```dart
final controller = ChatController(
  additionalGroupCondition: (group, message) {
    return group.messages.length < 10; // e.g. at most 10 messages per group
  },
);
```

## API reference

### Chat

| Option | Description |
| --- | --- |
| `chatController` | Controller holding the messages (one is created if omitted) |
| `configuration` | Appearance and behavior options (`ChatConfiguration`) |
| `customInputField` | Builder for the input field shown below the messages |
| `readOnly` | Hide the input field and show `ChatConfiguration.readOnlyWidget` |
| `onScrollToTop` | Called when the user scrolls to the oldest message, e.g. to load older ones |
| `onDeleteFailedMessage` | Called when the delete button of a failed message is tapped |

### ChatInputField

| Option | Description |
| --- | --- |
| `onSend` | Called with the trimmed text; the field is cleared and keeps focus |
| `hintText` / `sendTooltip` / `sendIcon` | Texts and icon (defaults: "Message", "Send", send icon) |
| `decoration` / `style` | Text field decoration and text style |
| `controller` / `focusNode` | Your own text controller and focus node (optional) |
| `enabled` / `maxLines` / `padding` | Input state, lines before scrolling (default 1), outer padding |

### TextMessageElement

| Option | Description |
| --- | --- |
| `text` | The text shown in the bubble (positional) |
| `style` | Merged over `TextMessageElement.defaultStyle` (16 px, dark gray) |

### ChatConfiguration

| Option | Description |
| --- | --- |
| `senderAlignment` | Message alignment (start / end) |
| `padding` | List padding (default: horizontal 30) |
| `newReceiveMessageNotificationBuilder` | Builder for the new-message notification |
| `bubbleConfiguration` | Bubble appearance settings |
| `readOnlyWidget` | Widget shown in read-only mode |
| `messageAppearAnimationDuration` | Entrance animation for newly added messages (default: off) |
| `messagesStartAtTop` | Show a few messages from the top instead of the bottom (default: false) |

### BubbleConfiguration

| Option | Description |
| --- | --- |
| `senderProfileBuilder` / `receiverProfileBuilder` | Profile widget builders, per side |
| `senderBubbleBuilder` | Sender bubble builder |
| `receiverBubbleBuilder` | Receiver bubble builder |
| `timeBuilder` | Timestamp builder |
| `loadingWidget` | Loading indicator |
| `maxWidth` | Maximum bubble width |
| `menuConfiguration` | Long press context menu, per side |

### ChatController

| Option | Description |
| --- | --- |
| `customSortCallback` | Tie-breaker for messages with identical timestamps |
| `additionalGroupCondition` | Extra condition for joining a message group |

## Requirements

- Flutter SDK >= 3.47.0
- Dart SDK ^3.13.0

Dependencies: `gap`, `intl`, `material_ui`, `super_sliver_list`, `uuid`.

## Contributing

Contributions are welcome. Feel free to open a pull request.

## License

MIT License. See [LICENSE](LICENSE).

## Support

For issues, feature requests, or questions, visit the [GitHub repository](https://github.com/ws5260/chat_toolkit).
