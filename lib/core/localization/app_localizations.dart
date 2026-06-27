import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  bool get _isRu => locale.languageCode == 'ru';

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

  String get appName => _isRu ? 'IDLE' : 'IDLE';
  String get tasks => _isRu ? 'Задачи' : 'Tasks';
  String get habits => _isRu ? 'Привычки' : 'Habits';
  String get home => _isRu ? 'Главная' : 'Home';
  String get projects => _isRu ? 'Проекты' : 'Projects';
  String get stats => _isRu ? 'Статистика' : 'Stats';
  String get other => _isRu ? 'Ещё' : 'Other';
  String get settings => _isRu ? 'Настройки' : 'Settings';
  String get addTask => _isRu ? 'Новая задача' : 'Add task';
  String get noTasks => _isRu ? 'Пока нет задач' : 'No tasks yet';
  String get noTasksHint => _isRu ? 'Нажми + чтобы создать первую задачу' : 'Tap + to create your first task';
  String get taskTitle => _isRu ? 'Название задачи' : 'Task title';
  String get description => _isRu ? 'Описание' : 'Description';
  String get dueDate => _isRu ? 'Срок' : 'Due date';
  String get priority => _isRu ? 'Приоритет' : 'Priority';
  String get category => _isRu ? 'Категория' : 'Category';
  String get subtasks => _isRu ? 'Подзадачи' : 'Subtasks';
  String get delete => _isRu ? 'Удалить' : 'Delete';
  String get cancel => _isRu ? 'Отмена' : 'Cancel';
  String get save => _isRu ? 'Сохранить' : 'Save';
  String get edit => _isRu ? 'Редактировать' : 'Edit';
  String get completed => _isRu ? 'Выполнено' : 'Completed';
  String get today => _isRu ? 'Сегодня' : 'Today';
  String get tomorrow => _isRu ? 'Завтра' : 'Tomorrow';
  String get low => _isRu ? 'Низкий' : 'Low';
  String get medium => _isRu ? 'Средний' : 'Medium';
  String get high => _isRu ? 'Высокий' : 'High';
  String get search => _isRu ? 'Поиск' : 'Search';
  String get all => _isRu ? 'Все' : 'All';
  String get upcoming => _isRu ? 'Предстоящие' : 'Upcoming';
  String get noDate => _isRu ? 'Без даты' : 'No date';
  String get selectCategory => _isRu ? 'Выберите категорию' : 'Select category';
  String get selectDate => _isRu ? 'Выберите дату' : 'Select date';
  String get clear => _isRu ? 'Очистить' : 'Clear';
  String get taskDeleted => _isRu ? 'Задача удалена' : 'Task deleted';
  String get undo => _isRu ? 'Отменить' : 'Undo';
  String get createTask => _isRu ? 'Создать задачу' : 'Create task';
  String get noTasksFiltered => _isRu ? 'Нет подходящих задач' : 'No tasks match';
  String get greetingMorning => _isRu ? 'Доброе утро' : 'Good morning';
  String get greetingAfternoon => _isRu ? 'Добрый день' : 'Good afternoon';
  String get greetingEvening => _isRu ? 'Добрый вечер' : 'Good evening';
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ru'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
