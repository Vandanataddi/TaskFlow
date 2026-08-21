enum OrgRole { orgAdmin, member }

OrgRole orgRoleFromString(String value) => value == 'org_admin' ? OrgRole.orgAdmin : OrgRole.member;

String orgRoleToString(OrgRole role) => role == OrgRole.orgAdmin ? 'org_admin' : 'member';

enum TaskStatus { todo, inProgress, review, done }

TaskStatus taskStatusFromString(String value) {
  switch (value) {
    case 'in_progress':
      return TaskStatus.inProgress;
    case 'review':
      return TaskStatus.review;
    case 'done':
      return TaskStatus.done;
    case 'todo':
    default:
      return TaskStatus.todo;
  }
}

String taskStatusToString(TaskStatus status) {
  switch (status) {
    case TaskStatus.todo:
      return 'todo';
    case TaskStatus.inProgress:
      return 'in_progress';
    case TaskStatus.review:
      return 'review';
    case TaskStatus.done:
      return 'done';
  }
}

enum TaskPriority { low, medium, high, urgent }

TaskPriority taskPriorityFromString(String value) {
  switch (value) {
    case 'low':
      return TaskPriority.low;
    case 'high':
      return TaskPriority.high;
    case 'urgent':
      return TaskPriority.urgent;
    case 'medium':
    default:
      return TaskPriority.medium;
  }
}

String taskPriorityToString(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return 'low';
    case TaskPriority.medium:
      return 'medium';
    case TaskPriority.high:
      return 'high';
    case TaskPriority.urgent:
      return 'urgent';
  }
}
