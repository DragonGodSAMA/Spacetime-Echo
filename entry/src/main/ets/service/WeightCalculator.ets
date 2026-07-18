import { MemoryModel } from '../model/MemoryModel';

/**
 * 权重计算工具类
 * 负责计算记忆的动态权重，让优质内容能跨越时间周期不断浮现
 */
export class WeightCalculator {
  /**
   * 计算基础权重
   * 公式：weight = (10 * qualityScore + 5 * uniquenessScore) * e^(-0.01 * 存在天数)
   * @param memory 记忆对象
   * @returns 基础权重值
   */
  static calculateBaseWeight(memory: MemoryModel): number {
    const now = Date.now();
    const ageInDays = (now - memory.createdAt) / (1000 * 60 * 60 * 24);
    
    // 时间衰减因子
    const timeDecay = Math.exp(-0.01 * ageInDays);
    
    // 质量评分贡献（0-100分，权重系数10）
    const qualityContribution = 10 * memory.qualityRating.aiScore;
    
    // 独特性评分贡献（0-100分，权重系数5）
    const uniquenessContribution = 5 * memory.qualityRating.uniquenessScore;
    
    // 基础权重
    const baseWeight = (qualityContribution + uniquenessContribution) * timeDecay;
    
    return baseWeight;
  }
  
  /**
   * 计算近7日互动加分
   * 公式：近7日互动加分 = 近7天内获得的点赞数 × 2 + 近7天内获得的感谢数 × 5
   * @param memory 记忆对象
   * @returns 互动加分值
   */
  static calculateInteractionBonus(memory: MemoryModel): number {
    const likeBonus = memory.interaction.likeCount7Days * 2;
    const thankBonus = memory.interaction.thankCount7Days * 5;
    
    return likeBonus + thankBonus;
  }
  
  /**
   * 计算回声触发加成
   * 如果记忆的埋藏日期恰好是"今天"的周年纪念日，权重临时提升50%
   * 如果当前天气与埋藏时天气一致，权重临时提升50%
   * @param memory 记忆对象
   * @param currentWeather 当前天气状况
   * @returns 回声触发加成倍数（1.0 = 无加成，1.5 = 50%加成，2.25 = 100%加成）
   */
  static calculateEchoBoost(memory: MemoryModel, currentWeather: string): number {
    let boostMultiplier = 1.0;
    
    // 检查是否在回声触发有效期内
    const now = Date.now();
    if (memory.interaction.echoBoostExpiry > now) {
      // 已经处于回声触发状态，返回1.5倍加成
      boostMultiplier *= 1.5;
    } else {
      // 检查是否是周年纪念日
      const isAnniversary = WeightCalculator.checkAnniversary(memory.createdAt, now);
      if (isAnniversary) {
        boostMultiplier *= 1.5;
      }
      
      // 检查天气是否匹配
      const isWeatherMatch = WeightCalculator.checkWeatherMatch(memory.weatherCondition, currentWeather);
      if (isWeatherMatch) {
        boostMultiplier *= 1.5;
      }
    }
    
    return boostMultiplier;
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
    
    // 标准化天气字符串（转小写，去除空格）
    const normalizedMemoryWeather = memoryWeather.toLowerCase().trim();
    const normalizedCurrentWeather = currentWeather.toLowerCase().trim();
    
    // 直接匹配
    if (normalizedMemoryWeather === normalizedCurrentWeather) {
      return true;
    }
    
    // 相似天气匹配（例如：'light_rain' 和 'rain'）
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
   * 计算最终权重
   * 综合考虑基础权重、互动加分、回声触发加成
   * @param memory 记忆对象
   * @param currentWeather 当前天气状况（可选）
   * @returns 最终权重值
   */
  static calculateFinalWeight(memory: MemoryModel, currentWeather: string = ''): number {
    // 计算基础权重
    const baseWeight = WeightCalculator.calculateBaseWeight(memory);
    
    // 计算互动加分
    const interactionBonus = WeightCalculator.calculateInteractionBonus(memory);
    
    // 计算回声触发加成
    const echoBoost = WeightCalculator.calculateEchoBoost(memory, currentWeather);
    
    // 最终权重 = (基础权重 + 互动加分) × 回声触发加成
    const finalWeight = (baseWeight + interactionBonus) * echoBoost;
    
    return finalWeight;
  }
  
  /**
   * 批量更新记忆权重
   * @param memories 记忆数组
   * @param currentWeather 当前天气状况（可选）
   * @returns 更新后的记忆数组
   */
  static updateWeights(memories: MemoryModel[], currentWeather: string = ''): MemoryModel[] {
    const now = Date.now();
    
    for (let i = 0; i < memories.length; i++) {
      const memory = memories[i];
      // 计算最终权重
      const newWeight = WeightCalculator.calculateFinalWeight(memory, currentWeather);
      
      // 更新权重
      memory.interaction.dynamicWeight = newWeight;
      
      // 检查是否需要设置回声触发过期时间
      const echoBoost = WeightCalculator.calculateEchoBoost(memory, currentWeather);
      if (echoBoost > 1.0 && memory.interaction.echoBoostExpiry <= now) {
        // 设置24小时后过期
        memory.interaction.echoBoostExpiry = now + (24 * 60 * 60 * 1000);
      }
    }
    
    // 按权重降序排序
    memories.sort((a, b) => b.interaction.dynamicWeight - a.interaction.dynamicWeight);
    
    return memories;
  }
}

/**
 * 互动记录接口
 */
export interface InteractionRecord {
  timestamp: number;
  type: 'like' | 'thank';
}

/**
 * 近7日互动数据接口
 */
export interface RecentInteractionsResult {
  likeCount7Days: number;
  thankCount7Days: number;
}

/**
 * 计算近7日互动数据的辅助函数
 */
export function calculateRecentInteractions(
  memory: MemoryModel,
  interactionRecords: InteractionRecord[]
): RecentInteractionsResult {
  const now = Date.now();
  const sevenDaysAgo = now - (7 * 24 * 60 * 60 * 1000);
  
  let likeCount7Days = 0;
  let thankCount7Days = 0;
  
  for (let i = 0; i < interactionRecords.length; i++) {
    const record = interactionRecords[i];
    // 只统计近7日的记录
    if (record.timestamp >= sevenDaysAgo) {
      if (record.type === 'like') {
        likeCount7Days++;
      } else if (record.type === 'thank') {
        thankCount7Days++;
      }
    }
  }
  
  const result: RecentInteractionsResult = {
    likeCount7Days: likeCount7Days,
    thankCount7Days: thankCount7Days
  };
  
  return result;
}
