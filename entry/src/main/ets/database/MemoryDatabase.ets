import relationalStore from '@ohos.data.relationalStore';
import { MemoryModel, MemoryType } from '../model/MemoryModel';

/**
 * 数据库配置常量
 */
const DB_CONFIG: relationalStore.StoreConfig = {
  name: 'SpatialEcho.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME = 'memories';

/**
 * SQL建表语句
 */
const CREATE_TABLE_SQL = `
CREATE TABLE IF NOT EXISTS ${TABLE_NAME} (
  id TEXT PRIMARY KEY,
  userId TEXT NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  altitude REAL NOT NULL,
  createdAt INTEGER NOT NULL,
  description TEXT,
  imagePath TEXT,
  voicePath TEXT,
  pitch REAL NOT NULL,
  roll REAL NOT NULL,
  yaw REAL NOT NULL,
  featurePoints TEXT,
  aiScore INTEGER NOT NULL,
  uniquenessScore INTEGER NOT NULL,
  memoryType TEXT NOT NULL,
  likeCount INTEGER NOT NULL,
  thankCount INTEGER NOT NULL,
  dynamicWeight REAL NOT NULL,
  likeCount7Days INTEGER NOT NULL DEFAULT 0,
  thankCount7Days INTEGER NOT NULL DEFAULT 0,
  echoBoostExpiry INTEGER NOT NULL DEFAULT 0,
  weatherCondition TEXT NOT NULL DEFAULT ''
)
`;

/**
 * 创建索引SQL语句（优化查询性能）
 */
const CREATE_INDEX_SQL = `
CREATE INDEX IF NOT EXISTS idx_location ON ${TABLE_NAME} (latitude, longitude)
`;

const CREATE_TIME_INDEX_SQL = `
CREATE INDEX IF NOT EXISTS idx_created_at ON ${TABLE_NAME} (createdAt)
`;

const CREATE_WEIGHT_INDEX_SQL = `
CREATE INDEX IF NOT EXISTS idx_weight ON ${TABLE_NAME} (dynamicWeight)
`;

/**
 * 记忆数据库操作类
 * 提供记忆数据的增删改查功能
 */
export class MemoryDatabase {
  private static instance: MemoryDatabase | null = null;
  private rdbStore: relationalStore.RdbStore | null = null;
  private context: Context;
  
  /**
   * 构造函数
   * @param context 应用上下文
   */
  private constructor(context: Context) {
    this.context = context;
  }
  
  /**
   * 获取单例实例
   * @param context 应用上下文（首次调用时需要提供）
   * @returns MemoryDatabase实例
   */
  static getInstance(context?: Context): MemoryDatabase {
    if (!MemoryDatabase.instance) {
      if (!context) {
        // 如果没有提供context，使用默认context（需要在使用前设置）
        throw new Error('[MemoryDatabase] Context is required for first initialization');
      }
      MemoryDatabase.instance = new MemoryDatabase(context);
    }
    return MemoryDatabase.instance;
  }
  
  /**
   * 设置上下文（用于延迟初始化）
   * @param context 应用上下文
   */
  static setContext(context: Context): void {
    if (!MemoryDatabase.instance) {
      MemoryDatabase.instance = new MemoryDatabase(context);
    } else {
      MemoryDatabase.instance.context = context;
    }
  }
  
  /**
   * 初始化数据库
   * 创建数据库连接和表结构
   */
  async initialize(): Promise<void> {
    try {
      // 创建数据库连接
      this.rdbStore = await relationalStore.getRdbStore(this.context, DB_CONFIG);
      
      // 创建表
      if (this.rdbStore) {
        await this.rdbStore.executeSql(CREATE_TABLE_SQL);
        await this.rdbStore.executeSql(CREATE_INDEX_SQL);
        await this.rdbStore.executeSql(CREATE_TIME_INDEX_SQL);
        await this.rdbStore.executeSql(CREATE_WEIGHT_INDEX_SQL);
        
        console.info('[MemoryDatabase] Database initialized successfully');
      }
    } catch (error) {
      console.error('[MemoryDatabase] Failed to initialize database:', error);
      throw new Error('Failed to initialize database: ' + error);
    }
  }
  
  /**
   * 关闭数据库连接
   */
  async close(): Promise<void> {
    if (this.rdbStore) {
      await relationalStore.deleteRdbStore(this.context, DB_CONFIG.name);
      this.rdbStore = null;
      console.info('[MemoryDatabase] Database closed');
    }
  }
  
  /**
   * 保存一条新记忆
   * @param memory 记忆对象
   * @returns Promise<boolean> 保存是否成功
   */
  async saveMemory(memory: MemoryModel): Promise<boolean> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return false;
    }
    
    try {
      const valueBucket: relationalStore.ValuesBucket = {
        'id': memory.id,
        'userId': memory.userId,
        'latitude': memory.location.latitude,
        'longitude': memory.location.longitude,
        'altitude': memory.location.altitude,
        'createdAt': memory.createdAt,
        'description': memory.description,
        'imagePath': memory.imagePath,
        'voicePath': memory.voicePath,
        'pitch': memory.spatialAnchor.pitch,
        'roll': memory.spatialAnchor.roll,
        'yaw': memory.spatialAnchor.yaw,
        'featurePoints': JSON.stringify(memory.spatialAnchor.featurePoints),
        'aiScore': memory.qualityRating.aiScore,
        'uniquenessScore': memory.qualityRating.uniquenessScore,
        'memoryType': memory.qualityRating.memoryType,
        'likeCount': memory.interaction.likeCount,
        'thankCount': memory.interaction.thankCount,
        'dynamicWeight': memory.interaction.dynamicWeight,
        'likeCount7Days': memory.interaction.likeCount7Days,
        'thankCount7Days': memory.interaction.thankCount7Days,
        'echoBoostExpiry': memory.interaction.echoBoostExpiry,
        'weatherCondition': memory.weatherCondition
      };
      
      const rowId = await this.rdbStore.insert(TABLE_NAME, valueBucket);
      
      if (rowId > 0) {
        console.info(`[MemoryDatabase] Memory saved successfully, rowId: ${rowId}`);
        return true;
      } else {
        console.error('[MemoryDatabase] Failed to save memory');
        return false;
      }
    } catch (error) {
      console.error('[MemoryDatabase] Error saving memory:', error);
      return false;
    }
  }
  
  /**
   * 根据经纬度和半径查询附近的记忆列表
   * @param latitude 中心点纬度
   * @param longitude 中心点经度
   * @param radiusMeters 半径（单位：米）
   * @returns Promise<MemoryModel[]> 附近的记忆列表
   */
  async queryNearbyMemories(
    latitude: number,
    longitude: number,
    radiusMeters: number
  ): Promise<MemoryModel[]> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return [];
    }
    
    try {
      // 计算经纬度范围（粗略估算）
      // 1度纬度约111km，1度经度约111km * cos(lat)
      const latDegree = radiusMeters / 111000;
      const lngDegree = radiusMeters / (111000 * Math.cos(latitude * Math.PI / 180));
      
      const minLat = latitude - latDegree;
      const maxLat = latitude + latDegree;
      const minLng = longitude - lngDegree;
      const maxLng = longitude + lngDegree;
      
      // 构建查询条件
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.between('latitude', minLat, maxLat);
      predicates.between('longitude', minLng, maxLng);
      predicates.orderByDesc('dynamicWeight');
      
      // 执行查询
      const resultSet = await this.rdbStore.query(predicates);
      const memories: MemoryModel[] = [];
      
      // 遍历结果集
      while (resultSet.goToNextRow()) {
        const memory = this.parseResultSet(resultSet);
        
        // 精确计算距离，过滤掉超出半径的记忆
        const distance = memory.calculateDistance(latitude, longitude);
        if (distance <= radiusMeters) {
          memories.push(memory);
        }
      }
      
      resultSet.close();
      console.info(`[MemoryDatabase] Found ${memories.length} nearby memories within ${radiusMeters}m`);
      return memories;
    } catch (error) {
      console.error('[MemoryDatabase] Error querying nearby memories:', error);
      return [];
    }
  }
  
  /**
   * 根据起始时间戳筛选记忆
   * @param startTime 起始时间戳（毫秒）
   * @param endTime 结束时间戳（毫秒，可选）
   * @returns Promise<MemoryModel[]> 符合条件的记忆列表
   */
  async queryMemoriesByTime(
    startTime: number,
    endTime?: number
  ): Promise<MemoryModel[]> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return [];
    }
    
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      
      if (endTime) {
        predicates.between('createdAt', startTime, endTime);
      } else {
        predicates.greaterThanOrEqualTo('createdAt', startTime);
      }
      
      predicates.orderByDesc('createdAt');
      
      const resultSet = await this.rdbStore.query(predicates);
      const memories: MemoryModel[] = [];
      
      while (resultSet.goToNextRow()) {
        memories.push(this.parseResultSet(resultSet));
      }
      
      resultSet.close();
      console.info(`[MemoryDatabase] Found ${memories.length} memories by time range`);
      return memories;
    } catch (error) {
      console.error('[MemoryDatabase] Error querying memories by time:', error);
      return [];
    }
  }
  
  /**
   * 更新某条记忆的权重值
   * @param memoryId 记忆ID
   * @param newWeight 新的权重值
   * @returns Promise<boolean> 更新是否成功
   */
  async updateMemoryWeight(
    memoryId: string,
    newWeight: number
  ): Promise<boolean> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return false;
    }
    
    try {
      const valueBucket: relationalStore.ValuesBucket = {
        'dynamicWeight': newWeight
      };
      
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.equalTo('id', memoryId);
      
      const changedRows = await this.rdbStore.update(valueBucket, predicates);
      
      if (changedRows > 0) {
        console.info(`[MemoryDatabase] Updated weight for memory ${memoryId}`);
        return true;
      } else {
        console.warn(`[MemoryDatabase] No memory found with id ${memoryId}`);
        return false;
      }
    } catch (error) {
      console.error('[MemoryDatabase] Error updating memory weight:', error);
      return false;
    }
  }
  
  /**
   * 根据ID查询单条记忆
   * @param memoryId 记忆ID
   * @returns Promise<MemoryModel | null> 记忆对象或null
   */
  async queryMemoryById(memoryId: string): Promise<MemoryModel | null> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return null;
    }
    
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.equalTo('id', memoryId);
      
      const resultSet = await this.rdbStore.query(predicates);
      
      if (resultSet.goToNextRow()) {
        const memory = this.parseResultSet(resultSet);
        resultSet.close();
        return memory;
      }
      
      resultSet.close();
      return null;
    } catch (error) {
      console.error('[MemoryDatabase] Error querying memory by id:', error);
      return null;
    }
  }
  
  /**
   * 更新记忆的互动信息（点赞、感谢）
   * @param memoryId 记忆ID
   * @param likeIncrement 点赞增量
   * @param thankIncrement 感谢增量
   * @returns Promise<boolean> 更新是否成功
   */
  async updateInteraction(
    memoryId: string,
    likeIncrement: number = 0,
    thankIncrement: number = 0
  ): Promise<boolean> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return false;
    }
    
    try {
      // 先查询当前记忆
      const memory = await this.queryMemoryById(memoryId);
      if (!memory) {
        return false;
      }
      
      // 更新互动数据
      const newLikeCount = memory.interaction.likeCount + likeIncrement;
      const newThankCount = memory.interaction.thankCount + thankIncrement;
      
      // 重新计算权重
      memory.interaction.likeCount = newLikeCount;
      memory.interaction.thankCount = newThankCount;
      memory.updateDynamicWeight();
      
      // 更新数据库
      const valueBucket: relationalStore.ValuesBucket = {
        'likeCount': newLikeCount,
        'thankCount': newThankCount,
        'dynamicWeight': memory.interaction.dynamicWeight
      };
      
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.equalTo('id', memoryId);
      
      const changedRows = await this.rdbStore.update(valueBucket, predicates);
      return changedRows > 0;
    } catch (error) {
      console.error('[MemoryDatabase] Error updating interaction:', error);
      return false;
    }
  }
  
  /**
   * 删除一条记忆
   * @param memoryId 记忆ID
   * @returns Promise<boolean> 删除是否成功
   */
  async deleteMemory(memoryId: string): Promise<boolean> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return false;
    }
    
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.equalTo('id', memoryId);
      
      const deletedRows = await this.rdbStore.delete(predicates);
      
      if (deletedRows > 0) {
        console.info(`[MemoryDatabase] Deleted memory ${memoryId}`);
        return true;
      } else {
        console.warn(`[MemoryDatabase] No memory found to delete with id ${memoryId}`);
        return false;
      }
    } catch (error) {
      console.error('[MemoryDatabase] Error deleting memory:', error);
      return false;
    }
  }
  
  /**
   * 更新记忆数据
   * @param memory 记忆对象
   * @returns Promise<boolean> 更新是否成功
   */
  async updateMemory(memory: MemoryModel): Promise<boolean> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return false;
    }
    
    try {
      const valueBucket: relationalStore.ValuesBucket = {
        'userId': memory.userId,
        'latitude': memory.location.latitude,
        'longitude': memory.location.longitude,
        'altitude': memory.location.altitude,
        'createdAt': memory.createdAt,
        'description': memory.description,
        'imagePath': memory.imagePath,
        'voicePath': memory.voicePath,
        'pitch': memory.spatialAnchor.pitch,
        'roll': memory.spatialAnchor.roll,
        'yaw': memory.spatialAnchor.yaw,
        'featurePoints': JSON.stringify(memory.spatialAnchor.featurePoints),
        'aiScore': memory.qualityRating.aiScore,
        'uniquenessScore': memory.qualityRating.uniquenessScore,
        'memoryType': memory.qualityRating.memoryType,
        'likeCount': memory.interaction.likeCount,
        'thankCount': memory.interaction.thankCount,
        'dynamicWeight': memory.interaction.dynamicWeight,
        'likeCount7Days': memory.interaction.likeCount7Days,
        'thankCount7Days': memory.interaction.thankCount7Days,
        'echoBoostExpiry': memory.interaction.echoBoostExpiry,
        'weatherCondition': memory.weatherCondition
      };
      
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.equalTo('id', memory.id);
      
      const updatedRows = await this.rdbStore.update(valueBucket, predicates);
      
      if (updatedRows > 0) {
        console.info(`[MemoryDatabase] Updated memory ${memory.id}`);
        return true;
      } else {
        console.warn(`[MemoryDatabase] No memory found to update with id ${memory.id}`);
        return false;
      }
    } catch (error) {
      console.error('[MemoryDatabase] Error updating memory:', error);
      return false;
    }
  }
  
  /**
   * 获取所有记忆（getAllMemories的别名）
   * @returns Promise<MemoryModel[]> 记忆数组
   */
  async getAllMemories(): Promise<MemoryModel[]> {
    return this.queryAllMemories();
  }
  
  /**
   * 查询所有记忆（按权重排序）
   * @param limit 限制数量
   * @returns Promise<MemoryModel[]> 记忆列表
   */
  async queryAllMemories(limit?: number): Promise<MemoryModel[]> {
    if (!this.rdbStore) {
      console.error('[MemoryDatabase] Database not initialized');
      return [];
    }
    
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.orderByDesc('dynamicWeight');
      
      if (limit) {
        predicates.limitAs(limit);
      }
      
      const resultSet = await this.rdbStore.query(predicates);
      const memories: MemoryModel[] = [];
      
      while (resultSet.goToNextRow()) {
        memories.push(this.parseResultSet(resultSet));
      }
      
      resultSet.close();
      return memories;
    } catch (error) {
      console.error('[MemoryDatabase] Error querying all memories:', error);
      return [];
    }
  }
  
  /**
   * 解析结果集为MemoryModel对象
   * @param resultSet 查询结果集
   * @returns MemoryModel 记忆对象
   */
  private parseResultSet(resultSet: relationalStore.ResultSet): MemoryModel {
    const id = resultSet.getString(resultSet.getColumnIndex('id'));
    const userId = resultSet.getString(resultSet.getColumnIndex('userId'));
    const latitude = resultSet.getDouble(resultSet.getColumnIndex('latitude'));
    const longitude = resultSet.getDouble(resultSet.getColumnIndex('longitude'));
    const altitude = resultSet.getDouble(resultSet.getColumnIndex('altitude'));
    const createdAt = resultSet.getLong(resultSet.getColumnIndex('createdAt'));
    const description = resultSet.getString(resultSet.getColumnIndex('description'));
    const imagePath = resultSet.getString(resultSet.getColumnIndex('imagePath'));
    const voicePath = resultSet.getString(resultSet.getColumnIndex('voicePath'));
    const pitch = resultSet.getDouble(resultSet.getColumnIndex('pitch'));
    const roll = resultSet.getDouble(resultSet.getColumnIndex('roll'));
    const yaw = resultSet.getDouble(resultSet.getColumnIndex('yaw'));
    const featurePointsStr = resultSet.getString(resultSet.getColumnIndex('featurePoints'));
    const aiScore = resultSet.getLong(resultSet.getColumnIndex('aiScore'));
    const uniquenessScore = resultSet.getLong(resultSet.getColumnIndex('uniquenessScore'));
    const memoryType = resultSet.getString(resultSet.getColumnIndex('memoryType'));
    const likeCount = resultSet.getLong(resultSet.getColumnIndex('likeCount'));
    const thankCount = resultSet.getLong(resultSet.getColumnIndex('thankCount'));
    const dynamicWeight = resultSet.getDouble(resultSet.getColumnIndex('dynamicWeight'));
    
    // 读取新字段（使用getColumnIndex检查字段是否存在）
    let likeCount7Days = 0;
    let thankCount7Days = 0;
    let echoBoostExpiry = 0;
    let weatherCondition = '';
    
    try {
      const likeCount7DaysIndex = resultSet.getColumnIndex('likeCount7Days');
      if (likeCount7DaysIndex >= 0) {
        likeCount7Days = resultSet.getLong(likeCount7DaysIndex);
      }
      
      const thankCount7DaysIndex = resultSet.getColumnIndex('thankCount7Days');
      if (thankCount7DaysIndex >= 0) {
        thankCount7Days = resultSet.getLong(thankCount7DaysIndex);
      }
      
      const echoBoostExpiryIndex = resultSet.getColumnIndex('echoBoostExpiry');
      if (echoBoostExpiryIndex >= 0) {
        echoBoostExpiry = resultSet.getLong(echoBoostExpiryIndex);
      }
      
      const weatherConditionIndex = resultSet.getColumnIndex('weatherCondition');
      if (weatherConditionIndex >= 0) {
        weatherCondition = resultSet.getString(weatherConditionIndex);
      }
    } catch (e) {
      console.warn('[MemoryDatabase] Failed to read new fields:', e);
    }
    
    // 解析特征点云
    let featurePoints = [];
    try {
      if (featurePointsStr) {
        featurePoints = JSON.parse(featurePointsStr);
      }
    } catch (e) {
      console.warn('[MemoryDatabase] Failed to parse feature points');
    }
    
    return new MemoryModel(
      id,
      userId,
      { latitude, longitude, altitude },
      createdAt,
      description,
      imagePath,
      voicePath,
      { pitch, roll, yaw, featurePoints },
      { 
        aiScore, 
        uniquenessScore, 
        memoryType: memoryType as MemoryType 
      },
      { 
        likeCount, 
        thankCount, 
        dynamicWeight,
        likeCount7Days,
        thankCount7Days,
        echoBoostExpiry
      },
      weatherCondition
    );
  }
}
