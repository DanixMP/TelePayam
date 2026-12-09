import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

/// Labels used by the group and channel info and management screens.
extension CommunityStrings on AppLocalizations {
  bool get _fa => localeName.startsWith('fa');

  String _pick(String fa, String en) => _fa ? fa : en;

  String get communitySave => _pick('ذخیره', 'Save');
  String get communityMore => _pick('بیشتر', 'More');
  String get communityLink => _pick('پیوند', 'Link');
  String get communityDescriptionLabel => _pick('توضیحات', 'Description');
  String get communityPermissions => _pick('دسترسی‌ها', 'Permissions');
  String get communityAdministrators => _pick('مدیران', 'Administrators');
  String get communityAddAdministrator =>
      _pick('افزودن مدیر', 'Add administrator');
  String get communityChooseAdministrator =>
      _pick('انتخاب مدیر', 'Choose an administrator');
  String get communityNoAdminCandidates => _pick(
    'عضو دیگری برای ارتقا وجود ندارد.',
    'There are no other members to promote.',
  );
  String get communityChangePhoto => _pick('تغییر عکس', 'Change photo');
  String get communityRemovePhoto => _pick('حذف عکس', 'Remove photo');
  String get communityPhotoError => _pick(
    'عکس به‌روزرسانی نشد. یک تصویر جی‌پی‌جی، پی‌ان‌جی یا وب‌پی انتخاب کنید.',
    'Could not update the photo. Choose a JPG, PNG or WebP image.',
  );
  String get communityTypePublicHelp => _pick(
    'هر کسی می‌تواند آن را جست‌وجو کند و بپیوندد.',
    'Anyone can find it in search and join.',
  );
  String get communityTypePrivateHelp => _pick(
    'فقط با پیوند دعوت یا افزوده شدن توسط مدیران می‌توان پیوست.',
    'People can only join with an invite link or when an administrator adds them.',
  );
  String get communityTypeHandleHelp => _pick(
    'نام کاربری، نشانی عمومی آن را می‌سازد.',
    'The username forms its public address.',
  );
  String get communitySlowModeOff => _pick('خاموش', 'Off');
  String get communityAdminsLoadError =>
      _pick('بارگیری مدیران ممکن نبود', 'Could not load administrators');

  String communityEditTitle(CommunityType type) => type == CommunityType.group
      ? _pick('ویرایش گروه', 'Edit group')
      : _pick('ویرایش کانال', 'Edit channel');

  String communityNameLabel(CommunityType type) => type == CommunityType.group
      ? _pick('نام گروه', 'Group name')
      : _pick('نام کانال', 'Channel name');

  String communityTypeTitle(CommunityType type) => type == CommunityType.group
      ? _pick('نوع گروه', 'Group type')
      : _pick('نوع کانال', 'Channel type');

  String communityDeleteAction(CommunityType type) =>
      type == CommunityType.group
      ? _pick('حذف گروه', 'Delete group')
      : _pick('حذف کانال', 'Delete channel');

  String communityMembersTitle(CommunityType type) =>
      type == CommunityType.group ? members : _pick('مشترکان', 'Subscribers');

  String communityMembersHeader(int count) {
    final label = membersCount(count);
    return _fa ? label : label.toUpperCase();
  }
}
