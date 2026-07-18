import { MemoryDatabase } from '../database/MemoryDatabase';
import { WeightCalculator } from './WeightCalculator';
import { EchoTriggerDetector, EchoTriggerResult, EchoTriggerBatchItem } from './EchoTriggerDetector';
import { MemoryModel } from '../model/MemoryModel';

/**
 * 权重更新后台任务Worker
 * 每6小时自动执行一次权重重算
 * 
 * 注意：由于HarmonyOS WorkScheduler API的复杂性，当前版本使用简化实现
 * 实际项目中应该使用WorkSchedulerExtensionAbility
 */
export class WeightUpdateWorker {
  private database: MemoryDatabase | null = null;
  
  /**
   * 设置数据库上下文
   * @param context 应用上下文
   */
  setContext(context: Context): void {
    MemoryDatabase.setContext(context);
    this.database = MemoryDatabase.getInstance();
  }
  
  /**
   * 执行权重更新任务
   */
  async execute(): Promise<void> {
    console.info('[WeightUpdateWorker] Starting weight update task...');
    
    if (!this.database) {
      console.error('[WeightUpdateWorker] Database not initialized, context not set');
      return;
    }
    
    try {
      // 1. 初始化数据库
      await this.database.initialize();
      
      // 2. 获取所有记忆
      const memories = await this.database.getAllMemories();
      console.info(`[WeightUpdateWorker] Loaded ${memories.length} memories`);
      
      // 3. 获取当前天气（可选）
      const currentWeather = await this.getCurrentWeather();
      
      // 4. 更新近7日互动数据
      await this.updateRecentInteractions(memories);
      
      // 5. 检测回声触发
      const triggeredMemories = EchoTriggerDetector.detectBatch(memories, currentWeather);
      console.info(`[WeightUpdateWorker] Detected ${triggeredMemories.length} echo triggers`);
      
      // 6. 计算并更新权重
      const updatedMemories = WeightCalculator.updateWeights(memories, currentWeather);
      
      // 7. 保存更新后的记忆
      await this.saveUpdatedMemories(updatedMemories);
      
      // 8. 发送回声触发通知
      await this.sendEchoNotifications(triggeredMemories);
      
      console.info('[WeightUpdateWorker] Weight update task completed successfully');
    } catch (error) {
      console.error('[WeightUpdateWorker] Failed to update weights:', error);
    }
  }
  
  /**
   * 获取当前天气状况
   * @returns 当前天气字符串
   */
  private async getCurrentWeather(): Promise<string> {
    // TODO: 实现天气获取逻辑
    // 可以使用@ohos.net.http调用天气API
    // 或者使用系统天气服务（如果有）
    return '';
  }
  
  /**
   * 更新近7日互动数据
   * @param memories 记忆数组
   */
  private async updateRecentInteractions(memories: MemoryModel[]): Promise<void> {
    // TODO: 实现近7日互动数据统计
    // 需要从互动记录表中统计近7日的点赞和感谢数
    
    for (let i = 0; i < memories.length; i++) {
      const memory = memories[i];
      // 暂时使用总互动数作为近7日数据（简化实现）
      // 实际应该从互动记录表中统计
      memory.interaction.likeCount7Days = memory.interaction.likeCount;
      memory.interaction.thankCount7Days = memory.interaction.thankCount;
    }
  }
  
  /**
   * 保存更新后的记忆
   * @param memories 记忆数组
   */
  private async saveUpdatedMemories(memories: MemoryModel[]): Promise<void> {
    if (this.database === null) {
      console.error('[WeightUpdateWorker] Database is null, cannot save memories');
      return;
    }
    
    for (let i = 0; i < memories.length; i++) {
      const memory = memories[i];
      try {
        await this.database.updateMemory(memory);
      } catch (error) {
        console.error(`[WeightUpdateWorker] Failed to update memory ${memory.id}:`, error);
      }
    }
  }
  
  /**
   * 发送回声触发通知
   * @param triggeredMemories 触发的记忆数组
   */
  private async sendEchoNotifications(
    triggeredMemories: EchoTriggerBatchItem[]
  ): Promise<void> {
    // TODO: 实现通知发送逻辑
    // 可以使用@ohos.notification发送系统通知
    
    for (let i = 0; i < triggeredMemories.length; i++) {
      const item = triggeredMemories[i];
      const memory = item.memory;
      const triggerResult = item.triggerResult;
      const content = EchoTriggerDetector.generateNotificationContent(memory, triggerResult);
      console.info(`[WeightUpdateWorker] Echo notification: ${content.title} - ${content.body}`);
      
      // TODO: 发送通知
      // await notificationManager.publish(notificationRequest);
    }
  }
}
