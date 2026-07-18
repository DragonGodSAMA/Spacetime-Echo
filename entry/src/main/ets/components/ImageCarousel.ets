/**
 * 图片轮播组件
 * 支持多张图片的轮播展示
 */
@Component
export struct ImageCarousel {
  @Prop imagePaths: string[] = [];
  @State currentIndex: number = 0;
  private swiperController: SwiperController = new SwiperController();
  
  build() {
    Column() {
      if (this.imagePaths.length > 0) {
        // 图片轮播
        Stack() {
          Swiper(this.swiperController) {
            ForEach(this.imagePaths, (imagePath: string, index: number) => {
              Column() {
                Image(imagePath)
                  .width('100%')
                  .height(300)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(12)
              }
            }, (imagePath: string) => imagePath)
          }
          .index(this.currentIndex)
          .autoPlay(true)
          .interval(3000)
          .indicator(false)
          .loop(true)
          .onChange((index: number) => {
            this.currentIndex = index;
          })
          
          // 图片计数指示器
          if (this.imagePaths.length > 1) {
            Row() {
              Text(`${this.currentIndex + 1} / ${this.imagePaths.length}`)
                .fontSize(12)
                .fontColor(Color.White)
                .backgroundColor('#00000080')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(12)
            }
            .width('100%')
            .justifyContent(FlexAlign.End)
            .padding({ right: 12, top: 12 })
          }
        }
        .width('100%')
        .height(300)
        
        // 轮播指示点
        if (this.imagePaths.length > 1) {
          Row() {
            ForEach(this.imagePaths, (imagePath: string, index: number) => {
              Column() {
                Circle()
                  .width(8)
                  .height(8)
                  .fill(this.currentIndex === index ? '#4A90E2' : '#D0D0D0')
              }
              .width(12)
              .height(12)
            }, (imagePath: string) => imagePath)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 12 })
        }
      } else {
        // 无图片占位
        Column() {
          Text('📷')
            .fontSize(48)
            .fontColor('#CCCCCC')
          
          Text('暂无图片')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 8 })
        }
        .width('100%')
        .height(300)
        .backgroundColor('#F5F5F5')
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
  }
}
