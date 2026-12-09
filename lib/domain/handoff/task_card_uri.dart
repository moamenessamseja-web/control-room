/// Builds the canonical GitHub URL for a task card on the repository's actual default branch.
Uri taskCardUri({
  required String repository,
  required String defaultBranch,
  required String taskId,
}) {
  final parts = repository.split('/');
  if (parts.length != 2 ||
      parts.any((part) => part.isEmpty) ||
      defaultBranch.trim().isEmpty ||
      !RegExp(r'^T-[0-9]{2}$').hasMatch(taskId)) {
    throw ArgumentError('Invalid repository, default branch, or task id.');
  }
  return Uri.https(
    'github.com',
    '/${parts[0]}/${parts[1]}/blob/$defaultBranch/.ops/tasks/$taskId.md',
  );
}
