import 'package:control_room/domain/handoff/task_card_uri.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the repository default branch in the task-card URL', () {
    final uri = taskCardUri(
      repository: 'moamenessamseja-web/control-room',
      defaultBranch: 'feature/release',
      taskId: 'T-05',
    );

    expect(
      uri.toString(),
      'https://github.com/moamenessamseja-web/control-room/blob/feature/release/.ops/tasks/T-05.md',
    );
  });

  test('rejects malformed repository, branch and task identity', () {
    expect(
      () => taskCardUri(
        repository: 'owner/repo/extra',
        defaultBranch: 'main',
        taskId: 'T-05',
      ),
      throwsArgumentError,
    );
    expect(
      () => taskCardUri(
        repository: 'owner/repo',
        defaultBranch: '',
        taskId: 'T-05',
      ),
      throwsArgumentError,
    );
    expect(
      () => taskCardUri(
        repository: 'owner/repo',
        defaultBranch: 'main',
        taskId: 'T-5',
      ),
      throwsArgumentError,
    );
  });
}
