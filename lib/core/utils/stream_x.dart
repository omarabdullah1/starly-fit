import 'dart:async';

/// Minimal stream combinators (avoids pulling in rxdart).
abstract final class StreamX {
  /// Emits [combiner] of the latest values once both streams emitted.
  static Stream<R> combine2<A, B, R>(Stream<A> a, Stream<B> b, R Function(A a, B b) combiner) {
    late StreamController<R> controller;
    StreamSubscription<A>? subA;
    StreamSubscription<B>? subB;
    A? lastA;
    B? lastB;
    var hasA = false;
    var hasB = false;

    void emit() {
      if (hasA && hasB) controller.add(combiner(lastA as A, lastB as B));
    }

    controller = StreamController<R>(
      onListen: () {
        subA = a.listen((v) {
          lastA = v;
          hasA = true;
          emit();
        }, onError: controller.addError);
        subB = b.listen((v) {
          lastB = v;
          hasB = true;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await subA?.cancel();
        await subB?.cancel();
      },
    );
    return controller.stream;
  }

  /// Emits the latest list of every source once all have emitted. A source
  /// that errors (e.g. a query the security rules reject) counts as empty
  /// instead of breaking the whole combined view; if every source fails the
  /// first error is forwarded.
  static Stream<List<List<T>>> combineAll<T>(List<Stream<List<T>>> sources) {
    late StreamController<List<List<T>>> controller;
    final subs = <StreamSubscription<List<T>>>[];
    final latest = List<List<T>?>.filled(sources.length, null);
    final failed = List<bool>.filled(sources.length, false);
    Object? firstError;

    void emit() {
      if (latest.any((v) => v == null)) return;
      if (failed.every((f) => f) && firstError != null) {
        controller.addError(firstError!);
        return;
      }
      controller.add([for (final v in latest) v!]);
    }

    controller = StreamController<List<List<T>>>(
      onListen: () {
        for (var i = 0; i < sources.length; i++) {
          subs.add(
            sources[i].listen(
              (v) {
                latest[i] = v;
                failed[i] = false;
                emit();
              },
              onError: (Object e) {
                firstError ??= e;
                failed[i] = true;
                latest[i] = <T>[];
                emit();
              },
            ),
          );
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }
}
