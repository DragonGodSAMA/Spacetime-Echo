/**
 * 历史影像叠加组件
 * 当用户对齐后，历史影像以90%透明度叠加在摄像头实时画面上
 */
@Component
export struct HistoryImageOverlay {
  @Prop imageUri: string = '';
  @Prop overlayOpacity: number = 0.0;
  @Prop isVisible: boolean = false;
  @State fadeInProgress: number = 0.0;
  
  private animationTimer: number = -1;
  
  aboutToDisappear(): void {
    this.cancelAnimation();
  }
  
  build() {
    Stack() {
      if (this.isVisible && this.imageUri) {
        // 历史影像
        Image(this.imageUri)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .opacity(this.overlayOpacity * this.fadeInProgress)
        
        // 叠影效果边框
        Column() {
          Column() {
            // 顶部标题
            Row() {
              Text('时空叠影')
                .fontSize(20)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Bold)
              
              Text('✨')
                .fontSize(24)
                .margin({ left: 8 })
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .padding({ top: 40, bottom: 20 })
            
            Blank().layoutWeight(1)
            
            // 底部提示
            Column() {
              Text('历史影像已与现实重合')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .textAlign(TextAlign.Center)
              
              Text('这就是埋藏者当年的视角')
                .fontSize(14)
                .fontColor('#FFFFFF99')
                .margin({ top: 8 })
            }
            .width('100%')
            .padding({ bottom: 60 })
          }
          .width('100%')
          .height('100%')
          .opacity(this.fadeInProgress)
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#00000000')
  }
  
  /**
   * 开始淡入动画
   */
  private startFadeIn(): void {
    this.cancelAnimation();
    
    const duration = 2000; // 2秒淡入
    const steps = 40;
    const stepDuration = duration / steps;
    let currentStep = 0;
    
    this.animationTimer = setInterval(() => {
      currentStep++;
      this.fadeInProgress = currentStep / steps;
      
      if (currentStep >= steps) {
        this.cancelAnimation();
        this.fadeInProgress = 1.0;
      }
    }, stepDuration);
  }
  
  /**
   * 取消动画
   */
  private cancelAnimation(): void {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
      this.animationTimer = -1;
    }
  }
}

/**
 * AR相机预览组件
 * 显示摄像头实时画面
 */
@Component
export struct ARCameraPreview {
  @Prop previewWidth: number = 1080;
  @Prop previewHeight: number = 1920;
  
  build() {
    Stack() {
      // 模拟相机预览背景
      Column() {
        // 实际应用中，这里应该使用XComponent绑定AREngine的相机预览
        // 目前使用渐变背景模拟
        Column() {
          Text('📷')
            .fontSize(64)
            .opacity(0.3)
          
          Text('AR相机预览')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .opacity(0.5)
            .margin({ top: 16 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .linearGradient({
        angle: 180,
        colors: [
          ['#1a1a2e', 0.0],
          ['#16213e', 0.5],
          ['#0f3460', 1.0]
        ]
      })
    }
    .width('100%')
    .height('100%')
  }
}

/**
 * 叠影成功提示组件
 */
@Component
export struct OverlaySuccessHint {
  @Prop isVisible: boolean = false;
  @State showAnimation: boolean = false;
  
  build() {
    Column() {
      if (this.isVisible) {
        Row() {
          Column() {
            Text('🎉')
              .fontSize(48)
            
            Text('时空叠影成功！')
              .fontSize(24)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Bold)
              .margin({ top: 16 })
            
            Text('你已还原了埋藏者的视角')
              .fontSize(16)
              .fontColor('#FFFFFF99')
              .margin({ top: 8 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .width('90%')
        .padding(32)
        .backgroundColor('#4CAF50CC')
        .borderRadius(24)
        .shadow({
          radius: 16,
          color: '#4CAF5080',
          offsetX: 0,
          offsetY: 8
        })
      }
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ top: 100 })
  }
}
