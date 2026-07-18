/**
 * 记忆类型枚举
 * - EPIC: 史诗级记忆，极具代表性和独特性
 * - COMMON: 普通记忆，常见场景
 * - PENDING: 待定记忆，等待AI评分
 */
export enum MemoryType {
  EPIC = 'epic',
  COMMON = 'common',
  PENDING = 'pending'
}

/**
 * 记忆模型JSON接口（用于序列化/反序列化）
 */
export interface MemoryModelJSON {
  id: string;
  userId: string;
  latitude: number;
  longitude: number;
  altitude: number;
  createdAt: number;
  description: string;
  imagePath: string;
  voicePath: string;
  pitch: number;
  roll: number;
  yaw: number;
  featurePoints: string;
  aiScore: number;
  uniquenessScore: number;
  memoryType: string;
  likeCount: number;
  thankCount: number;
  dynamicWeight: number;
  // 近7日互动数据
  likeCount7Days: number;
  thankCount7Days: number;
  // 回声触发相关
  echoBoostExpiry: number;
  // 天气信息
  weatherCondition: string;
}

/**
 * 空间锚定信息
 * 用于AR对齐和室内精准定位
 */
export interface SpatialAnchor {
  // 俯仰角（Pitch）：相机上下倾斜角度，范围 -90° 到 90°
  pitch: number;
  
  // 滚转角（Roll）：相机左右倾斜角度，范围 -180° 到 180°
  roll: number;
  
  // 偏航角（Yaw）：相机左右旋转角度，范围 0° 到 360°
  yaw: number;
  
  // 视觉特征点云数组（用于室内精准定位）
  // 每个特征点包含：x, y, z 坐标和描述符
  featurePoints: FeaturePoint[];
}

/**
 * 视觉特征点
 */
export interface FeaturePoint {
  // X坐标
  x: number;
  
  // Y坐标
  y: number;
  
  // Z坐标
  z: number;
  
  // 特征描述符（用于匹配）
  descriptor: number[];
}

/**
 * GPS位置信息
 */
export interface GPSLocation {
  // 纬度（-90 到 90）
  latitude: number;
  
  // 经度（-180 到 180）
  longitude: number;
  
  // 海拔高度（米）
  altitude: number;
}

/**
 * 质量分级信息
 */
export interface QualityRating {
  // AI质量评分（0-100）
  aiScore: number;
  
  // 独特性评分（0-100）
  uniquenessScore: number;
  
  // 记忆类型
  memoryType: MemoryType;
}

/**
 * 互动信息
 */
export interface InteractionInfo {
  // 获赞数
  likeCount: number;
  
  // 获感谢数
  thankCount: number;
  
  // 动态权重值（用于排序，综合考虑时间衰减、互动热度等）
  dynamicWeight: number;
  
  // 近7日获赞数
  likeCount7Days: number;
  
  // 近7日获感谢数
  thankCount7Days: number;
  
  // 回声触发权重提升过期时间（时间戳）
  // 当此值大于当前时间时，表示权重已被临时提升
  echoBoostExpiry: number;
}

/**
 * 记忆数据模型
 * 完整的记忆实体，包含所有相关信息
 */
export class MemoryModel {
  // ========== 基础信息 ==========
  
  /**
   * 唯一标识ID
   * 使用UUID生成
   */
  id: string;
  
  /**
   * 用户ID
   * 标识记忆创建者
   */
  userId: string;
  
  /**
   * GPS位置信息
   * 包含经纬度和海拔
   */
  location: GPSLocation;
  
  /**
   * 创建时间戳
   * 毫秒级时间戳
   */
  createdAt: number;
  
  // ========== 内容信息 ==========
  
  /**
   * 文字描述
   * 记忆的文字内容
   */
  description: string;
  
  /**
   * 本地图片路径
   * 多张图片用分号分隔
   */
  imagePath: string;
  
  /**
   * 本地语音文件路径
   * 多个语音用分号分隔
   */
  voicePath: string;
  
  // ========== 空间锚定信息 ==========
  
  /**
   * 空间锚定数据
   * 用于AR对齐和室内精准定位
   */
  spatialAnchor: SpatialAnchor;
  
  // ========== 质量分级信息 ==========
  
  /**
   * 质量评分
   * AI生成的质量评级
   */
  qualityRating: QualityRating;
  
  // ========== 互动与热度信息 ==========
  
  /**
   * 互动信息
   * 点赞、感谢、权重等
   */
  interaction: InteractionInfo;
  
  // ========== 天气信息 ==========
  
  /**
   * 埋藏时的天气状况
   * 用于回声触发机制
   * 可能的值：'sunny', 'cloudy', 'rainy', 'snowy', 'foggy', 'windy'
   */
  weatherCondition: string;
  
  /**
   * 构造函数
   */
  constructor(
    id: string,
    userId: string,
    location: GPSLocation,
    createdAt: number,
    description: string,
    imagePath: string,
    voicePath: string,
    spatialAnchor: SpatialAnchor,
    qualityRating: QualityRating,
    interaction: InteractionInfo,
    weatherCondition: string = ''
  ) {
    this.id = id;
    this.userId = userId;
    this.location = location;
    this.createdAt = createdAt;
    this.description = description;
    this.imagePath = imagePath;
    this.voicePath = voicePath;
    this.spatialAnchor = spatialAnchor;
    this.qualityRating = qualityRating;
    this.interaction = interaction;
    this.weatherCondition = weatherCondition;
  }
  
  /**
   * 创建空的记忆对象（用于初始化）
   */
  static createEmpty(): MemoryModel {
    return new MemoryModel(
      '', // id
      '', // userId
      { latitude: 0, longitude: 0, altitude: 0 }, // location
      Date.now(), // createdAt
      '', // description
      '', // imagePath
      '', // voicePath
      { pitch: 0, roll: 0, yaw: 0, featurePoints: [] }, // spatialAnchor
      { aiScore: 0, uniquenessScore: 0, memoryType: MemoryType.PENDING }, // qualityRating
      { likeCount: 0, thankCount: 0, dynamicWeight: 0, likeCount7Days: 0, thankCount7Days: 0, echoBoostExpiry: 0 }, // interaction
      '' // weatherCondition
    );
  }
  
  /**
   * 从JSON对象创建MemoryModel实例
   */
  static fromJSON(json: MemoryModelJSON): MemoryModel {
    return new MemoryModel(
      json.id || '',
      json.userId || '',
      {
        latitude: json.latitude || 0,
        longitude: json.longitude || 0,
        altitude: json.altitude || 0
      },
      json.createdAt || Date.now(),
      json.description || '',
      json.imagePath || '',
      json.voicePath || '',
      {
        pitch: json.pitch || 0,
        roll: json.roll || 0,
        yaw: json.yaw || 0,
        featurePoints: json.featurePoints ? JSON.parse(json.featurePoints) : []
      },
      {
        aiScore: json.aiScore || 0,
        uniquenessScore: json.uniquenessScore || 0,
        memoryType: (json.memoryType as MemoryType) || MemoryType.PENDING
      },
      {
        likeCount: json.likeCount || 0,
        thankCount: json.thankCount || 0,
        dynamicWeight: json.dynamicWeight || 0,
        likeCount7Days: json.likeCount7Days || 0,
        thankCount7Days: json.thankCount7Days || 0,
        echoBoostExpiry: json.echoBoostExpiry || 0
      },
      json.weatherCondition || ''
    );
  }
  
  /**
   * 转換為JSON對象（用於數據庫存儲）
   */
  toJSON(): MemoryModelJSON {
    return {
      id: this.id,
      userId: this.userId,
      latitude: this.location.latitude,
      longitude: this.location.longitude,
      altitude: this.location.altitude,
      createdAt: this.createdAt,
      description: this.description,
      imagePath: this.imagePath,
      voicePath: this.voicePath,
      pitch: this.spatialAnchor.pitch,
      roll: this.spatialAnchor.roll,
      yaw: this.spatialAnchor.yaw,
      featurePoints: JSON.stringify(this.spatialAnchor.featurePoints),
      aiScore: this.qualityRating.aiScore,
      uniquenessScore: this.qualityRating.uniquenessScore,
      memoryType: this.qualityRating.memoryType,
      likeCount: this.interaction.likeCount,
      thankCount: this.interaction.thankCount,
      dynamicWeight: this.interaction.dynamicWeight,
      likeCount7Days: this.interaction.likeCount7Days,
      thankCount7Days: this.interaction.thankCount7Days,
      echoBoostExpiry: this.interaction.echoBoostExpiry,
      weatherCondition: this.weatherCondition || ''
    };
  }
  
  /**
   * 计算与目标位置的距离（单位：米）
   * 使用Haversine公式
   */
  calculateDistance(targetLat: number, targetLng: number): number {
    const R = 6371000; // 地球半径（米）
    
    const lat1 = this.location.latitude * Math.PI / 180;
    const lat2 = targetLat * Math.PI / 180;
    const deltaLat = (targetLat - this.location.latitude) * Math.PI / 180;
    const deltaLng = (targetLng - this.location.longitude) * Math.PI / 180;
    
    const a = Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
              Math.cos(lat1) * Math.cos(lat2) *
              Math.sin(deltaLng / 2) * Math.sin(deltaLng / 2);
    
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    
    return R * c;
  }
  
  /**
   * 更新动态权重
   * 基于时间衰减和互动热度
   */
  updateDynamicWeight(): void {
    const now = Date.now();
    const ageInDays = (now - this.createdAt) / (1000 * 60 * 60 * 24);
    
    // 时间衰减因子（半衰期30天）
    const timeDecay = Math.exp(-0.023 * ageInDays);
    
    // 互动热度
    const interactionHeat = this.interaction.likeCount * 1.0 + 
                           this.interaction.thankCount * 2.0;
    
    // 质量因子
    const qualityFactor = (this.qualityRating.aiScore + 
                          this.qualityRating.uniquenessScore) / 200.0;
    
    // 综合权重
    this.interaction.dynamicWeight = timeDecay * (1 + interactionHeat * 0.1) * (1 + qualityFactor);
  }
}
