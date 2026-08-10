import router from '@ohos.router';
import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { MemoryModel } from '../model/MemoryModel';
import { ARPoseData, AR_ALIGNMENT_THRESHOLD, PoseDeviation, AROrientation, ARPosition } from '../model/ARPoseModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { DeviceSensorManager, DeviceSensorData } from '../utils/DeviceSensorManager';
import { PoseAlignmentCalculator } from '../utils/PoseAlignmentCalculator';
import { ARGuidanceHint, TTSManager } from '../components/ARGuidanceHint';
import { PhoneOutlineFrame, PoseDeviationIndicator } from '../components/PhoneOutlineFrame';
import { HistoryImageOverlay, ARCameraPreview, OverlaySuccessHint } from '../components/HistoryImageOverlay';
import { CompassFallbackMode, FallbackContentBrowser } from '../components/CompassFallbackMode';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * AR体验阶段
 */
type ARExperiencePhase = 'initializing' | 'guiding' | 'aligned' | 'overlaying';

/**
 * AR时空重现页面
 * 让探索者精确还原埋藏者当时的拍摄视角
 */
@Entry
@Component
struct ARExperiencePage {
  // 记忆数据
  @State memory: MemoryModel | null = null;
  @State arPoseData: ARPoseData | null = null;
  
  // 设备姿态
  @State currentOrientation: AROrientation = { pitch: 0, roll: 0, yaw: 0 };
  @State currentPosition: ARPosition = { latitude: 0, longitude: 0, altitude: 0, accuracy: 0 };
  
  // 姿态偏差
  @State poseDeviation: PoseDeviation = {
    positionDeviation: 999,
    angleDeviation: 999,
    isAligned: false,
    guidance: {
      horizontalDirection: 'ok',
      verticalDirection: 'ok',
      rotationDirection: 'ok',
      text: '请调整手机姿态...'
    }
  };
  
  // AR体验状态
  @State phase: ARExperiencePhase = 'initializing';
  @State isARSupported: boolean = true;
  @State isLoading: boolean = true;
  @State frameOpacity: number = 0.6;
  @State overlayOpacity: number = 0.0;
  @State showSuccessHint: boolean = false;
  @State isViewLocked: boolean = false; // 视角锁定状态
  @State lockedPose: ARPoseData | null = null; // 锁定的姿态数据
  
  // 数据库和传感器管理器
  private database: MemoryDatabase | null = null;
  private sensorManager: DeviceSensorManager = new DeviceSensorManager();
  private ttsManager: TTSManager = new TTSManager();
  private memoryId: string = '';
  
  // 定时器
  private guidanceTimer: number = -1;
  private vibrationTriggered: boolean = false;
  
  async aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, Object>;
    if (params && params['memoryId']) {
      this.memoryId = params['memoryId'] as string;
    }
    
    // 初始化数据库
    const context = getContext(this);
    this.database = MemoryDatabase.getInstance(context);
    await this.database.initialize();
    
    // 初始化TTS
    await this.ttsManager.initialize();
    
    // 检查AR支持
    this.isARSupported = await this.checkARSupport();
    
    // 加载记忆数据
    await this.loadMemoryData();
    
    // 订阅传感器
    this.subscribeSensors();
    
    // 开始引导
    this.startGuidance();
    
    this.isLoading = false;
  }
  
  aboutToDisappear() {
    this.cleanup();
  }
  
  build() {
    Stack() {
      if (this.isLoading) {
        // 加载中
        this.LoadingView()
      } else if (!this.isARSupported) {
        // 2D降级模式
        this.FallbackModeView()
      } else {
        // AR模式
        this.ARModeView()
      }
      
      // 顶部退出按钮
      this.ExitButton()
    }
    .width('100%')
    .height('100%')
  }
  
  /**
   * 加载视图
   */
  @Builder
  LoadingView() {
    Column() {
      LoadingProgress()
        .width(48)
        .height(48)
        .color('#4A90E2')
      
      Text('初始化AR会话...')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .margin({ top: 16 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#1a1a2e')
  }
  
  /**
   * AR模式视图
   */
  @Builder
  ARModeView() {
    Stack() {
      // 底层：摄像头预览
      ARCameraPreview()
      
      // 中层：历史影像叠加（对齐后显示）
      if (this.memory && this.memory.imagePath) {
        HistoryImageOverlay({
          imageUri: this.memory.imagePath,
          overlayOpacity: 0.9,
          isVisible: this.phase === 'overlaying'
        })
      }
      
      // 上层：手机轮廓线框（引导阶段显示）
      PhoneOutlineFrame({
        targetOrientation: this.arPoseData?.orientation ?? null,
        currentOrientation: this.currentOrientation,
        frameOpacity: this.frameOpacity,
        isVisible: this.phase === 'guiding'
      })
      
      // 引导提示
      ARGuidanceHint({
        guidanceText: this.poseDeviation.guidance.text,
        isAligned: this.poseDeviation.isAligned,
        showHint: this.phase === 'guiding'
      })
      
      // 姿态偏差指示器
      if (this.phase === 'guiding') {
        Column() {
          PoseDeviationIndicator({
            positionDeviation: this.poseDeviation.positionDeviation,
            angleDeviation: this.poseDeviation.angleDeviation,
            isAligned: this.poseDeviation.isAligned
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({ bottom: 100 })
      }
      
      // 叠影成功提示
      OverlaySuccessHint({
        isVisible: this.showSuccessHint
      })
      
      // 视角锁定按钮（仅在引导阶段显示）
      if (this.phase === 'guiding') {
        Column() {
          Button(this.isViewLocked ? '已锁定视角' : '锁定当前视角')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
            .backgroundColor(this.isViewLocked ? '#4CAF50' : '#2196F3')
            .borderRadius(24)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .enabled(!this.isViewLocked)
            .opacity(this.isViewLocked ? 0.7 : 1.0)
            .onClick(() => {
              this.lockCurrentView();
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .alignItems(HorizontalAlign.Center)
        .padding({ bottom: 180 })
      }
    }
    .width('100%')
    .height('100%')
  }
  
  /**
   * 锁定当前视角
   */
  private lockCurrentView(): void {
    if (this.isViewLocked) {
      return;
    }
    
    // 保存当前姿态数据
    this.lockedPose = {
      orientation: {
        pitch: this.currentOrientation.pitch,
        yaw: this.currentOrientation.yaw,
        roll: this.currentOrientation.roll
      },
      position: {
        latitude: this.currentPosition.latitude,
        longitude: this.currentPosition.longitude,
        altitude: this.currentPosition.altitude,
        accuracy: this.currentPosition.accuracy
      },
      capturedAt: Date.now()
    };
    
    this.isViewLocked = true;
    
    // 停止传感器更新（冻结AR画面）
    this.sensorManager.unsubscribeOrientation();
    
    // 触发震动反馈
    vibrator.startVibration({
      type: 'time',
      duration: 200
    }, {
      id: 0,
      usage: 'unknown'
    }).catch((err: BusinessError) => {
      console.error(`[ARExperiencePage] Vibration failed: ${err.message}`);
    });
    
    // 语音提示
    this.ttsManager.speak('视角已锁定，请确认埋藏位置');
    
    console.info('[ARExperiencePage] View locked:', JSON.stringify(this.lockedPose));
  }
  
  /**
   * 解锁视角
   */
  private unlockView(): void {
    if (!this.isViewLocked) {
      return;
    }
    
    this.isViewLocked = false;
    this.lockedPose = null;
    
    // 重新订阅传感器
    this.sensorManager.subscribeOrientation((data: DeviceSensorData) => {
      this.currentOrientation = data.orientation;
      if (data.position) {
        this.currentPosition = data.position;
      }
      this.updatePoseDeviation();
    });
    
    console.info('[ARExperiencePage] View unlocked');
  }
  
  /**
   * 2D降级模式视图
   */
  @Builder
  FallbackModeView() {
    Column() {
      // 罗盘引导
      CompassFallbackMode({
        targetPosition: this.arPoseData?.position ?? null,
        currentPosition: this.currentPosition,
        targetOrientation: this.arPoseData?.orientation ?? null,
        currentOrientation: this.currentOrientation,
        distance: this.poseDeviation.positionDeviation,
        bearing: this.currentOrientation.yaw
      })
      
      // 内容浏览
      if (this.memory) {
        FallbackContentBrowser({
          description: this.memory.description,
          imageUri: this.memory.imagePath,
          voicePath: this.memory.voicePath
        })
      }
      
      // 底部导航栏
      BottomNavBar({ currentTab: 0 })
    }
    .width('100%')
    .height('100%')
  }
  
  /**
   * 退出按钮
   */
  @Builder
  ExitButton() {
    Row() {
      Button() {
        Row() {
          Text('←')
            .fontSize(20)
            .fontColor(Color.White)
          
          Text('退出重现')
            .fontSize(16)
            .fontColor(Color.White)
            .margin({ left: 8 })
        }
      }
      .height(44)
      .backgroundColor('#00000080')
      .borderRadius(22)
      .padding({ left: 16, right: 16 })
      .onClick(() => {
        router.back();
      })
    }
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .padding({ left: 16, top: 48 })
  }
  
  /**
   * 检查AR支持
   */
  private async checkARSupport(): Promise<boolean> {
    // 检查传感器支持
    const hasSensor = await DeviceSensorManager.isSensorAvailable();
    
    // 实际应用中，这里应该检查AREngine支持
    // 目前假设支持
    return hasSensor;
  }
  
  /**
   * 加载记忆数据
   */
  private async loadMemoryData(): Promise<void> {
    if (!this.database || !this.memoryId) {
      return;
    }
    
    try {
      const memory = await this.database.queryMemoryById(this.memoryId);
      if (memory) {
        this.memory = memory;
        
        // 从记忆中提取AR姿态数据
        this.arPoseData = this.extractARPoseData(memory);
        
        console.info(`[ARExperience] Loaded memory: ${memory.id}`);
      }
    } catch (error) {
      console.error(`[ARExperience] Failed to load memory: ${error}`);
    }
  }
  
  /**
   * 从记忆中提取AR姿态数据
   */
  private extractARPoseData(memory: MemoryModel): ARPoseData {
    return {
      position: {
        latitude: memory.location.latitude,
        longitude: memory.location.longitude,
        altitude: memory.location.altitude ?? 0,
        accuracy: 5.0 // 默认精度
      },
      orientation: {
        // 从记忆的空间锚定数据中提取姿态角度
        pitch: memory.spatialAnchor.pitch ?? 0,
        roll: memory.spatialAnchor.roll ?? 0,
        yaw: memory.spatialAnchor.yaw ?? 0
      },
      capturedAt: memory.createdAt
    };
  }
  
  /**
   * 订阅传感器
   */
  private subscribeSensors(): void {
    this.sensorManager.subscribeOrientation((data: DeviceSensorData) => {
      this.currentOrientation = data.orientation;
      
      if (data.position) {
        this.currentPosition = data.position;
      }
      
      // 计算姿态偏差
      if (this.arPoseData && this.phase === 'guiding') {
        this.updatePoseDeviation();
      }
    }, 100); // 100ms采样间隔
  }
  
  /**
   * 更新姿态偏差
   */
  private updatePoseDeviation(): void {
    if (!this.arPoseData) {
      return;
    }
    
    this.poseDeviation = PoseAlignmentCalculator.calculateDeviation(
      this.currentOrientation,
      this.arPoseData.orientation,
      this.currentPosition,
      this.arPoseData.position
    );
    
    // 检查是否对齐
    if (this.poseDeviation.isAligned && !this.vibrationTriggered) {
      this.onAligned();
    }
  }
  
  /**
   * 开始引导
   */
  private startGuidance(): void {
    this.phase = 'guiding';
    
    // 播报初始提示
    this.ttsManager.speak('请将手机调整到目标姿态，跟随引导提示');
    
    // 定期更新引导提示
    this.guidanceTimer = setInterval(() => {
      if (this.phase === 'guiding' && this.poseDeviation.guidance.text) {
        // TTS播报在ARGuidanceHint组件中处理
      }
    }, AR_ALIGNMENT_THRESHOLD.GUIDANCE_UPDATE_INTERVAL);
  }
  
  /**
   * 对齐成功处理
   */
  private onAligned(): void {
    this.vibrationTriggered = true;
    
    // 触发震动
    this.triggerVibration();
    
    // 播报成功提示
    this.ttsManager.speak('太棒了！你已找到埋藏者的视角');
    
    // 淡出手机轮廓
    this.fadeOutFrame();
    
    // 进入叠影阶段
    setTimeout(() => {
      this.phase = 'overlaying';
      this.showSuccessHint = true;
      
      // 自动播放语音
      if (this.memory && this.memory.voicePath) {
        // 语音播放逻辑在VoicePlayer组件中实现
        console.info('[ARExperience] Auto-playing voice');
      }
      
      // 3秒后隐藏成功提示
      setTimeout(() => {
        this.showSuccessHint = false;
      }, 3000);
    }, 1500);
  }
  
  /**
   * 触发震动
   */
  private triggerVibration(): void {
    try {
      vibrator.startVibration({
        type: 'time',
        duration: AR_ALIGNMENT_THRESHOLD.VIBRATION_DURATION
      }, {
        usage: 'physicalFeedback'
      }, (error: BusinessError) => {
        if (error) {
          console.error(`[ARExperience] Vibration failed: ${error.code}`);
        } else {
          console.info('[ARExperience] Vibration triggered');
        }
      });
    } catch (error) {
      console.error('[ARExperience] Failed to trigger vibration:', error);
    }
  }
  
  /**
   * 淡出手机轮廓
   */
  private fadeOutFrame(): void {
    const duration = 1000;
    const steps = 20;
    const stepDuration = duration / steps;
    let currentStep = 0;
    
    const fadeTimer = setInterval(() => {
      currentStep++;
      this.frameOpacity = 0.6 * (1 - currentStep / steps);
      
      if (currentStep >= steps) {
        clearInterval(fadeTimer);
        this.frameOpacity = 0;
      }
    }, stepDuration);
  }
  
  /**
   * 清理资源
   */
  private cleanup(): void {
    // 取消传感器订阅
    this.sensorManager.unsubscribeOrientation();
    
    // 释放TTS
    this.ttsManager.release();
    
    // 清除定时器
    if (this.guidanceTimer !== -1) {
      clearInterval(this.guidanceTimer);
      this.guidanceTimer = -1;
    }
    
    console.info('[ARExperience] Resources cleaned up');
  }
}
