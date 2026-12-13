/// Serializes local read/modify/write operations without retaining completed
/// futures (important when callers use different asynchronous zones).
class LocalWriteQueue {
  Future<void>? _tail;
  Object? _ticket;
  Future<T> run<T>(Future<T> Function() action) {
    final ticket = Object();
    _ticket = ticket;
    final task = (_tail ?? Future<void>.value()).then((_) async {
      try {
        return await action();
      } finally {
        if (identical(_ticket, ticket)) _tail = null;
      }
    });
    _tail = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }
}

final localWrites = LocalWriteQueue();
