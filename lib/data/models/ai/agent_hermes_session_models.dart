class AgentHermesChatSessionItem {
  final String id;
  final String title;
  final String model;
  final int messageCount;
  final String startedAt;
  final String lastActive;

  const AgentHermesChatSessionItem({
    this.id = '',
    this.title = '',
    this.model = '',
    this.messageCount = 0,
    this.startedAt = '',
    this.lastActive = '',
  });

  factory AgentHermesChatSessionItem.fromJson(Map<String, dynamic> json) {
    return AgentHermesChatSessionItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      model: json['model'] as String? ?? '',
      messageCount: json['messageCount'] as int? ?? 0,
      startedAt: json['startedAt'] as String? ?? '',
      lastActive: json['lastActive'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'model': model,
      'messageCount': messageCount,
      'startedAt': startedAt,
      'lastActive': lastActive,
    };
  }
}

class AgentHermesChatSessionRenameReq {
  final int agentId;
  final String id;
  final String title;

  const AgentHermesChatSessionRenameReq({
    required this.agentId,
    required this.id,
    required this.title,
  });

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'id': id,
      'title': title,
    };
  }
}

class AgentHermesChatSessionDeleteReq {
  final int agentId;
  final String id;

  const AgentHermesChatSessionDeleteReq({
    required this.agentId,
    required this.id,
  });

  Map<String, dynamic> toJson() {
    return {
      'agentId': agentId,
      'id': id,
    };
  }
}
