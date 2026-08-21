/// Generic Initial -> Loading -> Success -> Empty -> Error state used by
/// every list/detail controller in the app, per the state-management
/// requirement in the assignment brief.
sealed class ViewState<T> {
  const ViewState();
}

class ViewInitial<T> extends ViewState<T> {
  const ViewInitial();
}

class ViewLoading<T> extends ViewState<T> {
  const ViewLoading();
}

class ViewSuccess<T> extends ViewState<T> {
  final T data;
  final bool isStale;
  const ViewSuccess(this.data, {this.isStale = false});
}

class ViewEmpty<T> extends ViewState<T> {
  const ViewEmpty();
}

class ViewError<T> extends ViewState<T> {
  final String message;
  const ViewError(this.message);
}
