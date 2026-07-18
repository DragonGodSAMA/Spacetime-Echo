import { WeightUpdateWorker } from './WeightUpdateWorker';

/**
 * 调度器配置接口
 */
interface SchedulerConfig {
  REPEAT_INTERVAL: number;
  LAST_RUN_TIME_KEY: string;
}

/**
 * 权重更新调度器配置
 */
const SCHEDULER_CONFIG: SchedulerConfig = {
  // 重复间隔（6小时 = 6 * 60 * 60 * 1000 毫秒）
  REPEAT_INTERVAL: 6 * 60 * 60 * 1000,
  
  // 上次执行时间存储键
  LAST_RUN_TIME_KEY: 'weight_update_last_run_time'
};

/**
 * 任务状态信息接口
 */
export interface TaskStatus {
  isRunning: boolean;
  lastRunTime: number;
  nextRunTime: number;
}

/**
 * 权重更新调度器
 * 负责定期执行权重重算任务
 * 
 * 注意：由于HarmonyOS WorkScheduler API的复杂性，当前版本使用简化实现
 * 实际项目中应该使用WorkScheduler API
 */
export class WeightUpdateScheduler {
  private static instance: WeightUpdateScheduler | null = null;
  private worker: WeightUpdateWorker = new WeightUpdateWorker();
  private isRunning: boolean = false;
  private lastRunTime: number = 0;
  private timerId: number = -1;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): WeightUpdateScheduler {
    if (!WeightUpdateScheduler.instance) {
      WeightUpdateScheduler.instance = new WeightUpdateScheduler();
    }
    return WeightUpdateScheduler.instance;
  }
  
  /**
   * 设置上下文（用于数据库初始化）
   * @param context 应用上下文
   */
  setContext(context: Context): void {
    this.worker.setContext(context);
  }
  
  /**
   * 启动定期权重更新任务
   * 每6小时自动执行一次权重重算
   */
  async startPeriodicUpdate(): Promise<boolean> {
    if (this.isRunning) {
      console.info('[WeightUpdateScheduler] Task already running');
      return true;
    }
    
    try {
      // 立即执行一次
      await this.executeUpdate();
      
      // 设置定期执行（每6小时）
      this.timerId = setInterval(async () => {
        await this.executeUpdate();
      }, SCHEDULER_CONFIG.REPEAT_INTERVAL);
      
      this.isRunning = true;
      console.info('[WeightUpdateScheduler] Periodic weight update started');
      return true;
    } catch (error) {
      console.error('[WeightUpdateScheduler] Failed to start periodic update:', error);
      return false;
    }
  }
  
  /**
   * 停止定期权重更新任务
   */
  async stopPeriodicUpdate(): Promise<boolean> {
    if (!this.isRunning) {
      console.info('[WeightUpdateScheduler] Task not running');
      return true;
    }
    
    try {
      // 清除定时器
      if (this.timerId !== -1) {
        clearInterval(this.timerId);
        this.timerId = -1;
      }
      
      this.isRunning = false;
      console.info('[WeightUpdateScheduler] Periodic weight update stopped');
      return true;
    } catch (error) {
      console.error('[WeightUpdateScheduler] Failed to stop periodic update:', error);
      return false;
    }
  }
  
  /**
   * 手动触发一次权重更新
   * 用于用户打开App时主动触发
   */
  async triggerManualUpdate(): Promise<boolean> {
    try {
      await this.executeUpdate();
      console.info('[WeightUpdateScheduler] Manual weight update triggered');
      return true;
    } catch (error) {
      console.error('[WeightUpdateScheduler] Failed to trigger manual update:', error);
      return false;
    }
  }
  
  /**
   * 执行权重更新
   */
  private async executeUpdate(): Promise<void> {
    try {
      console.info('[WeightUpdateScheduler] Executing weight update...');
      
      // 执行Worker任务
      await this.worker.execute();
      
      // 更新上次执行时间
      this.lastRunTime = Date.now();
      
      console.info('[WeightUpdateScheduler] Weight update completed');
    } catch (error) {
      console.error('[WeightUpdateScheduler] Failed to execute weight update:', error);
    }
  }
  
  /**
   * 获取任务状态信息
   */
  async getTaskStatus(): Promise<TaskStatus> {
    const nextRunTime = this.lastRunTime + SCHEDULER_CONFIG.REPEAT_INTERVAL;
    
    const status: TaskStatus = {
      isRunning: this.isRunning,
      lastRunTime: this.lastRunTime,
      nextRunTime: nextRunTime
    };
    
    return status;
  }
}
