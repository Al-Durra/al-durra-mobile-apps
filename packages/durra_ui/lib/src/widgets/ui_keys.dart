/// Translation keys the shared widgets use. Every app defines them in both
/// `assets/translations/*.json` (a test in each app checks).
abstract final class UiKeys {
  static const retry = 'ui.retry';
  static const close = 'ui.close';
  static const cancel = 'ui.cancel';
  static const confirm = 'ui.confirm';
  static const loading = 'ui.loading';
  static const loadFailedTitle = 'ui.loadFailed.title';
  static const offline = 'ui.offline';
  static const phoneCountry = 'ui.phone.country';
  static const phoneSearch = 'ui.phone.search';
  static const phoneEmpty = 'ui.phone.empty';
  static const phoneInvalid = 'ui.phone.invalid';
  static const updateTitle = 'ui.update.title';
  static const updateMessage = 'ui.update.message';
  static const updateAction = 'ui.update.action';
  static const updateNoStore = 'ui.update.noStore';
  static const showPassword = 'ui.showPassword';
  static const hidePassword = 'ui.hidePassword';
  static const genericError = 'errors.generic';

  static const all = [
    retry,
    close,
    cancel,
    confirm,
    loading,
    loadFailedTitle,
    offline,
    phoneCountry,
    phoneSearch,
    phoneEmpty,
    phoneInvalid,
    updateTitle,
    updateMessage,
    updateAction,
    updateNoStore,
    showPassword,
    hidePassword,
    genericError,
  ];
}
