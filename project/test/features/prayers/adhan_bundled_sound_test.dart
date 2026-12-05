import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thakkirni/features/prayers/data/adhan_audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('selecting a bundled sound stores an asset source', () async {
    final service = AdhanAudioService();
    await service.selectBundledAdhan('azan_andrewler');
    expect(await service.getSelectedAdhanSource(),
        'asset:assets/audio/adhan_azan_andrewler.ogg');
    await service.dispose();
  });

  test('unknown bundled sound id is rejected', () async {
    final service = AdhanAudioService();
    expect(() => service.selectBundledAdhan('nope'), throwsArgumentError);
    await service.dispose();
  });

  test('missing imported file reads as no selection', () async {
    SharedPreferences.setMockInitialValues(
        {'adhan_audio_path': '/no/such/file.mp3'});
    final service = AdhanAudioService();
    expect(await service.getSelectedAdhanSource(), isNull);
    await service.dispose();
  });

  test('bundled list only references declared assets', () {
    for (final sound in AdhanAudioService.bundledSounds) {
      expect(sound.assetPath, startsWith('assets/audio/'));
      expect(sound.titleAr, isNotEmpty);
      expect(['CC BY-SA 4.0', 'CC0', 'CC BY 3.0', 'Public domain (as stated on Commons)'], contains(sound.license));
      expect(sound.rawResource, matches(RegExp(r'^[a-z0-9_]+$')));
    }
  });
}
