import { BusinessError } from '@kit.BasicServicesKit';

/**
 * TTS引擎封装类
 * 注意：由于HarmonyOS TTS API的复杂性，当前版本暂时使用console模拟
 */
export class TTSManager {
  private isInitialized: boolean = false;
  
  /**
   * 初始化TTS引擎
   */
  async initialize(): Promise<boolean> {
    if (this.isInitialized) {
      return true;
    }
    
    // 暂时使用console模拟TTS
    this.isInitialized = true;
    console.info('[TTS] Engine initialized (console mode)');
    return true;
  }
  
  /**
   * 播报文本
   * @param text 要播报的文本
   */
  speak(text: string): void {
    if (!this.isInitialized) {
      console.warn('[TTS] Engine not initialized');
      return;
    }
    
    // 暂时使用console模拟TTS播报
    console.info(`[TTS] Speaking: ${text}`);
  }
  
  /**
   * 停止播报
   */
  stop(): void {
    console.info('[TTS] Stopped');
  }
  
  /**
   * 释放资源
   */
  release(): void {
    this.isInitialized = false;
    console.info('[TTS] Engine released');
  }
}

/**
 * AR引导提示组件
 * 显示文字提示并播放TTS语音
 */
@Component
export struct ARGuidanceHint {
  @Prop guidanceText: string = '请调整手机姿态...';
  @Prop isAligned: boolean = false;
  @Prop showHint: boolean = true;
  
  private ttsManager: TTSManager = new TTSManager();
  private lastSpokenText: string = '';
  private speakTimer: number = -1;
  
  aboutToAppear(): void {
    this.ttsManager.initialize();
  }
  
  aboutToDisappear(): void {
    this.ttsManager.release();
    this.cancelSpeakTimer();
  }
  
  build() {
    Column() {
      if (this.showHint) {
        // 提示背景
        Row() {
          // 图标
          Text(this.isAligned ? '✓' : '🎯')
            .fontSize(24)
            .margin({ right: 12 })
          
          // 文字提示
          Text(this.guidanceText)
            .fontSize(18)
            .fontColor(Color.White)
            .fontWeight(this.isAligned ? FontWeight.Bold : FontWeight.Normal)
            .layoutWeight(1)
        }
        .width('90%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .backgroundColor(this.isAligned ? '#4CAF50CC' : '#000000CC')
        .borderRadius(16)
        .shadow({
          radius: 8,
          color: '#00000040',
          offsetX: 0,
          offsetY: 4
        })
      }
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ top: 80 })
  }
  
  /**
   * 引导文字变化处理
   */
  private onGuidanceTextChange(): void {
    // 避免重复播报
    if (this.guidanceText === this.lastSpokenText) {
      return;
    }
    
    // 延迟播报，避免频繁触发
    this.cancelSpeakTimer();
    this.speakTimer = setTimeout(() => {
      this.ttsManager.speak(this.guidanceText);
      this.lastSpokenText = this.guidanceText;
    }, 500);
  }
  
  /**
   * 取消播报定时器
   */
  private cancelSpeakTimer(): void {
    if (this.speakTimer !== -1) {
      clearTimeout(this.speakTimer);
      this.speakTimer = -1;
    }
  }
}
