import UIAbility from '@ohos.app.ability.UIAbility';
import hilog from '@ohos.hilog';
import window from '@ohos.window';
import Want from '@ohos.app.ability.Want';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import { WeightUpdateScheduler } from '../service/WeightUpdateScheduler';
import { ThemeManager } from '../theme/ThemeManager';
import { BreakpointSystem } from '../theme/BreakpointSystem';
import display from '@ohos.display';

export default class EntryAbility extends UIAbility {
  private weightScheduler: WeightUpdateScheduler = WeightUpdateScheduler.getInstance();
  private themeManager: ThemeManager = ThemeManager.getInstance();
  private breakpointSystem: BreakpointSystem = BreakpointSystem.getInstance();
  
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');
    
    // 设置数据库上下文
    this.weightScheduler.setContext(this.context);
    
    // 启动定期权重更新任务
    this.startWeightUpdateTask();
  }

  onDestroy() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onDestroy');
    
    // 停止定期权重更新任务
    this.stopWeightUpdateTask();
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    // Main window is created, set main page for this ability
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 初始化主题管理器
    this.initializeTheme();
    
    // 初始化断点系统
    this.initializeBreakpoint();

    // 加载首页（时空回响主页）
    windowStage.loadContent('pages/IndexPage', (err, data) => {
      if (err.code) {
        hilog.error(0x0000, 'testTag', 'Failed to load the content. Reason: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      hilog.info(0x0000, 'testTag', 'Succeeded in loading the content. Data: %{public}s', JSON.stringify(data) ?? '');
    });
  }

  onWindowStageDestroy() {
    // Main window is destroyed, release UI related resources
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground() {
    // Ability has brought to foreground
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onForeground');
    
    // 用户打开App时，主动触发一次权重重算
    this.triggerManualWeightUpdate();
  }

  onBackground() {
    // Ability has back to background
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onBackground');
  }
  
  /**
   * 启动定期权重更新任务
   */
  private async startWeightUpdateTask(): Promise<void> {
    try {
      const success = await this.weightScheduler.startPeriodicUpdate();
      if (success) {
        hilog.info(0x0000, 'testTag', '%{public}s', 'Weight update task started');
      } else {
        hilog.error(0x0000, 'testTag', '%{public}s', 'Failed to start weight update task');
      }
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'Failed to start weight update task: %{public}s', JSON.stringify(error) ?? '');
    }
  }
  
  /**
   * 停止定期权重更新任务
   */
  private async stopWeightUpdateTask(): Promise<void> {
    try {
      const success = await this.weightScheduler.stopPeriodicUpdate();
      if (success) {
        hilog.info(0x0000, 'testTag', '%{public}s', 'Weight update task stopped');
      } else {
        hilog.error(0x0000, 'testTag', '%{public}s', 'Failed to stop weight update task');
      }
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'Failed to stop weight update task: %{public}s', JSON.stringify(error) ?? '');
    }
  }
  
  /**
   * 手动触发权重更新
   */
  private async triggerManualWeightUpdate(): Promise<void> {
    try {
      const success = await this.weightScheduler.triggerManualUpdate();
      if (success) {
        hilog.info(0x0000, 'testTag', '%{public}s', 'Manual weight update triggered');
      } else {
        hilog.error(0x0000, 'testTag', '%{public}s', 'Failed to trigger manual weight update');
      }
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'Failed to trigger manual weight update: %{public}s', JSON.stringify(error) ?? '');
    }
  }
  
  /**
   * 初始化主题管理器
   */
  private async initializeTheme(): Promise<void> {
    try {
      await this.themeManager.initialize(this.context);
      hilog.info(0x0000, 'testTag', '%{public}s', 'Theme manager initialized');
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'Failed to initialize theme manager: %{public}s', JSON.stringify(error) ?? '');
    }
  }
  
  /**
   * 初始化断点系统
   */
  private async initializeBreakpoint(): Promise<void> {
    try {
      // 获取默认显示器信息
      const defaultDisplay = display.getDefaultDisplaySync();
      const screenWidth = defaultDisplay.width;
      
      // 初始化断点系统
      this.breakpointSystem.initialize(screenWidth);
      
      hilog.info(0x0000, 'testTag', 'Breakpoint system initialized, width: %{public}d', screenWidth);
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'Failed to initialize breakpoint system: %{public}s', JSON.stringify(error) ?? '');
      // 使用默认值
      this.breakpointSystem.initialize(360);
    }
  }
}
