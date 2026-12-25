/// An immutable undo stack around any value, such as a game.
class History<T> {
  /// Starts a history at [present] that remembers up to [limit] earlier values.
  History(T present, {int limit = 100}) : this._(present, const [], limit);

  History._(this.present, this._past, this.limit) {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
  }

  /// The current value.
  final T present;

  /// Number of undo steps kept.
  final int limit;

  final List<T> _past;

  /// Whether [undo] would change anything.
  bool get canUndo => _past.isNotEmpty;

  /// Records [next] as the current value.
  History<T> push(T next) {
    final past = [..._past, present];
    if (past.length > limit) past.removeAt(0);
    return History._(next, past, limit);
  }

  /// Returns to the previous value, or stays if there is none.
  History<T> undo() => canUndo
      ? History._(_past.last, _past.sublist(0, _past.length - 1), limit)
      : this;
}
