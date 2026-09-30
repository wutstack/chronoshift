import 'dart:async';

/// Active local dataset: null is Guest, otherwise a Supabase User UUID.
class ActiveOwner {
  ActiveOwner([this._userId]);

  String? _userId;
  final _changes = StreamController<String?>.broadcast(sync: true);
  final Set<Future<void> Function()> _bindingDisposers = {};
  bool _closed = false;

  String? get userId => _userId;
  bool get isGuest => _userId == null;
  Stream<String?> get changes => _changes.stream;

  void setUserId(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _changes.add(userId);
  }

  /// Switch queries immediately, ignoring events from superseded owners.
  Stream<T> bind<T>(Stream<T> Function(String? userId) source) {
    late StreamController<T> controller;
    StreamSubscription<String?>? ownerSubscription;
    // Cancelled by cancelData on each switch and during cleanup.
    // ignore: cancel_subscriptions
    StreamSubscription<T>? dataSubscription;
    late Future<void> Function() disposeBinding;
    final cancellations = <Future<void>>[];
    Future<void>? cleanupFuture;
    var generation = 0;
    var disposed = false;

    void cancelData() {
      final previous = dataSubscription;
      dataSubscription = null;
      if (previous != null) cancellations.add(previous.cancel());
    }

    Future<void> cleanup() {
      return cleanupFuture ??= () async {
        disposed = true;
        generation++;
        cancelData();
        await ownerSubscription?.cancel();
        await Future.wait(cancellations);
        _bindingDisposers.remove(disposeBinding);
      }();
    }

    disposeBinding = () async {
      await cleanup();
      // onCancel only awaits cleanup, never its own controller.close().
      if (!controller.isClosed) await controller.close();
    };

    void switchTo(String? userId) {
      final currentGeneration = ++generation;
      cancelData();
      dataSubscription = source(userId).listen(
        (value) {
          if (!disposed && currentGeneration == generation) {
            controller.add(value);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!disposed && currentGeneration == generation) {
            controller.addError(error, stackTrace);
          }
        },
      );
    }

    controller = StreamController<T>(
      onListen: () {
        if (_closed) {
          unawaited(controller.close());
          return;
        }
        _bindingDisposers.add(disposeBinding);
        ownerSubscription = _changes.stream.listen(switchTo);
        switchTo(_userId);
      },
      onCancel: cleanup,
    );
    return controller.stream;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await Future.wait(_bindingDisposers.toList().map((dispose) => dispose()));
    await _changes.close();
  }
}
