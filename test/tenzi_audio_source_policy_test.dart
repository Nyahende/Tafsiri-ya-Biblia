import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/tenzi_audio_source_policy.dart';

void main() {
  test('same hymn must switch from streaming to verified download', () {
    expect(
      TenziAudioSourcePolicy.canReuse(
        sameHymn: true,
        loadedLocalPath: null,
        availableLocalPath: '/local/001.mp3',
        sourceReady: true,
      ),
      isFalse,
    );
    expect(
      TenziAudioSourcePolicy.needsDownloadReload(
        sameHymn: true,
        downloaded: true,
        usingLocalFile: false,
        sourceReady: true,
      ),
      isTrue,
    );
  });

  test('same healthy downloaded source is reused', () {
    expect(
      TenziAudioSourcePolicy.canReuse(
        sameHymn: true,
        loadedLocalPath: '/local/001.mp3',
        availableLocalPath: '/local/001.mp3',
        sourceReady: true,
      ),
      isTrue,
    );
  });

  test('failed downloaded source can be retried', () {
    expect(
      TenziAudioSourcePolicy.needsDownloadReload(
        sameHymn: true,
        downloaded: true,
        usingLocalFile: true,
        sourceReady: false,
      ),
      isTrue,
    );
  });

  test('different hymns and missing files are not reused', () {
    expect(
      TenziAudioSourcePolicy.canReuse(
        sameHymn: false,
        loadedLocalPath: '/local/001.mp3',
        availableLocalPath: '/local/001.mp3',
        sourceReady: true,
      ),
      isFalse,
    );
    expect(
      TenziAudioSourcePolicy.canReuse(
        sameHymn: true,
        loadedLocalPath: '/local/001.mp3',
        availableLocalPath: null,
        sourceReady: true,
      ),
      isFalse,
    );
  });
}
