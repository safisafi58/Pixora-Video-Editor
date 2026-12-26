import 'package:flutter_test/flutter_test.dart';
import 'package:pixora_video_editor/main.dart';

void main() {
  testWidgets('Pixora home screen opens', (tester) async {
    await tester.pumpWidget(const PixoraApp());
    expect(find.text('PIXORA'), findsOneWidget);
    expect(find.text('New video project'), findsOneWidget);
  });
}
