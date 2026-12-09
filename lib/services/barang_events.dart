import 'package:flutter/foundation.dart';

class BarangEvents {
  static final ValueNotifier<int> perubahan = ValueNotifier<int>(0);

  static void beritahu() => perubahan.value++;
}