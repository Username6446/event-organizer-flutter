import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:event_organizer/core/theme/app_colors.dart';
import 'package:event_organizer/features/events/data/firestore_mapper.dart';
import 'package:event_organizer/models/event_model.dart';
import 'package:event_organizer/models/guest_model.dart';
import 'package:event_organizer/models/task_model.dart';

void main() {
  final event = EventModel(
    id: 'e1',
    title: 'Пікнік у парку',
    category: 'Пікнік',
    description: 'Беремо пледи',
    date: DateTime(2026, 12, 20, 14, 30),
    durationHours: 4,
    location: 'Стрийський парк',
    maxGuests: 20,
    isPrivate: true,
    isDraft: true,
    status: EventStatus.cancelled,
    gradient: AppColors.gradientTeal,
    coverUrl: 'https://example.com/cover.png',
  );

  test('подія → документ має поля зі специфікації Лаби 2', () {
    final map = FirestoreMapper.eventToMap(event, creatorId: 'user-1');

    expect(map['title'], 'Пікнік у парку');
    expect(map['creatorId'], 'user-1');
    expect(map['status'], 'cancelled');
    expect(map['coverImageUrl'], 'https://example.com/cover.png');
    expect(map['dateTime'], isA<Timestamp>());
    expect(map['gradient'], hasLength(AppColors.gradientTeal.length));
  });

  test('подія переживає круговий обхід документ ↔ модель', () {
    final map = FirestoreMapper.eventToMap(event, creatorId: 'user-1');
    final restored = FirestoreMapper.eventFromMap('e1', map);

    expect(restored.title, event.title);
    expect(restored.date, event.date);
    expect(restored.durationHours, 4);
    expect(restored.maxGuests, 20);
    expect(restored.isPrivate, isTrue);
    expect(restored.isDraft, isTrue);
    expect(restored.status, EventStatus.cancelled);
    expect(restored.coverUrl, event.coverUrl);
    expect(
      [for (final c in restored.gradient) c.toARGB32()],
      [for (final c in event.gradient) c.toARGB32()],
    );
  });

  test('відсутні поля замінюються типовими значеннями', () {
    final restored = FirestoreMapper.eventFromMap('x', {'title': 'Лише назва'});

    expect(restored.title, 'Лише назва');
    expect(restored.status, EventStatus.planned);
    expect(restored.coverUrl, isNull);
    expect(restored.gradient, AppColors.eventGradients.first);
  });

  test('гість зберігається з eventId і contactInfo', () {
    const guest = GuestModel(
      id: 'g1',
      name: 'Марта Коваль',
      contact: 'marta@gmail.com',
      status: GuestStatus.confirmed,
      notes: '+1',
    );

    final map = FirestoreMapper.guestToMap('e1', guest);
    final restored = FirestoreMapper.guestFromMap('g1', map);

    expect(map['eventId'], 'e1');
    expect(map['contactInfo'], 'marta@gmail.com');
    expect(map['status'], 'confirmed');
    expect(restored.name, 'Марта Коваль');
    expect(restored.status, GuestStatus.confirmed);
    expect(restored.notes, '+1');
  });

  test('завдання з дедлайном і виконавцем', () {
    final task = TaskModel(
      id: 't1',
      title: 'Замовити торт',
      assignee: 'Олег',
      deadline: DateTime(2026, 12, 18, 12),
      isCompleted: true,
    );

    final map = FirestoreMapper.taskToMap('e1', task);
    final restored = FirestoreMapper.taskFromMap('t1', map);

    expect(map['assignedToName'], 'Олег');
    expect(map['deadline'], isA<Timestamp>());
    expect(restored.deadline, task.deadline);
    expect(restored.isCompleted, isTrue);
  });

  test('завдання без дедлайну та виконавця', () {
    const task = TaskModel(id: 't2', title: 'Купити напої');

    final restored = FirestoreMapper.taskFromMap(
      't2',
      FirestoreMapper.taskToMap('e1', task),
    );

    expect(restored.deadline, isNull);
    expect(restored.assignee, isNull);
    expect(restored.isCompleted, isFalse);
  });
}
