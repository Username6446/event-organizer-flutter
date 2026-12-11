import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/event_model.dart';
import '../../../models/guest_model.dart';
import '../../../models/task_model.dart';
import 'firestore_paths.dart';

/// Перетворення моделей застосунку на документи Firestore й назад.
///
/// Назви полів відповідають описові об'єктів даних зі специфікації (Лаба 2):
/// `dateTime`, `coverImageUrl`, `creatorId`, `contactInfo`, `assignedToName`.
/// Моделі лишаються незалежними від Firebase, уся робота з [Timestamp]
/// зосереджена тут.
abstract final class FirestoreMapper {
  // ---- Подія ----

  /// Поля документа події. Службові `createdAt` / `updatedAt` додає
  /// репозиторій (серверний час).
  static Json eventToMap(EventModel event, {required String creatorId}) => {
    'title': event.title,
    'category': event.category,
    'description': event.description,
    'dateTime': Timestamp.fromDate(event.date),
    'durationHours': event.durationHours,
    'location': event.location,
    'maxGuests': event.maxGuests,
    'isPrivate': event.isPrivate,
    'isDraft': event.isDraft,
    'status': event.status.name,
    'gradient': [for (final color in event.gradient) color.toARGB32()],
    'coverImageUrl': event.coverUrl,
    'creatorId': creatorId,
  };

  static EventModel eventFromMap(
    String id,
    Json data, {
    List<GuestModel> guests = const [],
    List<TaskModel> tasks = const [],
  }) {
    final cover = data['coverImageUrl'] as String?;
    return EventModel(
      id: id,
      title: data['title'] as String? ?? '',
      category: data['category'] as String? ?? EventModel.categories.last,
      description: data['description'] as String? ?? '',
      date: _dateOf(data['dateTime']) ?? DateTime.now(),
      durationHours: (data['durationHours'] as num?)?.toInt() ?? 3,
      location: data['location'] as String? ?? '',
      maxGuests: (data['maxGuests'] as num?)?.toInt() ?? 50,
      isPrivate: data['isPrivate'] as bool? ?? false,
      isDraft: data['isDraft'] as bool? ?? false,
      status: _eventStatus(data['status']),
      gradient: _gradientOf(data['gradient']),
      coverUrl: cover == null || cover.isEmpty ? null : cover,
      guests: guests,
      tasks: tasks,
    );
  }

  // ---- Гість ----

  static Json guestToMap(String eventId, GuestModel guest) => {
    'eventId': eventId,
    'name': guest.name,
    'contactInfo': guest.contact,
    'status': guest.status.name,
    'notes': guest.notes,
  };

  static GuestModel guestFromMap(String id, Json data) {
    return GuestModel(
      id: id,
      name: data['name'] as String? ?? '',
      contact: data['contactInfo'] as String? ?? '',
      status: _guestStatus(data['status']),
      notes: data['notes'] as String? ?? '',
    );
  }

  // ---- Завдання ----

  static Json taskToMap(String eventId, TaskModel task) => {
    'eventId': eventId,
    'title': task.title,
    'isCompleted': task.isCompleted,
    'assignedToName': task.assignee,
    'deadline': task.deadline == null
        ? null
        : Timestamp.fromDate(task.deadline!),
  };

  static TaskModel taskFromMap(String id, Json data) {
    final assignee = data['assignedToName'] as String?;
    return TaskModel(
      id: id,
      title: data['title'] as String? ?? '',
      assignee: assignee == null || assignee.isEmpty ? null : assignee,
      deadline: _dateOf(data['deadline']),
      isCompleted: data['isCompleted'] as bool? ?? false,
    );
  }

  // ---- Допоміжне ----

  static DateTime? _dateOf(Object? value) =>
      value is Timestamp ? value.toDate() : null;

  static EventStatus _eventStatus(Object? name) {
    for (final status in EventStatus.values) {
      if (status.name == name) return status;
    }
    return EventStatus.planned;
  }

  static GuestStatus _guestStatus(Object? name) {
    for (final status in GuestStatus.values) {
      if (status.name == name) return status;
    }
    return GuestStatus.invited;
  }

  static List<Color> _gradientOf(Object? value) {
    if (value is List && value.length >= 2) {
      return [for (final item in value) Color((item as num).toInt())];
    }
    return AppColors.eventGradients.first;
  }
}
