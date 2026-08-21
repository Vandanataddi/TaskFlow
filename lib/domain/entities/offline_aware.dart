/// Wraps data that may have been served from the local cache while the app
/// is offline, so the UI can show a "data may be stale" indicator.
class OfflineAware<T> {
  final T data;
  final bool isStale;

  const OfflineAware(this.data, {this.isStale = false});
}
