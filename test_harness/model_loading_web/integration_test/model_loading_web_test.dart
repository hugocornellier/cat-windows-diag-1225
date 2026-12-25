import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'ten_body.dart' as body;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (var i = 1; i <= 10; i++) {
    group('round $i:', body.main);
  }
}
