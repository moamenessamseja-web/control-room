import 'package:flutter/material.dart';

import 'strings.dart';

/// The seven places of the operations room. The order here is the order in the drawer.
enum AppDestination { inbox, tasks, seats, repositories, ci, activity, settings }

extension AppDestinationText on AppDestination {
  String get label {
    switch (this) {
      case AppDestination.inbox:
        return S.inbox;
      case AppDestination.tasks:
        return S.tasks;
      case AppDestination.seats:
        return S.seats;
      case AppDestination.repositories:
        return S.repositories;
      case AppDestination.ci:
        return S.ci;
      case AppDestination.activity:
        return S.activity;
      case AppDestination.settings:
        return S.settings;
    }
  }

  IconData get icon {
    switch (this) {
      case AppDestination.inbox:
        return Icons.inbox_outlined;
      case AppDestination.tasks:
        return Icons.checklist_outlined;
      case AppDestination.seats:
        return Icons.event_seat_outlined;
      case AppDestination.repositories:
        return Icons.folder_outlined;
      case AppDestination.ci:
        return Icons.rocket_launch_outlined;
      case AppDestination.activity:
        return Icons.timeline_outlined;
      case AppDestination.settings:
        return Icons.settings_outlined;
    }
  }

  IconData get selectedIcon {
    switch (this) {
      case AppDestination.inbox:
        return Icons.inbox;
      case AppDestination.tasks:
        return Icons.checklist;
      case AppDestination.seats:
        return Icons.event_seat;
      case AppDestination.repositories:
        return Icons.folder;
      case AppDestination.ci:
        return Icons.rocket_launch;
      case AppDestination.activity:
        return Icons.timeline;
      case AppDestination.settings:
        return Icons.settings;
    }
  }

  /// What this page will show, so an empty screen is honest instead of blank.
  String get hint {
    switch (this) {
      case AppDestination.inbox:
        return S.hintInbox;
      case AppDestination.tasks:
        return S.hintTasks;
      case AppDestination.seats:
        return S.hintSeats;
      case AppDestination.repositories:
        return S.hintRepositories;
      case AppDestination.ci:
        return S.hintCi;
      case AppDestination.activity:
        return S.hintActivity;
      case AppDestination.settings:
        return S.hintSettings;
    }
  }
}
