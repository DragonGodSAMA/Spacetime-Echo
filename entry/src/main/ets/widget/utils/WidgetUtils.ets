import { MemoryModel, MemoryType } from '../../model/MemoryModel';
import { 
  WidgetMemoryData, 
  WidgetDisplayData, 
  WidgetState, 
  WidgetConfig,
  DEFAULT_WIDGET_CONFIG 
} from '../model/WidgetDataModel';
import { MemoryDatabase } from '../../database/MemoryDatabase';
import geoLocationManager from '@ohos.geoLocationManager';
import { BusinessError } from '@ohos.base';

/**
 * 位置信息接口
 */
interface LocationInfo {
  latitude: number;
  longitude: number;
}

/**
 * 附近记忆信息接口
 */
interface NearbyMemoryInfo {
  memory: MemoryModel;
  distance: number;
}

/**
 * 卡片工具类
 * 提供卡片数据获取、距离计算等功能
 */
export class WidgetUtils {
  private static instance: WidgetUtils | null = null;
  private database: MemoryDatabase | null = null;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): WidgetUtils {
    if (WidgetUtils.instance === null) {
      WidgetUtils.instance = new WidgetUtils();
    }
    return WidgetUtils.instance;
  }
  
  /**
   * 初始化数据库
   */
  async initialize(context: Context): Promise<void> {
    if (this.database === null) {
      this.database = MemoryDatabase.getInstance(context);
      await this.database.initialize();
    }
  }
  
  /**
   * 获取当前用户位置
   * @returns 经纬度坐标，失败返回null
   */
  async getCurrentLocation(): Promise<LocationInfo | null> {
    try {
      // 请求位置权限
      // 注意：卡片环境下可能需要特殊处理权限
      
      // 获取位置缓存（最近一次定位结果）
      const locationChange = await this.getLastKnownLocation();
      if (locationChange !== null) {
        const locationInfo: LocationInfo = {
          latitude: locationChange.latitude,
          longitude: locationChange.longitude
        };
        return locationInfo;
      }
      
      return null;
    } catch (error) {
      console.error('[WidgetUtils] Get current location failed:', error);
      return null;
    }
  }
  
  /**
   * 获取最后一次已知位置
   */
  private async getLastKnownLocation(): Promise<geoLocationManager.Location | null> {
    try {
      const location = geoLocationManager.getLastLocation();
      return location;
    } catch (error) {
      const err = error as BusinessError;
      console.error('[WidgetUtils] Get last known location failed:', err.message);
      return null;
    }
  }
  
  /**
   * 计算两点之间的距离（米）
   * 使用Haversine公式
   */
  calculateDistance(
    lat1: number, 
    lon1: number, 
    lat2: number, 
    lon2: number
  ): number {
    const R = 6371000; // 地球半径（米）
    
    const dLat = this.toRadians(lat2 - lat1);
    const dLon = this.toRadians(lon2 - lon1);
    
    const a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
              Math.cos(this.toRadians(lat1)) * Math.cos(this.toRadians(lat2)) *
              Math.sin(dLon / 2) * Math.sin(dLon / 2);
    
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    
    return R * c;
  }
  
  /**
   * 角度转弧度
   */
  private toRadians(degrees: number): number {
    return degrees * (Math.PI / 180);
  }
  
  /**
   * 获取附近权重最高的记忆
   * @param userLat 用户纬度
   * @param userLon 用户经度
   * @param radius 搜索半径（米）
   * @returns 附近权重最高的记忆，无则返回null
   */
  async getNearestTopMemory(
    userLat: number, 
    userLon: number, 
    radius: number = DEFAULT_WIDGET_CONFIG.searchRadius
  ): Promise<WidgetMemoryData | null> {
    if (this.database === null) {
      console.error('[WidgetUtils] Database not initialized');
      return null;
    }
    
    try {
      // 获取所有记忆
      const allMemories = await this.database.getAllMemories();
      
      if (allMemories.length === 0) {
        return null;
      }
      
      // 筛选范围内的记忆
      const nearbyMemories: NearbyMemoryInfo[] = [];
      
      for (const memory of allMemories) {
        const distance = this.calculateDistance(
          userLat, 
          userLon, 
          memory.location.latitude, 
          memory.location.longitude
        );
        
        if (distance <= radius) {
          const nearbyInfo: NearbyMemoryInfo = {
            memory: memory,
            distance: distance
          };
          nearbyMemories.push(nearbyInfo);
        }
      }
      
      if (nearbyMemories.length === 0) {
        return null;
      }
      
      // 按权重排序，取权重最高的
      nearbyMemories.sort((a: NearbyMemoryInfo, b: NearbyMemoryInfo) => {
        return b.memory.interaction.dynamicWeight - a.memory.interaction.dynamicWeight;
      });
      
      const topMemory = nearbyMemories[0];
      
      // 转换为卡片数据
      return this.convertToWidgetData(topMemory.memory, topMemory.distance);
    } catch (error) {
      console.error('[WidgetUtils] Get nearest top memory failed:', error);
      return null;
    }
  }
  
  /**
   * 转换记忆模型为卡片数据
   */
  private convertToWidgetData(memory: MemoryModel, distance: number): WidgetMemoryData {
    // 截取摘要（最多30字）
    const summary = memory.description.length > DEFAULT_WIDGET_CONFIG.maxSummaryLength
      ? memory.description.substring(0, DEFAULT_WIDGET_CONFIG.maxSummaryLength) + '...'
      : memory.description;
    
    // 格式化埋藏时间
    const date = new Date(memory.createdAt);
    const buriedTime = `${date.getFullYear()}年${date.getMonth() + 1}月`;
    
    // 判断是否有图片和语音
    const hasImage = memory.imagePath !== null && memory.imagePath.length > 0;
    const hasVoice = memory.voicePath !== null && memory.voicePath.length > 0;
    
    // 获取记忆类型字符串
    const memoryTypeStr = this.getMemoryTypeString(memory.qualityRating.memoryType);
    
    return {
      memoryId: memory.id,
      summary: summary,
      distance: Math.round(distance),
      buriedTime: buriedTime,
      weight: memory.interaction.dynamicWeight,
      memoryType: memoryTypeStr,
      longitude: memory.location.longitude,
      latitude: memory.location.latitude,
      hasImage: hasImage,
      hasVoice: hasVoice
    };
  }
  
  /**
   * 获取记忆类型字符串
   */
  private getMemoryTypeString(memoryType: MemoryType): string {
    switch (memoryType) {
      case MemoryType.EPIC:
        return 'epic';
      case MemoryType.COMMON:
        return 'common';
      case MemoryType.PENDING:
        return 'pending';
      default:
        return 'pending';
    }
  }
  
  /**
   * 获取卡片显示数据
   * @param context 应用上下文
   * @returns 卡片显示数据
   */
  async getWidgetDisplayData(context: Context): Promise<WidgetDisplayData> {
    try {
      // 初始化数据库
      await this.initialize(context);
      
      // 获取当前位置
      const location = await this.getCurrentLocation();
      
      if (location === null) {
        const displayData: WidgetDisplayData = {
          state: WidgetState.LOCATING,
          lastUpdateTime: Date.now()
        };
        return displayData;
      }
      
      // 获取附近权重最高的记忆
      const memoryData = await this.getNearestTopMemory(
        location.latitude, 
        location.longitude
      );
      
      if (memoryData === null) {
        const displayData: WidgetDisplayData = {
          state: WidgetState.NO_DATA,
          lastUpdateTime: Date.now()
        };
        return displayData;
      }
      
      const displayData: WidgetDisplayData = {
        state: WidgetState.HAS_DATA,
        memory: memoryData,
        lastUpdateTime: Date.now()
      };
      return displayData;
    } catch (error) {
      console.error('[WidgetUtils] Get widget display data failed:', error);
      const displayData: WidgetDisplayData = {
        state: WidgetState.ERROR,
        errorMessage: '获取数据失败',
        lastUpdateTime: Date.now()
      };
      return displayData;
    }
  }
  
  /**
   * 格式化距离显示
   * @param distance 距离（米）
   * @returns 格式化的距离字符串
   */
  formatDistance(distance: number): string {
    if (distance < 1000) {
      return `距离你 ${distance} 米`;
    } else {
      const km = (distance / 1000).toFixed(1);
      return `距离你 ${km} 公里`;
    }
  }
  
  /**
   * 获取记忆类型图标
   */
  getMemoryTypeIcon(memoryType: string): string {
    switch (memoryType) {
      case 'epic':
        return '⭐';
      case 'common':
        return '📍';
      default:
        return '📝';
    }
  }
  
  /**
   * 获取记忆类型名称
   */
  getMemoryTypeName(memoryType: string): string {
    switch (memoryType) {
      case 'epic':
        return '史诗记忆';
      case 'common':
        return '普通记忆';
      default:
        return '待定记忆';
    }
  }
}
