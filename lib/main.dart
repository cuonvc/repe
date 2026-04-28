import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:io' show Platform;

import 'blocs/collection/collection_bloc.dart';
import 'blocs/vocab_list/vocab_list_bloc.dart';
import 'blocs/vocab_item/vocab_item_bloc.dart';
import 'blocs/practice/practice_bloc.dart';
import 'screens/collection_list_screen.dart';
import 'theme/app_theme.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<CollectionBloc>(
          create: (context) => CollectionBloc(),
        ),
        BlocProvider<VocabListBloc>(
          create: (context) => VocabListBloc(),
        ),
        BlocProvider<VocabItemBloc>(
          create: (context) => VocabItemBloc(),
        ),
        BlocProvider<PracticeBloc>(
          create: (context) => PracticeBloc(),
        ),
      ],
      child: MaterialApp(
        title: 'Vocabulary Study',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const CollectionListScreen(),
      ),
    );
  }
}
