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
}
