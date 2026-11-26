enum SyncStatus {
  pending('pending'),
  synced('synced'),
  conflict('conflict');

  const SyncStatus(this.value);
  final String value;

  static SyncStatus fromString(String value) {
    return SyncStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SyncStatus.pending,
    );
  }
}
