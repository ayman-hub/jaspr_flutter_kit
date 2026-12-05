## 0.2.1

- Fixed `ResponsiveFlex` mobile layout (`<= 767px`) so `Expanded` children reset `flex-basis: auto` and `width: 100%` instead of collapsing vertically when stacked as a `Column`.

## 0.2.0

- Added `Wrap`, `SingleChildScrollView`, `Divider`, `ImageView`, and `BoxFit`.
- Added `maxLines` ellipsis support to `Text` and `minHeight: 0` to `Expanded`.
- Added `ignorePointer` and `extraStyles` support to `Positioned`.
- Added custom column counts (`mobileColumns`, `tabletColumns`, `desktopColumns`) to `ResponsiveGrid`.

## 0.1.0

- Initial release extracted from `frontend-bootcamp`.
- Includes layout & widget aliases (`Column`, `Row`, `Container`, `Stack`, `Positioned`, `Text`, etc.), forms, `Checkbox`, `CupertinoSwitch`, `Dropdown`, `Dialog`, `GetSnackbar`, `DataTable`, `Pagination`, `Tooltip`, `ScrollReveal`, `MapView`, `Responsive` / `ResponsiveBuilder`, `GetX` (`Rx`, `Obx`, `GetBuilder`, `AppTranslations`), `CustomStateMixin`, and `DioHelper`.
