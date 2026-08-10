import { ThemeManager } from '../theme/ThemeManager';
import { ColorScheme, ThemeType } from '../theme/ThemeModel';
import { BreakpointSystem, BreakpointType } from '../theme/BreakpointSystem';
import router from '@ohos.router';
import { MemoryDatabase } from '../database/MemoryDatabase';
import { MemoryModel, GPSLocation, MemoryType } from '../model/MemoryModel';
import prompt from '@ohos.promptAction';
import geoLocationManager from '@ohos.geoLocationManager';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import { petalMaps, MapComponent, mapCommon, map } from '@kit.MapKit';
import { TimelineFilterPhone, TimeRange } from '../components/TimelineFilter';
import { BottomNavBar } from '../components/BottomNavBar';

/**
 * 地图(星图)页面｜深度重构版 对标参考UI设计
 * 全屏地图、顶部悬浮搜索栏、手势拖拽底部抽屉
 */

// 记忆点数据结构（用于地图标点）
interface MemoryMarkerData {
  id: string
  name: string
  type: string
  isEpic: boolean
  rating: number
  positionX: number
  positionY: number
  description: string
}

// 轻量化地图标记气泡（对标设计图标签样式）
@Component
struct MemoryMarker {
  @Prop memory: MemoryMarkerData
  @Prop isSelected: boolean
  @Prop colors: ColorScheme
  onSelect: () => void = () => {}

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 底部原点
      Circle({ width: 12, height: 12 })
        .fill(this.memory.isEpic ? 0xFFB800 : this.colors.accent)
        .zIndex(1)

      // 上方标签气泡
      Text(this.memory.type)
        .fontSize(13)
        .fontColor(Color.White)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .backgroundColor(this.memory.isEpic ? 0xFFB800 : this.colors.accent)
        .borderRadius(12)
        .margin({ bottom: 12 })
        .scale({
          x: this.isSelected ? 1 : 0,
          y: this.isSelected ? 1 : 0
        })
        .opacity(this.isSelected ? 1 : 0)
        .zIndex(2)
    }
    .width(56)
    .height(76)
    .onClick(() => {
      this.onSelect()
    })
  }
}

// 抽屉状态枚举
enum DrawerState {
  CLOSED,    // 收起，仅显示拖动条
  EXPANDED   // 展开完整面板
}

@Entry
@Component
struct MapHomePage {
  @State private colors: ColorScheme = ThemeManager.getInstance().getColors();
  @State private currentLocation: string = '正在定位...';
  @State private nearbyMemories: MemoryModel[] = [];
  @State private isLoading: boolean = true;
  @State private selectedNavIndex: number = 1;

  // 记忆选中状态
  @State private selectedMemoryId: string | null = null;
  @State private selectedCategory: string = '全部';

  // 底部抽屉【核心新增：手势拖拽】
  @State private drawerState: DrawerState = DrawerState.CLOSED;
  // 抽屉高度配置
  private readonly DRAWER_CLOSED_HEIGHT: string = '44vp';
  private readonly DRAWER_EXPANDED_HEIGHT: string = '60%';

  // 定位、地图相关
  @State private currentGPSLocation: GPSLocation | null = null;
  @State private epicMemories: MemoryModel[] = [];
  @State private commonMemories: MemoryModel[] = [];
  @State private clusteredMemories: Map<string, MemoryModel[]> = new Map();
  @State private selectedTimeRange: TimeRange = { startTime: 0, endTime: 100, label: '全部时间' };
  @State private timelinePosition: number = 50;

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

  private categories: string[] = ['全部', '史诗', '普通', '待定'];

  aboutToAppear(): void {
    ThemeManager.getInstance().addListener(() => {
      this.colors = ThemeManager.getInstance().getColors();
    });
    this.initialize();
  }

  private async initialize(): Promise<void> {
    try {
      const context = getContext(this);
      this.database = MemoryDatabase.getInstance(context);
      await this.database.initialize();
      this.initializeMapOptions();
      await this.getCurrentLocation();
      await this.loadNearbyMemories();
      this.isLoading = false;
    } catch (error) {
      console.error('[MapHomePage] Initialize failed:', error);
      this.isLoading = false;
    }
  }

  private initializeMapOptions(): void {
    const defaultLat = 39.9042;
    const defaultLng = 116.4074;
    this.mapOptions = {
      position: {
        target: {
          latitude: this.currentGPSLocation?.latitude ?? defaultLat,
          longitude: this.currentGPSLocation?.longitude ?? defaultLng
        },
        zoom: 15
      },
      mapType: mapCommon.MapType.STANDARD,
      styleId: 'normal'
    };
  }

  private async onMapReady(err: Error | undefined, mapController: map.MapComponentController): Promise<void> {
    if (err) {
      console.error('[MapHomePage] Map initialization failed:', err);
      return;
    }
    this.mapController = mapController;
    this.mapEventManager = mapController.getEventManager();
    this.isMapReady = true;
    console.info('[MapHomePage] Map initialized successfully');
    // 监听地图相机变化（缩放/拖拽），刷新标记气泡
    this.mapEventManager?.on('cameraChange', () => {
      this.refreshMarkerCallouts();
    });
    await this.addMemoryMarkers();
  }

  /**
   * 刷新标记气泡显示状态
   */
  private refreshMarkerCallouts(): void {
    if (!this.mapController || !this.isMapReady) return;
    // 重新添加标记以更新气泡显示状态
    this.addMemoryMarkers();
  }

  private async loadNearbyMemories(): Promise<void> {
    if (this.database === null) return;
    try {
      const allMemories = await this.database.getAllMemories();
      this.nearbyMemories = allMemories.slice(0, 10);
      this.categorizeMemories();
    } catch (error) {
      console.error('[MapHomePage] Load memories failed:', error);
    }
  }

  get selectedMemory(): MemoryModel | undefined {
    return this.nearbyMemories.find(item => item.id === this.selectedMemoryId);
  }

  // 点击地图标记：展开抽屉并选中记忆，自动居中地图
  handleMarkerClick(id: string): void {
    if (this.selectedMemoryId === id && this.drawerState === DrawerState.EXPANDED) return;
    const memory = this.nearbyMemories.find(m => m.id === id);
    if (!memory) return;

    animateTo({ duration: 300, curve: Curve.EaseOut }, async () => {
      this.selectedMemoryId = id;
      this.drawerState = DrawerState.EXPANDED;
      // 地图自动将该点位移动至屏幕中间
      if (this.mapController && memory.location) {
        const cameraPosition: mapCommon.CameraPosition = {
          target: {
            latitude: memory.location.latitude,
            longitude: memory.location.longitude
          },
          zoom: 16
        };
        await this.mapController.animateCamera(cameraPosition, 400);
      }
    })
  }

  // 点击地图空白：清空选中，抽屉保持状态
  handleMapBlankClick(): void {
    animateTo({ duration: 260, curve: Curve.EaseOut }, () => {
      this.selectedMemoryId = null;
    })
  }

  // 切换抽屉状态
  toggleDrawer() {
    animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
      if (this.drawerState === DrawerState.CLOSED) {
        this.drawerState = DrawerState.EXPANDED;
      } else {
        this.drawerState = DrawerState.CLOSED;
      }
    })
  }

  private async getCurrentLocation(): Promise<void> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      const permissions: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION', 'ohos.permission.LOCATION'];
      const grantStatus = await atManager.requestPermissionsFromUser(context, permissions);
      if (grantStatus.authResults[0] !== 0 || grantStatus.authResults[1] !== 0) {
        prompt.showToast({ message: '需要位置权限才能定位' });
        return;
      }
      const location = await geoLocationManager.getCurrentLocation();
      this.currentGPSLocation = {
        latitude: location.latitude,
        longitude: location.longitude,
        altitude: location.altitude
      };
      this.currentLocation = `纬度: ${location.latitude.toFixed(4)}, 经度: ${location.longitude.toFixed(4)}`;
      prompt.showToast({ message: '定位成功' });
    } catch (error) {
      console.error('[MapHomePage] Get location failed:', error);
      prompt.showToast({ message: '定位失败' });
    }
  }

  private async addMemoryMarkers(): Promise<void> {
    if (!this.mapController || !this.mapEventManager || !this.isMapReady) {
      console.warn('[MapHomePage] Map not ready for markers');
      return;
    }
    try {
      for (const marker of this.mapMarkers) await marker.remove();
      this.mapMarkers = [];
      for (const memory of this.nearbyMemories) {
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
        if (marker) this.mapMarkers.push(marker);
      }
      this.mapEventManager?.on('markerClick', (marker: map.Marker) => {
        const index = this.mapMarkers.indexOf(marker);
        if (index >= 0 && index < this.nearbyMemories.length) {
          const memory = this.nearbyMemories[index];
          this.handleMarkerClick(memory.id);
        }
      });
      console.info(`[MapHomePage] Added ${this.mapMarkers.length} markers`);
    } catch (error) {
      console.error('[MapHomePage] Add markers failed:', error);
    }
  }

  private async moveMapToLocation(location: GPSLocation, zoom?: number): Promise<void> {
    if (!this.mapController || !this.isMapReady) return;
    try {
      const cameraPosition: mapCommon.CameraPosition = {
        target: { latitude: location.latitude, longitude: location.longitude },
        zoom: zoom ?? 15
      };
      await this.mapController?.animateCamera(cameraPosition, 500);
    } catch (error) {
      console.error('[MapHomePage] Move camera failed:', error);
    }
  }

  private async openInPetalMaps(): Promise<void> {
    try {
      if (!this.currentGPSLocation) await this.getCurrentLocation();
      if (!this.currentGPSLocation) return;
      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: this.currentGPSLocation.latitude,
          longitude: this.currentGPSLocation.longitude
        },
        destinationName: '当前位置',
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02
      };
      await petalMaps.openMapPoiDetail(context, params);
    } catch (error) {
      prompt.showToast({ message: '打开花瓣地图失败' });
    }
  }

  private async openMemoryInPetalMaps(memory: MemoryModel): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.PoiDetailParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        },
        destinationName: memory.description.substring(0, 20),
        zoom: 17,
        coordinateType: mapCommon.CoordinateType.GCJ02
      };
      await petalMaps.openMapPoiDetail(context, params);
    } catch (error) {
      prompt.showToast({ message: '打开花瓣地图失败' });
    }
  }

  private async planRouteToMemory(memory: MemoryModel): Promise<void> {
    try {
      if (!this.currentGPSLocation) await this.getCurrentLocation();
      if (!this.currentGPSLocation) return;
      const context = getContext(this) as common.UIAbilityContext;
      const params: petalMaps.RoutePlanParams = {
        destinationPosition: {
          latitude: memory.location.latitude,
          longitude: memory.location.longitude
        },
        destinationName: memory.description.substring(0, 20)
      };
      await petalMaps.openMapRoutePlan(context, params);
    } catch (error) {
      prompt.showToast({ message: '路线规划失败' });
    }
  }

  private categorizeMemories(): void {
    this.epicMemories = this.nearbyMemories.filter(m => m.qualityRating.memoryType === 'epic');
    this.commonMemories = this.nearbyMemories.filter(m => m.qualityRating.memoryType !== 'epic');
    this.clusterCommonMemories();
  }

  private clusterCommonMemories(): void {
    this.clusteredMemories = new Map();
    const gridSize = 0.005;
    this.commonMemories.forEach(memory => {
      const gridKey = `${Math.floor(memory.location.latitude / gridSize)}_${Math.floor(memory.location.longitude / gridSize)}`;
      if (!this.clusteredMemories.has(gridKey)) this.clusteredMemories.set(gridKey, []);
      this.clusteredMemories.get(gridKey)!.push(memory);
    });
  }

  private applyTimeFilter(): void {
    console.log('[MapHomePage] Apply time filter:', this.selectedTimeRange);
  }

  /**
   * 构建地图标记气泡视图
   */
  @Builder
  buildMarkerCallout(memory: MemoryModel) {
    Text(memory.qualityRating.memoryType === 'epic' ? '史诗' : '普通')
      .fontSize(13)
      .fontColor(Color.White)
      .fontWeight(FontWeight.Bold)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor(memory.qualityRating.memoryType === 'epic' ? 0xFFB800 : this.colors.accent)
      .borderRadius(12)
  }

  build() {
    Column() {
      Stack() {
        this.buildPhoneLayout();
      }
        .flexGrow(1);
      BottomNavBar({ currentTab: 1 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.End)  // ← 关键：将子元素对齐到底部
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])  // ← 处理系统安全区域

  }

  /**
   * 手机主布局｜对标设计图
   */
  @Builder
  buildPhoneLayout() {
    Stack({ alignContent: Alignment.Bottom }) {
      // ===== 底层：全屏地图 =====
      if (this.mapOptions) {
        MapComponent({
          mapOptions: this.mapOptions,
          mapCallback: async (err: Error | undefined, mapController: map.MapComponentController) => {
            await this.onMapReady(err, mapController);
          }
        })
          .width('100%')
          .height('100%')
          .onClick(() => this.handleMapBlankClick())
      } else {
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

      // ===== 上层1：顶部悬浮搜索 + 分类栏 =====
      Column() {
        // 搜索框
        Row() {
          Row() {
            Text('🔍')
              .fontSize(16)
              .fontColor(this.colors.textSecondary)
            Text('搜索记忆...')
              .fontSize(14)
              .fontColor(this.colors.textHint)
              .margin({ left: 8 })
          }
          .layoutWeight(1)
          .height(44)
          .padding({ left: 16, right: 16 })
          .backgroundColor('#ffffffee')
          .borderRadius(22)
          .shadow({ radius: 6, color: '#00000018' })

          Button() {
            Text('⚙')
              .fontSize(18)
              .fontColor(this.colors.textPrimary)
          }
          .width(44)
          .height(44)
          .backgroundColor('#ffffffee')
          .borderRadius(22)
          .margin({ left: 10 })
          .shadow({ radius: 6, color: '#00000018' })
          .onClick(() => {
            // 后续可扩展筛选弹窗
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom:120})

        // 横向分类标签
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.categories, (tag: string) => {
              Text(tag)
                .fontSize(12)
                .fontColor(this.selectedCategory === tag ? Color.White : this.colors.textSecondary)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .backgroundColor(this.selectedCategory === tag ? this.colors.accent : '#ffffffdd')
                .borderRadius(18)
                .onClick(() => { this.selectedCategory = tag; })
            })
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .margin({ top: 10 })
      }
      .width('100%')
      .padding({ top: 12 })
      .zIndex(10)

      // ===== 上层2：右下角悬浮定位按钮 =====
      Column() {
        Text('➤')
          .fontSize(20)
          .fontColor(this.colors.textPrimary)
      }
      .width(48)
      .height(48)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#ffffffee')
      .borderRadius(24)
      .shadow({ radius: 8, color: '#00000022' })
      .margin({ right: 16, bottom: 120 })
      .zIndex(9)
      .onClick(async () => {
        await this.getCurrentLocation();
        if (this.currentGPSLocation) {
          await this.moveMapToLocation(this.currentGPSLocation, 17);
        }
      })

      // ===== 上层3：【核心】支持手势拖拽底部抽屉 =====
      Column() {
        // 拖动把手
        Divider()
          .width(40)
          .height(4)
          .color(this.colors.divider)
          .borderRadius(2)
          .margin({ top: 12, bottom: 8 })

        if (this.selectedMemory) {
          Column({ space: 16 }) {
            Row() {
              Column({ space: 6 }) {
                Text(this.selectedMemory.description.substring(0, 32))
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.colors.textPrimary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })

                Row({ space: 6 }) {
                  Text(this.getMemoryTypeName(this.selectedMemory.qualityRating.memoryType))
                    .fontSize(12)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .backgroundColor(this.getMemoryTypeColor(this.selectedMemory.qualityRating.memoryType))
                    .borderRadius(8)

                  Text(`⭐ ${this.selectedMemory.interaction.dynamicWeight.toFixed(1)}`)
                    .fontSize(12)
                    .fontColor(this.colors.accent)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Button('查看')
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor(this.colors.accent)
                .borderRadius(12)
                .height(40)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: this.selectedMemory!.id } });
                })
            }
            .width('100%')

            Text(this.selectedMemory.description)
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
              .lineHeight(22)
              .width('100%')
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            Row() {
              Text('📍').fontSize(16)
              Text(`${this.selectedMemory.location.latitude.toFixed(4)}, ${this.selectedMemory.location.longitude.toFixed(4)}`)
                .fontSize(14)
                .fontColor(this.colors.textSecondary)
                .margin({ left: 8 })
                .layoutWeight(1)
              Text(this.formatTime(this.selectedMemory.createdAt))
                .fontSize(12)
                .fontColor(this.colors.textHint)
            }
            .width('100%')

            Row({ space: 12 }) {
              Button('查看详情')
                .flexGrow(1)
                .height(48)
                .backgroundColor(this.colors.accent)
                .borderRadius(12)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .onClick(() => {
                  router.pushUrl({ url: 'pages/MemoryDetailPage', params: { memoryId: this.selectedMemory!.id } });
                })

              Button('查看地图')
                .flexGrow(1)
                .height(48)
                .backgroundColor(this.colors.glassBackground)
                .borderRadius(12)
                .fontSize(14)
                .fontColor(this.colors.textPrimary)
                .border({ width: 1, color: this.colors.divider })
                .onClick(() => {
                  this.openMemoryInPetalMaps(this.selectedMemory!);
                })

              Button('导航')
                .width(80)
                .height(48)
                .backgroundColor(this.colors.glassBackground)
                .fontColor(this.colors.textSecondary)
                .borderRadius(12)
                .fontSize(14)
                .onClick(() => {
                  this.planRouteToMemory(this.selectedMemory!);
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 24 })
        } else {
          Column() {
            Text('💭')
              .fontSize(40)
              .margin({ bottom: 12 })
            Text('点击地图标记查看记忆，上拉展开面板')
              .fontSize(14)
              .fontColor(this.colors.textSecondary)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .layoutWeight(1)
        }
      }
      .width('100%')
      .height(this.drawerState === DrawerState.CLOSED ? this.DRAWER_CLOSED_HEIGHT : this.DRAWER_EXPANDED_HEIGHT)
      .backgroundColor('#ffffff')
      .borderRadius({ topLeft: 24, topRight: 24 })
      .shadow({ radius: 20, color: '#00000028' })
      .alignItems(HorizontalAlign.Center)
      .animation({ duration: 300, curve: Curve.EaseOut })
      .gesture(
        PanGesture({ direction: PanDirection.Vertical, distance: 15 })
          .onActionUpdate((event: GestureEvent) => {
            // 滑动实时响应
          })
          .onActionEnd((event: GestureEvent) => {
            // 向上滑动 → 展开；向下滑动 → 收起
            if (event.offsetY < -40) {
              this.drawerState = DrawerState.EXPANDED;
            } else if (event.offsetY > 40) {
              this.drawerState = DrawerState.CLOSED;
            }
          })
      )
      .onClick(() => {
        this.toggleDrawer();
      })
      .zIndex(11)

      // 时间轴筛选器
      TimelineFilterPhone({
        selectedTimeRange: $selectedTimeRange,
        timelinePosition: $timelinePosition,
        onTimeRangeChange: (range: TimeRange) => {
          this.selectedTimeRange = range;
          this.applyTimeFilter();
        }
      })
        .zIndex(8)
    }
    .width('100%')
    .flexGrow(1)
    .backgroundColor(this.colors.background)
  }

  private getMemoryTypeIcon(memoryType: string): string {
    switch (memoryType) {
      case 'epic': return '⭐';
      case 'common': return '📍';
      default: return '💭';
    }
  }

  private getMemoryTypeName(memoryType: string): string {
    switch (memoryType) {
      case 'epic': return '史诗';
      case 'common': return '普通';
      default: return '待定';
    }
  }

  private getMemoryTypeColor(memoryType: string): string {
    switch (memoryType) {
      case 'epic': return '#FFB800';
      case 'common': return this.colors.accent;
      default: return '#888888';
    }
  }

  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / (1000 * 60));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    if (minutes < 1) return '刚刚';
    else if (minutes < 60) return `${minutes}分钟前`;
    else if (hours < 24) return `${hours}小时前`;
    else if (days < 7) return `${days}天前`;
    else return `${date.getMonth() + 1}月${date.getDate()}日`;
  }

  private handleNavigation(index: number): void {
    switch (index) {
      case 0:
        router.pushUrl({ url: 'pages/IndexPage' });
        break;
      case 1:
        break;
      case 3:
        // 已合并到MapHomePage
        break;
      case 4:
        router.pushUrl({ url: 'pages/ThemeSettingsPage' });
        break;
    }
  }
}