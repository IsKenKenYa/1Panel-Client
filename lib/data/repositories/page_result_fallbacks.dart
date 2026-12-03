import 'package:onepanel_client/data/models/common_models.dart';

/// 上游没有返回分页数据时的空结果。
///
/// 仓库层读到 `response.data` 为空、或者还没有选中目标对象时用它兜底。以前每个
/// 方法各写一份 `PageResult<X>(items: <X>[], total: 0, page: 1, pageSize: 20)`，
/// 改默认分页语义要挨个找；现在只有这里一处定义。
PageResult<T> emptyPageResult<T>() => PageResult<T>(
      items: const <Never>[],
      total: 0,
      page: 1,
      pageSize: 20,
      totalPages: 1,
    );
