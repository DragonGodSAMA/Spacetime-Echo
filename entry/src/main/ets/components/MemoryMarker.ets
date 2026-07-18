import router from '@ohos.router';
import { MemoryModel, MemoryType } from '../model/MemoryModel';

/**
 * 记忆标记类型
 */
export type MarkerType = 'epic' | 'high_interaction' | 'cluster';

/**
 * Epic记忆标记组件（金色闪烁）
 */
@Component
export struct EpicMarker {
  @Prop memory: MemoryModel;
  @Prop x: number = 0;
  @Prop y: number = 0;
  @Prop markerSize: number = 40;
  
  @State isAnimating: boolean = false;
  
  private animationTimer: number = -1;

  aboutToAppear(): void {
    this.startAnimation();
  }

  aboutToDisappear(): void {
    if (this.animationTimer !== -1) {
      clearInterval(this.animationTimer);
    }
  }

  private startAnimation(): void {
    this.animationTimer = setInterval(() => {
      this.isAnimating = !this.isAnimating;
    }, 1000);
  }

  private handleMarkerClick(): void {
    router.pushUrl({
      url: 'pages/MemoryDetailPage',
      params: { memoryId: this.memory.id }
    });
  }

  build() {
    Stack() {
      Column() {
        // 金色闪烁光点
        Text('✨')
          .fontSize(this.markerSize * 0.6)
          .fontColor(this.isAnimating ? '#FFD700' : '#FFA500')
          .animation({
            duration: 1000,
            curve: Curve.EaseInOut
          })
        
        // 高互动标记
        if (this.memory.interaction.thankCount > 5) {
          Row() {
            Text('❤️')
              .fontSize(10)
            Text(`${this.memory.interaction.thankCount}`)
              .fontSize(10)
              .fontColor('#FF4444')
          }
          .margin({ top: 2 })
        }
      }
      .width(this.markerSize)
      .height(this.markerSize)
      .justifyContent(FlexAlign.Center)
    }
    .width(this.markerSize)
    .height(this.markerSize)
    .position({ x: this.x - this.markerSize / 2, y: this.y - this.markerSize / 2 })
    .onClick(() => this.handleMarkerClick())
  }
}

/**
 * 高互动记忆标记组件
 */
@Component
export struct HighInteractionMarker {
  @Prop memory: MemoryModel;
  @Prop x: number = 0;
  @Prop y: number = 0;
  @Prop markerSize: number = 36;

  private handleMarkerClick(): void {
    router.pushUrl({
      url: 'pages/MemoryDetailPage',
      params: { memoryId: this.memory.id }
    });
  }

  build() {
    Stack() {
      Column() {
        Text('❤️')
          .fontSize(this.markerSize * 0.5)
        
        Text(`${this.memory.interaction.thankCount}`)
          .fontSize(10)
          .fontColor('#FF4444')
          .fontWeight(FontWeight.Bold)
      }
      .width(this.markerSize)
      .height(this.markerSize)
      .backgroundColor('#FFE4E4')
      .borderRadius(this.markerSize / 2)
      .justifyContent(FlexAlign.Center)
      .shadow({ radius: 4, color: '#FF444480', offsetX: 0, offsetY: 2 })
    }
    .width(this.markerSize)
    .height(this.markerSize)
    .position({ x: this.x - this.markerSize / 2, y: this.y - this.markerSize / 2 })
    .onClick(() => this.handleMarkerClick())
  }
}

/**
 * 聚合记忆标记组件（数字角标）
 */
@Component
export struct ClusterMarker {
  @Prop memories: MemoryModel[] = [];
  @Prop x: number = 0;
  @Prop y: number = 0;
  @Prop markerSize: number = 36;
  
  onClusterClick?: (memories: MemoryModel[]) => void;

  private handleMarkerClick(): void {
    if (this.onClusterClick) {
      this.onClusterClick(this.memories);
    }
  }

  build() {
    Stack() {
      Column() {
        Text(`${this.memories.length}`)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width(this.markerSize)
      .height(this.markerSize)
      .backgroundColor('#4A90E2')
      .borderRadius(this.markerSize / 2)
      .justifyContent(FlexAlign.Center)
      .shadow({ radius: 4, color: '#4A90E280', offsetX: 0, offsetY: 2 })
    }
    .width(this.markerSize)
    .height(this.markerSize)
    .position({ x: this.x - this.markerSize / 2, y: this.y - this.markerSize / 2 })
    .onClick(() => this.handleMarkerClick())
  }
}

/**
 * 记忆标记层组件
 */
@Component
export struct MemoryMarkersLayer {
  @Prop epicMemories: MemoryModel[] = [];
  @Prop highInteractionMemories: MemoryModel[] = [];
  @Prop clusteredMemories: Map<string, MemoryModel[]> = new Map();
  @Prop mapCenterLat: number = 39.9042;
  @Prop mapCenterLng: number = 116.4074;
  @Prop screenWidth: number = 360;
  @Prop screenHeight: number = 600;
  
  onClusterClick?: (memories: MemoryModel[]) => void;

  private lngToX(lng: number): number {
    const scale = this.screenWidth / 0.02;
    return (lng - this.mapCenterLng + 0.01) * scale;
  }

  private latToY(lat: number): number {
    const scale = this.screenHeight / 0.02;
    return (this.mapCenterLat - lat + 0.01) * scale;
  }

  build() {
    Stack() {
      // Epic记忆标记
      ForEach(this.epicMemories, (memory: MemoryModel) => {
        EpicMarker({
          memory: memory,
          x: this.lngToX(memory.location.longitude),
          y: this.latToY(memory.location.latitude),
          markerSize: 40
        })
      })
      
      // 高互动记忆标记
      ForEach(this.highInteractionMemories, (memory: MemoryModel) => {
        HighInteractionMarker({
          memory: memory,
          x: this.lngToX(memory.location.longitude),
          y: this.latToY(memory.location.latitude),
          markerSize: 36
        })
      })
      
      // 聚合记忆标记
      ForEach(Array.from(this.clusteredMemories.entries()), (entry: [string, MemoryModel[]]) => {
        if (entry[1].length > 1) {
          ClusterMarker({
            memories: entry[1],
            x: this.lngToX(entry[1][0].location.longitude),
            y: this.latToY(entry[1][0].location.latitude),
            markerSize: 36,
            onClusterClick: this.onClusterClick
          })
        }
      })
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }
}
