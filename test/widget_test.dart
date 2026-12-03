
import 'package:flutter_test/flutter_test.dart';
import 'package:vyapar_diary/main.dart';

void main() {
  testWidgets('Vyapar Diary home screen loads correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const VyaparDiaryApp());

    expect(find.text('Vyapar Diary'), findsOneWidget);
    expect(find.text('Namaste! 👋'), findsOneWidget);
    expect(find.text('Aaj ka hisaab'), findsOneWidget);

    expect(find.text('Net Cash Flow'), findsOneWidget);
    expect(find.text('Paisa Aaya'), findsNWidgets(2));
    expect(find.text('Paisa Diya'), findsNWidgets(2));

    expect(find.text('Lena Baaki'), findsOneWidget);
    expect(find.text('Dena Baaki'), findsOneWidget);

    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
