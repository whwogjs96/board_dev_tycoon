enum SettingsStatus { initial, success }

class SettingsUiState {
  const SettingsUiState({
    required this.status,
    this.welfareAutoDisableNotificationsEnabled = true,
    this.noticeMessage,
  });

  const SettingsUiState.initial() : this(status: SettingsStatus.initial);

  final SettingsStatus status;
  final bool welfareAutoDisableNotificationsEnabled;
  final String? noticeMessage;
}
