from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_tasbih_uses_current_accelerometer_stream_api():
    source = (ROOT / 'lib/features/tasbih/presentation/tasbih_screen.dart').read_text(encoding='utf-8')
    assert 'accelerometerEventStream()' in source
    assert 'accelerometerEvents' not in source


def test_shake_listener_is_scoped_to_active_resumed_enabled_screen():
    source = (ROOT / 'lib/features/tasbih/presentation/tasbih_screen.dart').read_text(encoding='utf-8')
    assert 'widget.isActive && _appResumed && _shakeEnabled' in source
    assert '_accelerometerSubscription?.cancel()' in source
