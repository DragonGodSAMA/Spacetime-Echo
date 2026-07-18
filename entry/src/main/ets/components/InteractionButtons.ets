/**
 * 互动按钮组件
 * 包含"点亮"和"感谢"按钮
 */
@Component
export struct InteractionButtons {
  @Link likeCount: number;
  @Link thankCount: number;
  @Link dynamicWeight: number;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  private toastTimer: number = -1;
  
  aboutToDisappear() {
    this.hideToast();
  }
  
  build() {
    Column() {
      // 互动按钮区域
      Row() {
        // 点亮按钮
        Column() {
          Button() {
            Column() {
              Text('💡')
                .fontSize(28)
              
              Text('点亮')
                .fontSize(14)
                .fontColor(Color.White)
                .margin({ top: 4 })
            }
          }
          .width(100)
          .height(80)
          .backgroundColor('#FFD700')
          .borderRadius(16)
          .onClick(() => {
            this.handleLike();
          })
          
          Text(`${this.likeCount}`)
            .fontSize(16)
            .fontColor('#FFD700')
            .fontWeight(FontWeight.Bold)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        
        Blank().width(24)
        
        // 感谢按钮
        Column() {
          Button() {
            Column() {
              Text('❤️')
                .fontSize(28)
              
              Text('感谢')
                .fontSize(14)
                .fontColor(Color.White)
                .margin({ top: 4 })
            }
          }
          .width(100)
          .height(80)
          .backgroundColor('#FF6B6B')
          .borderRadius(16)
          .onClick(() => {
            this.handleThank();
          })
          
          Text(`${this.thankCount}`)
            .fontSize(16)
            .fontColor('#FF6B6B')
            .fontWeight(FontWeight.Bold)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: 32, right: 32 })
      
      // Toast提示
      if (this.showToast) {
        Row() {
          Text(this.toastMessage)
            .fontSize(16)
            .fontColor(Color.White)
            .textAlign(TextAlign.Center)
        }
        .width('80%')
        .padding(16)
        .backgroundColor('#000000CC')
        .borderRadius(24)
        .margin({ top: 24 })
        .justifyContent(FlexAlign.Center)
        .transition({ type: TransitionType.Insert, opacity: 0 })
        .transition({ type: TransitionType.Delete, opacity: 0 })
      }
    }
    .width('100%')
  }
  
  /**
   * 处理点亮操作
   */
  private handleLike(): void {
    this.likeCount += 1;
    // 点亮权重增量为1
    this.dynamicWeight += 1;
    console.info(`[Interaction] Like count: ${this.likeCount}, weight: ${this.dynamicWeight}`);
  }
  
  /**
   * 处理感谢操作
   */
  private handleThank(): void {
    this.thankCount += 1;
    // 感谢权重增量是点亮的3倍
    this.dynamicWeight += 3;
    console.info(`[Interaction] Thank count: ${this.thankCount}, weight: ${this.dynamicWeight}`);
    
    // 显示Toast提示
    this.showThankToast();
  }
  
  /**
   * 显示感谢Toast
   */
  private showThankToast(): void {
    this.toastMessage = '你的感谢已为这份记忆注入了养分❤️';
    this.showToast = true;
    
    // 3秒后自动隐藏
    this.hideToast();
    this.toastTimer = setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }
  
  /**
   * 隐藏Toast
   */
  private hideToast(): void {
    if (this.toastTimer !== -1) {
      clearTimeout(this.toastTimer);
      this.toastTimer = -1;
    }
  }
}
