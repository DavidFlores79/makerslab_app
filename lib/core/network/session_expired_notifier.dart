// ABOUTME: This file contains the notifier that announces when the API rejects the stored session
// ABOUTME: It lets the network layer report an expired session without depending on the auth feature
import 'dart:async';

class SessionExpiredNotifier {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() => _controller.add(null);
}
