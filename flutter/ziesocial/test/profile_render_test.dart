import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';

class _FakeApiClient extends ApiClient {
  @override
  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? headers,
  }) async {
    return {
      'user': {
        'id': '609',
        'username': 'xityzeerky',
        'name': 'Zaki M. Hafizh',
        'email': 'xityzeerky581@gmail.com',
        'avatar': '',
        'bio': 'Bio singkat',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> get(String url,
      {Map<String, String>? headers}) async {
    return {
      'user': {
        'id': '609',
        'username': 'xityzeerky',
        'name': 'Zaki M. Hafizh',
        'email': 'xityzeerky581@gmail.com',
        'avatar': null,
        'bio': 'Penggemar kamera analog',
        'post_count': 0,
        'followers_count': 2,
        'following_count': 1,
        'is_following': false,
        'is_followed_by': false,
        'is_mutual': false,
        'is_online': true,
      },
      'posts': [],
    };
  }
}

void main() {
  testWidgets('Own ProfileView renders and switches tabs cleanly',
      (tester) async {
    final api = _FakeApiClient();
    final loginVM = LoginViewModel(api);
    await loginVM.login(email: 'xityzeerky581@gmail.com', password: 'secret');

    final profileVM = ProfileViewModel(api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: loginVM),
          ChangeNotifierProvider.value(value: profileVM),
          ChangeNotifierProvider(create: (_) => PostViewModel(api)),
          ChangeNotifierProvider(create: (_) => ChatViewModel(api)),
        ],
        child: const MaterialApp(
          home: ProfileView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zaki M. Hafizh'), findsOneWidget);
    expect(find.text('@xityzeerky'), findsOneWidget);
    expect(find.text('Edit Profil'), findsOneWidget);

    await tester.tap(find.text('Shorts'));
    await tester.pumpAndSettle();
    expect(find.text('Kamera Analog 35mm'), findsOneWidget);

    await tester.tap(find.text('Disimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Koleksi Tersimpan'), findsOneWidget);
  });

  testWidgets('Other user ProfileView renders without exceptions',
      (tester) async {
    final api = _FakeApiClient();
    final loginVM = LoginViewModel(api);
    await loginVM.login(email: 'xityzeerky581@gmail.com', password: 'secret');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: loginVM),
          ChangeNotifierProvider(create: (_) => ProfileViewModel(api)),
          ChangeNotifierProvider(create: (_) => PostViewModel(api)),
          ChangeNotifierProvider(create: (_) => ChatViewModel(api)),
        ],
        child: const MaterialApp(
          home: ProfileView(userId: '601'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Zaki M. Hafizh'), findsOneWidget);
  });
}
