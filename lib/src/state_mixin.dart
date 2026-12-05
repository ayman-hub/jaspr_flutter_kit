import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' show BuildContext;

import 'dio_helper.dart';
import 'getx.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Represents the lifecycle state of an async [CustomStateMixin] controller.
class RxStatus {
  final bool isLoading;
  final bool isError;
  final bool isSuccess;
  final bool isEmpty;
  final bool isAuthError;
  final String? errorMessage;

  const RxStatus._({
    this.isLoading = false,
    this.isError = false,
    this.isSuccess = false,
    this.isEmpty = false,
    this.isAuthError = false,
    this.errorMessage,
  });

  factory RxStatus.loading() => const RxStatus._(isLoading: true);

  factory RxStatus.success() => const RxStatus._(isSuccess: true);

  factory RxStatus.empty() => const RxStatus._(isEmpty: true);

  factory RxStatus.error([String? message]) =>
      RxStatus._(isError: true, errorMessage: message);

  factory RxStatus.authentication([String? message]) =>
      RxStatus._(isAuthError: true, errorMessage: message);
}

/// Optional response wrapper mirroring `ResponseModel<T>` from Flutter projects.
class ResponseModel<T> {
  final T? data;
  final int? status;
  final String? message;

  const ResponseModel({
    this.data,
    this.status,
    this.message,
  });
}

/// Mixin for [GetxController] providing `loading / success / error / empty / authError`
/// state management with `change()` and `controller.obx(...)`.
mixin CustomStateMixin<T> on GetxController {
  final Rx<RxStatus> _statusRx = RxStatus.loading().obs;
  final Rx<dynamic> _valueRx = Rx<dynamic>(null);

  /// Reactive current status; reading it inside [Obx] subscribes automatically.
  RxStatus get statusSt => _statusRx.value;

  /// Current typed state value (unwrapped from [ResponseModel] if used).
  T? get state => value;

  T? get value {
    final current = _valueRx.value;
    if (current == null) return null;
    if (current is ResponseModel) {
      final data = current.data;
      if (data is T) return data;
      return null;
    }
    if (current is T) return current;
    return null;
  }

  bool _isNullOrEmpty(dynamic val) {
    if (val == null) return true;
    if (val is Iterable) return val.isEmpty;
    if (val is Map) return val.isEmpty;
    if (val is String) return val.trim().isEmpty;
    return false;
  }

  /// Updates the controller state and/or [RxStatus], notifying [obx] listeners.
  void change(dynamic newState, {RxStatus? status}) {
    if (newState is ResponseModel) {
      final code = newState.status ?? 0;
      if (status != null) {
        _statusRx.value = status;
      } else if (code == 401 || code == 403) {
        _statusRx.value = RxStatus.authentication(newState.message);
      } else if (code >= 200 && code < 300) {
        _statusRx.value = _isNullOrEmpty(newState.data)
            ? RxStatus.empty()
            : RxStatus.success();
      } else {
        _statusRx.value = RxStatus.error(
          newState.message ?? 'خطأ غير متوقع ($code)',
        );
      }
      _valueRx.value = newState;
      _valueRx.refresh();
      return;
    }

    if (status != null) {
      _statusRx.value = status;
    } else {
      _statusRx.value =
          _isNullOrEmpty(newState) ? RxStatus.empty() : RxStatus.success();
    }

    _valueRx.value = newState;
    _valueRx.refresh();
  }

  /// Executes an async loader and maps loading / empty / success / ApiException
  /// automatically into [change].
  Future<void> runWithState(
    Future<T> Function() loader, {
    bool showLoading = true,
  }) async {
    if (showLoading) {
      change(null, status: RxStatus.loading());
    }
    try {
      final data = await loader();
      if (_isNullOrEmpty(data)) {
        change(data, status: RxStatus.empty());
      } else {
        change(data, status: RxStatus.success());
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        change(null, status: RxStatus.authentication(e.message));
      } else {
        change(null, status: RxStatus.error(e.message));
      }
    } catch (e) {
      change(null, status: RxStatus.error(e.toString()));
    }
  }
}

typedef StateBuilder<T> = Widget Function(T data);

/// Adds `controller.obx(...)` directly on any [CustomStateMixin] controller.
extension CustomStateMixinExt<T> on CustomStateMixin<T> {
  Widget obx(
    StateBuilder<T> builder, {
    void Function()? onTap,
    Widget Function(String? error)? onError,
    Widget? onLoading,
    Widget? onEmpty,
    Widget? onAuthError,
    dom.Color? backgroundColor,
  }) {
    return Obx(() {
      final status = statusSt;
      if (status.isLoading) {
        return onLoading ?? LoadingWidget(backgroundColor: backgroundColor);
      }
      if (status.isAuthError) {
        return onAuthError ??
            AuthErrorWidget(
              message: status.errorMessage,
              onTap: onTap,
            );
      }
      if (status.isError) {
        return onError != null
            ? onError(status.errorMessage)
            : CustomErrorWidget(
                errorMessage: status.errorMessage,
                onTap: onTap,
              );
      }
      if (status.isEmpty) {
        return onEmpty ?? EmptyWidget(onTap: onTap);
      }

      final current = value;
      if (current == null) {
        return onEmpty ?? EmptyWidget(onTap: onTap);
      }
      return builder(current);
    });
  }
}

/// Default loading spinner widget used by [CustomStateMixinExt.obx].
class LoadingWidget extends StatelessWidget {
  final String message;
  final dom.Color? backgroundColor;

  const LoadingWidget({
    this.message = 'جاري تحميل البيانات...',
    this.backgroundColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(32.px),
      color: backgroundColor,
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 12.px,
        children: [
          dom.div(
            classes: 'fk-spinner',
            const [],
          ),
          Text(
            message,
            fontSize: 14.px,
            fontWeight: dom.FontWeight.w700,
            color: const dom.Color('#2563EB'),
          ),
        ],
      ),
    );
  }
}

/// Default error state widget with optional retry button.
class CustomErrorWidget extends StatelessWidget {
  final String? errorMessage;
  final void Function()? onTap;

  const CustomErrorWidget({
    this.errorMessage,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.px),
      decoration: BoxDecoration(
        color: const dom.Color('#FEF2F2'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#FECACA')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 10.px,
        children: [
          const Text(
            'حدث خطأ أثناء جلب البيانات',
            fontSize: dom.Unit.pixels(16),
            fontWeight: dom.FontWeight.w800,
            color: dom.Color('#991B1B'),
          ),
          Text(
            errorMessage ?? 'تعذر إتمام الطلب، حاول مرة أخرى.',
            fontSize: 14.px,
            color: const dom.Color('#B91C1C'),
            textAlign: dom.TextAlign.center,
          ),
          if (onTap != null)
            ElevatedButton(
              backgroundColor: const dom.Color('#DC2626'),
              onPressed: onTap,
              child: const Text('إعادة المحاولة'),
            ),
        ],
      ),
    );
  }
}

/// Default empty state widget with optional reload button.
class EmptyWidget extends StatelessWidget {
  final String message;
  final void Function()? onTap;

  const EmptyWidget({
    this.message = 'لا توجد بيانات لعرضها حالياً',
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(28.px),
      decoration: BoxDecoration(
        color: const dom.Color('#F8FAFC'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#E2E8F0')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 10.px,
        children: [
          Text(
            message,
            fontSize: 15.px,
            fontWeight: dom.FontWeight.w700,
            color: const dom.Color('#475569'),
          ),
          if (onTap != null)
            ElevatedButton(
              backgroundColor: const dom.Color('#334155'),
              onPressed: onTap,
              child: const Text('تحديث البيانات'),
            ),
        ],
      ),
    );
  }
}

/// Default unauthorized / 401 state widget.
class AuthErrorWidget extends StatelessWidget {
  final String? message;
  final void Function()? onTap;

  const AuthErrorWidget({
    this.message,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.px),
      decoration: BoxDecoration(
        color: const dom.Color('#FFFBEB'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#FDE68A')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 10.px,
        children: [
          const Text(
            'انتهت الجلسة أو غير مصرح (401)',
            fontSize: dom.Unit.pixels(16),
            fontWeight: dom.FontWeight.w800,
            color: dom.Color('#92400E'),
          ),
          Text(
            message ?? 'يرجى تسجيل الدخول للمتابعة.',
            fontSize: 14.px,
            color: const dom.Color('#B45309'),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            gap: 10.px,
            children: [
              ElevatedButton(
                backgroundColor: const dom.Color('#D97706'),
                onPressed: () => Get.toNamed('/form'),
                child: const Text('تسجيل الدخول'),
              ),
              if (onTap != null)
                ElevatedButton(
                  backgroundColor: const dom.Color('#475569'),
                  onPressed: onTap,
                  child: const Text('إعادة المحاولة'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
