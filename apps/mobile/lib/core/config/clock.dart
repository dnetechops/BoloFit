import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Tests override it with a fixed moment.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
