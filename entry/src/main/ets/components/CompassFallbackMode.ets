import { AROrientation, ARPosition } from '../model/ARPoseModel';

/**
 * 2D罗盘降级模式组件
 * 当设备不支持AR Engine时，使用罗盘和距离引导
 */
@Component
export struct CompassFallbackMode {
  @Prop targetPosition: ARPosition | null = null;
  @Prop currentPosition: ARPosition | null = null;
  @Prop targetOrientation: AROrientation | null = null;
  @Prop currentOrientation: AROrientation | null = null;
  @Prop distance: number = 0;
  @Prop bearing: number = 0; // 目标方向（相对于正北）
  
  build() {
    Column() {
      // 标题
      Text('2D 罗盘引导模式')
        .fontSize(24)
        .fontColor('#FFFFFF')
        .fontWeight(FontWeight.Bold)
        .margin({ top: 60, bottom: 32 })
      
      // 罗盘
      Stack() {
        // 罗盘背景
        Column() {
          this.CompassBackground()
        }
        .width(280)
        .height(280)
        
        // 方向指针
        if (this.targetOrientation) {
          this.DirectionArrow()
        }
      }
      .width(280)
      .height(280)
      .margin({ bottom: 32 })
      
      // 距离信息
      Column() {
        Row() {
          Text('距离目标:')
            .fontSize(18)
            .fontColor('#FFFFFF')
          
          Text(`${this.distance.toFixed(1)} 米`)
            .fontSize(24)
            .fontColor('#4A90E2')
            .fontWeight(FontWeight.Bold)
            .margin({ left: 12 })
        }
        .margin({ bottom: 16 })
        
        Row() {
          Text('方向:')
            .fontSize(18)
            .fontColor('#FFFFFF')
          
          Text(this.getBearingText())
            .fontSize(24)
            .fontColor('#4A90E2')
            .fontWeight(FontWeight.Bold)
            .margin({ left: 12 })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 32 })
      
      // 提示信息
      Column() {
        Text('⚠️ 当前设备不支持 AR Engine')
          .fontSize(16)
          .fontColor('#FF9800')
          .margin({ bottom: 12 })
        
        Text('请使用罗盘和距离引导找到记忆位置')
          .fontSize(14)
          .fontColor('#FFFFFF99')
          .textAlign(TextAlign.Center)
          .width('80%')
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: 32, right: 32 })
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
  
  /**
   * 罗盘背景
   */
  @Builder
  CompassBackground() {
    Stack() {
      // 外圈
      Column() {
        Column() {
          // 方向标记
          Row() {
            Text('N')
              .fontSize(20)
              .fontColor('#FF5722')
              .fontWeight(FontWeight.Bold)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 16 })
          
          Blank().layoutWeight(1)
          
          Row() {
            Text('S')
              .fontSize(18)
              .fontColor('#FFFFFF')
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 16 })
        }
        .width('100%')
        .height('100%')
        
        // 左右标记
        Row() {
          Text('W')
            .fontSize(18)
            .fontColor('#FFFFFF')
          
          Blank().layoutWeight(1)
          
          Text('E')
            .fontSize(18)
            .fontColor('#FFFFFF')
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width(260)
      .height(260)
      .borderRadius(130)
      .borderWidth(3)
      .borderColor('#4A90E2')
      .backgroundColor('#00000040')
      
      // 中心点
      Column() {
        Column() {
          Row()
            .width(8)
            .height(8)
            .backgroundColor('#4A90E2')
            .borderRadius(4)
        }
        .width(20)
        .height(20)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width(20)
      .height(20)
    }
    .width(280)
    .height(280)
    .alignContent(Alignment.Center)
  }
  
  /**
   * 方向箭头
   */
  @Builder
  DirectionArrow() {
    Column() {
      // 箭头（指向目标方向）
      Column() {
        Text('▲')
          .fontSize(32)
          .fontColor('#4A90E2')
      }
      .width(40)
      .height(40)
      .justifyContent(FlexAlign.Center)
    }
    .width(40)
    .height(40)
    .rotate({
      angle: this.bearing
    })
  }
  
  /**
   * 获取方向文本
   */
  private getBearingText(): string {
    const bearing = this.bearing % 360;
    
    if (bearing >= 337.5 || bearing < 22.5) {
      return '正北';
    } else if (bearing >= 22.5 && bearing < 67.5) {
      return '东北';
    } else if (bearing >= 67.5 && bearing < 112.5) {
      return '正东';
    } else if (bearing >= 112.5 && bearing < 157.5) {
      return '东南';
    } else if (bearing >= 157.5 && bearing < 202.5) {
      return '正南';
    } else if (bearing >= 202.5 && bearing < 247.5) {
      return '西南';
    } else if (bearing >= 247.5 && bearing < 292.5) {
      return '正西';
    } else {
      return '西北';
    }
  }
}

/**
 * 2D降级模式的内容浏览组件
 */
@Component
export struct FallbackContentBrowser {
  @Prop description: string = '';
  @Prop imageUri: string = '';
  @Prop voicePath: string = '';
  
  build() {
    Column() {
      // 文字内容
      if (this.description) {
        Column() {
          Text('记忆内容')
            .fontSize(20)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 16 })
          
          Text(this.description)
            .fontSize(16)
            .fontColor('#FFFFFF')
            .lineHeight(28)
            .padding(16)
            .backgroundColor('#00000040')
            .borderRadius(12)
        }
        .width('90%')
        .margin({ bottom: 24 })
      }
      
      // 图片
      if (this.imageUri) {
        Column() {
          Text('记忆图片')
            .fontSize(20)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 16 })
          
          Image(this.imageUri)
            .width('90%')
            .height(300)
            .objectFit(ImageFit.Cover)
            .borderRadius(12)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ bottom: 24 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16 })
  }
}
