/**
 * 设备断点类型枚举
 * xs: 手表 (< 360vp)
 * sm: 手机 (360vp - 600vp)
 * md: 小平板 (600vp - 840vp)
 * lg: 大平板 (840vp - 1024vp)
 * xl: PC/超大屏 (> 1024vp)
 */
export enum BreakpointType {
  XS = 'xs',
  SM = 'sm',
  MD = 'md',
  LG = 'lg',
  XL = 'xl'
}

/**
 * 断点配置接口
 */
export interface BreakpointConfig {
  // xs断点上限
  xsMax: number;
  // sm断点上限
  smMax: number;
  // md断点上限
  mdMax: number;
  // lg断点上限
  lgMax: number;
}

/**
 * 默认断点配置
 */
export const DEFAULT_BREAKPOINT_CONFIG: BreakpointConfig = {
  xsMax: 360,   // 手表
  smMax: 600,   // 手机
  mdMax: 840,   // 小平板
  lgMax: 1024   // 大平板
};

/**
 * 断点系统
 * 负责根据屏幕宽度判断当前设备类型
 */
export class BreakpointSystem {
  private static instance: BreakpointSystem | null = null;
  private config: BreakpointConfig = DEFAULT_BREAKPOINT_CONFIG;
  private currentBreakpoint: BreakpointType = BreakpointType.SM;
  private screenWidth: number = 360;
  private listeners: Array<(breakpoint: BreakpointType) => void> = [];
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): BreakpointSystem {
    if (!BreakpointSystem.instance) {
      BreakpointSystem.instance = new BreakpointSystem();
    }
    return BreakpointSystem.instance;
  }
  
  /**
   * 初始化断点系统
   * @param screenWidth 屏幕宽度（vp）
   */
  initialize(screenWidth: number): void {
    this.screenWidth = screenWidth;
    this.currentBreakpoint = this.calculateBreakpoint(screenWidth);
    console.info(`[BreakpointSystem] Initialized with breakpoint: ${this.currentBreakpoint}, width: ${screenWidth}`);
  }
  
  /**
   * 根据屏幕宽度计算断点类型
   * @param width 屏幕宽度
   */
  private calculateBreakpoint(width: number): BreakpointType {
    if (width < this.config.xsMax) {
      return BreakpointType.XS;
    } else if (width < this.config.smMax) {
      return BreakpointType.SM;
    } else if (width < this.config.mdMax) {
      return BreakpointType.MD;
    } else if (width < this.config.lgMax) {
      return BreakpointType.LG;
    } else {
      return BreakpointType.XL;
    }
  }
  
  /**
   * 更新屏幕宽度
   * @param width 新的屏幕宽度
   */
  updateScreenWidth(width: number): void {
    if (this.screenWidth !== width) {
      this.screenWidth = width;
      const newBreakpoint = this.calculateBreakpoint(width);
      
      if (this.currentBreakpoint !== newBreakpoint) {
        this.currentBreakpoint = newBreakpoint;
        this.notifyListeners(newBreakpoint);
        console.info(`[BreakpointSystem] Breakpoint changed to: ${newBreakpoint}`);
      }
    }
  }
  
  /**
   * 获取当前断点类型
   */
  getCurrentBreakpoint(): BreakpointType {
    return this.currentBreakpoint;
  }
  
  /**
   * 获取屏幕宽度
   */
  getScreenWidth(): number {
    return this.screenWidth;
  }
  
  /**
   * 判断是否为手表设备
   */
  isWatch(): boolean {
    return this.currentBreakpoint === BreakpointType.XS;
  }
  
  /**
   * 判断是否为手机设备
   */
  isPhone(): boolean {
    return this.currentBreakpoint === BreakpointType.SM;
  }
  
  /**
   * 判断是否为平板设备
   */
  isTablet(): boolean {
    return this.currentBreakpoint === BreakpointType.MD ||
           this.currentBreakpoint === BreakpointType.LG;
  }
  
  /**
   * 判断是否为PC设备
   */
  isPC(): boolean {
    return this.currentBreakpoint === BreakpointType.XL;
  }
  
  /**
   * 判断是否为移动设备（手表或手机）
   */
  isMobile(): boolean {
    return this.currentBreakpoint === BreakpointType.XS ||
           this.currentBreakpoint === BreakpointType.SM;
  }
  
  /**
   * 判断是否为大屏设备（平板或PC）
   */
  isLargeScreen(): boolean {
    return this.currentBreakpoint === BreakpointType.MD ||
           this.currentBreakpoint === BreakpointType.LG ||
           this.currentBreakpoint === BreakpointType.XL;
  }
  
  /**
   * 获取布局列数
   * xs: 1列
   * sm: 1列
   * md: 2列
   * lg: 3列
   * xl: 4列
   */
  getColumnCount(): number {
    switch (this.currentBreakpoint) {
      case BreakpointType.XS:
        return 1;
      case BreakpointType.SM:
        return 1;
      case BreakpointType.MD:
        return 2;
      case BreakpointType.LG:
        return 3;
      case BreakpointType.XL:
        return 4;
      default:
        return 1;
    }
  }
  
  /**
   * 获取卡片宽度
   * @param containerWidth 容器宽度
   * @param gap 卡片间距
   */
  getCardWidth(containerWidth: number, gap: number = 16): number {
    const columns = this.getColumnCount();
    const totalGap = gap * (columns - 1);
    return (containerWidth - totalGap) / columns;
  }
  
  /**
   * 获取导航栏模式
   * xs: 无导航栏
   * sm: 底部导航栏
   * md/lg/xl: 左侧边栏
   */
  getNavigationMode(): 'none' | 'bottom' | 'side' {
    switch (this.currentBreakpoint) {
      case BreakpointType.XS:
        return 'none';
      case BreakpointType.SM:
        return 'bottom';
      case BreakpointType.MD:
      case BreakpointType.LG:
      case BreakpointType.XL:
        return 'side';
      default:
        return 'bottom';
    }
  }
  
  /**
   * 获取侧边栏宽度
   */
  getSidebarWidth(): number {
    switch (this.currentBreakpoint) {
      case BreakpointType.MD:
        return 280;
      case BreakpointType.LG:
        return 320;
      case BreakpointType.XL:
        return 360;
      default:
        return 0;
    }
  }
  
  /**
   * 添加断点变化监听器
   * @param listener 监听器函数
   */
  addListener(listener: (breakpoint: BreakpointType) => void): void {
    this.listeners.push(listener);
  }
  
  /**
   * 移除断点变化监听器
   * @param listener 监听器函数
   */
  removeListener(listener: (breakpoint: BreakpointType) => void): void {
    const index = this.listeners.indexOf(listener);
    if (index !== -1) {
      this.listeners.splice(index, 1);
    }
  }
  
  /**
   * 通知所有监听器断点已变化
   */
  private notifyListeners(breakpoint: BreakpointType): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i](breakpoint);
    }
  }
}
