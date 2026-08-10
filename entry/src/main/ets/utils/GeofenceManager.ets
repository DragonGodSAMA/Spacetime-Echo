import geoLocationManager from '@ohos.geoLocationManager';
import { BusinessError } from '@kit.BasicServicesKit';
import { MemoryModel } from '../model/MemoryModel';
import { DatabaseHelper } from './DatabaseHelper';

/**
 * 地理围栏配置
 */
export interface GeofenceConfig {
  /**
   * 触发半径（米）
   */
  radius: number;
  
  /**
   * 最小触发间隔（毫秒），防止频繁触发
   */
  minTriggerInterval: number;
  
  /**
   * GPS精度阈值（米），低于此精度的定位将被忽略
   */
  accuracyThreshold: number;
}

/**
 * 地理围栏事件
 */
export interface GeofenceEvent {
  /**
   * 记忆ID
   */
  memoryId: string;
  
  /**
   * 记忆标题
   */
  memoryTitle: string;
  
  /**
   * 距离（米）
   */
  distance: number;
  
  /**
   * 事件类型
   */
  eventType: 'enter' | 'exit';
  
  /**
   * 时间戳
   */
  timestamp: number;
}

/**
 * 默认配置
 */
const DEFAULT_GEOFENCE_CONFIG: GeofenceConfig = {
  radius: 30, // 30米触发半径
  minTriggerInterval: 60000, // 1分钟最小触发间隔
  accuracyThreshold: 50 // GPS精度阈值50米
};

/**
 * 地理围栏管理器
 * 负责监控用户位置，当接近记忆点时触发事件
 */
export class GeofenceManager {
  private static instance: GeofenceManager | null = null;
  
  private config: GeofenceConfig;
  private locationChangeCallback: number | null = null;
  private memories: MemoryModel[] = [];
  private lastTriggerTimes: Map<string, number> = new Map();
  private eventCallback: ((event: GeofenceEvent) => void) | null = null;
  private isMonitoring: boolean = false;
  
  private constructor(config: GeofenceConfig = DEFAULT_GEOFENCE_CONFIG) {
    this.config = config;
  }
  
  /**
   * 获取单例实例
   */
  static getInstance(config?: GeofenceConfig): GeofenceManager {
    if (!GeofenceManager.instance) {
      GeofenceManager.instance = new GeofenceManager(config);
    }
    return GeofenceManager.instance;
  }
  
  /**
   * 设置记忆点列表
   * @param memories 记忆点列表
   */
  setMemories(memories: MemoryModel[]): void {
    this.memories = memories;
    console.info(`[GeofenceManager] Set ${memories.length} memories for monitoring`);
  }
  
  /**
   * 开始监控
   * @param callback 触发回调
   */
  async startMonitoring(callback: (event: GeofenceEvent) => void): Promise<boolean> {
    if (this.isMonitoring) {
      console.warn('[GeofenceManager] Already monitoring');
      return true;
    }
    
    this.eventCallback = callback;
    
    try {
      // 请求位置权限
      // 注意：权限请求应在UI层完成，这里假设权限已授予
      
      // 创建位置变化监听
      const locationChangeRequest: geoLocationManager.LocationRequest = {
        priority: geoLocationManager.LocationRequestPriority.FIXED_ACCURACY,
        scenario: geoLocationManager.LocationRequestScenario.NAVIGATION,
        timeInterval: 5, // 每5秒更新一次
        distanceInterval: 10, // 每移动10米更新一次
        maxAccuracy: this.config.accuracyThreshold
      };
      
      this.locationChangeCallback = geoLocationManager.on('locationChange', locationChangeRequest, 
        (location: geoLocationManager.Location) => {
          this.handleLocationUpdate(location);
        }
      );
      
      this.isMonitoring = true;
      console.info('[GeofenceManager] Started monitoring');
      return true;
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[GeofenceManager] Failed to start monitoring: ${err.message}`);
      return false;
    }
  }
  
  /**
   * 停止监控
   */
  stopMonitoring(): void {
    if (!this.isMonitoring) {
      return;
    }
    
    if (this.locationChangeCallback !== null) {
      geoLocationManager.off('locationChange', this.locationChangeCallback);
      this.locationChangeCallback = null;
    }
    
    this.isMonitoring = false;
    this.eventCallback = null;
    console.info('[GeofenceManager] Stopped monitoring');
  }
  
  /**
   * 处理位置更新
   */
  private handleLocationUpdate(location: geoLocationManager.Location): void {
    // 检查GPS精度
    if (location.accuracy && location.accuracy > this.config.accuracyThreshold) {
      console.warn(`[GeofenceManager] GPS accuracy too low: ${location.accuracy}m, ignoring`);
      return;
    }
    
    const currentLat = location.latitude;
    const currentLon = location.longitude;
    const currentTime = Date.now();
    
    // 遍历所有记忆点，检查是否在范围内
    for (const memory of this.memories) {
      const distance = DatabaseHelper.calculateDistance(
        currentLat, currentLon,
        memory.location.latitude, memory.location.longitude
      );
      
      // 检查是否在触发半径内
      if (distance <= this.config.radius) {
        // 检查是否在最小触发间隔内
        const lastTriggerTime = this.lastTriggerTimes.get(memory.id) || 0;
        if (currentTime - lastTriggerTime < this.config.minTriggerInterval) {
          console.info(`[GeofenceManager] Memory ${memory.id} triggered too recently, skipping`);
          continue;
        }
        
        // 触发事件
        const event: GeofenceEvent = {
          memoryId: memory.id,
          memoryTitle: memory.title,
          distance: distance,
          eventType: 'enter',
          timestamp: currentTime
        };
        
        this.lastTriggerTimes.set(memory.id, currentTime);
        
        if (this.eventCallback) {
          this.eventCallback(event);
        }
        
        console.info(`[GeofenceManager] Triggered geofence for memory: ${memory.title}, distance: ${distance.toFixed(2)}m`);
      }
    }
  }
  
  
  /**
   * 检查特定记忆点是否在范围内
   * @param memory 记忆点
   * @param currentLat 当前纬度
   * @param currentLon 当前经度
   * @returns 是否在范围内
   */
  isMemoryInRange(memory: MemoryModel, currentLat: number, currentLon: number): boolean {
    const distance = DatabaseHelper.calculateDistance(
      currentLat, currentLon,
      memory.location.latitude, memory.location.longitude
    );
    return distance <= this.config.radius;
  }
  
  /**
   * 获取当前监控状态
   */
  getMonitoringStatus(): boolean {
    return this.isMonitoring;
  }
  
  /**
   * 清除所有触发记录
   */
  clearTriggerRecords(): void {
    this.lastTriggerTimes.clear();
    console.info('[GeofenceManager] Cleared all trigger records');
  }
}
