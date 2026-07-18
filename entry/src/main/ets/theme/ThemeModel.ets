/**
 * 主题类型枚举
 */
export enum ThemeType {
  LIGHT = 'light',
  DARK = 'dark'
}

/**
 * 主题模式枚举
 */
export enum ThemeMode {
  MANUAL = 'manual',           // 手动模式
  AUTO_TIME = 'auto_time',     // 按时间自动切换
  FOLLOW_SYSTEM = 'follow_system'  // 跟随系统
}

/**
 * 颜色配置接口
 */
export interface ColorScheme {
  // 主色调
  primary: string;
  // 强调色
  accent: string;
  // 背景色
  background: string;
  // 卡片背景色
  cardBackground: string;
  // 文字主色
  textPrimary: string;
  // 文字次色
  textSecondary: string;
  // 文字提示色
  textHint: string;
  // 分割线颜色
  divider: string;
  // 成功色
  success: string;
  // 警告色
  warning: string;
  // 错误色
  error: string;
  // 信息色
  info: string;
  // 阴影颜色
  shadow: string;
  // 磨砂玻璃背景色
  glassBackground: string;
  // 导航栏背景色
  navBackground: string;
  // 地图控制按钮背景色
  mapControlBackground: string;
}

/**
 * 浅色主题颜色方案
 * 主色调：雪雾白（#E6F7FF）搭配晴空蓝（#89C2FF）
 */
export const LIGHT_COLOR_SCHEME: ColorScheme = {
  primary: '#E6F7FF',          // 雪雾白
  accent: '#89C2FF',           // 晴空蓝
  background: '#F5FAFF',       // 淡蓝白背景
  cardBackground: '#FFFFFF',   // 纯白卡片
  textPrimary: '#1A1A1A',      // 深黑文字
  textSecondary: '#666666',    // 灰色文字
  textHint: '#999999',         // 浅灰提示
  divider: '#E0E0E0',          // 分割线
  success: '#52C41A',          // 成功绿
  warning: '#FAAD14',          // 警告橙
  error: '#FF4D4F',            // 错误红
  info: '#1890FF',             // 信息蓝
  shadow: 'rgba(0, 0, 0, 0.08)',  // 浅阴影
  glassBackground: 'rgba(255, 255, 255, 0.75)',  // 半透明白色
  navBackground: '#FFFFFF',    // 白色导航栏
  mapControlBackground: 'rgba(255, 255, 255, 0.9)'  // 地图控制按钮
};

/**
 * 深色主题颜色方案
 * 主色调：机甲灰（#2C2C34）搭配晴空蓝（#89C2FF）
 */
export const DARK_COLOR_SCHEME: ColorScheme = {
  primary: '#2C2C34',          // 机甲灰
  accent: '#89C2FF',           // 晴空蓝
  background: '#1A1A1E',       // 深黑背景
  cardBackground: '#2C2C34',   // 机甲灰卡片
  textPrimary: '#FFFFFF',      // 白色文字
  textSecondary: '#B0B0B0',    // 浅灰文字
  textHint: '#808080',         // 深灰提示
  divider: '#3A3A42',          // 深色分割线
  success: '#73D13D',          // 明亮成功绿
  warning: '#FFC53D',          // 明亮警告橙
  error: '#FF7875',            // 明亮错误红
  info: '#40A9FF',             // 明亮信息蓝
  shadow: 'rgba(0, 0, 0, 0.3)',  // 深阴影
  glassBackground: 'rgba(44, 44, 52, 0.75)',  // 半透明机甲灰
  navBackground: '#2C2C34',    // 机甲灰导航栏
  mapControlBackground: 'rgba(44, 44, 52, 0.9)'  // 地图控制按钮
};

/**
 * 主题配置接口
 */
export interface ThemeConfig {
  // 当前主题类型
  currentTheme: ThemeType;
  // 主题模式
  themeMode: ThemeMode;
  // 自动切换到深色主题的时间（小时，0-23）
  darkModeStartTime: number;
  // 自动切换到浅色主题的时间（小时，0-23）
  lightModeStartTime: number;
  // 当前颜色方案
  colors: ColorScheme;
}

/**
 * 默认主题配置
 */
export const DEFAULT_THEME_CONFIG: ThemeConfig = {
  currentTheme: ThemeType.LIGHT,
  themeMode: ThemeMode.MANUAL,
  darkModeStartTime: 19,  // 晚上7点自动切换深色主题
  lightModeStartTime: 7,  // 早上7点自动切换浅色主题
  colors: LIGHT_COLOR_SCHEME
};

/**
 * 字体配置
 */
export interface FontConfig {
  // 字体家族
  fontFamily: string;
  // 标题字体大小
  titleSize: number;
  // 副标题字体大小
  subtitleSize: number;
  // 正文字体大小
  bodySize: number;
  // 说明文字体大小
  captionSize: number;
  // 小字体大小
  smallSize: number;
}

/**
 * 默认字体配置（HarmonyOS Sans）
 */
export const DEFAULT_FONT_CONFIG: FontConfig = {
  fontFamily: 'HarmonyOS Sans',
  titleSize: 24,
  subtitleSize: 18,
  bodySize: 16,
  captionSize: 14,
  smallSize: 12
};
