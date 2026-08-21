class Project {
  final String id;
  final String orgId;
  final String name;
  final String description;
  final int taskCount;
  final String status;
  final DateTime createdAt;

  const Project({
    required this.id,
    required this.orgId,
    required this.name,
    required this.description,
    required this.taskCount,
    required this.status,
    required this.createdAt,
  });
}

/// Task counts grouped by status for a project's summary header.
class ProjectTaskSummary {
  final int todo;
  final int inProgress;
  final int review;
  final int done;

  const ProjectTaskSummary({
    required this.todo,
    required this.inProgress,
    required this.review,
    required this.done,
  });

  int get total => todo + inProgress + review + done;
}
