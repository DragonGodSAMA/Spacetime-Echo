import { MemoryModel, MemoryType, GPSLocation, SpatialAnchor, QualityRating, InteractionInfo } from '../model/MemoryModel';

/**
 * 验证结果接口
 */
export interface ValidationResult {
  valid: boolean;
  errors: string[];
}

/**
 * 批量验证结果接口
 */
export interface BatchValidationResult {
  valid: MemoryModel[];
  invalid: MemoryModel[];
  errors: string[];
}

/**
 * 批量验证统计结果接口
 */
export interface ValidationStats {
  valid: number;
  invalid: number;
  errors: Map<string, string[]>;
}

/**
 * 数据库工具类
 * 提供UUID生成、数据验证、默认值设置等功能
 */
export class DatabaseHelper {
  /**
   * 生成UUID
   * @returns string UUID字符串
   */
  static generateUUID(): string {
    const timestamp = Date.now().toString(36);
    const randomStr = Math.random().toString(36).substring(2, 15);
    const randomStr2 = Math.random().toString(36).substring(2, 15);
    return `${timestamp}-${randomStr}-${randomStr2}`;
  }
  
  /**
   * 验证GPS坐标是否有效
   * @param latitude 纬度
   * @param longitude 经度
   * @returns boolean 是否有效
   */
  static isValidGPS(latitude: number, longitude: number): boolean {
    return latitude >= -90 && latitude <= 90 &&
           longitude >= -180 && longitude <= 180;
  }
  
  /**
   * 验证角度是否有效
   * @param pitch 俯仰角
   * @param roll 滚转角
   * @param yaw 偏航角
   * @returns boolean 是否有效
   */
  static isValidAngles(pitch: number, roll: number, yaw: number): boolean {
    return pitch >= -90 && pitch <= 90 &&
           roll >= -180 && roll <= 180 &&
           yaw >= 0 && yaw <= 360;
  }
  
  /**
   * 验证评分是否有效
   * @param score 评分值
   * @returns boolean 是否有效
   */
  static isValidScore(score: number): boolean {
    return score >= 0 && score <= 100;
  }
  
  /**
   * 创建默认的空间锚定信息
   * @returns SpatialAnchor 默认空间锚定
   */
  static createDefaultSpatialAnchor(): SpatialAnchor {
    return {
      pitch: 0,
      roll: 0,
      yaw: 0,
      featurePoints: []
    };
  }
  
  /**
   * 创建默认的质量评分
   * @returns QualityRating 默认质量评分
   */
  static createDefaultQualityRating(): QualityRating {
    return {
      aiScore: 50,
      uniquenessScore: 50,
      memoryType: MemoryType.PENDING
    };
  }
  
  /**
   * 创建默认的互动信息
   * @returns InteractionInfo 默认互动信息
   */
  static createDefaultInteraction(): InteractionInfo {
    return {
      likeCount: 0,
      thankCount: 0,
      dynamicWeight: 1.0,
      likeCount7Days: 0,
      thankCount7Days: 0,
      echoBoostExpiry: 0
    };
  }
  
  /**
   * 创建新的记忆对象（带默认值）
   * @param userId 用户ID
   * @param location GPS位置
   * @param description 描述
   * @returns MemoryModel 记忆对象
   */
  static createNewMemory(
    userId: string,
    location: GPSLocation,
    description: string
  ): MemoryModel {
    // 验证GPS坐标
    if (!DatabaseHelper.isValidGPS(location.latitude, location.longitude)) {
      throw new Error('Invalid GPS coordinates');
    }
    
    return new MemoryModel(
      DatabaseHelper.generateUUID(),
      userId,
      location,
      Date.now(),
      description,
      '', // imagePath
      '', // voicePath
      DatabaseHelper.createDefaultSpatialAnchor(),
      DatabaseHelper.createDefaultQualityRating(),
      DatabaseHelper.createDefaultInteraction(),
      '' // weatherCondition
    );
  }
  
  /**
   * 根据评分确定记忆类型
   * @param aiScore AI评分
   * @param uniquenessScore 独特性评分
   * @returns MemoryType 记忆类型
   */
  static determineMemoryType(aiScore: number, uniquenessScore: number): MemoryType {
    const avgScore = (aiScore + uniquenessScore) / 2;
    
    if (avgScore >= 80) {
      return MemoryType.EPIC;
    } else if (avgScore >= 50) {
      return MemoryType.COMMON;
    } else {
      return MemoryType.PENDING;
    }
  }
  
  /**
   * 计算两个GPS点之间的距离（单位：米）
   * @param lat1 点1纬度
   * @param lng1 点1经度
   * @param lat2 点2纬度
   * @param lng2 点2经度
   * @returns number 距离（米）
   */
  static calculateDistance(
    lat1: number,
    lng1: number,
    lat2: number,
    lng2: number
  ): number {
    const R = 6371000; // 地球半径（米）
    
    const φ1 = lat1 * Math.PI / 180;
    const φ2 = lat2 * Math.PI / 180;
    const Δφ = (lat2 - lat1) * Math.PI / 180;
    const Δλ = (lng2 - lng1) * Math.PI / 180;
    
    const a = Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
              Math.cos(φ1) * Math.cos(φ2) *
              Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
    
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    
    return R * c;
  }
  
  /**
   * 格式化时间戳为可读字符串
   * @param timestamp 时间戳
   * @returns string 格式化后的时间字符串
   */
  static formatTimestamp(timestamp: number): string {
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    const hour = String(date.getHours()).padStart(2, '0');
    const minute = String(date.getMinutes()).padStart(2, '0');
    
    return `${year}-${month}-${day} ${hour}:${minute}`;
  }
  
  /**
   * 验证记忆对象的完整性
   * @param memory 记忆对象
   * @returns { valid: boolean, errors: string[] } 验证结果
   */
  static validateMemory(memory: MemoryModel): ValidationResult {
    const errors: string[] = [];
    
    // 验证ID
    if (!memory.id || memory.id.trim() === '') {
      errors.push('Memory ID is required');
    }
    
    // 验证用户ID
    if (!memory.userId || memory.userId.trim() === '') {
      errors.push('User ID is required');
    }
    
    // 验证GPS坐标
    if (!DatabaseHelper.isValidGPS(memory.location.latitude, memory.location.longitude)) {
      errors.push('Invalid GPS coordinates');
    }
    
    // 验证时间戳
    if (!memory.createdAt || memory.createdAt <= 0) {
      errors.push('Invalid creation timestamp');
    }
    
    // 验证角度
    if (!DatabaseHelper.isValidAngles(
      memory.spatialAnchor.pitch,
      memory.spatialAnchor.roll,
      memory.spatialAnchor.yaw
    )) {
      errors.push('Invalid spatial anchor angles');
    }
    
    // 验证评分
    if (!DatabaseHelper.isValidScore(memory.qualityRating.aiScore)) {
      errors.push('Invalid AI score');
    }
    
    if (!DatabaseHelper.isValidScore(memory.qualityRating.uniquenessScore)) {
      errors.push('Invalid uniqueness score');
    }
    
    const result: ValidationResult = {
      valid: errors.length === 0,
      errors: errors
    };
    return result;
  }
  
  /**
   * 批量验证记忆对象
   * @param memories 记忆对象数组
   * @returns { valid: number, invalid: number, errors: Map<string, string[]> } 验证结果
   */
  static validateMemories(memories: MemoryModel[]): ValidationStats {
    let valid = 0;
    let invalid = 0;
    const errors = new Map<string, string[]>();
    
    for (const memory of memories) {
      const result = DatabaseHelper.validateMemory(memory);
      if (result.valid) {
        valid++;
      } else {
        invalid++;
        errors.set(memory.id, result.errors);
      }
    }
    
    const stats: ValidationStats = { valid: valid, invalid: invalid, errors: errors };
    return stats;
  }
}
