import 'package:dio/dio.dart';

/// 判断一次请求是否因为用户取消而失败。
///
/// Dio 在取消时抛出 `DioException(type: cancel)`，`DioClient.download` 对取消
/// 原样抛出，由调用方决定提示文案。这里直接用 Dio 自己的判定函数，调用方不必
/// 比对异常文本。
bool isRequestCancelled(Object error) {
  if (error is DioException) {
    return CancelToken.isCancel(error);
  }
  return false;
}
