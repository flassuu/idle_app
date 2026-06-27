import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ru'),
  ];

  String get appName => Intl.message(
        'IDLE',
        name: 'appName',
        locale: locale.languageCode,
      );

  String get tasks => Intl.message(
        'Tasks',
        name: 'tasks',
        locale: locale.languageCode,
      );

  String get habits => Intl.message(
        'Habits',
        name: 'habits',
        locale: locale.languageCode,
      );

  String get home => Intl.message(
        'Home',
        name: 'home',
        locale: locale.languageCode,
      );

  String get projects => Intl.message(
        'Projects',
        name: 'projects',
        locale: locale.languageCode,
      );

  String get stats => Intl.message(
        'Stats',
        name: 'stats',
        locale: locale.languageCode,
      );

  String get other => Intl.message(
        'Other',
        name: 'other',
        locale: locale.languageCode,
      );

  String get settings => Intl.message(
        'Settings',
        name: 'settings',
        locale: locale.languageCode,
      );

  String get addTask => Intl.message(
        'Add task',
        name: 'addTask',
        locale: locale.languageCode,
      );

  String get noTasks => Intl.message(
        'No tasks yet',
        name: 'noTasks',
        locale: locale.languageCode,
      );

  String get noTasksHint => Intl.message(
        'Tap + to create your first task',
        name: 'noTasksHint',
        locale: locale.languageCode,
      );

  String get taskTitle => Intl.message(
        'Task title',
        name: 'taskTitle',
        locale: locale.languageCode,
      );

  String get description => Intl.message(
        'Description',
        name: 'description',
        locale: locale.languageCode,
      );

  String get dueDate => Intl.message(
        'Due date',
        name: 'dueDate',
        locale: locale.languageCode,
      );

  String get priority => Intl.message(
        'Priority',
        name: 'priority',
        locale: locale.languageCode,
      );

  String get category => Intl.message(
        'Category',
        name: 'category',
        locale: locale.languageCode,
      );

  String get subtasks => Intl.message(
        'Subtasks',
        name: 'subtasks',
        locale: locale.languageCode,
      );

  String get delete => Intl.message(
        'Delete',
        name: 'delete',
        locale: locale.languageCode,
      );

  String get cancel => Intl.message(
        'Cancel',
        name: 'cancel',
        locale: locale.languageCode,
      );

  String get save => Intl.message(
        'Save',
        name: 'save',
        locale: locale.languageCode,
      );

  String get edit => Intl.message(
        'Edit',
        name: 'edit',
        locale: locale.languageCode,
      );

  String get completed => Intl.message(
        'Completed',
        name: 'completed',
        locale: locale.languageCode,
      );

  String get today => Intl.message(
        'Today',
        name: 'today',
        locale: locale.languageCode,
      );

  String get tomorrow => Intl.message(
        'Tomorrow',
        name: 'tomorrow',
        locale: locale.languageCode,
      );

  String get low => Intl.message('Low', name: 'low', locale: locale.languageCode);
  String get medium => Intl.message('Medium', name: 'medium', locale: locale.languageCode);
  String get high => Intl.message('High', name: 'high', locale: locale.languageCode);

  String get search => Intl.message('Search', name: 'search', locale: locale.languageCode);
  String get all => Intl.message('All', name: 'all', locale: locale.languageCode);
  String get upcoming => Intl.message('Upcoming', name: 'upcoming', locale: locale.languageCode);
  String get noDate => Intl.message('No date', name: 'noDate', locale: locale.languageCode);
  String get selectCategory => Intl.message('Select category', name: 'selectCategory', locale: locale.languageCode);
  String get selectDate => Intl.message('Select date', name: 'selectDate', locale: locale.languageCode);
  String get clear => Intl.message('Clear', name: 'clear', locale: locale.languageCode);
  String get taskDeleted => Intl.message('Task deleted', name: 'taskDeleted', locale: locale.languageCode);
  String get undo => Intl.message('Undo', name: 'undo', locale: locale.languageCode);
  String get createTask => Intl.message('Create task', name: 'createTask', locale: locale.languageCode);
  String get noTasksFiltered => Intl.message('No tasks match', name: 'noTasksFiltered', locale: locale.languageCode);

  String get greetingMorning => Intl.message(
        'Good morning',
        name: 'greetingMorning',
        locale: locale.languageCode,
      );

  String get greetingAfternoon => Intl.message(
        'Good afternoon',
        name: 'greetingAfternoon',
        locale: locale.languageCode,
      );

  String get greetingEvening => Intl.message(
        'Good evening',
        name: 'greetingEvening',
        locale: locale.languageCode,
      );

  // ── Russian overrides ──

  String get ruAppName => 'IDLE';
  String get ruTasks => 'Задачи';
  String get ruHabits => 'Привычки';
  String get ruHome => 'Главная';
  String get ruProjects => 'Проекты';
  String get ruStats => 'Статистика';
  String get ruOther => 'Ещё';
  String get ruSettings => 'Настройки';
  String get ruAddTask => 'Новая задача';
  String get ruNoTasks => 'Пока нет задач';
  String get ruNoTasksHint => 'Нажми + чтобы создать первую задачу';
  String get ruTaskTitle => 'Название задачи';
  String get ruDescription => 'Описание';
  String get ruDueDate => 'Срок';
  String get ruPriority => 'Приоритет';
  String get ruCategory => 'Категория';
  String get ruSubtasks => 'Подзадачи';
  String get ruDelete => 'Удалить';
  String get ruCancel => 'Отмена';
  String get ruSave => 'Сохранить';
  String get ruEdit => 'Редактировать';
  String get ruCompleted => 'Выполнено';
  String get ruToday => 'Сегодня';
  String get ruTomorrow => 'Завтра';
  String get ruLow => 'Низкий';
  String get ruMedium => 'Средний';
  String get ruHigh => 'Высокий';
  String get ruSearch => 'Поиск';
  String get ruAll => 'Все';
  String get ruUpcoming => 'Предстоящие';
  String get ruNoDate => 'Без даты';
  String get ruSelectCategory => 'Выберите категорию';
  String get ruSelectDate => 'Выберите дату';
  String get ruClear => 'Очистить';
  String get ruTaskDeleted => 'Задача удалена';
  String get ruUndo => 'Отменить';
  String get ruCreateTask => 'Создать задачу';
  String get ruNoTasksFiltered => 'Нет подходящих задач';
  String get ruGreetingMorning => 'Доброе утро';
  String get ruGreetingAfternoon => 'Добрый день';
  String get ruGreetingEvening => 'Добрый вечер';
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ru'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    Intl.defaultLocale = locale.languageCode;
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
