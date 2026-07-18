import { AROrientation } from '../model/ARPoseModel';

/**
 * 手机轮廓线框组件
 * 在AR视图中显示目标姿态的手机轮廓，帮助用户对齐
 */
@Component
export struct PhoneOutlineFrame {
  @Prop targetOrientation: AROrientation | null = null;
  @Prop currentOrientation: AROrientation | null = null;
  @Prop frameOpacity: number = 0.6;
  @Prop isVisible: boolean = true;
  
  build() {
    Stack() {
      if (this.isVisible && this.targetOrientation) {
        // 手机轮廓
        Column() {
          // 手机外框
          Column() {
            // 屏幕区域
            Column() {
              // 顶部听筒
              Row() {
                Row()
                  .width(60)
                  .height(4)
                  .backgroundColor('#333333')
                  .borderRadius(2)
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              .margin({ top: 8 })
              
              // 屏幕内容区（半透明）
              Column() {
                // 相机取景框
                Column() {
                  // 四个角标
                  Row() {
                    this.CornerMark()
                    Blank().layoutWeight(1)
                    this.CornerMark()
                  }
                  .width('100%')
                  
                  Blank().layoutWeight(1)
                  
                  Row() {
                    this.CornerMark()
                    Blank().layoutWeight(1)
                    this.CornerMark()
                  }
                  .width('100%')
                }
                .width('80%')
                .height('60%')
                .borderWidth(1)
                .borderColor('#4A90E280')
                .borderRadius(4)
                
                // 提示文字
                Text('对齐此位置')
                  .fontSize(16)
                  .fontColor('#FFFFFF')
                  .margin({ top: 16 })
              }
              .layoutWeight(1)
              .width('90%')
              .margin({ top: 16, bottom: 16 })
              .backgroundColor('#FFFFFF20')
              .borderRadius(8)
              
              // 底部 Home 指示条
              Row() {
                Row()
                  .width(100)
                  .height(4)
                  .backgroundColor('#333333')
                  .borderRadius(2)
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              .margin({ bottom: 8 })
            }
            .width('100%')
            .layoutWeight(1)
          }
          .width('100%')
          .height('100%')
          .backgroundColor('#00000040')
          .borderRadius(24)
          .borderWidth(2)
          .borderColor('#4A90E2')
        }
        .width(180)
        .height(360)
        .opacity(this.frameOpacity)
        .shadow({
          radius: 16,
          color: '#4A90E240',
          offsetX: 0,
          offsetY: 8
        })
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }
  
  /**
   * 角标组件
   */
  @Builder
  CornerMark() {
    Column() {
      Row()
        .width(20)
        .height(3)
        .backgroundColor('#4A90E2')
      
      Column()
        .width(3)
        .height(20)
        .backgroundColor('#4A90E2')
        .margin({ top: -3 })
    }
    .width(20)
    .height(20)
  }
}

/**
 * 姿态偏差指示器
 * 显示当前姿态与目标姿态的偏差
 */
@Component
export struct PoseDeviationIndicator {
  @Prop positionDeviation: number = 0;
  @Prop angleDeviation: number = 0;
  @Prop isAligned: boolean = false;
  
  build() {
    Column() {
      // 位置偏差
      Row() {
        Text('位置偏差:')
          .fontSize(14)
          .fontColor('#FFFFFF')
        
        Text(`${this.positionDeviation.toFixed(2)}m`)
          .fontSize(14)
          .fontColor(this.positionDeviation < 0.5 ? '#4CAF50' : '#FF5722')
          .fontWeight(FontWeight.Bold)
          .margin({ left: 8 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 8 })
      
      // 角度偏差
      Row() {
        Text('角度偏差:')
          .fontSize(14)
          .fontColor('#FFFFFF')
        
        Text(`${this.angleDeviation.toFixed(1)}°`)
          .fontSize(14)
          .fontColor(this.angleDeviation < 5 ? '#4CAF50' : '#FF5722')
          .fontWeight(FontWeight.Bold)
          .margin({ left: 8 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      
      // 达标提示
      if (this.isAligned) {
        Row() {
          Text('✓ 已对齐')
            .fontSize(16)
            .fontColor('#4CAF50')
            .fontWeight(FontWeight.Bold)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ top: 12 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#00000080')
    .borderRadius(12)
  }
}
