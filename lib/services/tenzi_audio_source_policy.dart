/// Source identity matters independently of media identity: downloading a
/// hymn does not change its media ID, but does change its preferred source.
class TenziAudioSourcePolicy {
  static bool canReuse({
    required bool sameHymn,
    required String? loadedLocalPath,
    required String? availableLocalPath,
    required bool sourceReady,
  }) {
    return sameHymn && sourceReady && loadedLocalPath == availableLocalPath;
  }

  static bool needsDownloadReload({
    required bool sameHymn,
    required bool downloaded,
    required bool usingLocalFile,
    required bool sourceReady,
  }) {
    return sameHymn && downloaded && (!usingLocalFile || !sourceReady);
  }
}
