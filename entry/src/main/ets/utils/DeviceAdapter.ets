/**
 * 设备类型枚举
 */
export enum DeviceType {
  PHONE = 'phone',
  TABLET = 'tablet',
  WATCH = 'watch',
  TWO_IN_ONE = '2in1'
}

/**
 * 设备适配工具类
 * 用于处理不同设备类型的布局适配
 */
export class DeviceAdapter {
  private static instance: DeviceAdapter;
  private currentDeviceType: DeviceType = DeviceType.PHONE;
  private screenWidth: number = 360;
  private screenHeight: number = 640;

  private constructor() {}

  static getInstance(): DeviceAdapter {
    if (!DeviceAdapter.instance) {
      DeviceAdapter.instance = new DeviceAdapter();
    }
    return DeviceAdapter.instance;
  }

  /**
   * 设置当前设备类型
   */
  setDeviceType(deviceType: DeviceType): void {
    this.currentDeviceType = deviceType;
  }

  /**
   * 获取当前设备类型
   */
  getDeviceType(): DeviceType {
    return this.currentDeviceType;
  }

  /**
   * 设置屏幕尺寸
   */
  setScreenSize(width: number, height: number): void {
    this.screenWidth = width;
    this.screenHeight = height;
  }

  /**
   * 获取适配后的字体大小
   */
  getAdaptiveFontSize(baseSize: number): number {
    switch (this.currentDeviceType) {
      case DeviceType.WATCH:
        return baseSize * 0.7;
      case DeviceType.TABLET:
        return baseSize * 1.3;
      case DeviceType.TWO_IN_ONE:
        return baseSize * 1.2;
      default:
        return baseSize;
    }
  }

  /**
   * 获取适配后的间距
   */
  getAdaptiveSpacing(baseSpacing: number): number {
    switch (this.currentDeviceType) {
      case DeviceType.WATCH:
        return baseSpacing * 0.5;
      case DeviceType.TABLET:
        return baseSpacing * 1.5;
      case DeviceType.TWO_IN_ONE:
        return baseSpacing * 1.3;
      default:
        return baseSpacing;
    }
  }

  /**
   * 获取适配后的图片尺寸
   */
  getAdaptiveImageSize(baseSize: number): number {
    switch (this.currentDeviceType) {
      case DeviceType.WATCH:
        return baseSize * 0.4;
      case DeviceType.TABLET:
        return baseSize * 1.5;
      case DeviceType.TWO_IN_ONE:
        return baseSize * 1.3;
      default:
        return baseSize;
    }
  }

  /**
   * 判断是否为手表设备
   */
  isWatch(): boolean {
    return this.currentDeviceType === DeviceType.WATCH;
  }

  /**
   * 判断是否为大屏设备
   */
  isLargeScreen(): boolean {
    return this.currentDeviceType === DeviceType.TABLET || 
           this.currentDeviceType === DeviceType.TWO_IN_ONE;
  }

  /**
   * 获取列数（用于网格布局）
   */
  getGridColumns(): number {
    switch (this.currentDeviceType) {
      case DeviceType.WATCH:
        return 1;
      case DeviceType.TABLET:
        return 3;
      case DeviceType.TWO_IN_ONE:
        return 4;
      default:
        return 2;
    }
  }

  /**
   * 获取屏幕宽度
   */
  getScreenWidth(): number {
    return this.screenWidth;
  }

  /**
   * 获取屏幕高度
   */
  getScreenHeight(): number {
    return this.screenHeight;
  }
}
