import '../../../models/task_model.dart';
import 'event_repository.dart';
import 'firestore_mapper.dart';
import 'firestore_paths.dart';

/// Репозиторій завдань: вкладена колекція `users/{uid}/events/{eventId}/tasks`.
class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository(this._paths);

  final FirestorePaths _paths;

  @override
  Future<List<TaskModel>> fetchTasks(String eventId) {
    return guardFirestore(() async {
      final snapshot = await _paths.tasks(eventId).get();
      return [
        for (final doc in snapshot.docs)
          FirestoreMapper.taskFromMap(doc.id, doc.data()),
      ];
    });
  }

  @override
  Future<void> saveTask(String eventId, TaskModel task) {
    return guardFirestore(
      () => _paths
          .tasks(eventId)
          .doc(task.id)
          .set(FirestoreMapper.taskToMap(eventId, task)),
    );
  }

  @override
  Future<void> deleteTask(String eventId, String taskId) {
    return guardFirestore(() => _paths.tasks(eventId).doc(taskId).delete());
  }
}
