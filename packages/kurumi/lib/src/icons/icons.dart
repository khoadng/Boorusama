import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'icon.dart';

// Every glyph choice for the app lives in this file. To change the icon set,
// change the glyphs here; call sites only know the meanings.

/// The app's icons, named by meaning. Draw them with `KurumiIcon`.
///
/// Missing a meaning? Add it here instead of importing an icon library.
abstract final class KurumiIcons {
  // Navigation
  static const back = _Symbol(Symbols.arrow_back);
  static const forward = _Symbol(Symbols.arrow_forward);
  static const navigateBack = _Symbol(Symbols.arrow_back_ios);
  static const navigateForward = _Symbol(Symbols.arrow_forward_ios);
  static const arrowUp = _Symbol(Symbols.arrow_upward);
  static const arrowDown = _Symbol(Symbols.arrow_downward);
  static const chevronLeft = _Symbol(Symbols.chevron_left);
  static const chevronRight = _Symbol(Symbols.chevron_right);
  static const chevronUp = _Symbol(Symbols.keyboard_arrow_up);
  static const chevronDown = _Symbol(Symbols.keyboard_arrow_down);
  static const dropdown = _Symbol(Symbols.arrow_drop_down);
  static const dropup = _Symbol(Symbols.arrow_drop_up);
  static const viewAll = _Symbol(Symbols.arrow_right_alt);
  static const menu = _Symbol(Symbols.menu);
  static const more = _Symbol(Symbols.more_vert);
  static const moreHorizontal = _Symbol(Symbols.more_horiz);
  static const home = _Symbol(Symbols.home);
  static const explore = _Symbol(Symbols.explore);
  static const dashboard = _Symbol(Symbols.dashboard);
  static const popular = _Symbol(Symbols.local_fire_department);
  static const dragHandle = _Symbol(Symbols.drag_indicator);

  // Actions
  static const add = _Symbol(Symbols.add);
  static const remove = _Symbol(Symbols.remove);
  static const close = _Symbol(Symbols.close);
  static const clearAll = _Symbol(Symbols.clear_all);
  static const check = _Symbol(Symbols.check);
  static const search = _Symbol(Symbols.search);
  static const searchWeb = _Symbol(Symbols.travel_explore);
  static const savedSearch = _Symbol(Symbols.saved_search);
  static const edit = _Symbol(Symbols.edit);
  static const delete = _Symbol(Symbols.delete);
  static const copy = _Symbol(Symbols.content_copy);
  static const copyAll = _Symbol(Symbols.copy_all);
  static const duplicate = _Symbol(Symbols.file_copy);
  static const paste = _Symbol(Symbols.content_paste);
  static const share = _Symbol(Symbols.share);
  static const send = _Symbol(Symbols.send);
  static const save = _Symbol(Symbols.save);
  static const download = _Symbol(Symbols.download);
  static const downloaded = _Symbol(Symbols.download_done);
  static const bulkDownload = _Symbol(Symbols.sim_card_download);
  static const upload = _Symbol(Symbols.upload);
  static const importData = _Symbol(Symbols.file_open);
  static const exportData = _Symbol(Symbols.file_export);
  static const refresh = _Symbol(Symbols.refresh);
  static const swap = _Symbol(Symbols.change_circle);
  static const rotateLeft = _Symbol(Symbols.rotate_left);
  static const rotateRight = _Symbol(Symbols.rotate_right);
  static const sort = _Symbol(Symbols.sort);
  static const filter = _Symbol(Symbols.filter_list);
  static const options = _Symbol(Symbols.tune);
  static const selectAll = _Symbol(Symbols.select_all);
  static const merge = _Symbol(Symbols.merge);
  static const shuffle = _Symbol(Symbols.shuffle);
  static const fullscreen = _Symbol(Symbols.fullscreen);
  static const zoomIn = _Symbol(Symbols.zoom_in);
  static const openInBrowser = _Symbol(Symbols.open_in_browser);
  static const openExternal = _Symbol(Symbols.open_in_new);
  static const link = _Symbol(Symbols.link);
  static const pin = _Symbol(Symbols.push_pin);
  static const lock = _Symbol(Symbols.lock);
  static const unlock = _Symbol(Symbols.lock_open);
  static const visible = _Symbol(Symbols.visibility);
  static const hidden = _Symbol(Symbols.visibility_off);
  static const block = _Symbol(Symbols.block);
  static const backspace = _Symbol(Symbols.backspace);
  static const customize = _Symbol(Symbols.brush);

  // Collections and content
  static const favorite = _Symbol(Symbols.favorite);
  static const favoriteAdd = _Symbol(Symbols.heart_plus);
  static const favoriteRemove = _Symbol(Symbols.heart_minus);
  static const favoriteFolder = _Symbol(Symbols.folder_special);
  static const bookmark = _Symbol(Symbols.bookmark);
  static const bookmarkAdd = _Symbol(Symbols.bookmark_add);
  static const bookmarkRemove = _Symbol(Symbols.bookmark_remove);
  static const star = _Symbol(Symbols.star);
  static const tag = _Symbol(Symbols.tag);
  static const label = _Symbol(Symbols.label);
  static const labelOff = _Symbol(Symbols.label_off);
  static const blacklist = _Symbol(Symbols.list_alt);
  static const list = _Symbol(Symbols.list);
  static const bulletedList = _Symbol(Symbols.format_list_bulleted);
  static const note = _Symbol(Symbols.sticky_note_2);
  static const translate = _Symbol(Symbols.translate);
  static const comment = _Symbol(Symbols.comment);
  static const forum = _Symbol(Symbols.forum);
  static const mail = _Symbol(Symbols.mail);
  static const markUnread = _Symbol(Symbols.mark_email_unread);
  static const upvote = _Symbol(Symbols.arrow_upward_alt);
  static const downvote = _Symbol(Symbols.arrow_downward_alt);
  static const voteNeutral = _Symbol(Symbols.sentiment_neutral);
  static const code = _Symbol(Symbols.code);
  static const document = _Symbol(Symbols.description);
  static const website = _Symbol(Symbols.public);
  static const profile = _Symbol(Symbols.account_box);
  static const person = _Symbol(Symbols.person);
  static const extension = _Symbol(Symbols.extension);
  static const statistics = _Symbol(Symbols.bar_chart);
  static const whatsNew = _Symbol(Symbols.celebration);
  static const folder = _Symbol(Symbols.folder);
  static const archive = _Symbol(Symbols.folder_zip);
  static const storage = _Symbol(Symbols.database);
  static const history = _Symbol(Symbols.history);
  static const time = _Symbol(Symbols.schedule);

  // Media
  static const image = _Symbol(Symbols.image);
  static const multiImage = _Symbol(Symbols.photo_library);
  static const album = _Symbol(Symbols.photo_album);
  static const gif = _Symbol(Symbols.gif);
  static const video = _Symbol(Symbols.play_circle);
  static const play = _Symbol(Symbols.play_arrow);
  static const pause = _Symbol(Symbols.pause);
  static const stop = _Symbol(Symbols.stop);
  static const replay = _Symbol(Symbols.replay);
  static const fastForward = _Symbol(Symbols.fast_forward);
  static const fastRewind = _Symbol(Symbols.fast_rewind);
  static const slideshow = _Symbol(Symbols.slideshow);
  static const sound = _Symbol(Symbols.volume_up);
  static const mute = _Symbol(Symbols.volume_off);
  static const speed = _Symbol(Symbols.speed);
  static const videoSettings = _Symbol(Symbols.video_settings);

  // Status and settings
  static const settings = _Symbol(Symbols.settings);
  static const theme = _Symbol(Symbols.palette);
  static const info = _Symbol(Symbols.info);
  static const help = _Symbol(Symbols.help);
  static const question = _Symbol(Symbols.question_mark);
  static const warning = _Symbol(Symbols.warning);
  static const error = _Symbol(Symbols.error);
  static const success = _Symbol(Symbols.check_circle);
  static const security = _Symbol(Symbols.security);
  static const accessibility = _Symbol(Symbols.accessibility_new);
  static const biometrics = _Symbol(Symbols.fingerprint);
  static const bug = _Symbol(Symbols.bug_report);
  static const network = _Symbol(Symbols.wifi);
  static const offline = _Symbol(Symbols.wifi_off);
}

/// A Material Symbols glyph. Selected draws [selectedIcon] when given, always
/// with the fill axis on.
final class _Symbol extends KurumiIconGlyph {
  // No meaning swaps glyphs when selected yet; the fill axis covers them all.
  // ignore: unused_element_parameter
  const _Symbol(this.icon, {this.selectedIcon});

  final IconData icon;
  final IconData? selectedIcon;

  @override
  Widget build(BuildContext context, KurumiIconStyle style) => Icon(
    switch ((style.selected, selectedIcon)) {
      (true, final IconData selected) => selected,
      _ => icon,
    },
    size: style.size,
    color: style.color,
    fill: style.fill,
    weight: style.weight,
    opticalSize: style.opticalSize,
    semanticLabel: style.semanticLabel,
  );
}
