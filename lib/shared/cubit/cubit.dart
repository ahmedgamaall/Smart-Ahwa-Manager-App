import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite/sqflite.dart';
import 'package:smart_ahwa_manager_app/modules/completed.dart';
import 'package:smart_ahwa_manager_app/modules/padding.dart';
import 'package:smart_ahwa_manager_app/shared/cubit/states.dart';

class AppCubit extends Cubit<AppStates> {
  AppCubit() : super(AppInitialState());

  static AppCubit get(context) => BlocProvider.of(context);

  int currentIndex = 0;
  List<String> titles = ['Padding Orders', 'Completed Orders'];
  List<Widget> screens = [const PaddingOrders(), const CompletedOrders()];
  void changeIndex(int index) {
    currentIndex = index;
    emit(AppChangeBottomNavBarState());
  }

  Database? database;
  List<Map> newTasks = [];
  List<Map> doneTasks = [];

  void createDatabase() async {
    openDatabase(
      'coffee.db',
      version: 1,
      onCreate: (database, version) {
        database
            .execute(
              'CREATE TABLE tasks (id INTEGER PRIMARY KEY, title TEXT, coffeeType TEXT, date TEXT, time TEXT, status TEXT)',
            )
            .then((value) {})
            .catchError((e) {
              print('error on Table create $e');
            });
        print('Database created');
      },
      onOpen: (database) {
        getDataFromDatabase(database);
        print('Database opened');
      },
    ).then((value) {
      database = value;
      emit(AppCreateDatabaseState());
    });
  }

  insertToDatabase({
    required String title,
    required String time,
    required String coffeeType,
    required String date,
  }) async {
    await database!.transaction((txn) async {
      await txn
          .rawInsert(
            'INSERT INTO tasks(title, coffeeType, date, time, status) VALUES("$title", "$coffeeType", "$date", "$time", "new")',
          )
          .then((value) {
            print('row insert successful $value');
            emit(AppInsertDatabaseState());
            getDataFromDatabase(database);
          })
          .catchError((e) {
            print('error in Insert $e');
          });
      return null;
    });
  }

  void getDataFromDatabase(database) async {
    newTasks = [];
    doneTasks = [];
    emit(AppGetDatabaseLoadingState());

    database.rawQuery('SELECT * FROM tasks').then((value) {
      value.forEach((element) {
        if (element['status'] == 'padding') {
          newTasks.add(element);
        } else if (element['status'] == 'completed') {
          doneTasks.add(element);
        }
      });
      emit(AppGetDatabaseState());
    });
  }

  void updateStatus({required String status, required int id}) async {
    database!
        .rawUpdate('UPDATE tasks SET status = ? WHERE id = ?', [status, id])
        .then((value) {
          emit(AppUpdateDatabaseState());
          getDataFromDatabase(database);
        });
  }

  void deleteOrder({required int id}) async {
    database!.rawDelete('DELETE FROM tasks WHERE id = ?', [id]).then((value) {
      emit(AppDeleteDatabaseState());
      getDataFromDatabase(database);
    });
  }

  bool isBottomSheetShown = false;
  IconData fabIcon = Icons.edit;

  void changeBottomSheetState({required bool isShow, required IconData icon}) {
    isBottomSheetShown = isShow;
    fabIcon = icon;
    emit(AppChangeBottomSheetState());
  }
}
