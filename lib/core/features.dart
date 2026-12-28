/// Parts of the app that are built but not offered yet. Turn one on here
/// when it ships; tests can turn them on to keep them covered meanwhile.
class Features {
  const Features({this.reminders = false});

  /// Asking how often to take the next photo, and showing when it is due.
  /// Off until a notification actually does the reminding.
  final bool reminders;
}
