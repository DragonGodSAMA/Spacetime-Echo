import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import { MemoryModel, GPSLocation, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { DeviceAdapter } from '../utils/DeviceAdapter';
import { HeatmapLayer, DEFAULT_HEATMAP_CONFIG } from '../components/HeatmapLayer';
import { TimelineFilterPhone, TimelineFilterTablet, TimeRange } from '../components/TimelineFilter';
import { MemoryMarkersLayer } from '../components/MemoryMarker';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';

@Entry
@Component
struct MapExplorePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State currentLocation: GPSLocation | null = null;
  @State mapCenterLat: number = 39.9042;
  @State mapCenterLng: number = 116.4074;
  @State mapZoom: number = 15;
  @State allMemories: MemoryModel[] = [];
  @State filteredMemories: MemoryModel[] = [];
  @State epicMemories: MemoryModel[] = [];
  @State commonMemories: MemoryModel[] = [];
  @State clusteredMemories: Map<string, MemoryModel[]> = new Map();
  @State selectedTimeRange: TimeRange = { startTime: 0, endTime: Date.now(), label: '全部时间' };
  @State timelinePosition: number = 100;
  @State isLoading: boolean = false;
  @State selectedCluster: MemoryModel[] = [];
  @State showClusterDetail: boolean = false;
  @State isTablet: boolean = false;
  @State screenWidth: number = 360;
  
  private database: MemoryDatabase | null = null;

  aboutToAppear(): void {
    this.initPage();
  }

  aboutToDisappear(): void {
    if (this.database) this.database.close();
  }

  private async initPage(): Promise<void> {
    this.screenWidth = DeviceAdapter.getInstance().getScreenWidth();
    this.isTablet = this.screenWidth >= 600;
    const context = getContext(this);
    this.database = MemoryDatabase.getInstance(context);
    await this.database.initialize();
    await this.loadMemories();
    await this.getCurrentLocation();
  }

  private async getCurrentLocation(): Promise<void> {
    try {
      this.currentLocation = { latitude: 39.9042, longitude: 116.4074, altitude: 50 };
      this.mapCenterLat = this.currentLocation.latitude;
      this.mapCenterLng = this.currentLocation.longitude;
    } catch (e) {
      console.error('[MapExplorePage] Failed to get location: ' + e);
    }
  }

  private async loadMemories(): Promise<void> {
    if (!this.database) return;
    this.isLoading = true;
    try {
      this.allMemories = await this.database.queryAllMemories();
      
      // 按权重降序排序（权重高的排在前面）
      this.allMemories.sort((a, b) => {
        return b.interaction.dynamicWeight - a.interaction.dynamicWeight;
      });
      
      this.applyTimeFilter();
    } catch (e) {
      console.error('[MapExplorePage] Failed to load memories: ' + e);
    } finally {
      this.isLoading = false;
    }
  }

  private applyTimeFilter(): void {
    this.filteredMemories = this.allMemories.filter(memory => {
      return memory.createdAt >= this.selectedTimeRange.startTime &&
             memory.createdAt <= this.selectedTimeRange.endTime;
    });
    this.categorizeMemories();
  }

  private categorizeMemories(): void {
    this.epicMemories = this.filteredMemories.filter(memory => {
      return memory.qualityRating.memoryType === MemoryType.EPIC ||
             memory.interaction.thankCount > 5;
    });
    this.commonMemories = this.filteredMemories.filter(memory => {
      return memory.qualityRating.memoryType === MemoryType.COMMON &&
             memory.interaction.thankCount <= 5;
    });
    this.clusterCommonMemories();
  }

  private clusterCommonMemories(): void {
    this.clusteredMemories = new Map();
    const gridSize = 0.005;
    this.commonMemories.forEach(memory => {
      const gridKey = `${Math.floor(memory.location.latitude / gridSize)}_${Math.floor(memory.location.longitude / gridSize)}`;
      if (!this.clusteredMemories.has(gridKey)) {
        this.clusteredMemories.set(gridKey, []);
      }
      this.clusteredMemories.get(gridKey)!.push(memory);
    });
  }

  private onTimelineChange(position: number): void {
    this.timelinePosition = position;
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    const yearsAgo = (100 - position) / 100 * 5;
    this.selectedTimeRange = {
      startTime: now - yearsAgo * oneYear,
      endTime: now,
      label: this.getTimeRangeLabel(yearsAgo)
    };
    this.applyTimeFilter();
  }

  private getTimeRangeLabel(yearsAgo: number): string {
    if (yearsAgo < 0.02) return '最近一周';
    else if (yearsAgo < 1) return `最近${Math.floor(yearsAgo * 12)}个月`;
    else return `最近${yearsAgo.toFixed(1)}年`;
  }

  private onQuickFilter(filter: string): void {
    const now = Date.now();
    const oneYear = 365 * 24 * 60 * 60 * 1000;
    switch (filter) {
      case 'last_year_today':
        this.selectedTimeRange = {
          startTime: now - oneYear - 24 * 60 * 60 * 1000,
          endTime: now - oneYear + 24 * 60 * 60 * 1000,
          label: '去年今日'
        };
        this.timelinePosition = 80;
        break;
      case 'before_pandemic':
        const pandemicStart = new Date('2020-01-01').getTime();
        this.selectedTimeRange = { startTime: 0, endTime: pandemicStart, label: '疫情前' };
        this.timelinePosition = 0;
        break;
      case 'last_week':
        this.selectedTimeRange = {
          startTime: now - 7 * 24 * 60 * 60 * 1000,
          endTime: now,
          label: '最近一周'
        };
        this.timelinePosition = 98;
        break;
    }
    this.applyTimeFilter();
  }

  private onMemoryClick(memory: MemoryModel): void {
    router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: memory.id } });
  }

  private onClusterClick(memories: MemoryModel[]): void {
    this.selectedCluster = memories;
    this.showClusterDetail = true;
  }

  private onCreateMemory(): void {
    router.pushUrl({ url: 'pages/CreateMemoryPage' });
  }

  private lngToX(lng: number): number {
    return (lng - this.mapCenterLng + 0.01) / 0.02 * this.screenWidth;
  }

  private latToY(lat: number): number {
    return (this.mapCenterLat - lat + 0.01) / 0.02 * 600;
  }

  private getDensityColor(intensity: number): string {
    const r = Math.floor(255 * intensity);
    const b = Math.floor(255 * (1 - intensity));
    return `rgba(${r}, 0, ${b}, 1)`;
  }

  build() {
    Stack() {
      // 地图背景
      Column() {
        Text('🗺️ 地图区域').fontSize(24).fontColor('#999999')
        Text(`中心: ${this.mapCenterLat.toFixed(4)}°N, ${this.mapCenterLng.toFixed(4)}°E`)
          .fontSize(12).fontColor('#CCCCCC').margin({ top: 8 })
        Text(`缩放: ${this.mapZoom}`).fontSize(12).fontColor('#CCCCCC').margin({ top: 4 })
        Text(`Epic记忆: ${this.epicMemories.length}`).fontSize(12).fontColor('#FFD700').margin({ top: 8 })
        Text(`Common记忆: ${this.commonMemories.length}`).fontSize(12).fontColor('#4A90E2').margin({ top: 4 })
      }
      .width('100%').height('100%').backgroundColor('#E8E8E8').justifyContent(FlexAlign.Center)
      
      // 热力图层
      HeatmapLayer({
        memories: this.commonMemories,
        config: DEFAULT_HEATMAP_CONFIG,
        mapCenterLat: this.mapCenterLat,
        mapCenterLng: this.mapCenterLng,
        screenWidth: this.screenWidth,
        screenHeight: 600
      })
      
      // 记忆标记层
      MemoryMarkersLayer({
        epicMemories: this.epicMemories,
        highInteractionMemories: [],
        clusteredMemories: this.clusteredMemories,
        mapCenterLat: this.mapCenterLat,
        mapCenterLng: this.mapCenterLng,
        screenWidth: this.screenWidth,
        screenHeight: 600,
        onClusterClick: (memories: MemoryModel[]) => {
          this.onClusterClick(memories);
        }
      })
      
      // 顶部控制栏 - 玻璃态设计
      Column() {
        Row() {
          // 返回按钮
          Button() { 
            Text('←').fontSize(24).fontColor(this.colors.textPrimary) 
          }
          .width(44)
          .height(44)
          .backgroundColor(this.colors.glassBackground)
          .borderRadius(22)
          .border({ width: 1, color: this.colors.divider })
          .onClick(() => { router.back(); })
          
          // 定位按钮
          Button() { 
            Text('📍').fontSize(20) 
          }
          .width(44)
          .height(44)
          .backgroundColor(this.colors.glassBackground)
          .borderRadius(22)
          .border({ width: 1, color: this.colors.divider })
          .margin({ left: 12 })
          .onClick(() => this.getCurrentLocation())
          
          Blank().layoutWeight(1)
          
          // 埋藏记忆按钮 - 渐变设计
          Button() {
            Row() {
              Text('✏️').fontSize(16)
              Text('埋藏记忆').fontSize(14).fontColor(Color.White).margin({ left: 6 })
            }
          }
          .height(44)
          .padding({ left: 20, right: 20 })
          .borderRadius(22)
          .linearGradient({
            angle: 90,
            colors: [
              [this.colors.accent, 0.0],
              [this.colors.primary, 1.0]
            ]
          })
          .shadow({
            radius: 8,
            color: this.colors.accent + '40',
            offsetX: 0,
            offsetY: 4
          })
          .onClick(() => this.onCreateMemory())
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 12, bottom: 12 })
      }
      .width('100%')
      .backgroundColor(this.colors.glassBackground)
      .backdropBlur(20)
      .padding({ top: 48 })
      
      // 时间轴筛选器（手机版）
      Column() {
        Blank().layoutWeight(1)
        TimelineFilterPhone({
          selectedTimeRange: $selectedTimeRange,
          timelinePosition: $timelinePosition,
          onTimeRangeChange: (range: TimeRange) => {
            this.applyTimeFilter();
          }
        })
      }
      .width('100%').height('100%')
      
      // 加载指示器
      if (this.isLoading) {
        Column() {
          LoadingProgress().width(48).height(48).color('#4A90E2')
        }
        .width('100%').height('100%').backgroundColor('#00000080').justifyContent(FlexAlign.Center)
      }
    }
    .width('100%').height('100%')
  }
}
