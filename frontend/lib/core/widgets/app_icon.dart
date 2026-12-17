import 'package:flutter/material.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';

/// A Material icon that renders the matching SWM icon when one is bundled.
///
/// Keeping the mapping in one place lets screens adopt the SWM pack
/// incrementally: unmapped icons keep their Material glyph.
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
    final name = icon == null ? null : swmIconNames[icon];
    if (name == null) {
      return Icon(
        icon,
        size: size,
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
    final iconTheme = IconTheme.of(context);
    final rendered = SwmIcon(
      name,
      size: size ?? iconTheme.size ?? 24,
      color: color ?? iconTheme.color,
    );
    if (semanticLabel == null) return rendered;
    return Semantics(image: true, label: semanticLabel, child: rendered);
  }
}

/// Material glyphs that have a close SWM counterpart.
final swmIconNames = <IconData, String>{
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
  Icons.done_all_rounded: 'check',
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
  Icons.copy_rounded: 'copy',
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
  Icons.videocam_outlined: 'camera',
  Icons.videocam_rounded: 'camera',
  Icons.videocam_off_rounded: 'camera-disabled',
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
  Icons.verified_outlined: 'crown-1',
  Icons.verified_rounded: 'crown-1',

  // Status and feedback.
  Icons.info: 'info-circle',
  Icons.info_outline_rounded: 'info-circle',
  Icons.error_outline_rounded: 'warning-circle',
  Icons.help_outline_rounded: 'question-circle',
  Icons.cancel_outlined: 'cross-circle',
  Icons.circle: 'circle',
  Icons.circle_outlined: 'circle',
  Icons.radio_button_checked_rounded: 'circle',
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
  Icons.bookmark_border: 'bookmark',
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
  Icons.palette: 'wand',
  Icons.smartphone: 'smartphone',
  Icons.monitor: 'screen',
  Icons.cloud_off_rounded: 'cloud',
  Icons.alternate_email: 'at-email',
  Icons.cake_outlined: 'gift-1',
  Icons.campaign_outlined: 'bell',
  Icons.campaign_rounded: 'bell',
  Icons.receipt_long_outlined: 'document-check',
  Icons.receipt_long_rounded: 'document-check',
  Icons.assignment_ind_outlined: 'document-check',
  Icons.assignment_ind_rounded: 'document-check',
};
