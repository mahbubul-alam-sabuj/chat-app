import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moo_talk/src/app.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {

    await tester.pumpWidget(const ProviderScope(child: MooTalkApp()));

    
    expect(find.byType(MooTalkApp), findsOneWidget);
  });
}
