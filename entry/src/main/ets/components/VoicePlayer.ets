/**
 * 语音播放器组件
 * 带波形动画和播放控制
 */
@Component
export struct VoicePlayer {
  @Prop voicePath: string = '';
  @State isPlaying: boolean = false;
  @State playProgress: number = 0; // 0-100
  @State duration: number = 0; // 总时长（秒）
  @State currentTime: number = 0; // 当前播放时间（秒）
  private playTimer: number = -1;
  
  aboutToDisappear() {
    this.stopPlayTimer();
  }
  
  build() {
    Column() {
      if (this.voicePath && this.voicePath.length > 0) {
        // 语音播放条
        Row() {
          // 播放/暂停按钮
          Button() {
            Text(this.isPlaying ? '⏸' : '▶️')
              .fontSize(24)
              .fontColor(Color.White)
          }
          .width(48)
          .height(48)
          .backgroundColor(this.isPlaying ? '#FF6B6B' : '#4A90E2')
          .borderRadius(24)
          .onClick(() => {
            this.togglePlay();
          })
          
          // 波形动画区域
          Column() {
            // 波形条
            Row() {
              ForEach(this.getWaveformBars(), (height: number, index: number) => {
                Column() {
                  Column() {
                    Blank()
                  }
                  .width(3)
                  .height(this.isPlaying ? height : height * 0.5)
                  .backgroundColor(this.isPlaying ? '#4A90E2' : '#D0D0D0')
                  .borderRadius(2)
                  .animation({
                    duration: 300,
                    curve: Curve.EaseInOut
                  })
                }
                .height(40)
                .justifyContent(FlexAlign.Center)
              }, (height: number, index: number) => index.toString())
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
            
            // 进度条
            Row() {
              Text(this.formatTime(this.currentTime))
                .fontSize(10)
                .fontColor('#999999')
              
              Blank().layoutWeight(1)
              
              Text(this.formatTime(this.duration))
                .fontSize(10)
                .fontColor('#999999')
            }
            .width('100%')
            .margin({ top: 4 })
          }
          .layoutWeight(1)
          .margin({ left: 12, right: 12 })
          
          // 进度滑块
          Slider({
            value: this.playProgress,
            min: 0,
            max: 100,
            step: 1
          })
          .width(60)
          .height(4)
          .blockColor('#4A90E2')
          .trackColor('#E0E0E0')
          .selectedColor('#4A90E2')
          .onChange((value: number) => {
            this.playProgress = value;
            this.currentTime = (value / 100) * this.duration;
          })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#F8F8F8')
        .borderRadius(12)
        .alignItems(VerticalAlign.Center)
      } else {
        // 无语音占位
        Row() {
          Text('🎤')
            .fontSize(32)
            .fontColor('#CCCCCC')
          
          Text('暂无语音')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ left: 12 })
        }
        .width('100%')
        .height(80)
        .backgroundColor('#F5F5F5')
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
  }
  
  /**
   * 切换播放状态
   */
  private togglePlay(): void {
    if (this.isPlaying) {
      this.pauseVoice();
    } else {
      this.playVoice();
    }
  }
  
  /**
   * 播放语音
   */
  private playVoice(): void {
    this.isPlaying = true;
    // 模拟播放进度
    if (this.duration === 0) {
      this.duration = 30; // 默认30秒
    }
    this.startPlayTimer();
  }
  
  /**
   * 暂停语音
   */
  private pauseVoice(): void {
    this.isPlaying = false;
    this.stopPlayTimer();
  }
  
  /**
   * 启动播放计时器
   */
  private startPlayTimer(): void {
    this.stopPlayTimer();
    this.playTimer = setInterval(() => {
      if (this.currentTime < this.duration) {
        this.currentTime += 0.1;
        this.playProgress = (this.currentTime / this.duration) * 100;
      } else {
        this.isPlaying = false;
        this.currentTime = 0;
        this.playProgress = 0;
        this.stopPlayTimer();
      }
    }, 100);
  }
  
  /**
   * 停止播放计时器
   */
  private stopPlayTimer(): void {
    if (this.playTimer !== -1) {
      clearInterval(this.playTimer);
      this.playTimer = -1;
    }
  }
  
  /**
   * 获取波形条高度数组
   */
  private getWaveformBars(): number[] {
    const bars: number[] = [];
    for (let i = 0; i < 30; i++) {
      // 生成随机波形高度
      const baseHeight = 20;
      const variation = Math.sin(i * 0.5) * 15 + Math.random() * 10;
      bars.push(Math.max(8, baseHeight + variation));
    }
    return bars;
  }
  
  /**
   * 格式化时间
   */
  private formatTime(seconds: number): string {
    const mins = Math.floor(seconds / 60);
    const secs = Math.floor(seconds % 60);
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  }
}
