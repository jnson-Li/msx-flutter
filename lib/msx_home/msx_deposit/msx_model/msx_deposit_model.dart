class MSXDepositActiveFlow {
  MSXDepositActiveFlow({
      this.id, 
      this.userId, 
      this.activityId, 
      this.nodeFlow, 
      this.userRegTime, 
      this.issueTime, 
      this.expireTime, 
      this.createdTime, 
      this.updatedTime,});

  MSXDepositActiveFlow.fromJson(dynamic json) {
    id = json['id'];
    userId = json['userId'];
    activityId = json['activityId'];
    userRegTime = json['userRegTime'];
    issueTime = json['issueTime'];
    expireTime = json['expireTime'];
    createdTime = json['createdTime'];
    updatedTime = json['updatedTime'];
    if (json['nodeFlow'] != null) {
      nodeFlow = [];
      json['nodeFlow'].forEach((v) {
        nodeFlow?.add(MSXNodeFlow.fromJson(v));
      });
    }

  }
  int? id;
  int? userId;
  int? activityId;
  List<MSXNodeFlow>? nodeFlow;
  int? userRegTime;
  int? issueTime;
  int? expireTime;
  int? createdTime;
  int? updatedTime;
  MSXDepositActiveFlow copyWith({  int? id,
  int? userId,
  int? activityId,
  List<MSXNodeFlow>? nodeFlow,
  int? userRegTime,
  int? issueTime,
  int? expireTime,
  int? createdTime,
  int? updatedTime,
}) => MSXDepositActiveFlow(  id: id ?? this.id,
  userId: userId ?? this.userId,
  activityId: activityId ?? this.activityId,
  nodeFlow: nodeFlow ?? this.nodeFlow,
  userRegTime: userRegTime ?? this.userRegTime,
  issueTime: issueTime ?? this.issueTime,
  expireTime: expireTime ?? this.expireTime,
  createdTime: createdTime ?? this.createdTime,
  updatedTime: updatedTime ?? this.updatedTime,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['userId'] = userId;
    map['activityId'] = activityId;
    if (nodeFlow != null) {
      map['nodeFlow'] = nodeFlow?.map((v) => v.toJson()).toList();
    }
    map['userRegTime'] = userRegTime;
    map['issueTime'] = issueTime;
    map['expireTime'] = expireTime;
    map['createdTime'] = createdTime;
    map['updatedTime'] = updatedTime;
    return map;
  }

}

/// id : 1
/// preId : null
/// nextId : 2
/// nodeType : "REGISTER"
/// timeLimit : false
/// limitHours : null
/// nodeActiveTime : 1755402193145
/// nodeFinishTime : 1755402193145
/// timeLimitReward : null
/// status : "FINISHED"

class MSXNodeFlow {
  MSXNodeFlow({
      this.id, 
      this.preId, 
      this.nextId, 
      this.nodeType, 
      this.timeLimit, 
      this.limitHours, 
      this.nodeActiveTime, 
      this.nodeFinishTime, 
      this.timeLimitReward,
      this.finishInLimitTime,
      this.status,
      this.detail,
  });

  MSXNodeFlow.fromJson(dynamic json) {
    id = json['id'];
    preId = json['preId'];
    nextId = json['nextId'];
    nodeType = json['nodeType'];
    timeLimit = json['timeLimit'];
    limitHours = json['limitHours'];
    nodeActiveTime = json['nodeActiveTime'];
    nodeFinishTime = json['nodeFinishTime'];
    timeLimitReward = json['timeLimitReward'];
    finishInLimitTime=json['finishInLimitTime'];
    status = json['status'];
    detail =
    json['detail'] != null ? new MSXDepositActiveDetail.fromJson(json['detail']) : null;
  }
  int? id;
  dynamic preId;
  int? nextId;
  String? nodeType;
  bool? timeLimit;
  int? limitHours;
  int? nodeActiveTime;
  int? nodeFinishTime;
  dynamic timeLimitReward;
  bool? finishInLimitTime;
  String? status;
  MSXDepositActiveDetail? detail;
MSXNodeFlow copyWith({  int? id,
  dynamic preId,
  int? nextId,
  String? nodeType,
  bool? timeLimit,
  int? limitHours,
  int? nodeActiveTime,
  int? nodeFinishTime,
  dynamic timeLimitReward,
  bool? finishInLimitTime,
  String? status,
  MSXDepositActiveDetail? detail,
}) => MSXNodeFlow(  id: id ?? this.id,
  preId: preId ?? this.preId,
  nextId: nextId ?? this.nextId,
  nodeType: nodeType ?? this.nodeType,
  timeLimit: timeLimit ?? this.timeLimit,
  limitHours: limitHours ?? this.limitHours,
  nodeActiveTime: nodeActiveTime ?? this.nodeActiveTime,
  nodeFinishTime: nodeFinishTime ?? this.nodeFinishTime,
  timeLimitReward: timeLimitReward ?? this.timeLimitReward,
  finishInLimitTime:finishInLimitTime??this.finishInLimitTime,
  status: status ?? this.status,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['preId'] = preId;
    map['nextId'] = nextId;
    map['nodeType'] = nodeType;
    map['timeLimit'] = timeLimit;
    map['limitHours'] = limitHours;
    map['nodeActiveTime'] = nodeActiveTime;
    map['nodeFinishTime'] = nodeFinishTime;
    map['timeLimitReward'] = timeLimitReward;
    map['finishInLimitTime']=finishInLimitTime;
    map['status'] = status;
    map['detail']=detail;

    return map;
  }

}




class MSXDepositActiveDetail {
  MSXDepositActiveDetail({
    this.timeLimitReward,
    this.tasks,
    this.needKyc
  });

  MSXDepositActiveDetail.fromJson(dynamic json) {
    timeLimitReward = json['timeLimitReward'] != null ? MSXTimeLimitReward.fromJson(json['timeLimitReward']) : null;
    if (json['tasks'] != null) {
      tasks = [];
      json['tasks'].forEach((v) {
        tasks?.add(MSXTasks.fromJson(v));
      });
    }
    needKyc = json['needKyc'] != null ? json['needKyc']: null;
  }
  MSXTimeLimitReward? timeLimitReward;
  List<MSXTasks>? tasks;
  bool? needKyc;
  MSXDepositActiveDetail copyWith({  MSXTimeLimitReward? timeLimitReward,
    List<MSXTasks>? tasks,
    bool? needKyc
  }) => MSXDepositActiveDetail(  timeLimitReward: timeLimitReward ?? this.timeLimitReward,
    tasks: tasks ?? this.tasks,
    needKyc: needKyc??this.needKyc,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (timeLimitReward != null) {
      map['timeLimitReward'] = timeLimitReward?.toJson();
    }
    if (tasks != null) {
      map['tasks'] = tasks?.map((v) => v.toJson()).toList();
    }
    map['needKyc'] = needKyc;
    return map;
  }

}

/// taskId : 336881466765436
/// taskType : "DEPOSIT"
/// taskDetailType : "DEPOSIT_TOTAL"
/// indicator : "100"
/// progress : "0"
/// reward : {"rewardId":659,"rewardType":"FUTURE_EXPERIENCE","rewardFaceValue":40.0,"rewardUnit":"usdt"}

class MSXTasks {
  MSXTasks({
    this.taskId,
    this.taskType,
    this.taskDetailType,
    this.indicator,
    this.progress,
    this.reward,});

  MSXTasks.fromJson(dynamic json) {
    taskId = json['taskId'];
    taskType = json['taskType'];
    taskDetailType = json['taskDetailType'];
    indicator = json['indicator'];
    progress = json['progress'];
    reward = json['reward'] != null ? MSXReward.fromJson(json['reward']) : null;
  }
  int? taskId;
  String? taskType;
  String? taskDetailType;
  String? indicator;
  String? progress;
  MSXReward? reward;
  MSXTasks copyWith({  int? taskId,
    String? taskType,
    String? taskDetailType,
    String? indicator,
    String? progress,
    MSXReward? reward,
  }) => MSXTasks(  taskId: taskId ?? this.taskId,
    taskType: taskType ?? this.taskType,
    taskDetailType: taskDetailType ?? this.taskDetailType,
    indicator: indicator ?? this.indicator,
    progress: progress ?? this.progress,
    reward: reward ?? this.reward,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['taskId'] = taskId;
    map['taskType'] = taskType;
    map['taskDetailType'] = taskDetailType;
    map['indicator'] = indicator;
    map['progress'] = progress;
    if (reward != null) {
      map['reward'] = reward?.toJson();
    }
    return map;
  }

}

/// rewardId : 659
/// rewardType : "FUTURE_EXPERIENCE"
/// rewardFaceValue : 40.0
/// rewardUnit : "usdt"

class MSXReward {
  MSXReward({
    this.rewardId,
    this.rewardType,
    this.rewardFaceValue,
    this.rewardUnit,});

  MSXReward.fromJson(dynamic json) {
    rewardId = json['rewardId'];
    rewardType = json['rewardType'];
    rewardFaceValue = json['rewardFaceValue'];
    rewardUnit = json['rewardUnit'];
  }
  int? rewardId;
  String? rewardType;
  double? rewardFaceValue;
  String? rewardUnit;
  MSXReward copyWith({  int? rewardId,
    String? rewardType,
    double? rewardFaceValue,
    String? rewardUnit,
  }) => MSXReward(  rewardId: rewardId ?? this.rewardId,
    rewardType: rewardType ?? this.rewardType,
    rewardFaceValue: rewardFaceValue ?? this.rewardFaceValue,
    rewardUnit: rewardUnit ?? this.rewardUnit,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['rewardId'] = rewardId;
    map['rewardType'] = rewardType;
    map['rewardFaceValue'] = rewardFaceValue;
    map['rewardUnit'] = rewardUnit;
    return map;
  }

}

/// rewardId : 661
/// rewardType : "FUTURE_EXPERIENCE"
/// rewardFaceValue : 101.0
/// rewardUnit : "usdt"

class MSXTimeLimitReward {
  MSXTimeLimitReward({
    this.rewardId,
    this.rewardType,
    this.rewardFaceValue,
    this.rewardUnit,});

  MSXTimeLimitReward.fromJson(dynamic json) {
    rewardId = json['rewardId'];
    rewardType = json['rewardType'];
    rewardFaceValue = json['rewardFaceValue'];
    rewardUnit = json['rewardUnit'];
  }
  int? rewardId;
  String? rewardType;
  double? rewardFaceValue;
  String? rewardUnit;
  MSXTimeLimitReward copyWith({  int? rewardId,
    String? rewardType,
    double? rewardFaceValue,
    String? rewardUnit,
  }) => MSXTimeLimitReward(  rewardId: rewardId ?? this.rewardId,
    rewardType: rewardType ?? this.rewardType,
    rewardFaceValue: rewardFaceValue ?? this.rewardFaceValue,
    rewardUnit: rewardUnit ?? this.rewardUnit,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['rewardId'] = rewardId;
    map['rewardType'] = rewardType;
    map['rewardFaceValue'] = rewardFaceValue;
    map['rewardUnit'] = rewardUnit;
    return map;
  }

}