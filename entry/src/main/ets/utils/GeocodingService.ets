import geoLocationManager from '@ohos.geoLocationManager';
import { BusinessError } from '@kit.BasicServicesKit';
import { DatabaseHelper } from './DatabaseHelper';
import { WidgetUtils } from '../widget/utils/WidgetUtils';

/**
 * 地理编码结果
 */
export interface GeocodeResult {
  /**
   * 完整地址
   */
  fullAddress: string;
  
  /**
   * 国家
   */
  country?: string;
  
  /**
   * 省份
   */
  province?: string;
  
  /**
   * 城市
   */
  city?: string;
  
  /**
   * 区县
   */
  district?: string;
  
  /**
   * 街道
   */
  street?: string;
  
  /**
   * 地标名称（如：西湖、断桥）
   */
  landmark?: string;
  
  /**
   * 简短描述（用于显示）
   */
  shortDescription: string;
}

/**
 * 地理编码服务
 * 负责GPS坐标与地址之间的转换
 */
export class GeocodingService {
  private static instance: GeocodingService | null = null;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): GeocodingService {
    if (!GeocodingService.instance) {
      GeocodingService.instance = new GeocodingService();
    }
    return GeocodingService.instance;
  }
  
  /**
   * 反向地理编码 - 将坐标转换为地址
   * @param latitude 纬度
   * @param longitude 经度
   * @returns 地理编码结果
   */
  async reverseGeocode(latitude: number, longitude: number): Promise<GeocodeResult | null> {
    console.info(`[GeocodingService] Reverse geocoding: ${latitude}, ${longitude}`);
    
    try {
      // 方法1：使用HarmonyOS系统API（推荐）
      const geoAddress = await this.reverseGeocodeBySystemAPI(latitude, longitude);
      if (geoAddress) {
        return geoAddress;
      }
      
      // 方法2：使用第三方地图API（如高德、百度）
      // const geoAddress = await this.reverseGeocodeByMapAPI(latitude, longitude);
      
      // 方法3：使用本地缓存或模拟数据
      return this.getMockGeocodeResult(latitude, longitude);
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[GeocodingService] Reverse geocoding failed: ${err.message}`);
      return this.getMockGeocodeResult(latitude, longitude);
    }
  }
  
  /**
   * 使用系统API进行反向地理编码
   */
  private async reverseGeocodeBySystemAPI(latitude: number, longitude: number): Promise<GeocodeResult | null> {
    try {
      const reverseGeocodeRequest: geoLocationManager.ReverseGeocodeRequest = {
        latitude: latitude,
        longitude: longitude,
        maxItems: 1,
        locale: 'zh'
      };
      
      const geoAddresses = await geoLocationManager.getAddressesFromLocation(reverseGeocodeRequest);
      
      if (geoAddresses && geoAddresses.length > 0) {
        const address = geoAddresses[0];
        
        // 构建完整地址
        const addressParts: string[] = [];
        if (address.countryName) addressParts.push(address.countryName);
        if (address.administrativeArea) addressParts.push(address.administrativeArea);
        if (address.locality) addressParts.push(address.locality);
        if (address.subLocality) addressParts.push(address.subLocality);
        if (address.thoroughfare) addressParts.push(address.thoroughfare);
        
        const fullAddress = addressParts.join('');
        
        // 构建简短描述
        const shortDesc = this.buildShortDescription(address);
        
        return {
          fullAddress: fullAddress || '未知位置',
          country: address.countryName,
          province: address.administrativeArea,
          city: address.locality,
          district: address.subLocality,
          street: address.thoroughfare,
          shortDescription: shortDesc
        };
      }
      
      return null;
      
    } catch (error) {
      console.warn('[GeocodingService] System API geocoding failed, using fallback');
      return null;
    }
  }
  
  /**
   * 构建简短描述
   */
  private buildShortDescription(address: geoLocationManager.GeoAddress): string {
    // 优先显示地标，其次是街道，最后是区县
    if (address.placeName) {
      return address.placeName;
    }
    
    const parts: string[] = [];
    if (address.locality) parts.push(address.locality);
    if (address.subLocality) parts.push(address.subLocality);
    if (address.thoroughfare) parts.push(address.thoroughfare);
    
    return parts.length > 0 ? parts.join(' · ') : '未知位置';
  }
  
  /**
   * 获取模拟地理编码结果（用于测试和降级）
   */
  private getMockGeocodeResult(latitude: number, longitude: number): GeocodeResult {
    // 基于坐标范围模拟不同地点
    // 杭州：纬度30.2-30.4，经度120.1-120.3
    
    if (latitude >= 30.2 && latitude <= 30.4 && longitude >= 120.1 && longitude <= 120.3) {
      // 西湖区域
      if (latitude >= 30.24 && latitude <= 30.26 && longitude >= 120.14 && longitude <= 120.16) {
        return {
          fullAddress: '浙江省杭州市西湖区断桥',
          province: '浙江省',
          city: '杭州市',
          district: '西湖区',
          landmark: '断桥',
          shortDescription: '西湖 · 断桥'
        };
      }
      
      // 宝石山区域
      if (latitude >= 30.25 && latitude <= 30.27 && longitude >= 120.15 && longitude <= 120.17) {
        return {
          fullAddress: '浙江省杭州市西湖区宝石山',
          province: '浙江省',
          city: '杭州市',
          district: '西湖区',
          landmark: '宝石山',
          shortDescription: '宝石山顶'
        };
      }
      
      // 河坊街区域
      if (latitude >= 30.24 && latitude <= 30.25 && longitude >= 120.17 && longitude <= 120.19) {
        return {
          fullAddress: '浙江省杭州市上城区河坊街',
          province: '浙江省',
          city: '杭州市',
          district: '上城区',
          landmark: '河坊街',
          shortDescription: '河坊街'
        };
      }
      
      // 默认杭州
      return {
        fullAddress: '浙江省杭州市',
        province: '浙江省',
        city: '杭州市',
        shortDescription: '杭州市'
      };
    }
    
    // 北京：纬度39.9-40.0，经度116.3-116.5
    if (latitude >= 39.9 && latitude <= 40.0 && longitude >= 116.3 && longitude <= 116.5) {
      return {
        fullAddress: '北京市',
        city: '北京市',
        shortDescription: '北京市'
      };
    }
    
    // 上海：纬度31.2-31.3，经度121.4-121.6
    if (latitude >= 31.2 && latitude <= 31.3 && longitude >= 121.4 && longitude <= 121.6) {
      return {
        fullAddress: '上海市',
        city: '上海市',
        shortDescription: '上海市'
      };
    }
    
    // 默认返回坐标
    return {
      fullAddress: `${latitude.toFixed(4)}, ${longitude.toFixed(4)}`,
      shortDescription: `${latitude.toFixed(2)}°N, ${longitude.toFixed(2)}°E`
    };
  }
  
  /**
   * 正向地理编码 - 将地址转换为坐标
   * @param address 地址字符串
   * @returns 坐标信息
   */
  async geocode(address: string): Promise<{ latitude: number; longitude: number } | null> {
    console.info(`[GeocodingService] Geocoding: ${address}`);
    
    try {
      const geocodeRequest: geoLocationManager.GeocodeRequest = {
        address: address,
        maxItems: 1,
        locale: 'zh'
      };
      
      const geoAddresses = await geoLocationManager.getLocationsFromAddress(geocodeRequest);
      
      if (geoAddresses && geoAddresses.length > 0) {
        const location = geoAddresses[0];
        return {
          latitude: location.latitude,
          longitude: location.longitude
        };
      }
      
      return null;
      
    } catch (error) {
      const err = error as BusinessError;
      console.error(`[GeocodingService] Geocoding failed: ${err.message}`);
      return null;
    }
  }
  
  /**
   * 获取地标名称
   * @param latitude 纬度
   * @param longitude 经度
   * @returns 地标名称
   */
  async getLandmarkName(latitude: number, longitude: number): Promise<string> {
    const result = await this.reverseGeocode(latitude, longitude);
    
    if (result) {
      // 优先返回地标，其次是简短描述
      return result.landmark || result.shortDescription;
    }
    
    return '未知位置';
  }
  
  // 距离计算功能已复用 DatabaseHelper.calculateDistance
  // 距离格式化功能已复用 WidgetUtils.formatDistance
}
