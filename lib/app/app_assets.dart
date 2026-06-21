/// Single source of truth for asset paths so we never typo a literal at a
/// call site. Block skins are indexed 1..N and matched to `block_asset_0X`.
class AppAssets {
  AppAssets._();

  static const _gameplay = 'assets/gameplay';
  static const _ui = 'assets/ui';
  static const _sfx = 'assets/sfx';

  // World art
  static const sky = '$_gameplay/bg_sky_asset.webp';
  static const cityBackdrop = '$_gameplay/start_bg_asset.webp';
  static const startBlock = '$_gameplay/start_block_asset.webp';
  static const hook = '$_gameplay/hook_asset.webp';
  static const button = '$_gameplay/button_asset.webp';
  static const buttonBlank = '$_gameplay/button_blank.png';
  static const cloud1 = '$_gameplay/cloud_asset_01.webp';
  static const cloud2 = '$_gameplay/cloud_asset_02.webp';

  /// Total number of stackable block skins shipped in the bundle.
  static const blockCount = 4;

  static String block(int n) => '$_gameplay/block_asset_0$n.webp';

  static List<String> get allBlocks =>
      [for (var i = 1; i <= blockCount; i++) block(i)];

  // UI art
  static const logo = '$_ui/Game_Name.webp';
  static const menuBg = '$_ui/menu_bg.png';
  static const loadingVertical = '$_ui/Vertical_Loading_Screen.webp';
  static const loadingHorizontal = '$_ui/Horizontal_Loading_Screen.webp';
  static const icon = '$_ui/icon.webp';

  // Audio
  static const sfxClick = '$_sfx/button_click.wav';
  static const sfxPlace = '$_sfx/block_place.wav';
  static const sfxSuccess = '$_sfx/success.wav';
  static const sfxCashout = '$_sfx/cashout.wav';
  static const sfxCoin = '$_sfx/coin.wav';
  static const sfxFail = '$_sfx/fail.wav';
  static const sfxLevelUp = '$_sfx/level_up.wav';
  static const sfxWin = '$_sfx/win.mp3';
  static const bgmMenu = '$_sfx/music.mp3';
  static const bgmGame = '$_sfx/music.mp3';
}
