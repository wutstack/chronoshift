enum SyncTable { projects, tasks, events, subscriptions }

class SyncProject {
  const SyncProject({
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.name,
    this.color,
    this.projectId,
    this.title,
    this.done,
    this.startDate,
    this.endDate,
    this.detail,
    this.note,
    this.eventDate,
    this.startTime,
    this.endTime,
    this.kind,
    this.meetingLink,
    this.travelMinutes,
    this.reminderMinutes,
    this.alarm,
    this.category,
    this.billingCycle,
    this.price,
    this.currency,
    this.nextBillingDate,
    this.payment,
    this.account,
    this.autoRenew,
    this.status,
    this.icon,
    this.reminderDays,
    this.lastBilledDate,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  final String id;
  final String userId;
  final String? name;
  final String? color;
  final String? projectId;
  final String? title;
  final bool? done;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? detail;
  final String? note;
  final DateTime? eventDate;
  final Duration? startTime;
  final Duration? endTime;
  final String? kind;
  final String? meetingLink;
  final int? travelMinutes;

  /// `null` ของนัดคือ "ไม่เตือน" ไม่ใช่ "ไม่รู้" — ส่งขึ้นเป็น null ตรง ๆ
  final int? reminderMinutes;
  final bool? alarm;
  final String? category;
  final String? billingCycle;
  final double? price;
  final String? currency;
  final DateTime? nextBillingDate;
  final String? payment;
  final String? account;
  final bool? autoRenew;
  final String? status;
  final String? icon;

  /// `null` ของบริการคือ "ไม่เตือน" ไม่ใช่ "ไม่รู้" — ส่งขึ้นเป็น null ตรง ๆ
  final int? reminderDays;
  final DateTime? lastBilledDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? serverUpdatedAt;

  SyncProject copyWith({DateTime? serverUpdatedAt}) => SyncProject(
    id: id,
    userId: userId,
    name: name,
    color: color,
    projectId: projectId,
    title: title,
    done: done,
    startDate: startDate,
    endDate: endDate,
    detail: detail,
    note: note,
    eventDate: eventDate,
    startTime: startTime,
    endTime: endTime,
    kind: kind,
    meetingLink: meetingLink,
    travelMinutes: travelMinutes,
    reminderMinutes: reminderMinutes,
    alarm: alarm,
    category: category,
    billingCycle: billingCycle,
    price: price,
    currency: currency,
    nextBillingDate: nextBillingDate,
    payment: payment,
    account: account,
    autoRenew: autoRenew,
    status: status,
    icon: icon,
    reminderDays: reminderDays,
    lastBilledDate: lastBilledDate,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
}

class SyncPushOutcome {
  const SyncPushOutcome.accepted(this.id) : reason = null;
  const SyncPushOutcome.rejected(this.id, this.reason);
  final String id;
  final String? reason;
  bool get isAccepted => reason == null;
}

class SyncPullPage {
  const SyncPullPage({
    required this.projects,
    required this.hasMore,
    this.nextCursor,
  });
  final List<SyncProject> projects;
  final DateTime? nextCursor;
  final bool hasMore;
}

class DisabledSyncRemote implements SyncRemote {
  const DisabledSyncRemote();
  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async => throw StateError('Sync unavailable');

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async =>
      throw StateError('Sync unavailable');
}

abstract interface class SyncRemote {
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  );
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor);
}
