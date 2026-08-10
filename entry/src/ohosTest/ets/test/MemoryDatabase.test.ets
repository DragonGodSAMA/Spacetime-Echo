import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { MemoryDatabase } from '../../../main/ets/database/MemoryDatabase';
import { MemoryModel, MemoryType, GPSLocation, SpatialAnchor, QualityRating, InteractionInfo } from '../../../main/ets/model/MemoryModel';
import common from '@ohos.app.ability.common';

let database: MemoryDatabase;
const testUserId = 'test_user_001';
let context: common.UIAbilityContext;

export default function memoryDatabaseTest() {
  describe('MemoryDatabaseTest', () => {
    beforeAll(async () => {
      // 获取测试上下文
      context = getContext(this) as common.UIAbilityContext;
      
      // 初始化数据库
      database = MemoryDatabase.getInstance(context);
      await database.initialize();
    });

    afterAll(async () => {
      // 清理测试数据
      const allMemories = await database.getAllMemories();
      for (const memory of allMemories) {
        if (memory.userId === testUserId) {
          await database.deleteMemory(memory.id);
        }
      }
    });

    beforeEach(() => {
      // 每个测试用例前的准备工作
    });

    afterEach(() => {
      // 每个测试用例后的清理工作
    });

    /**
     * 测试：保存记忆
     */
    it('should_save_memory_successfully', 0, async () => {
      const testMemory = new MemoryModel(
        'test_memory_001',
        testUserId,
        { latitude: 39.9042, longitude: 116.4074, altitude: 50.0 } as GPSLocation,
        Date.now(),
        '这是一条测试记忆',
        '',
        '',
        { pitch: 0, yaw: 0, roll: 0, featurePoints: [] } as SpatialAnchor,
        { aiScore: 85, uniquenessScore: 90, memoryType: MemoryType.COMMON } as QualityRating,
        { likeCount: 0, thankCount: 0, dynamicWeight: 1.0, likeCount7Days: 0, thankCount7Days: 0, echoBoostExpiry: 0 } as InteractionInfo,
        '晴天'
      );

      const result = await database.saveMemory(testMemory);
      expect(result).assertTrue();
      
      // 验证记忆是否保存成功
      const savedMemory = await database.queryMemoryById('test_memory_001');
      expect(savedMemory !== null).assertTrue();
      expect(savedMemory?.description === '这是一条测试记忆').assertTrue();
    });

    /**
     * 测试：根据ID查询记忆
     */
    it('should_query_memory_by_id', 0, async () => {
      const memory = await database.queryMemoryById('test_memory_001');
      expect(memory !== null).assertTrue();
      expect(memory?.id === 'test_memory_001').assertTrue();
      expect(memory?.userId === testUserId).assertTrue();
    });

    /**
     * 测试：查询附近记忆
     */
    it('should_query_nearby_memories', 0, async () => {
      // 创建第二条记忆（距离第一条记忆100米）
      const nearbyMemory = new MemoryModel(
        'test_memory_002',
        testUserId,
        { latitude: 39.9052, longitude: 116.4074, altitude: 50.0 } as GPSLocation,
        Date.now(),
        '附近的测试记忆',
        '',
        '',
        { pitch: 0, yaw: 0, roll: 0, featurePoints: [] } as SpatialAnchor,
        { aiScore: 85, uniquenessScore: 90, memoryType: MemoryType.COMMON } as QualityRating,
        { likeCount: 0, thankCount: 0, dynamicWeight: 1.0, likeCount7Days: 0, thankCount7Days: 0, echoBoostExpiry: 0 } as InteractionInfo,
        '晴天'
      );
      await database.saveMemory(nearbyMemory);

      // 查询半径200米内的记忆
      const nearbyMemories = await database.queryNearbyMemories(
        39.9042,
        116.4074,
        200
      );

      expect(nearbyMemories.length >= 2).assertTrue();
    });

    /**
     * 测试：更新记忆
     */
    it('should_update_memory', 0, async () => {
      const memory = await database.queryMemoryById('test_memory_001');
      if (memory) {
        memory.description = '更新后的描述';
        memory.interaction.likeCount = 10;
        
        const result = await database.updateMemory(memory);
        expect(result).assertTrue();
        
        const updatedMemory = await database.queryMemoryById('test_memory_001');
        expect(updatedMemory?.description === '更新后的描述').assertTrue();
        expect(updatedMemory?.interaction.likeCount === 10).assertTrue();
      }
    });

    /**
     * 测试：删除记忆
     */
    it('should_delete_memory', 0, async () => {
      // 创建临时记忆用于删除测试
      const tempMemory = new MemoryModel(
        'temp_memory_001',
        testUserId,
        { latitude: 40.0, longitude: 116.4074, altitude: 50.0 } as GPSLocation,
        Date.now(),
        '临时记忆',
        '',
        '',
        { pitch: 0, yaw: 0, roll: 0, featurePoints: [] } as SpatialAnchor,
        { aiScore: 85, uniquenessScore: 90, memoryType: MemoryType.COMMON } as QualityRating,
        { likeCount: 0, thankCount: 0, dynamicWeight: 1.0, likeCount7Days: 0, thankCount7Days: 0, echoBoostExpiry: 0 } as InteractionInfo,
        '晴天'
      );
      await database.saveMemory(tempMemory);
      
      // 验证记忆已创建
      let memory = await database.queryMemoryById('temp_memory_001');
      expect(memory !== null).assertTrue();
      
      // 删除记忆
      const result = await database.deleteMemory('temp_memory_001');
      expect(result).assertTrue();
      
      // 验证记忆已删除
      memory = await database.queryMemoryById('temp_memory_001');
      expect(memory === null).assertTrue();
    });

    /**
     * 测试：获取所有记忆
     */
    it('should_get_all_memories', 0, async () => {
      const allMemories = await database.getAllMemories();
      expect(allMemories.length >= 1).assertTrue();
      
      // 验证所有记忆都属于该用户
      const userMemories = allMemories.filter(m => m.userId === testUserId);
      expect(userMemories.length >= 1).assertTrue();
    });

    /**
     * 测试：统计用户记忆数量
     */
    it('should_count_user_memories', 0, async () => {
      const allMemories = await database.getAllMemories();
      const userMemories = allMemories.filter(m => m.userId === testUserId);
      expect(userMemories.length >= 1).assertTrue();
    });
  });
}
