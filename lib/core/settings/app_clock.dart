import 'package:flutter_riverpod/flutter_riverpod.dart';

final customDateProvider = StateProvider<DateTime?>((ref) => null);

final appClockNowProvider = Provider<DateTime>((ref) {
  final custom = ref.watch(customDateProvider);
  return custom ?? DateTime.now();
});
