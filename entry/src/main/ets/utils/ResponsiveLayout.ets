/**
 * 屏幕断点定义
 * 用于响应式布局
 */
export class BreakpointConstants {
  // 手表设备断点
  static readonly WATCH_BREAKPOINT: string = '320vp';
  
  // 手机设备断点
  static readonly PHONE_BREAKPOINT: string = '600vp';
  
  // 平板设备断点
  static readonly TABLET_BREAKPOINT: string = '840vp';
}

/**
 * 响应式布局工具
 */
export class ResponsiveLayout {
  /**
   * 根据宽度获取列数
   */
  static getColumnsByWidth(width: number): number {
    if (width < 320) {
      return 1; // 手表
    } else if (width < 600) {
      return 2; // 手机
    } else if (width < 840) {
      return 3; // 平板竖屏
    } else {
      return 4; // 平板横屏或2in1
    }
  }

  /**
   * 根据宽度获取网格间距
   */
  static getGutterByWidth(width: number): number {
    if (width < 320) {
      return 8;
    } else if (width < 600) {
      return 12;
    } else {
      return 16;
    }
  }

  /**
   * 根据宽度获取内容最大宽度
   */
  static getMaxContentWidth(width: number): number {
    if (width < 600) {
      return width;
    } else if (width < 840) {
      return 720;
    } else {
      return 960;
    }
  }
}
