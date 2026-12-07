import 'package:flutter_test/flutter_test.dart';
import 'package:youpeak/features/splash/splash_session_policy.dart';

void main() {
  group('isUpdateRequired', () {
    test('forces an update only when the installed version is older', () {
      expect(isUpdateRequired('1.1.3', '1.1.4'), isTrue);
      expect(isUpdateRequired('1.1.3', '2.0.0'), isTrue);
      expect(isUpdateRequired('1.1.3', '1.1.3'), isFalse);
      expect(isUpdateRequired('1.2.0', '1.1.9'), isFalse);
      expect(isUpdateRequired('1.10.0', '1.9.0'), isFalse);
    });

    test('treats a missing part as zero', () {
      expect(isUpdateRequired('1.1', '1.1.1'), isTrue);
      expect(isUpdateRequired('1.1.3', '1.1.3.0'), isFalse);
      expect(isUpdateRequired('1.1.3', '1.1'), isFalse);
      expect(isUpdateRequired('1.1.3', '2'), isTrue);
    });

    test('accepts the ways an admin may type a version', () {
      expect(isUpdateRequired('1.1.3', ' v1.2.0 '), isTrue);
      expect(isUpdateRequired('1.1.3', '1.1.3+9'), isFalse);
      expect(isUpdateRequired('1.1.3', '1.2.0 (beta)'), isTrue);
    });

    test('never blocks the app on a value that is not a version', () {
      for (final bad in ['', '  ', 'latest', '-', '.1']) {
        expect(isUpdateRequired('1.1.3', bad), isFalse, reason: '"$bad"');
        expect(isUpdateRequired(bad, '1.1.3'), isFalse, reason: '"$bad"');
      }
    });
  });
}
