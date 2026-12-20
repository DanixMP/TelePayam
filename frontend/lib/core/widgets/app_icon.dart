import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';

/// Resolves app icons to the broken-line SVG set, preserving external glyphs.
///
/// When [size] is omitted the ambient icon size is used, falling back to
/// [AppIconSize.lg]. Prefer the [AppIconSize] tokens over literal sizes.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    this.fill,
    this.weight,
    this.grade,
    this.opticalSize,
    this.shadows,
    this.applyTextScaling,
  });

  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;
  final double? fill;
  final double? weight;
  final double? grade;
  final double? opticalSize;
  final List<Shadow>? shadows;
  final bool? applyTextScaling;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final resolvedSize = size ?? iconTheme.size ?? AppIconSize.lg;
    final name = icon == null ? null : swmIconNames[icon];
    if (name == null) {
      return Icon(
        icon,
        size: resolvedSize,
        color: color,
        semanticLabel: semanticLabel,
        textDirection: textDirection,
        fill: fill,
        weight: weight,
        grade: grade,
        opticalSize: opticalSize,
        shadows: shadows,
        applyTextScaling: applyTextScaling,
      );
    }
    final rendered = SwmIcon(
      name,
      size: resolvedSize,
      color: color ?? iconTheme.color,
    );
    if (semanticLabel == null) return rendered;
    return Semantics(image: true, label: semanticLabel, child: rendered);
  }
}

/// Shared by the Material and shadcn controls throughout the messenger.
final swmIconNames = <IconData, String>{
  Icons.settings_outlined: 'settings',
  Icons.account_balance_outlined: 'grid-4',
  Icons.comments_disabled_outlined: 'message-disabled',
  Icons.group_off_outlined: 'users-disabled',
  Icons.link_off_rounded: 'link-disabled',
  Icons.reply_rounded: 'reply',
  Icons.school_rounded: 'graduation-cap',
  Icons.search_off_rounded: 'search-empty',

  // Actions.
  Icons.add: 'plus',
  Icons.add_rounded: 'plus',
  Icons.add_box_outlined: 'plus',
  Icons.add_circle_outline: 'plus-circle',
  Icons.close: 'cross',
  Icons.close_rounded: 'cross',
  Icons.check: 'check',
  Icons.check_rounded: 'check',
  Icons.done_rounded: 'check',
  Icons.done_all_rounded: 'check-double',
  Icons.check_circle_rounded: 'check-circle',
  Icons.check_circle_outline: 'check-circle',
  Icons.check_circle_outline_rounded: 'check-circle',
  Icons.task_alt_rounded: 'check-circle',
  Icons.more_horiz: 'menu-horizontal',
  Icons.more_horiz_rounded: 'menu-horizontal',
  Icons.more_vert_rounded: 'menu-vertical',
  Icons.menu: 'menu-hamburger',
  Icons.search: 'search',
  Icons.search_rounded: 'search',
  Icons.refresh: 'refresh',
  Icons.refresh_rounded: 'refresh',
  Icons.update_rounded: 'refresh',
  Icons.change_circle_outlined: 'refresh-circle',
  Icons.download_outlined: 'download',
  Icons.file_upload_outlined: 'upload',
  Icons.upload_file_outlined: 'upload',
  Icons.copy_outlined: 'copy',
  Icons.copy_rounded: 'copy', // Also Icons.content_copy_rounded.
  Icons.link_rounded: 'link',
  Icons.add_link_rounded: 'link',
  Icons.share: 'share-1',
  Icons.open_in_full_rounded: 'fullscreen',
  Icons.fit_screen_rounded: 'fullscreen',
  Icons.zoom_in_rounded: 'zoom-in',
  Icons.save_outlined: 'save',
  Icons.terminal: 'command',
  Icons.tag_rounded: 'tag',
  Icons.adjust_rounded: 'filters-1',
  Icons.tune_rounded: 'filters-1',
  Icons.edit_outlined: 'edit-1',
  Icons.edit_rounded: 'edit-1',
  Icons.delete_outline: 'trash-1',
  Icons.delete_outline_rounded: 'trash-1',
  Icons.delete_sweep_outlined: 'trash-2',

  // Media and calls.
  Icons.play_arrow_rounded: 'play',
  Icons.play_circle_outline_rounded: 'play',
  Icons.play_circle_fill_rounded: 'play',
  Icons.pause_rounded: 'pause',
  Icons.graphic_eq_rounded: 'sound-1',
  Icons.volume_up_rounded: 'sound-2',
  Icons.volume_down_rounded: 'sound-1',
  Icons.mic_rounded: 'microphone',
  Icons.mic_off_rounded: 'microphone-disabled',
  Icons.headphones_outlined: 'headphones',
  Icons.videocam_outlined: 'cam',
  Icons.videocam_rounded: 'cam',
  Icons.videocam_off_rounded: 'cam-disabled',
  Icons.photo_camera_outlined: 'camera',
  Icons.photo_camera_rounded: 'camera',
  Icons.add_a_photo_outlined: 'camera',
  Icons.add_photo_alternate_outlined: 'camera',
  Icons.cameraswitch_rounded: 'rotate-right',
  Icons.call_outlined: 'phone',
  Icons.call_rounded: 'phone',
  Icons.call_end_rounded: 'phone-down',
  Icons.call_made_rounded: 'phone-call',
  Icons.call_received_rounded: 'phone-call',

  // Chat and people.
  Icons.send_rounded: 'send-1',
  Icons.attach_file_rounded: 'attachment',
  Icons.emoji_emotions_outlined: 'emote-smile',
  Icons.chat_bubble_outline: 'message-circle',
  Icons.chat_bubble_outline_rounded: 'message-circle',
  Icons.forum_outlined: 'message-circle',
  Icons.add_comment_outlined: 'message-square',
  Icons.inbox_outlined: 'inbox',
  Icons.people_outline_rounded: 'users',
  Icons.group_outlined: 'users',
  Icons.group_rounded: 'users',
  Icons.groups_rounded: 'users',
  Icons.person_outline: 'user-1',
  Icons.person_outline_rounded: 'user-1',
  Icons.person_rounded: 'user-1',
  Icons.account_circle_outlined: 'user-1',
  Icons.person_add_alt_1_outlined: 'user-plus',
  Icons.person_add_alt_1_rounded: 'user-plus',
  Icons.person_remove_outlined: 'user-minus',

  // Account and security.
  Icons.login_rounded: 'login',
  Icons.logout: 'logout',
  Icons.logout_outlined: 'logout',
  Icons.logout_rounded: 'logout',
  Icons.block_rounded: 'block-1',
  Icons.lock: 'lock-on',
  Icons.lock_outline_rounded: 'lock-on',
  Icons.vpn_key_outlined: 'key',
  Icons.visibility_outlined: 'eye-open',
  Icons.shield: 'shield-empty',
  Icons.policy_outlined: 'shield-empty',
  Icons.verified_user_outlined: 'shield-check',
  Icons.admin_panel_settings_outlined: 'shield-check',
  Icons.privacy_tip_outlined: 'shield-check',
  Icons.policy_rounded: 'shield-check',
  Icons.verified_outlined: 'shield-check',
  Icons.verified_rounded: 'shield-check',

  // Status and feedback.
  Icons.info: 'info-circle',
  Icons.info_outline_rounded: 'info-circle',
  Icons.error_outline_rounded: 'warning-circle',
  Icons.help_outline_rounded: 'question-circle',
  Icons.cancel_outlined: 'cross-circle',
  Icons.circle: 'circle',
  Icons.circle_outlined: 'circle',
  Icons.radio_button_checked_rounded: 'radio-selected',
  Icons.radio_button_unchecked: 'circle',
  Icons.radio_button_unchecked_rounded: 'circle',

  // Content and files.
  Icons.image_outlined: 'image-1',
  Icons.photo_library_rounded: 'image-1',
  Icons.perm_media_outlined: 'image-1',
  Icons.wallpaper_outlined: 'image-1',
  Icons.gif_box_outlined: 'image-1',
  Icons.broken_image_outlined: 'image-1',
  Icons.description_outlined: 'document-filled',
  Icons.insert_drive_file_outlined: 'document-filled',
  Icons.insert_drive_file_rounded: 'document-filled',
  Icons.sticky_note_2_outlined: 'document-filled',
  Icons.picture_as_pdf_outlined: 'document-check',
  Icons.poll_rounded: 'chart-vertical',
  Icons.bookmark: 'bookmark',
  Icons.bookmark_border: 'bookmark', // Also Icons.bookmark_outline.
  Icons.bookmark_border_rounded: 'bookmark',
  Icons.favorite_border_rounded: 'heart',
  Icons.star_outline: 'star-1',
  Icons.flag: 'flag-1',
  Icons.flag_outlined: 'flag-1',
  Icons.outlined_flag_rounded: 'flag-1',
  Icons.push_pin: 'pin-1',
  Icons.push_pin_outlined: 'pin-1',
  Icons.push_pin_rounded: 'pin-1',

  // Time and organization.
  Icons.schedule_rounded: 'clock',
  Icons.calendar_today_outlined: 'calendar',
  Icons.archive_outlined: 'package',
  Icons.unarchive_outlined: 'package',

  // Layout and navigation.
  Icons.widgets_outlined: 'grid-4',
  Icons.widgets_rounded: 'grid-4',
  Icons.view_list_rounded: 'list-left',
  Icons.explore_outlined: 'globe-1',
  Icons.travel_explore_rounded: 'globe-1',
  Icons.public_rounded: 'globe-1',
  Icons.chevron_left: 'chevron-left',
  Icons.chevron_right: 'chevron-right',
  Icons.keyboard_arrow_down_rounded: 'chevron-down',
  Icons.expand_more_rounded: 'chevron-down',
  Icons.chevron_right_rounded: 'chevron-right',
  Icons.navigate_next_rounded: 'chevron-right',
  Icons.arrow_back_rounded: 'arrow-left',
  Icons.arrow_forward_rounded: 'arrow-right',
  Icons.forward_rounded: 'forward',
  Icons.backspace_outlined: 'arrow-left',

  // Misc.
  Icons.dark_mode_outlined: 'moon',
  Icons.palette: 'palette',
  Icons.smartphone: 'smartphone',
  Icons.monitor: 'screen',
  Icons.cloud_off_rounded: 'cloud',
  Icons.alternate_email: 'at-email',
  Icons.cake_outlined: 'gift-1',
  Icons.campaign_outlined: 'megaphone',
  Icons.campaign_rounded: 'megaphone',
  Icons.receipt_long_outlined: 'document-check',
  Icons.receipt_long_rounded: 'document-check',
  Icons.assignment_ind_outlined: 'document-check',
  Icons.assignment_ind_rounded: 'document-check',

  // shadcn controls.
  shadcn.LucideIcons.badgeCheck: 'shield-check',
  shadcn.LucideIcons.bell: 'bell',
  shadcn.LucideIcons.bookOpen: 'book',
  shadcn.LucideIcons.check: 'check',
  shadcn.LucideIcons.checkCheck: 'check-double',
  shadcn.LucideIcons.chevronLeft: 'chevron-left',
  shadcn.LucideIcons.chevronRight: 'chevron-right',
  shadcn.LucideIcons.circle: 'circle',
  shadcn.LucideIcons.circleAlert: 'warning-circle',
  shadcn.LucideIcons.circleCheck: 'check-circle',
  shadcn.LucideIcons.clock: 'clock',
  shadcn.LucideIcons.filePenLine: 'edit-2',
  shadcn.LucideIcons.flag: 'flag-1',
  shadcn.LucideIcons.flaskConical: 'test-tube',
  shadcn.LucideIcons.graduationCap: 'graduation-cap',
  shadcn.LucideIcons.hourglass: 'hourglass',
  shadcn.LucideIcons.info: 'info-circle',
  shadcn.LucideIcons.keyRound: 'key',
  shadcn.LucideIcons.lock: 'lock-on',
  shadcn.LucideIcons.lockKeyhole: 'lock-on',
  shadcn.LucideIcons.megaphone: 'megaphone',
  shadcn.LucideIcons.menu: 'menu-hamburger',
  shadcn.LucideIcons.messageCircle: 'message-circle',
  shadcn.LucideIcons.messageSquare: 'message-square',
  shadcn.LucideIcons.messagesSquare: 'message-square-lines',
  shadcn.LucideIcons.monitor: 'screen',
  shadcn.LucideIcons.moon: 'moon',
  shadcn.LucideIcons.palette: 'palette',
  shadcn.LucideIcons.pencil: 'edit-1',
  shadcn.LucideIcons.rotateCw: 'rotate-right',
  shadcn.LucideIcons.search: 'search',
  shadcn.LucideIcons.sendHorizontal: 'send-1',
  shadcn.LucideIcons.share: 'share-1',
  shadcn.LucideIcons.shield: 'shield-empty',
  shadcn.LucideIcons.shieldCheck: 'shield-check',
  shadcn.LucideIcons.smartphone: 'smartphone',
  shadcn.LucideIcons.sun: 'sun',
  shadcn.LucideIcons.terminal: 'command',
  shadcn.LucideIcons.usersRound: 'users',
  shadcn.LucideIcons.x: 'cross',
};
