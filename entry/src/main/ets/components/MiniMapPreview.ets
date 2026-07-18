import { GPSLocation } from '../model/MemoryModel';

/**
 * 小地图预览组件
 * 显示记忆埋藏位置的简化地图
 */
@Component
export struct MiniMapPreview {
  @Prop location: GPSLocation;
  @Prop buriedTime: number;
  @Prop mapWidth: number = 200;
  @Prop mapHeight: number = 150;
  
  build() {
    Column() {
      // 小地图区域
      Stack() {
        // 地图背景（简化版）
        Column() {
          Text('🗺️')
            .fontSize(48)
            .fontColor('#CCCCCC')
        }
        .width(this.mapWidth)
        .height(this.mapHeight)
        .backgroundColor('#F5F5F5')
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
        
        // 位置标记
        Column() {
          Text('📍')
            .fontSize(32)
            .fontColor('#FF4444')
        }
        .width(this.mapWidth)
        .height(this.mapHeight)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        
        // 坐标信息
        Column() {
          Blank().layoutWeight(1)
          Row() {
            Text(`${this.location.latitude.toFixed(4)}°N, ${this.location.longitude.toFixed(4)}°E`)
              .fontSize(10)
              .fontColor('#666666')
              .backgroundColor('#FFFFFFCC')
              .padding(4)
              .borderRadius(4)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 8 })
        }
        .width(this.mapWidth)
        .height(this.mapHeight)
      }
      .width(this.mapWidth)
      .height(this.mapHeight)
      
      // 埋藏时间
      Column() {
        Text('埋藏时间')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ bottom: 4 })
        
        Text(this.formatTime(this.buriedTime))
          .fontSize(16)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
      }
      .margin({ top: 12 })
    }
    .width(this.mapWidth)
  }
  
  /**
   * 格式化时间（精确到分钟）
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    
    return `${year}年${month}月${day}日 ${hour}:${minute}`;
  }
}
