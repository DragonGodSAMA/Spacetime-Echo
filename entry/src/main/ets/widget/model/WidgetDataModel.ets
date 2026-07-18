/**
 * 卡片数据模型
 * 用于卡片展示的记忆数据
 */
export interface WidgetMemoryData {
  /**
   * 记忆ID
   */
  memoryId: string;
  
  /**
   * 记忆摘要（最多30字）
   */
  summary: string;
  
  /**
   * 距离用户的距离（米）
   */
  distance: number;
  
  /**
   * 埋藏时间（格式：YYYY年M月）
   */
  buriedTime: string;
  
  /**
   * 记忆权重
   */
  weight: number;
  
  /**
   * 记忆类型
   */
  memoryType: string;
  
  /**
   * 经度
   */
  longitude: number;
  
  /**
   * 纬度
   */
  latitude: number;
  
  /**
   * 是否有图片
   */
  hasImage: boolean;
  
  /**
   * 是否有语音
   */
  hasVoice: boolean;
}

/**
 * 卡片状态
 */
export enum WidgetState {
  /**
   * 正在加载
   */
  LOADING = 'loading',
  
  /**
   * 有数据
   */
  HAS_DATA = 'has_data',
  
  /**
   * 无数据（附近无记忆）
   */
  NO_DATA = 'no_data',
  
  /**
   * 定位中
   */
  LOCATING = 'locating',
  
  /**
   * 错误
   */
  ERROR = 'error'
}

/**
 * 卡片显示数据
 */
export interface WidgetDisplayData {
  /**
   * 卡片状态
   */
  state: WidgetState;
  
  /**
   * 记忆数据（当状态为HAS_DATA时有值）
   */
  memory?: WidgetMemoryData;
  
  /**
   * 错误信息（当状态为ERROR时有值）
   */
  errorMessage?: string;
  
  /**
   * 最后更新时间
   */
  lastUpdateTime: number;
}

/**
 * 卡片尺寸类型
 */
export enum WidgetDimension {
  /**
   * 2x2 小卡片
   */
  SMALL = '2*2',
  
  /**
   * 4x4 大卡片
   */
  LARGE = '4*4'
}

/**
 * 卡片配置
 */
export interface WidgetConfig {
  /**
   * 搜索半径（米）
   */
  searchRadius: number;
  
  /**
   * 刷新间隔（分钟）
   */
  refreshInterval: number;
  
  /**
   * 最大摘要长度
   */
  maxSummaryLength: number;
}

/**
 * 默认卡片配置
 */
export const DEFAULT_WIDGET_CONFIG: WidgetConfig = {
  searchRadius: 500, // 500米
  refreshInterval: 30, // 30分钟
  maxSummaryLength: 30 // 30字
};
