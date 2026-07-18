import { MemoryModel } from '../model/MemoryModel';

/**
 * 回声触发类型
 */
export enum EchoTriggerType {
  ANNIVERSARY = 'anniversary',  // 周年纪念日
  WEATHER_MATCH = 'weather_match',  // 天气匹配
  BOTH = 'both'  // 两者同时触发
}

/**
 * 回声触发结果
 */
export interface EchoTriggerResult {
  isTriggered: boolean;
  triggerType: EchoTriggerType | null;
  boostMultiplier: number;
  expiryTime: number;
  reason: string;
}

/**
 * 批量检测返回项
 */
export interface EchoTriggerBatchItem {
  memory: MemoryModel;
  triggerResult: EchoTriggerResult;
}

/**
 * 周年纪念日信息
 */
export interface AnniversaryInfo {
  date: Date;
  years: number;
  daysUntil: number;
}

/**
 * 通知内容
 */
export interface NotificationContent {
  title: string;
  body: string;
}

/**
 * 回声触发机制检测器
 * 负责检测记忆是否满足回声触发条件
 */
export class EchoTriggerDetector {
  /**
   * 检测单条记忆的回声触发状态
   * @param memory 记忆对象
   * @param currentWeather 当前天气状况
   * @returns 回声触发结果
   */
  static detect(memory: MemoryModel, currentWeather: string = ''): EchoTriggerResult {
    const now = Date.now();
    
    // 检查是否已在回声触发有效期内
    if (memory.interaction.echoBoostExpiry > now) {
      const result: EchoTriggerResult = {
        isTriggered: true,
        triggerType: null,  // 已触发，但不知道具体类型
        boostMultiplier: 1.5,
        expiryTime: memory.interaction.echoBoostExpiry,
        reason: '回声触发状态持续中'
      };
      return result;
    }
    
    // 检查周年纪念日
    const isAnniversary = EchoTriggerDetector.checkAnniversary(memory.createdAt, now);
    
    // 检查天气匹配
    const isWeatherMatch = EchoTriggerDetector.checkWeatherMatch(memory.weatherCondition, currentWeather);
    
    // 确定触发类型和加成倍数
    let triggerType: EchoTriggerType | null = null;
    let boostMultiplier = 1.0;
    let reason = '';
    
    if (isAnniversary && isWeatherMatch) {
      triggerType = EchoTriggerType.BOTH;
      boostMultiplier = 2.25;  // 1.5 × 1.5 = 2.25
      reason = '周年纪念日 + 天气匹配，双重回声触发！';
    } else if (isAnniversary) {
      triggerType = EchoTriggerType.ANNIVERSARY;
      boostMultiplier = 1.5;
      reason = '周年纪念日回声触发';
    } else if (isWeatherMatch) {
      triggerType = EchoTriggerType.WEATHER_MATCH;
      boostMultiplier = 1.5;
      reason = '天气匹配回声触发';
    }
    
    // 计算过期时间（24小时后）
    const expiryTime = boostMultiplier > 1.0 ? now + (24 * 60 * 60 * 1000) : 0;
    
    const result: EchoTriggerResult = {
      isTriggered: boostMultiplier > 1.0,
      triggerType: triggerType,
      boostMultiplier: boostMultiplier,
      expiryTime: expiryTime,
      reason: reason
    };
    
    return result;
  }
  
  /**
   * 批量检测记忆的回声触发状态
   * @param memories 记忆数组
   * @param currentWeather 当前天气状况
   * @returns 触发的记忆数组（包含触发结果）
   */
  static detectBatch(
    memories: MemoryModel[],
    currentWeather: string = ''
  ): EchoTriggerBatchItem[] {
    const results: EchoTriggerBatchItem[] = [];
    
    for (let i = 0; i < memories.length; i++) {
      const memory = memories[i];
      const triggerResult = EchoTriggerDetector.detect(memory, currentWeather);
      
      // 只返回触发的记忆
      if (triggerResult.isTriggered) {
        results.push({ memory: memory, triggerResult: triggerResult });
      }
    }
    
    // 按加成倍数降序排序（双重触发优先）
    results.sort((a, b) => b.triggerResult.boostMultiplier - a.triggerResult.boostMultiplier);
    
    return results;
  }
  
  /**
   * 检查是否是周年纪念日
   * @param createdAt 创建时间戳
   * @param now 当前时间戳
   * @returns 是否是周年纪念日
   */
  private static checkAnniversary(createdAt: number, now: number): boolean {
    const createdDate = new Date(createdAt);
    const currentDate = new Date(now);
    
    // 检查月和日是否相同
    const isSameMonth = createdDate.getMonth() === currentDate.getMonth();
    const isSameDay = createdDate.getDate() === currentDate.getDate();
    
    // 检查是否至少相隔一年
    const yearDiff = currentDate.getFullYear() - createdDate.getFullYear();
    const isAtLeastOneYear = yearDiff >= 1;
    
    return isSameMonth && isSameDay && isAtLeastOneYear;
  }
  
  /**
   * 检查天气是否匹配
   * @param memoryWeather 记忆中的天气
   * @param currentWeather 当前天气
   * @returns 天气是否匹配
   */
  private static checkWeatherMatch(memoryWeather: string, currentWeather: string): boolean {
    if (!memoryWeather || !currentWeather) {
      return false;
    }
    
    // 标准化天气字符串
    const normalizedMemoryWeather = memoryWeather.toLowerCase().trim();
    const normalizedCurrentWeather = currentWeather.toLowerCase().trim();
    
    // 直接匹配
    if (normalizedMemoryWeather === normalizedCurrentWeather) {
      return true;
    }
    
    // 相似天气匹配
    const sunnyList = ['sunny', 'clear', 'fair'];
    const cloudyList = ['cloudy', 'overcast', 'partly_cloudy'];
    const rainyList = ['rain', 'rainy', 'light_rain', 'heavy_rain', 'shower'];
    const snowyList = ['snow', 'snowy', 'light_snow', 'heavy_snow'];
    const foggyList = ['fog', 'foggy', 'mist', 'haze'];
    const windyList = ['wind', 'windy', 'gale'];
    
    const weatherCategories = [sunnyList, cloudyList, rainyList, snowyList, foggyList, windyList];
    
    for (let i = 0; i < weatherCategories.length; i++) {
      const categoryList = weatherCategories[i];
      const memoryInCategory = categoryList.includes(normalizedMemoryWeather);
      const currentInCategory = categoryList.includes(normalizedCurrentWeather);
      
      if (memoryInCategory && currentInCategory) {
        return true;
      }
    }
    
    return false;
  }
  
  /**
   * 获取即将到来的周年纪念日
   * @param memory 记忆对象
   * @param daysAhead 提前多少天预警（默认30天）
   * @returns 即将到来的周年纪念日数组
   */
  static getUpcomingAnniversaries(
    memory: MemoryModel,
    daysAhead: number = 30
  ): AnniversaryInfo[] {
    const now = new Date();
    const createdDate = new Date(memory.createdAt);
    const anniversaries: AnniversaryInfo[] = [];
    
    // 计算未来几年内的周年纪念日
    for (let years = 1; years <= 10; years++) {
      const anniversaryDate = new Date(
        now.getFullYear(),
        createdDate.getMonth(),
        createdDate.getDate()
      );
      
      // 如果今年的纪念日已过，计算明年的
      if (anniversaryDate < now) {
        anniversaryDate.setFullYear(now.getFullYear() + 1);
      }
      
      const daysUntil = Math.ceil((anniversaryDate.getTime() - now.getTime()) / (1000 * 60 * 60 * 24));
      
      // 只返回指定天数内的纪念日
      if (daysUntil <= daysAhead && daysUntil >= 0) {
        const anniversaryInfo: AnniversaryInfo = {
          date: anniversaryDate,
          years: years,
          daysUntil: daysUntil
        };
        anniversaries.push(anniversaryInfo);
      }
    }
    
    return anniversaries;
  }
  
  /**
   * 生成回声触发通知内容
   * @param memory 记忆对象
   * @param triggerResult 触发结果
   * @returns 通知内容
   */
  static generateNotificationContent(
    memory: MemoryModel,
    triggerResult: EchoTriggerResult
  ): NotificationContent {
    const createdDate = new Date(memory.createdAt);
    const now = new Date();
    const years = now.getFullYear() - createdDate.getFullYear();
    
    let title = '';
    let body = '';
    
    if (triggerResult.triggerType === EchoTriggerType.ANNIVERSARY) {
      title = `🔔 ${years}周年回声`;
      body = `"${memory.description.substring(0, 30)}..." 在${years}年前的今天埋下，时空回响已激活！`;
    } else if (triggerResult.triggerType === EchoTriggerType.WEATHER_MATCH) {
      title = `🌧️ 天气回声`;
      body = `当前天气与"${memory.description.substring(0, 30)}..."埋藏时相同，时空回响已激活！`;
    } else if (triggerResult.triggerType === EchoTriggerType.BOTH) {
      title = `✨ 双重回声触发！`;
      body = `"${memory.description.substring(0, 30)}..." 迎来${years}周年纪念日，且天气完美匹配！权重大幅提升！`;
    } else {
      title = `时空回声`;
      body = `记忆"${memory.description.substring(0, 30)}..."的回声触发状态持续中`;
    }
    
    const result: NotificationContent = {
      title: title,
      body: body
    };
    
    return result;
  }
}
