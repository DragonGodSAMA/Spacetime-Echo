import {
  ThemeType,
  ThemeMode,
  ThemeConfig,
  ColorScheme,
  LIGHT_COLOR_SCHEME,
  DARK_COLOR_SCHEME,
  DEFAULT_THEME_CONFIG,
  FontConfig,
  DEFAULT_FONT_CONFIG
} from './ThemeModel';
import preferences from '@ohos.data.preferences';

/**
 * 系统主题信息接口
 */
interface SystemThemeInfo {
  isDark: boolean;
}

/**
 * 主题管理器
 * 负责管理应用的主题状态、切换和持久化
 */
export class ThemeManager {
  private static instance: ThemeManager | null = null;
  private config: ThemeConfig = DEFAULT_THEME_CONFIG;
  private fontConfig: FontConfig = DEFAULT_FONT_CONFIG;
  private preferencesStore: preferences.Preferences | null = null;
  private listeners: Array<() => void> = [];
  private systemThemeListener: ((isDark: boolean) => void) | null = null;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): ThemeManager {
    if (!ThemeManager.instance) {
      ThemeManager.instance = new ThemeManager();
    }
    return ThemeManager.instance;
  }
  
  /**
   * 初始化主题管理器
   * @param context 应用上下文
   */
  async initialize(context: Context): Promise<void> {
    try {
      // 加载持久化的主题配置
      this.preferencesStore = await preferences.getPreferences(context, 'theme_config');
      await this.loadConfig();
      
      // 根据模式应用主题
      await this.applyThemeByMode();
      
      // 启动定时检查（如果是自动时间模式）
      this.startAutoTimeCheck();
      
      console.info('[ThemeManager] Theme manager initialized');
    } catch (error) {
      console.error('[ThemeManager] Failed to initialize:', error);
    }
  }
  
  /**
   * 从持久化存储加载配置
   */
  private async loadConfig(): Promise<void> {
    if (this.preferencesStore === null) {
      return;
    }
    
    try {
      const currentTheme = await this.preferencesStore.get('currentTheme', ThemeType.LIGHT) as ThemeType;
      const themeMode = await this.preferencesStore.get('themeMode', ThemeMode.MANUAL) as ThemeMode;
      const darkModeStartTime = await this.preferencesStore.get('darkModeStartTime', 19) as number;
      const lightModeStartTime = await this.preferencesStore.get('lightModeStartTime', 7) as number;
      
      this.config = {
        currentTheme: currentTheme,
        themeMode: themeMode,
        darkModeStartTime: darkModeStartTime,
        lightModeStartTime: lightModeStartTime,
        colors: currentTheme === ThemeType.DARK ? DARK_COLOR_SCHEME : LIGHT_COLOR_SCHEME
      };
    } catch (error) {
      console.error('[ThemeManager] Failed to load config:', error);
    }
  }
  
  /**
   * 保存配置到持久化存储
   */
  private async saveConfig(): Promise<void> {
    if (this.preferencesStore === null) {
      return;
    }
    
    try {
      await this.preferencesStore.put('currentTheme', this.config.currentTheme);
      await this.preferencesStore.put('themeMode', this.config.themeMode);
      await this.preferencesStore.put('darkModeStartTime', this.config.darkModeStartTime);
      await this.preferencesStore.put('lightModeStartTime', this.config.lightModeStartTime);
      await this.preferencesStore.flush();
    } catch (error) {
      console.error('[ThemeManager] Failed to save config:', error);
    }
  }
  
  /**
   * 根据当前模式应用主题
   */
  private async applyThemeByMode(): Promise<void> {
    switch (this.config.themeMode) {
      case ThemeMode.MANUAL:
        // 手动模式，使用当前主题
        break;
      case ThemeMode.AUTO_TIME:
        // 按时间自动切换
        this.applyThemeByTime();
        break;
      case ThemeMode.FOLLOW_SYSTEM:
        // 跟随系统主题
        await this.applySystemTheme();
        break;
    }
  }
  
  /**
   * 根据时间应用主题
   */
  private applyThemeByTime(): void {
    const now = new Date();
    const hour = now.getHours();
    
    // 判断是否在深色主题时间段
    const isDarkTime = this.isDarkTime(hour);
    const newTheme = isDarkTime ? ThemeType.DARK : ThemeType.LIGHT;
    
    if (this.config.currentTheme !== newTheme) {
      this.config.currentTheme = newTheme;
      this.config.colors = newTheme === ThemeType.DARK ? DARK_COLOR_SCHEME : LIGHT_COLOR_SCHEME;
      this.notifyListeners();
    }
  }
  
  /**
   * 判断当前时间是否为深色主题时间
   * @param hour 当前小时（0-23）
   */
  private isDarkTime(hour: number): boolean {
    const darkStart = this.config.darkModeStartTime;
    const lightStart = this.config.lightModeStartTime;
    
    if (darkStart < lightStart) {
      // 深色主题在同一天内（例如：19:00 - 07:00）
      return hour >= darkStart && hour < lightStart;
    } else {
      // 深色主题跨越午夜（例如：22:00 - 06:00）
      return hour >= darkStart || hour < lightStart;
    }
  }
  
  /**
   * 应用系统主题
   */
  private async applySystemTheme(): Promise<void> {
    try {
      // 获取系统配置
      const systemConfig = await this.getSystemTheme();
      const newTheme = systemConfig.isDark ? ThemeType.DARK : ThemeType.LIGHT;
      
      if (this.config.currentTheme !== newTheme) {
        this.config.currentTheme = newTheme;
        this.config.colors = newTheme === ThemeType.DARK ? DARK_COLOR_SCHEME : LIGHT_COLOR_SCHEME;
        this.notifyListeners();
      }
    } catch (error) {
      console.error('[ThemeManager] Failed to apply system theme:', error);
    }
  }
  
  /**
   * 获取系统主题配置
   * 注意：HarmonyOS暂无直接API，这里使用简化实现
   */
  private async getSystemTheme(): Promise<SystemThemeInfo> {
    // TODO: 使用实际的系统主题API
    // 当前简化实现：根据时间判断
    const hour = new Date().getHours();
    const isDark = hour >= 19 || hour < 7;
    const result: SystemThemeInfo = { isDark: isDark };
    return result;
  }
  
  /**
   * 启动自动时间检查定时器
   */
  private startAutoTimeCheck(): void {
    if (this.config.themeMode === ThemeMode.AUTO_TIME) {
      // 每分钟检查一次
      setInterval(() => {
        if (this.config.themeMode === ThemeMode.AUTO_TIME) {
          this.applyThemeByTime();
        }
      }, 60000);
    }
  }
  
  /**
   * 设置主题类型
   * @param theme 主题类型
   */
  async setTheme(theme: ThemeType): Promise<void> {
    if (this.config.currentTheme !== theme) {
      this.config.currentTheme = theme;
      this.config.colors = theme === ThemeType.DARK ? DARK_COLOR_SCHEME : LIGHT_COLOR_SCHEME;
      await this.saveConfig();
      this.notifyListeners();
    }
  }
  
  /**
   * 设置主题模式
   * @param mode 主题模式
   */
  async setThemeMode(mode: ThemeMode): Promise<void> {
    if (this.config.themeMode !== mode) {
      this.config.themeMode = mode;
      await this.saveConfig();
      await this.applyThemeByMode();
      
      // 如果切换到自动时间模式，启动定时检查
      if (mode === ThemeMode.AUTO_TIME) {
        this.startAutoTimeCheck();
      }
    }
  }
  
  /**
   * 设置自动切换时间
   * @param darkStart 深色主题开始时间（小时）
   * @param lightStart 浅色主题开始时间（小时）
   */
  async setAutoTime(darkStart: number, lightStart: number): Promise<void> {
    this.config.darkModeStartTime = darkStart;
    this.config.lightModeStartTime = lightStart;
    await this.saveConfig();
    
    if (this.config.themeMode === ThemeMode.AUTO_TIME) {
      this.applyThemeByTime();
    }
  }
  
  /**
   * 获取当前主题配置
   */
  getConfig(): ThemeConfig {
    return this.config;
  }
  
  /**
   * 获取当前颜色方案
   */
  getColors(): ColorScheme {
    return this.config.colors;
  }
  
  /**
   * 获取字体配置
   */
  getFontConfig(): FontConfig {
    return this.fontConfig;
  }
  
  /**
   * 判断当前是否为深色主题
   */
  isDarkTheme(): boolean {
    return this.config.currentTheme === ThemeType.DARK;
  }
  
  /**
   * 添加主题变化监听器
   * @param listener 监听器函数
   */
  addListener(listener: () => void): void {
    this.listeners.push(listener);
  }
  
  /**
   * 移除主题变化监听器
   * @param listener 监听器函数
   */
  removeListener(listener: () => void): void {
    const index = this.listeners.indexOf(listener);
    if (index !== -1) {
      this.listeners.splice(index, 1);
    }
  }
  
  /**
   * 通知所有监听器主题已变化
   */
  private notifyListeners(): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i]();
    }
  }
  
  /**
   * 切换主题（深色/浅色）
   */
  async toggleTheme(): Promise<void> {
    const newTheme = this.isDarkTheme() ? ThemeType.LIGHT : ThemeType.DARK;
    await this.setTheme(newTheme);
  }
}
