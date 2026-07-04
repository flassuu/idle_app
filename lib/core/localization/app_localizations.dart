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

  // ── General ──
  String get appName => _isRu ? 'IDLE' : 'IDLE';
  String get ok => _isRu ? 'ОК' : 'OK';
  String get cancel => _isRu ? 'Отмена' : 'Cancel';
  String get save => _isRu ? 'Сохранить' : 'Save';
  String get edit => _isRu ? 'Редактировать' : 'Edit';
  String get delete => _isRu ? 'Удалить' : 'Delete';
  String get undo => _isRu ? 'Отменить' : 'Undo';
  String get clear => _isRu ? 'Очистить' : 'Clear';
  String get create => _isRu ? 'Создать' : 'Create';
  String get add => _isRu ? 'Добавить' : 'Add';
  String get done => _isRu ? 'Готово' : 'Done';
  String get mark => _isRu ? 'Отметить' : 'Mark';
  String get none => _isRu ? 'Нет' : 'None';
  String get search => _isRu ? 'Поиск' : 'Search';
  String get all => _isRu ? 'Все' : 'All';
  String get warning => _isRu ? 'Предупреждение' : 'Warning';
  String get items => _isRu ? 'элементов' : 'items';

  // ── App bar / Navigation ──
  String get tasks => _isRu ? 'Задачи' : 'Tasks';
  String get habits => _isRu ? 'Привычки' : 'Habits';
  String get home => _isRu ? 'Главная' : 'Home';
  String get projects => _isRu ? 'Проекты' : 'Projects';
  String get pomodoro => _isRu ? 'Помидор' : 'Pomodoro';
  String get addictions => _isRu ? 'Зависимости' : 'Addictions';
  String get badHabits => _isRu ? 'Вредные привычки' : 'Bad Habits';
  String get stats => _isRu ? 'Статистика' : 'Stats';
  String get statistics => _isRu ? 'Статистика' : 'Statistics';
  String get other => _isRu ? 'Ещё' : 'Other';
  String get settings => _isRu ? 'Настройки' : 'Settings';

  // ── Dashboard / Home ──
  String get greetingMorning => _isRu ? 'Доброе утро' : 'Good morning';
  String get greetingAfternoon => _isRu ? 'Добрый день' : 'Good afternoon';
  String get greetingEvening => _isRu ? 'Добрый вечер' : 'Good evening';
  String get noTiles => _isRu ? 'Нет плиток' : 'No tiles';
  String get addTile => _isRu ? 'Добавить плитку' : 'Add tile';
  String get allTilesAdded => _isRu ? 'Все плитки уже добавлены' : 'All tiles are already added';
  String get tileRemoved => _isRu ? 'удалена' : 'removed';
  String get colorTint => _isRu ? 'Оттенок цвета' : 'Color tint';
  String get tileHeight => _isRu ? 'Высота плитки' : 'Tile height';
  String get auto => _isRu ? 'Авто' : 'Auto';
  String get todayTasks => _isRu ? 'Сегодняшние задачи' : "Today's tasks";
  String get dailyTracking => _isRu ? 'Ежедневное отслеживание' : 'Daily tracking';
  String get comingSoon => _isRu ? 'Скоро' : 'Coming soon';
  String get underDevelopment => _isRu ? 'В разработке' : 'Under development';
  String get noTasksForToday => _isRu ? 'Нет задач на сегодня' : 'No tasks for today';
  String get completed => _isRu ? 'Выполнено' : 'Completed';
  String get completedFormat => _isRu ? 'выполнено' : 'completed';
  String get noHabitsYet => _isRu ? 'Нет привычек' : 'No habits yet';
  String get createFirstHabitHint => _isRu ? 'Нажми + чтобы создать первую привычку' : 'Tap + to create your first habit';

  // ── Date / Time ──
  String get today => _isRu ? 'Сегодня' : 'Today';
  String get tomorrow => _isRu ? 'Завтра' : 'Tomorrow';
  String get daysAgo => _isRu ? 'дн. назад' : 'd ago';
  String get created => _isRu ? 'Создано' : 'Created';
  String get thisMonth => _isRu ? 'этот месяц' : 'this month';
  String get thisWeek => _isRu ? 'эта неделя' : 'this week';
  String get completion => _isRu ? 'завершение' : 'completion';
  String get dayStreak => _isRu ? 'дней подряд' : 'day streak';

  // ── Day names ──
  String get monday => _isRu ? 'Понедельник' : 'Monday';
  String get tuesday => _isRu ? 'Вторник' : 'Tuesday';
  String get wednesday => _isRu ? 'Среда' : 'Wednesday';
  String get thursday => _isRu ? 'Четверг' : 'Thursday';
  String get friday => _isRu ? 'Пятница' : 'Friday';
  String get saturday => _isRu ? 'Суббота' : 'Saturday';
  String get sunday => _isRu ? 'Воскресенье' : 'Sunday';

  List<String> get dayNames => [
    monday, tuesday, wednesday, thursday, friday, saturday, sunday,
  ];

  // ── Month names ──
  String get january => _isRu ? 'Января' : 'January';
  String get february => _isRu ? 'Февраля' : 'February';
  String get march => _isRu ? 'Марта' : 'March';
  String get april => _isRu ? 'Апреля' : 'April';
  String get may => _isRu ? 'Мая' : 'May';
  String get june => _isRu ? 'Июня' : 'June';
  String get july => _isRu ? 'Июля' : 'July';
  String get august => _isRu ? 'Августа' : 'August';
  String get september => _isRu ? 'Сентября' : 'September';
  String get october => _isRu ? 'Октября' : 'October';
  String get november => _isRu ? 'Ноября' : 'November';
  String get december => _isRu ? 'Декабря' : 'December';

  List<String> get monthNames => [
    january, february, march, april, may, june,
    july, august, september, october, november, december,
  ];

  // ── Week start ──
  String get startOfWeek => _isRu ? 'Начало недели' : 'Start of week';

  // ── Tasks / Todo ──
  String get addTask => _isRu ? 'Новая задача' : 'Add task';
  String get noTasks => _isRu ? 'Пока нет задач' : 'No tasks yet';
  String get noTasksHint => _isRu ? 'Нажми + чтобы создать первую задачу' : 'Tap + to create your first task';
  String get noTasksFiltered => _isRu ? 'Нет подходящих задач' : 'No tasks match';
  String get taskTitle => _isRu ? 'Название задачи' : 'Task title';
  String get description => _isRu ? 'Описание' : 'Description';
  String get addDescription => _isRu ? 'Добавить описание...' : 'Add description...';
  String get dueDate => _isRu ? 'Срок' : 'Due date';
  String get priority => _isRu ? 'Приоритет' : 'Priority';
  String get category => _isRu ? 'Категория' : 'Category';
  String get subtasks => _isRu ? 'Подзадачи' : 'Subtasks';
  String get addSubtask => _isRu ? 'Добавить подзадачу...' : 'Add subtask...';
  String get taskDeleted => _isRu ? 'Задача удалена' : 'Task deleted';
  String get createTask => _isRu ? 'Создать задачу' : 'Create task';
  String get selectCategory => _isRu ? 'Выберите категорию' : 'Select category';
  String get selectDate => _isRu ? 'Выберите дату' : 'Select date';
  String get noDate => _isRu ? 'Без даты' : 'No date';
  String get upcoming => _isRu ? 'Предстоящие' : 'Upcoming';
  String get low => _isRu ? 'Низкий' : 'Low';
  String get medium => _isRu ? 'Средний' : 'Medium';
  String get high => _isRu ? 'Высокий' : 'High';

  // ── Categories ──
  String get categories => _isRu ? 'Категории' : 'Categories';
  String get noCategoriesYet => _isRu ? 'Нет категорий' : 'No categories yet';
  String get newCategory => _isRu ? 'Новая категория' : 'New category';
  String get categoryName => _isRu ? 'Название категории' : 'Category name';

  // ── Habits ──
  String get newHabit => _isRu ? 'Новая привычка' : 'New habit';
  String get habitName => _isRu ? 'Название привычки' : 'Habit name';
  String get createHabit => _isRu ? 'Создать привычку' : 'Create habit';
  String get color => _isRu ? 'Цвет' : 'Color';
  String get icon => _isRu ? 'Иконка' : 'Icon';
  String get notes => _isRu ? 'Заметки' : 'Notes';
  String get addNotes => _isRu ? 'Добавить заметки...' : 'Add notes...';
  String get history => _isRu ? 'История' : 'History';
  String get archiveHabit => _isRu ? 'Архивировать привычку' : 'Archive habit';
  String get activateHabit => _isRu ? 'Активировать привычку' : 'Activate habit';
  String get hideFromMainList => _isRu ? 'Скрыть из основного списка' : 'Hide from main list';
  String get showInMainList => _isRu ? 'Показать в основном списке' : 'Show in main list';
  String get daily => _isRu ? 'Ежедневно' : 'Daily';
  String get weekly => _isRu ? 'Еженедельно' : 'Weekly';
  String get custom => _isRu ? 'Произвольно' : 'Custom';
  String get editHabit => _isRu ? 'Редактировать привычку' : 'Edit Habit';

  // ── Settings ──
  String get navigation => _isRu ? 'НАВИГАЦИЯ' : 'NAVIGATION';
  String get general => _isRu ? 'Общие' : 'General';
  String get appearance => _isRu ? 'Оформление' : 'Appearance';
  String get navigationBar => _isRu ? 'Панель навигации' : 'Navigation bar';
  String get data => _isRu ? 'ДАННЫЕ' : 'DATA';
  String get backupRestore => _isRu ? 'Резервное копирование' : 'Backup and restore';
  String get about => _isRu ? 'О приложении' : 'About';
  String get version => _isRu ? 'Версия' : 'Version';
  String get preferences => _isRu ? 'ПРЕДПОЧТЕНИЯ' : 'PREFERENCES';
  String get language => _isRu ? 'Язык' : 'Language';
  String get english => _isRu ? 'Английский' : 'English';
  String get russian => _isRu ? 'Русский' : 'Russian';
  String get theme => _isRu ? 'Тема' : 'Theme';
  String get system => _isRu ? 'Системная' : 'System';
  String get light => _isRu ? 'Светлая' : 'Light';
  String get dark => _isRu ? 'Тёмная' : 'Dark';
  String get colors => _isRu ? 'Цвета' : 'Colors';
  String get amoledMode => _isRu ? 'Amoled-режим' : 'Amoled mode';
  String get pureBlack => _isRu ? 'Чистый чёрный в тёмной теме' : 'Pure black in dark mode';
  String get systemColor => _isRu ? 'Системный цвет' : 'System color';
  String get usesWallpaperColor => _isRu ? 'Используется цвет из обоев' : 'Uses wallpaper-based color';
  String get fonts => _isRu ? 'ШРИФТЫ' : 'FONTS';
  String get heading1 => _isRu ? 'Заголовок 1' : 'Heading 1';
  String get heading2 => _isRu ? 'Заголовок 2' : 'Heading 2';
  String get body => _isRu ? 'Основной' : 'Body';
  String get serif => _isRu ? 'С засечками' : 'Serif';
  String get monospace => _isRu ? 'Моноширинный' : 'Monospace';
  String get condensed => _isRu ? 'Узкий' : 'Condensed';

  // ── Backup ──
  String get exportBackup => _isRu ? 'Экспорт резервной копии' : 'Export backup';
  String get saveAllData => _isRu ? 'Сохранить все данные в файл' : 'Save all data to a file';
  String get backupSaved => _isRu ? 'Резервная копия сохранена' : 'Backup saved';
  String get restoreFromBackup => _isRu ? 'Восстановить из копии' : 'Restore from backup';
  String get loadDataFromBackup => _isRu ? 'Загрузить данные из файла' : 'Load data from a backup file';
  String get restore => _isRu ? 'Восстановить' : 'Restore';
  String get selectBackupFile => _isRu ? 'Выберите файл резервной копии' : 'Select backup file';
  String get backupInfo => _isRu ? 'Информация о копии' : 'Backup info';
  String get appVersionLabel => _isRu ? 'Версия приложения' : 'App version';
  String get exportedAtLabel => _isRu ? 'Дата экспорта' : 'Exported at';
  String get selectSections => _isRu ? 'Выберите данные для восстановления' : 'Select data to restore';
  String get restoreWarning => _isRu ? 'Все выбранные данные будут заменены' : 'All selected data will be replaced';
  String get restoring => _isRu ? 'Восстановление…' : 'Restoring…';
  String get restoreSuccess => _isRu ? 'Данные восстановлены' : 'Data restored successfully';
  String get restoreError => _isRu ? 'Ошибка восстановления' : 'Restore error';
  String get backupTooNew => _isRu ? 'Бэкап от более новой версии приложения. Обновите приложение.' : 'Backup is from a newer version. Please update the app.';
  String get backupCorrupted => _isRu ? 'Файл повреждён или не является резервной копией' : 'File is corrupted or not a valid backup';
  String get invalidFile => _isRu ? 'Неверный файл' : 'Invalid file';
  String get backupDescription => _isRu ? 'Полное резервное копирование: задачи, привычки, проекты, аддикшены. Настройки приложения не сохраняются.' : 'Full backup: tasks, habits, projects, addictions. App settings are not included.';
  String get deleteAllData => _isRu ? 'Удалить все данные' : 'Delete all data';
  String get deleteAllDataHint => _isRu ? 'Очистить все задачи, привычки, проекты' : 'Clear all tasks, habits, projects';
  String get deleteAllDataTitle => _isRu ? 'Удалить все данные?' : 'Delete all data?';
  String get deleteAllDataWarning => _isRu ? 'Это действие необратимо. Все ваши данные будут удалены.' : 'This action is irreversible. All data will be lost.';
  String get deleteAllDataSuccess => _isRu ? 'Все данные удалены' : 'All data deleted';
  String get deleteButton => _isRu ? 'УДАЛИТЬ' : 'DELETE';

  // ── Nav bar settings ──
  String get toolbar => _isRu ? 'Панель' : 'Toolbar';
  String get fab => _isRu ? 'Кнопки' : 'FABs';
  String get moveUp => _isRu ? 'Вверх' : 'Move up';
  String get moveDown => _isRu ? 'Вниз' : 'Move down';

  // ── Placeholder / In development ──
  String get statsComingSoon => _isRu ? 'Статистика — скоро' : 'Stats — coming soon';
  String get featureInDevelopment => _isRu ? 'Функция в разработке' : 'Feature in development';
  String get swipeAgainToExit => _isRu ? 'Свайпните ещё раз, чтобы выйти' : 'Swipe again to exit';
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
  bool shouldReload(_AppLocalizationsDelegate old) => true;
}
