import 'package:flutter_test/flutter_test.dart';
import 'package:kitunga/backend/kitunga_app_update.dart';

void main() {
  test('compare les versions, build ignoré', () {
    expect(kitungaVersionIsOlder('2.0.5+9', '2.1.0'), isTrue);
    expect(kitungaVersionIsOlder('2.0.5', '2.0.10'), isTrue);
    expect(kitungaVersionIsOlder('1.9.9', '2.0'), isTrue);
    expect(kitungaVersionIsOlder('2.1.0', '2.1.0+3'), isFalse);
    expect(kitungaVersionIsOlder('2.1.1', '2.1.0'), isFalse);
    expect(kitungaVersionIsOlder('3.0.0', '2.9.9'), isFalse);
  });

  test('version illisible ou absente : jamais « plus ancienne »', () {
    expect(kitungaVersionIsOlder('2.0.5', ''), isFalse);
    expect(kitungaVersionIsOlder('abc', '2.0.5'), isFalse);
    expect(kitungaVersionIsOlder('2.0.5', 'latest'), isFalse);
  });
}
