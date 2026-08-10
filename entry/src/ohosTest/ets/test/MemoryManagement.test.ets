import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { MemoryDatabase } from '../../../main/ets/database/MemoryDatabase';
import { AIContentAnalyzer, LocationInfo } from '../../../main/ets/ai/AIContentAnalyzer';
import { MemoryModel, MemoryType, GPSLocation, SpatialAnchor, QualityRating, InteractionInfo } from '../../../main/ets/model/MemoryModel';
import { DEFAULT_AI_CONFIG } from '../../../main/ets/ai/AIAnalysisResult';
import common from '@ohos.app.ability.common';

export default function memoryManagementTest() {
  describe('MemoryManagementIntegrationTest', () => {
    let database: MemoryDatabase;
    let analyzer: AIContentAnalyzer;
    const testUserId = 'test_user_003';
    let context: common.UIAbilityContext;

    beforeAll(async () => {
      // 获取测试上下文（通过全局方法）
      context = globalThis.testContext as common.UIAbilityContext;
      
      // 初始化数据库和AI分析器
      database = MemoryDatabase.getInstance(context);
      await database.initialize();
      analyzer = new AIContentAnalyzer(database, DEFAULT_AI_CONFIG);
    });

    afterAll(async () => {
      // 清理所有测试数据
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
     * 集成测试：完整的记忆创建流程
     */
    it('should_complete_full_memory_creation_flow', 0, async () => {
      // 步骤1：准备记忆数据
      const memoryText = '今天在公园里看到了美丽的日落，天空被染成了橙红色';
      const memoryLocation: GPSLocation = {
        latitude: 39.9042,
        longitude: 116.4074,
        altitude: 50.0
      };

      // 步骤2：AI分析内容
      const aiResult = await analyzer.analyzeContent(
        null,
        memoryText,
        null,
        { latitude: memoryLocation.latitude, longitude: memoryLocation.longitude }
      );

      expect(aiResult.aiQualityScore).assertLargerOrEqual(0);

      // 步骤3：创建记忆对象
      const newMemory = new MemoryModel(
        `memory_${Date.now()}`,
        testUserId,
        memoryLocation,
        Date.now(),
        memoryText,
        '',
        '',
        {
          pitch: 0,
          yaw: 0,
          roll: 0,
          featurePoints: []
        } as SpatialAnchor,
        {
          aiScore: aiResult.aiQualityScore,
          uniquenessScore: aiResult.uniquenessScore,
          memoryType: aiResult.recommendedType
        } as QualityRating,
        {
          likeCount: 0,
          thankCount: 0,
          dynamicWeight: 1.0,
          likeCount7Days: 0,
          thankCount7Days: 0,
          echoBoostExpiry: 0
        } as InteractionInfo,
        '晴天'
      );

      // 步骤4：保存到数据库
      const saveResult = await database.saveMemory(newMemory);
      expect(saveResult).assertTrue();

      // 步骤5：验证保存成功
      const savedMemory = await database.queryMemoryById(newMemory.id);
      expect(savedMemory === null).assertFalse();
      expect(savedMemory?.description).assertEqual(memoryText);
      expect(savedMemory?.qualityRating.aiScore).assertEqual(aiResult.aiQualityScore);
    });

    /**
     * 集成测试：记忆查询流程
     */
    it('should_complete_memory_query_flow', 0, async () => {
      // 创建多条测试记忆
      for (let i = 0; i < 5; i++) {
        const memory = new MemoryModel(
          `query_test_memory_${i}`,
          testUserId,
          {
            latitude: 39.9042 + i * 0.001,
            longitude: 116.4074,
            altitude: 50.0
          } as GPSLocation,
          Date.now(),
          `测试记忆 ${i}`,
          '',
          '',
          {
            pitch: 0,
            yaw: 0,
            roll: 0,
            featurePoints: []
          } as SpatialAnchor,
          {
            aiScore: 70 + i * 5,
            uniquenessScore: 60,
            memoryType: MemoryType.COMMON
          } as QualityRating,
          {
            likeCount: 0,
            thankCount: 0,
            dynamicWeight: 1.0,
            likeCount7Days: 0,
            thankCount7Days: 0,
            echoBoostExpiry: 0
          } as InteractionInfo,
          '晴天'
        );
        await database.saveMemory(memory);
      }

      // 测试1：查询所有记忆
      const allMemories = await database.getAllMemories();
      const userMemories = allMemories.filter(m => m.userId === testUserId);
      expect(userMemories.length).assertLargerOrEqual(5);

      // 测试2：查询附近记忆
      const nearbyMemories = await database.queryNearbyMemories(
        39.9042,
        116.4074,
        1000
      );
      expect(nearbyMemories.length).assertLargerOrEqual(1);

      // 测试3：按ID查询单条记忆
      const singleMemory = await database.queryMemoryById('query_test_memory_0');
      expect(singleMemory === null).assertFalse();
      expect(singleMemory?.description).assertEqual('测试记忆 0');
    });

    /**
     * 集成测试：记忆更新流程
     */
    it('should_complete_memory_update_flow', 0, async () => {
      // 创建测试记忆
      const originalMemory = new MemoryModel(
        'update_test_memory',
        testUserId,
        {
          latitude: 40.0,
          longitude: 116.0,
          altitude: 50.0
        } as GPSLocation,
        Date.now(),
        '原始描述',
        '',
        '',
        {
          pitch: 0,
          yaw: 0,
          roll: 0,
          featurePoints: []
        } as SpatialAnchor,
        {
          aiScore: 70,
          uniquenessScore: 60,
          memoryType: MemoryType.COMMON
        } as QualityRating,
        {
          likeCount: 0,
          thankCount: 0,
          dynamicWeight: 1.0,
          likeCount7Days: 0,
          thankCount7Days: 0,
          echoBoostExpiry: 0
        } as InteractionInfo,
        '晴天'
      );
      await database.saveMemory(originalMemory);

      // 模拟用户互动：点赞
      let memory = await database.queryMemoryById('update_test_memory');
      if (memory) {
        memory.interaction.likeCount += 1;
        memory.interaction.likeCount7Days += 1;
        await database.updateMemory(memory);
      }

      // 验证更新
      memory = await database.queryMemoryById('update_test_memory');
      expect(memory?.interaction.likeCount).assertEqual(1);
      expect(memory?.interaction.likeCount7Days).assertEqual(1);

      // 模拟用户互动：感谢
      if (memory) {
        memory.interaction.thankCount += 1;
        memory.interaction.thankCount7Days += 1;
        await database.updateMemory(memory);
      }

      // 验证更新
      memory = await database.queryMemoryById('update_test_memory');
      expect(memory?.interaction.thankCount).assertEqual(1);
      expect(memory?.interaction.thankCount7Days).assertEqual(1);
    });

    /**
     * 集成测试：记忆删除流程
     */
    it('should_complete_memory_deletion_flow', 0, async () => {
      // 创建测试记忆
      const memoryToDelete = new MemoryModel(
        'delete_test_memory',
        testUserId,
        {
          latitude: 41.0,
          longitude: 117.0,
          altitude: 50.0
        } as GPSLocation,
        Date.now(),
        '将被删除的记忆',
        '',
        '',
        {
          pitch: 0,
          yaw: 0,
          roll: 0,
          featurePoints: []
        } as SpatialAnchor,
        {
          aiScore: 70,
          uniquenessScore: 60,
          memoryType: MemoryType.COMMON
        } as QualityRating,
        {
          likeCount: 0,
          thankCount: 0,
          dynamicWeight: 1.0,
          likeCount7Days: 0,
          thankCount7Days: 0,
          echoBoostExpiry: 0
        } as InteractionInfo,
        '晴天'
      );
      await database.saveMemory(memoryToDelete);

      // 验证记忆存在
      let memory = await database.queryMemoryById('delete_test_memory');
      expect(memory === null).assertFalse();

      // 删除记忆
      const deleteResult = await database.deleteMemory('delete_test_memory');
      expect(deleteResult).assertTrue();

      // 验证记忆已删除
      memory = await database.queryMemoryById('delete_test_memory');
      expect(memory).assertNull();
    });

    /**
     * 集成测试：AI分析与记忆创建的协同
     */
    it('should_integrate_ai_analysis_with_memory_creation', 0, async () => {
      // 场景：用户在特定位置创建记忆，系统自动进行AI分析并保存

      const userLocation: LocationInfo = {
        latitude: 39.9,
        longitude: 116.4
      };

      const userContent = '今天在故宫博物院参观，感受到了历史的厚重';

      // 步骤1：AI分析
      const analysis = await analyzer.analyzeContent(
        null,
        userContent,
        null,
        userLocation
      );

      expect(analysis.aiQualityScore).assertLargerOrEqual(0);

      // 步骤2：创建记忆（包含AI分析结果）
      const memoryWithAI = new MemoryModel(
        `ai_memory_${Date.now()}`,
        testUserId,
        {
          latitude: userLocation.latitude,
          longitude: userLocation.longitude,
          altitude: 50.0
        } as GPSLocation,
        Date.now(),
        userContent,
        '',
        '',
        {
          pitch: 0,
          yaw: 0,
          roll: 0,
          featurePoints: []
        } as SpatialAnchor,
        {
          aiScore: analysis.aiQualityScore,
          uniquenessScore: analysis.uniquenessScore,
          memoryType: analysis.recommendedType
        } as QualityRating,
        {
          likeCount: 0,
          thankCount: 0,
          dynamicWeight: 1.0,
          likeCount7Days: 0,
          thankCount7Days: 0,
          echoBoostExpiry: 0
        } as InteractionInfo,
        '晴天'
      );

      // 步骤3：保存记忆
      const saveResult = await database.saveMemory(memoryWithAI);
      expect(saveResult).assertTrue();

      // 步骤4：验证AI分析结果已保存
      const savedMemory = await database.queryMemoryById(memoryWithAI.id);
      expect(savedMemory === null).assertFalse();
      expect(savedMemory?.qualityRating.aiScore).assertEqual(analysis.aiQualityScore);
      expect(savedMemory?.qualityRating.uniquenessScore).assertEqual(analysis.uniquenessScore);
    });

    /**
     * 集成测试：批量操作性能
     */
    it('should_handle_batch_operations_efficiently', 0, async () => {
      const startTime = Date.now();
      const batchSize = 10;

      // 批量创建记忆
      for (let i = 0; i < batchSize; i++) {
        const memory = new MemoryModel(
          `batch_memory_${Date.now()}_${i}`,
          testUserId,
          {
            latitude: 39.9 + i * 0.01,
            longitude: 116.4,
            altitude: 50.0
          } as GPSLocation,
          Date.now(),
          `批量测试记忆 ${i}`,
          '',
          '',
          {
            pitch: 0,
            yaw: 0,
            roll: 0,
            featurePoints: []
          } as SpatialAnchor,
          {
            aiScore: 70,
            uniquenessScore: 60,
            memoryType: MemoryType.COMMON
          } as QualityRating,
          {
            likeCount: 0,
            thankCount: 0,
            dynamicWeight: 1.0,
            likeCount7Days: 0,
            thankCount7Days: 0,
            echoBoostExpiry: 0
          } as InteractionInfo,
          '晴天'
        );
        await database.saveMemory(memory);
      }

      const endTime = Date.now();
      const duration = endTime - startTime;

      // 验证批量操作在合理时间内完成（小于5秒）
      expect(duration).assertLess(5000);

      // 验证所有记忆都已保存
      const allMemories = await database.getAllMemories();
      const userMemories = allMemories.filter(m => m.userId === testUserId);
      expect(userMemories.length).assertLargerOrEqual(batchSize);
    });
  });
}
