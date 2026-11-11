/// Common async status for screen states.
enum ViewStatus { initial, loading, ready, submitting, success, failure }

extension ViewStatusX on ViewStatus {
  bool get isLoading => this == ViewStatus.loading || this == ViewStatus.initial;
  bool get isSubmitting => this == ViewStatus.submitting;
}
