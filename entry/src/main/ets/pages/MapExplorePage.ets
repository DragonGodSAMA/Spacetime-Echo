import router from '@ohos.router';
import prompt from '@ohos.promptAction';
import geoLocationManager from '@ohos.geoLocationManager';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import { petalMaps, MapComponent, mapCommon, map } from '@kit.MapKit';
import { MemoryModel, GPSLocation, MemoryType } from '../model/MemoryModel';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { DeviceAdapter } from '../utils/DeviceAdapter';
import { TimelineFilterPhone, TimelineFilterTablet, TimeRange } from '../components/TimelineFilter';
import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme } from '../theme/ThemeModel';
import { BottomNavBar } from '../components/BottomNavBar';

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
  
  // 地图组件相关
  @State private mapOptions: mapCommon.MapOptions = {
    position: {
      target: { latitude: 39.9042, longitude: 116.4074 },
      zoom: 15
    }
  };
  private mapController?: map.MapComponentController;
  private mapEventManager?: map.MapEventManager;
  private mapMarkers: map.Marker[] = [];
  private isMapReady: boolean = false;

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
    
    // 初始化地图选项
    this.initializeMapOptions();
    
    await this.loadMemories();

    // 尝试获取定位
    await this.getCurrentLocation();
  }
  
  /**
   * 初始化地图选项
   */
  private initializeMapOptions(): void {
    this.mapOptions = {
      position: {
        target: {
          latitude: this.mapCenterLat,
          longitude: this.mapCenterLng
        },
        zoom: this.mapZoom
      },
      mapType: mapCommon.MapType.STANDARD,
      styleId: 'normal'
    };
  }
  
  /**
   * 地图回调函数
   */
  private async onMapReady(err: Error | undefined, mapController: map.MapComponentController): Promise<void> {
    if (err) {
      console.error('[MapExplorePage] Map initialization failed:', err);
      return;
    }
    
    this.mapController = mapController;
    this.mapEventManager = mapController.getEventManager();
    this.isMapReady = true;
    console.info('[MapExplorePage] Map initialized successfully');
    
    // 添加记忆点标记
    await this.addMemoryMarkers();
  }
  
  /**
   * 在地图上添加记忆点标记
   */
  private async addMemoryMarkers(): Promise<void> {
    if (!this.mapController || !this.mapEventManager || !this.isMapReady) {
      console.warn('[MapExplorePage] Map not ready for markers');
      return;
    }
    
    try {
      // 清除旧标记
      for (const marker of this.mapMarkers) {
        await marker.remove();
      }
      this.mapMarkers = [];
      
      // 添加新标记
      for (const memory of this.filteredMemories) {
        if (!memory.location) continue;
        
        const markerOptions: mapCommon.MarkerOptions = {
          position: {
            latitude: memory.location.latitude,
            longitude: memory.location.longitude
          },
          clickable: true,
          title: memory.description.substring(0, 20),
          anchorU: 0.5,
          anchorV: 1.0
        };
        
        const marker = await this.mapController?.addMarker(markerOptions);
        if (marker) {
          this.mapMarkers.push(marker);
        }
      }
      
      // 监听标记点击事件
      this.mapEventManager?.on('markerClick', (marker: map.Marker) => {
        const index = this.mapMarkers.indexOf(marker);
        if (index >= 0 && index < this.filteredMemories.length) {
          const memory = this.filteredMemories[index];
          console.info(`[MapExplorePage] Marker clicked: ${memory.id}`);
          // 可以在这里添加显示记忆详情的逻辑
        }
      });
      
      console.info(`[MapExplorePage] Added ${this.mapMarkers.length} markers to map`);
    } catch (error) {
      console.error('[MapExplorePage] Add markers failed:', error);
    }
  }
  
  /**
   * 移动地图到指定位置
   */
  private async moveMapToLocation(location: GPSLocation, zoom?: number): Promise<void> {
    if (!this.mapController || !this.isMapReady) {
      console.warn('[MapExplorePage] Map not ready');
      return;
    }
    
    try {
      const cameraPosition: mapCommon.CameraPosition = {
        target: {
          latitude: location.latitude,
          longitude: location.longitude
        },
        zoom: zoom ?? 15
      };
      
      await this.mapController?.animateCamera(cameraPosition, 500);
    } catch (error) {
      console.error('[MapExplorePage] Move camera failed:', error);
    }
  }

  private async getCurrentLocation(): Promise<void> {
    try {
      // 请求定位权限
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      const permissions: Permissions[] = [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ];

      const grantStatus = await atManager.requestPermissionsFromUser(context, permissions);
      const isLocationGranted = grantStatus.authResults[0] === 0 || grantStatus.authResults[1] === 0;

      if (!isLocationGranted) {
        prompt.showToast({ message: '请授予位置权限以使用定位功能' });
        return;
      }

      // 获取当前位置
      const request: geoLocationManager.SingleLocationRequest = {
        locatingPriority: geoLocationManager.LocatingPriority.PRIORITY_LOCATING_SPEED,
        locatingTimeoutMs: 10000
      };

      const location = await geoLocationManager.getCurrentLocation(request);
      this.currentLocation = {
        latitude: location.latitude,
        longitude: location.longitude,
        altitude: location.altitude
      };
      this.mapCenterLat = this.currentLocation.latitude;
      this.mapCenterLng = this.currentLocation.longitude;

      prompt.showToast({ message: `定位成功: ${location.latitude.toFixed(2)}°N, ${location.longitude.toFixed(2)}°E` });
    } catch (e) {
      console.error('[MapExplorePage] Failed to get location: ' + e);
      prompt.showToast({ message: '定位失败，显示默认位置' });
    }
  }

  // 拉起花瓣地图查看当前位置
  private async openInPetalMaps(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const lat = this.currentLocation?.latitude || this.mapCenterLat;
      const lng = this.currentLocation?.longitude || this.mapCenterLng;

      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: lat,
          longitude: lng
        },
        destinationName: '当前位置',
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02  // 中国大陆使用 GCJ02 坐标系
      };

      await petalMaps.openMapPoiDetail(context, params);
    } catch (e) {
      console.error('[MapExplorePage] Failed to open Petal Maps: ' + e);
      prompt.showToast({ message: '无法打开花瓣地图，请确保已安装花瓣地图应用' });
    }
  }

  // 拉起花瓣地图查看指定记忆位置
  private async openMemoryInPetalMaps(memory: MemoryModel): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;

      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        },
        destinationName: memory.description || '记忆位置',
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02
      };

      await petalMaps.openMapPoiDetail(context, params);
    } catch (e) {
      console.error('[MapExplorePage] Failed to open Petal Maps: ' + e);
      prompt.showToast({ message: '无法打开花瓣地图' });
    }
  }

  // 拉起花瓣地图进行路线规划
  private async planRouteToMemory(memory: MemoryModel): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;

      const params: petalMaps.RoutePlanParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        }
      };

      await petalMaps.openMapRoutePlan(context, params);
    } catch (e) {
      console.error('[MapExplorePage] Failed to plan route: ' + e);
      prompt.showToast({ message: '无法打开路线规划' });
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
      // 底层：真实地图组件
      if (this.mapOptions) {
        MapComponent({
          mapOptions: this.mapOptions,
          mapCallback: async (err: Error | undefined, mapController: map.MapComponentController) => {
            await this.onMapReady(err, mapController);
          }
        })
          .width('100%')
          .height('100%')
      } else {
        // 加载中占位
        Column() {
          Text('🗺️')
            .fontSize(48)
            .fontColor(this.colors.textSecondary)
          Text('地图加载中...')
            .fontSize(14)
            .fontColor(this.colors.textSecondary)
            .margin({ top: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.colors.background)
      }
      
      // 上层：地图预览背景 - 显示记忆点列表
      Column() {
        // 顶部区域：显示当前位置信息
        Column() {
          Text('📍 当前位置')
            .fontSize(16)
            .fontColor(this.colors.textSecondary)
            .margin({ bottom: 8 })

          if (this.currentLocation) {
            Text(`${this.currentLocation.latitude.toFixed(4)}°N, ${this.currentLocation.longitude.toFixed(4)}°E`)
              .fontSize(14)
              .fontColor(this.colors.textPrimary)
          } else {
            Text('点击定位按钮获取当前位置')
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
          }
        }
        .width('100%')
        .padding(20)
        .backgroundColor(this.colors.glassBackground)
        .borderRadius(16)
        .margin({ top: 80, left: 20, right: 20 })

        // 中间区域：记忆点列表
        Column() {
          Text('🗺️ 附近的记忆')
            .fontSize(18)
            .fontColor(this.colors.textPrimary)
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 16 })

          if (this.filteredMemories.length > 0) {
            List() {
              ForEach(this.filteredMemories, (memory: MemoryModel) => {
                ListItem() {
                  Row() {
                    Column() {
                      Text(memory.description || '无标题')
                        .fontSize(16)
                        .fontColor(this.colors.textPrimary)
                        .fontWeight(FontWeight.Medium)

                      Text(`${memory.location.latitude.toFixed(2)}°N, ${memory.location.longitude.toFixed(2)}°E`)
                        .fontSize(12)
                        .fontColor(this.colors.textSecondary)
                        .margin({ top: 4 })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    // 查看按钮
                    Button('查看')
                      .fontSize(14)
                      .fontColor(Color.White)
                      .backgroundColor(this.colors.primary)
                      .borderRadius(8)
                      .height(32)
                      .padding({ left: 12, right: 12 })
                      .onClick(() => this.openMemoryInPetalMaps(memory))

                    // 导航按钮
                    Button('导航')
                      .fontSize(14)
                      .fontColor(Color.White)
                      .backgroundColor(this.colors.accent)
                      .borderRadius(8)
                      .height(32)
                      .padding({ left: 12, right: 12 })
                      .margin({ left: 8 })
                      .onClick(() => this.planRouteToMemory(memory))
                  }
                  .width('100%')
                  .padding(12)
                  .backgroundColor(this.colors.cardBackground)
                  .borderRadius(12)
                  .margin({ bottom: 8 })
                }
              })
            }
            .width('100%')
            .layoutWeight(1)
            .padding({ left: 20, right: 20 })
          } else {
            Column() {
              Text('📝')
                .fontSize(48)
                .margin({ bottom: 16 })

              Text('暂无记忆')
                .fontSize(16)
                .fontColor(this.colors.textSecondary)

              Text('点击右下角按钮埋藏新记忆')
                .fontSize(14)
                .fontColor(this.colors.textSecondary)
                .margin({ top: 8 })
            }
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ top: 20 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.colors.background)
      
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

          // 在花瓣地图中查看按钮
          Button() {
            Row() {
              Text('🗺️').fontSize(16)
              Text('花瓣地图').fontSize(12).fontColor(this.colors.textPrimary).margin({ left: 4 })
            }
          }
          .height(44)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.colors.glassBackground)
          .borderRadius(22)
          .border({ width: 1, color: this.colors.divider })
          .margin({ left: 12 })
          .onClick(() => this.openInPetalMaps())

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
      .position({ x: 0, y: 0 })
      .zIndex(999)
      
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
      
      // 底部导航栏
      BottomNavBar({ currentTab: 1 })
    }
    .width('100%').height('100%')
  }
}
