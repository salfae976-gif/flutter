import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/service/fcm_service.dart';
import 'package:ziesocial/view/login_view.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/comment_viewmodel.dart';
import 'package:ziesocial/viewmodel/create_post_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/shorts_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.sidebarBg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Inisialisasi Firebase
  try {
    await Firebase.initializeApp();
    if (Firebase.apps.isNotEmpty) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
  } catch (e) {
    debugPrint('Firebase init notice: $e');
  }

  final apiClient = ApiClient();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LoginViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => CreatePostViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => PostViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => CommentViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => ChatViewModel(apiClient),
        ),
        ChangeNotifierProvider(
          create: (_) => ShortsViewModel(),
        ),
        ChangeNotifierProvider(
          create: (_) => StoryViewModel(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ziesocial',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColors.bgDark,
        canvasColor: AppColors.sidebarBg,
        cardColor: AppColors.cardDark,
        dividerColor: AppColors.borderSubtle,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.purple,
          secondary: AppColors.purpleLight,
          surface: AppColors.cardDark,
          error: AppColors.heartRed,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: AppColors.offWhite,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.sidebarBg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.offWhite),
          titleTextStyle: TextStyle(
            color: AppColors.offWhite,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF18171F),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          titleTextStyle: const TextStyle(
            color: AppColors.offWhite,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: const TextStyle(
            color: AppColors.offWhite,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppColors.cardDark,
          surfaceTintColor: Colors.transparent,
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: const Color(0xFF1B1A23),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          textStyle: const TextStyle(color: AppColors.offWhite),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.cardDark,
          hintStyle: const TextStyle(color: AppColors.subtleText),
          labelStyle: const TextStyle(color: AppColors.mutedText),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderSubtle),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderPurple, width: 1.3),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF1B1A23),
          contentTextStyle: const TextStyle(
            color: AppColors.offWhite,
            fontWeight: FontWeight.w500,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
        ),
      ),
      home: const LoginView(),
    );
  }
}
