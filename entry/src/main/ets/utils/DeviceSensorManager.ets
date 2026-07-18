import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AROrientation, ARPosition } from '../model/ARPoseModel';

/**
 * 设备传感器数据
 */
export interface DeviceSensorData {
  /**
   * 设备姿态
   */
  orientation: AROrientation;
  
  /**
   * 设备位置（如果有GPS）
   */
  position?: ARPosition;
  
  /**
   * 时间戳
   */
  timestamp: number;
}

/**
 * 设备传感器管理类
 * 负责订阅和管理设备的方向、陀螺仪等传感器数据
 */
export class DeviceSensorManager {
  private isSubscribed: boolean = false;
  private orientationCallback: ((data: DeviceSensorData) => void) | null = null;
  private lastSensorData: DeviceSensorData | null = null;
  
  /**
   * 订阅设备方向传感器
   * @param callback 传感器数据回调
   * @param interval 采样间隔（毫秒，默认100ms）
   */
  subscribeOrientation(callback: (data: DeviceSensorData) => void, interval: number = 100): void {
    if (this.isSubscribed) {
      console.warn('[SensorManager] Already subscribed');
      return;
    }
    
    this.orientationCallback = callback;
    
    try {
      // 订阅方向传感器（ORIENTATION）
      sensor.on(sensor.SensorId.ORIENTATION, (data: sensor.OrientationResponse) => {
        const sensorData: DeviceSensorData = {
          orientation: {
            // pitch: 设备绕X轴旋转的角度（-180 ~ 180）
            // 注意：HarmonyOS的方向传感器返回的alpha是方位角，beta是俯仰角，gamma是翻滚角
            pitch: data.beta ?? 0,
            // roll: 设备绕Y轴旋转的角度（-90 ~ 90）
            roll: data.gamma ?? 0,
            // yaw: 设备绕Z轴旋转的角度（0 ~ 360）
            yaw: data.alpha ?? 0
          },
          timestamp: Date.now()
        };
        
        this.lastSensorData = sensorData;
        
        if (this.orientationCallback) {
          this.orientationCallback(sensorData);
        }
      }, {
        interval: interval * 1000000 // 转换为纳秒
      });
      
      this.isSubscribed = true;
      console.info('[SensorManager] Subscribed to orientation sensor');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[SensorManager] Failed to subscribe orientation: ${err.code} - ${err.message}`);
    }
  }
  
  /**
   * 取消订阅设备方向传感器
   */
  unsubscribeOrientation(): void {
    if (!this.isSubscribed) {
      return;
    }
    
    try {
      sensor.off(sensor.SensorId.ORIENTATION);
      this.isSubscribed = false;
      this.orientationCallback = null;
      console.info('[SensorManager] Unsubscribed from orientation sensor');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[SensorManager] Failed to unsubscribe: ${err.code} - ${err.message}`);
    }
  }
  
  /**
   * 获取最后一次传感器数据
   */
  getLastSensorData(): DeviceSensorData | null {
    return this.lastSensorData;
  }
  
  /**
   * 检查传感器是否可用
   */
  static async isSensorAvailable(): Promise<boolean> {
    try {
      const sensors = await sensor.getSensorList();
      const hasOrientation = sensors.some((s) => s.sensorId === sensor.SensorId.ORIENTATION);
      console.info(`[SensorManager] Orientation sensor available: ${hasOrientation}`);
      return hasOrientation;
    } catch (error) {
      console.error('[SensorManager] Failed to check sensor availability:', error);
      return false;
    }
  }
  
  /**
   * 获取当前设备姿态
   */
  getCurrentOrientation(): AROrientation | null {
    if (!this.lastSensorData) {
      return null;
    }
    return this.lastSensorData.orientation;
  }
}
