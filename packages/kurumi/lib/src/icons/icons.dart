import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'icon.dart';

// Every glyph choice for the app lives in this file. To change the icon set,
// change the glyphs here; call sites only know the meanings.
//
// Some meanings are still drawn with Material Icons or FontAwesome glyphs
// under context-scoped names, which keeps today's look until they are unified.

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
  static const sourceLink = _Symbol(Symbols.arrow_outward);
  static const downloadTaskChevron = _Symbol(Symbols.chevron_forward);
  static const collapse = _Symbol(Symbols.expand_less);
  static const expand = _Symbol(Symbols.expand_more);
  static const previousDate = _Symbol(Symbols.keyboard_arrow_left);
  static const nextDate = _Symbol(Symbols.keyboard_arrow_right);
  static const poolTileChevron = _Symbol(Symbols.keyboard_arrow_right);
  static const configHeaderCollapsed = _Symbol(Symbols.keyboard_arrow_right);
  static const exploreBack = _MaterialIcon(Icons.arrow_back);
  static const changelogVersionArrow = _MaterialIcon(Icons.arrow_forward);
  static const fileDetailsChevron = _MaterialIcon(Icons.arrow_forward_ios);
  static const pagePrevious = _MaterialIcon(Icons.chevron_left);
  static const pageNext = _MaterialIcon(Icons.chevron_right);
  static const pageJump = _MaterialIcon(Icons.more_horiz);
  static const privacyRowChevron = _MaterialIcon(Icons.chevron_right);
  static const layoutDragHandle = _MaterialIcon(Icons.drag_indicator);
  static const cacheLocationsCollapse = _MaterialIcon(Icons.expand_less);
  static const cacheLocationsExpand = _MaterialIcon(Icons.expand_more);
  static const homeMenu = _MaterialIcon(Icons.menu);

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
  static const clear = _Symbol(Symbols.clear);
  static const deleteFromActionSheet = _Symbol(Symbols.clear);
  static const editRating = _Symbol(Symbols.edit_square);
  static const cacheSizeIncrease = _MaterialIcon(Icons.add);
  static const cacheSizeDecrease = _MaterialIcon(Icons.remove);
  static const addHostOverride = _MaterialIcon(Icons.add);
  static const removeHostOverride = _MaterialIcon(Icons.delete_outline);
  static const importAdd = _MaterialIcon(Icons.add);
  static const pinBackspace = _MaterialIcon(Icons.backspace_outlined);
  static const protectionClose = _MaterialIcon(Icons.close);
  static const postOpenInBrowser = _MaterialIcon(Icons.open_in_browser);
  static const wikiOpenInBrowser = _MaterialIcon(Icons.open_in_browser);
  static const postViewOriginal = _MaterialIcon(Icons.fullscreen);
  static const postCustomize = _MaterialIcon(Icons.brush);
  static const themeSelected = _MaterialIcon(Icons.check);
  static const qualitySelected = _MaterialIcon(Icons.check);
  static const labelSelected = _MaterialIcon(Icons.check_rounded);
  static const closeSettings = _MaterialIcon(Icons.close);
  static const closePremium = _MaterialIcon(Icons.close);
  static const closeChangelog = _MaterialIcon(Icons.close);
  static const exitSelection = _MaterialIcon(Icons.close);
  static const galleryClose = _MaterialIcon(Icons.close);
  static const removeFromGroup = _MaterialIcon(Icons.close);
  static const copyPost = _MaterialIcon(Icons.content_copy);
  static const copyPath = _MaterialIcon(Icons.copy);
  static const swipeDelete = _MaterialIcon(Icons.delete);
  static const copyOptionImage = _MaterialIcon(Icons.image);
  static const copyOptionDescription = _MaterialIcon(Icons.description);
  static const copyOptionSearch = _MaterialIcon(Icons.travel_explore);
  static const copyOptionWebsite = _MaterialIcon(Icons.public);
  static const copyOptionLink = _MaterialIcon(Icons.link);
  static const copyOptionId = _MaterialIcon(Icons.numbers);
  static const failsafeDownload = _MaterialIcon(Icons.download);
  static const galleryDownload = _MaterialIcon(Icons.download);
  static const importTags = _MaterialIcon(Icons.file_upload);
  static const exportTags = _MaterialIcon(Icons.file_download);
  static const openFolder = _MaterialIcon(Icons.folder_open);
  static const moveUp = _MaterialIcon(Icons.keyboard_arrow_up);
  static const moveDown = _MaterialIcon(Icons.keyboard_arrow_down);
  static const userLinkExternal = _MaterialIcon(Icons.open_in_new);
  static const pasteUrl = _MaterialIcon(Icons.paste);
  static const windowPinned = _MaterialIcon(Icons.push_pin);
  static const windowUnpinned = _MaterialIcon(Icons.push_pin_outlined);
  static const uploadSourceRefresh = _MaterialIcon(Icons.refresh);
  static const extensionsRefresh = _MaterialIcon(Icons.refresh);
  static const saveGroupOrder = _MaterialIcon(Icons.save);
  static const selectAllTags = _MaterialIcon(Icons.select_all);
  static const bookmarkShuffle = _MaterialIcon(Icons.shuffle);
  static const blacklistSort = _MaterialIcon(Icons.sort);
  static const advancedBackup = _MaterialIcon(Icons.tune);
  static const uploadMakeVisible = _MaterialIcon(Icons.visibility);
  static const cloneSession = _FontAwesome(FontAwesomeIcons.clone);
  static const copyFileDetail = _FontAwesome(FontAwesomeIcons.copy);
  static const transferSend = _FontAwesome(FontAwesomeIcons.paperPlane);
  static const transferReceive = _FontAwesome(FontAwesomeIcons.download);
  static const backupExport = _FontAwesome(FontAwesomeIcons.fileExport);
  static const backupImport = _FontAwesome(FontAwesomeIcons.fileImport);
  static const showNotes = _FontAwesome(FontAwesomeIcons.eye);
  static const hideNotes = _FontAwesome(FontAwesomeIcons.eyeSlash);
  static const bulkFavoriteAdd = _FontAwesome(FontAwesomeIcons.heartCirclePlus);
  static const bulkFavoriteRemove = _FontAwesome(
    FontAwesomeIcons.heartCircleMinus,
  );
  static const editBlacklist = _FontAwesome(FontAwesomeIcons.pen);
  static const clearBlacklist = _FontAwesome(FontAwesomeIcons.xmark);
  static const showSecret = _FontAwesome(FontAwesomeIcons.solidEye);
  static const hideSecret = _FontAwesome(FontAwesomeIcons.solidEyeSlash);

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
  static const favoriteGroups = _Symbol(Symbols.collections);
  static const translated = _Symbol(Symbols.g_translate);
  static const locked = _Symbol(Symbols.lock_outline);
  static const postComments = _Symbol(Symbols.mode_comment);
  static const asyncToken = _MaterialIcon(Icons.access_time);
  static const previewUpvote = _MaterialIcon(Icons.arrow_upward);
  static const previewDownvote = _MaterialIcon(Icons.arrow_downward);
  static const postTags = _MaterialIcon(Icons.label);
  static const postFavoriteGroup = _MaterialIcon(Icons.folder_special);
  static const postHistory = _MaterialIcon(Icons.history);
  static const forumVoteNeutral = _FontAwesome(FontAwesomeIcons.faceMeh);
  static const websiteFallback = _FontAwesome(FontAwesomeIcons.globe);
  static const filenameFormat = _FontAwesome(FontAwesomeIcons.hashtag);
  static const savedTaskLocked = _FontAwesome(FontAwesomeIcons.lock);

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
  static const soundBadge = _Symbol(Symbols.volume_up_rounded);
  static const muteBadge = _Symbol(Symbols.volume_off_rounded);
  static const postSlideshow = _MaterialIcon(Icons.slideshow);
  static const taskSkipDryRun = _FontAwesome(FontAwesomeIcons.forward);
  static const taskStart = _FontAwesome(FontAwesomeIcons.play);
  static const taskCancel = _FontAwesome(FontAwesomeIcons.stop);
  static const taskPause = _FontAwesome(FontAwesomeIcons.pause);
  static const taskSuspend = _FontAwesome(FontAwesomeIcons.solidFloppyDisk);
  static const uploadMultiImage = _FontAwesome(FontAwesomeIcons.images);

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
  static const appearanceTheme = _Symbol(Symbols.color_lens);
  static const imageViewerLayout = _Symbol(Symbols.info_rounded);
  static const protectionBlocked = _MaterialIcon(Icons.block);
  static const protectionActive = _MaterialIcon(Icons.security);
  static const postSettings = _MaterialIcon(Icons.settings);
  static const blacklistFromConfig = _MaterialIcon(Icons.settings);
  static const downloadManagerSettings = _MaterialIcon(Icons.settings);
  static const transferDone = _MaterialIcon(Icons.check);
  static const transferFailed = _MaterialIcon(Icons.close);
  static const transferError = _MaterialIcon(Icons.error);
  static const runtimeError = _MaterialIcon(Icons.error_outline);
  static const settingsBlocked = _MaterialIcon(Icons.info);
  static const layoutStorageInfo = _MaterialIcon(Icons.info);
  static const transferInfo = _MaterialIcon(Icons.info);
  static const autoBackupInfo = _MaterialIcon(Icons.info);
  static const userListInfo = _MaterialIcon(Icons.info);
  static const autoBackupNote = _MaterialIcon(Icons.info_outline);
  static const exportWarning = _MaterialIcon(Icons.warning_rounded);
  static const settingsAppLock = _MaterialIcon(Icons.lock);
  static const settingsAppearance = _FontAwesome(FontAwesomeIcons.paintRoller);
  static const settingsLanguage = _FontAwesome(FontAwesomeIcons.language);
  static const settingsDownload = _FontAwesome(FontAwesomeIcons.download);
  static const settingsDataAndStorage = _FontAwesome(FontAwesomeIcons.database);
  static const settingsBackup = _FontAwesome(FontAwesomeIcons.cloudArrowDown);
  static const settingsSearch = _FontAwesome(FontAwesomeIcons.magnifyingGlass);
  static const settingsAccessibility = _FontAwesome(
    FontAwesomeIcons.universalAccess,
  );
  static const settingsImageViewer = _FontAwesome(FontAwesomeIcons.image);
  static const settingsPrivacy = _FontAwesome(FontAwesomeIcons.shieldHalved);
  static const settingsDeveloper = _FontAwesome(FontAwesomeIcons.code);
  static const editProfile = _FontAwesome(FontAwesomeIcons.gear);
  static const premium = _FontAwesome(FontAwesomeIcons.solidStar);
  static const changelog = _FontAwesome(FontAwesomeIcons.solidNoteSticky);
  static const debugLogs = _FontAwesome(FontAwesomeIcons.bug);
  static const bugReport = _FontAwesome(FontAwesomeIcons.bug);
  static const appInformation = _FontAwesome(FontAwesomeIcons.circleInfo);
  static const helpTranslate = _FontAwesome(FontAwesomeIcons.language);
  static const sourceCode = _FontAwesome(FontAwesomeIcons.code);
  static const contactDeveloper = _FontAwesome(FontAwesomeIcons.envelope);
  static const appUpdate = _FontAwesome(FontAwesomeIcons.arrowUp);
  static const metatagsHelp = _FontAwesome(FontAwesomeIcons.circleQuestion);
  static const ratingHelp = _FontAwesome(FontAwesomeIcons.circleQuestion);
  static const countRefreshing = _FontAwesome(FontAwesomeIcons.rotate);
}

/// A Material Symbols glyph. Selected draws [selectedIcon] when given, always
/// with the fill axis on.
final class _Symbol extends KurumiIconGlyph {
  // No meaning swaps glyphs when selected yet; the fill axis covers them all.
  // ignore: unused_element_parameter
  const _Symbol(this.data, {this.selectedIcon});

  /// The raw glyph, for widgets that only take [IconData].
  final IconData data;
  final IconData? selectedIcon;

  @override
  Widget build(BuildContext context, KurumiIconStyle style) => Icon(
    switch ((style.selected, selectedIcon)) {
      (true, final IconData selected) => selected,
      _ => data,
    },
    size: style.size,
    color: style.color,
    fill: style.fill,
    weight: style.weight,
    opticalSize: style.opticalSize,
    semanticLabel: style.semanticLabel,
  );
}

/// A Material Icons glyph. The font has no variable axes, so weight and
/// optical size are left to the ambient [IconTheme] like a plain [Icon]. Fill
/// is passed on so a filled icon keeps the variation it was drawn with.
final class _MaterialIcon extends KurumiIconGlyph {
  const _MaterialIcon(this.data);

  /// The raw glyph, for widgets that only take [IconData].
  final IconData data;

  @override
  Widget build(BuildContext context, KurumiIconStyle style) => Icon(
    data,
    size: style.size,
    color: style.color,
    fill: style.fill,
    semanticLabel: style.semanticLabel,
  );
}

/// A FontAwesome glyph. Like [_MaterialIcon], only fill is passed on.
final class _FontAwesome extends KurumiIconGlyph {
  const _FontAwesome(this.data);

  /// The raw glyph, for widgets that only take [FaIconData].
  final FaIconData data;

  @override
  Widget build(BuildContext context, KurumiIconStyle style) => FaIcon(
    data,
    size: style.size,
    color: style.color,
    fill: style.fill,
    semanticLabel: style.semanticLabel,
  );
}
